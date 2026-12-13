#!/usr/bin/env node
/**
 * bench-head.mjs — latence + payloads des tetes v0.3 (sparse / multivector) et du dense.
 *
 * Protocole identique a scripts/bench.js v2 pour la partie latence :
 *   - open-loop a cadence fixe (latence depuis l'instant PREVU d'envoi),
 *   - latence mesuree APRES lecture du corps JSON (comme bench.js : res.json()),
 *   - warmup N premieres requetes jetees,
 *   - p50/p90/p95/p99/max (nearest-rank, meme formule que bench.js),
 *   - drift d'emission max enregistre (seuil 50 ms du protocole de nuit).
 *
 * Specifique tetes : taille du corps JSON (octets, accept-encoding: identity),
 * nombre d'entrees sparse, nombre de tokens ColBERT, usage.prompt_tokens/truncated,
 * validation du format de chaque reponse (jamais un 200 muet avec un corps faux).
 *
 * Usage :
 *   node bench-head.mjs --url http://127.0.0.1:8858/v1/embeddings \
 *     --head sparse|multivector|float --text short|long \
 *     --rate 3 --requests 120 --warmup 50 --out result.json
 *   --probe  3 requetes sequentielles, rapport structure/payload seulement (pas de p99).
 */
'use strict';

import fs from 'node:fs';

const args = process.argv.slice(2);
const opt = (name, def) => {
  const i = args.indexOf('--' + name);
  return i >= 0 && i + 1 < args.length ? args[i + 1] : def;
};
const url = opt('url', 'http://127.0.0.1:8858/v1/embeddings');
const head = opt('head', 'sparse');
const textKind = opt('text', 'short');
const rate = parseFloat(opt('rate', '3'));
const requests = parseInt(opt('requests', '120'), 10);
const warmup = parseInt(opt('warmup', '50'), 10);
const timeoutMs = parseInt(opt('timeout', '90000'), 10);
const outPath = opt('out', null);
const probe = args.includes('--probe');
const sequential = args.includes('--sequential');

const SHORT = 'Le modèle bge-m3 calcule des embeddings multilingues de haute qualité pour la recherche sémantique.';
// ~2 800 caracteres FR => > 512 tokens bge-m3 (verifie par usage.truncated=true au smoke).
const LONG = ('La recherche sémantique multilingue exige des représentations denses et parcimonieuses fiables ; ' +
  'le modèle bge-m3 fournit trois têtes complémentaires pour la recherche hybride et le reranking tardif. ').repeat(20);

const input = textKind === 'long' ? LONG : SHORT;
if (input.length > 16384) {
  throw new Error('texte > jingembed.max-chars (16384) : ' + input.length);
}
const encodingFormat = head === 'float' ? null : head;
const effectiveHead = head === 'float' ? 'float' : head;
const payload = { model: 'bge-m3', input: [input] };
if (encodingFormat) payload.encoding_format = encodingFormat;
const body = JSON.stringify(payload);

const t0All = process.hrtime.bigint();
const startMs = performance.now();

function pct(arr, p) {
  if (arr.length === 0) return null;
  const idx = Math.min(arr.length - 1, Math.floor((arr.length * p) / 100));
  return arr[idx];
}
function summarize(arr) {
  const a = arr.slice().sort((x, y) => x - y);
  if (a.length === 0) return { count: 0, min: null, p50: null, p90: null, p95: null, p99: null, max: null };
  return {
    count: a.length,
    min: Math.round(a[0] * 100) / 100,
    p50: Math.round(pct(a, 50) * 100) / 100,
    p90: Math.round(pct(a, 90) * 100) / 100,
    p95: Math.round(pct(a, 95) * 100) / 100,
    p99: Math.round(pct(a, 99) * 100) / 100,
    max: Math.round(a[a.length - 1] * 100) / 100,
  };
}
function byteSummary(arr) {
  const a = arr.slice().sort((x, y) => x - y);
  if (a.length === 0) return { count: 0, min: null, p50: null, p95: null, max: null };
  return {
    count: a.length,
    min: a[0],
    p50: Math.round(pct(a, 50)),
    p95: Math.round(pct(a, 95)),
    max: a[a.length - 1],
  };
}

const statusCounts = new Map();
const latAll = [];
const latOk = [];
const bytesRaw = [];
const tokenCounts = [];
const sparseEntryCounts = [];
const parseMsRaw = [];
const errors = [];
let maxDriftMs = 0;

function validateJson(data) {
  if (!data || !Array.isArray(data.data) || data.data.length !== 1) {
    throw new Error('data.length=' + (data && data.data ? data.data.length : 'absent'));
  }
  const d = data.data[0];
  if (effectiveHead === 'float') {
    if (!Array.isArray(d.embedding) || d.embedding.length !== 1024) {
      throw new Error('embedding dense invalide (longueur=' + (d.embedding ? d.embedding.length : 'absent') + ')');
    }
  } else if (effectiveHead === 'sparse') {
    if (!Array.isArray(d.sparse)) throw new Error('sparse absent');
    let prev = -1;
    for (const e of d.sparse) {
      if (!(e.value > 0)) throw new Error('sparse value <= 0');
      if (!(e.index > prev)) throw new Error('sparse index non croissant');
      prev = e.index;
    }
  } else if (effectiveHead === 'multivector') {
    if (!Array.isArray(d.colbert)) throw new Error('colbert absent');
    if (!(d.tokens > 0)) throw new Error('tokens colbert invalide');
    if (d.colbert.length !== d.tokens) throw new Error('colbert.length != tokens (' + d.colbert.length + ' != ' + d.tokens + ')');
    for (const v of d.colbert) {
      if (!Array.isArray(v) || v.length !== 1024) throw new Error('vecteur colbert non-1024');
    }
  }
  return data;
}

async function sendOne(i, scheduled) {
  const tStart = process.hrtime.bigint();
  let ok = false;
  let status = 0;
  try {
    const res = await fetch(url, {
      method: 'POST',
      headers: { 'content-type': 'application/json', 'accept-encoding': 'identity' },
      body,
      signal: AbortSignal.timeout(timeoutMs),
    });
    status = res.status;
    statusCounts.set(status, (statusCounts.get(status) || 0) + 1);
    const text = await res.text();
    const bytes = Buffer.byteLength(text);
    if (res.ok) {
      const tParse = process.hrtime.bigint();
      const data = validateJson(JSON.parse(text));
      parseMsRaw.push(Number(process.hrtime.bigint() - tParse) / 1e6);
      ok = true;
      if (effectiveHead === 'sparse') sparseEntryCounts.push(data.data[0].sparse.length);
      if (effectiveHead === 'multivector') tokenCounts.push(data.data[0].tokens);
      if (typeof data.usage?.prompt_tokens === 'number') tokenCounts.push(data.usage.prompt_tokens);
    } else {
      errors.push('HTTP ' + status + ' : ' + text.slice(0, 200));
    }
    bytesRaw.push(bytes);
  } catch (e) {
    errors.push('transport : ' + (e.cause?.code || e.name || e.message));
    statusCounts.set(0, (statusCounts.get(0) || 0) + 1);
  }
  const elapsedMs = Number(process.hrtime.bigint() - t0All) / 1e6;
  const discarded = i < warmup || elapsedMs < 0; // warmup par index (protocole bench.js)
  if (!discarded) {
    const ms = Number(process.hrtime.bigint() - (scheduled ?? tStart)) / 1e6;
    latAll.push(ms);
    if (ok) latOk.push(ms);
  }
}

async function probeRun() {
  const rows = [];
  for (let i = 0; i < 3; i++) {
    const tStart = process.hrtime.bigint();
    const res = await fetch(url, {
      method: 'POST',
      headers: { 'content-type': 'application/json', 'accept-encoding': 'identity' },
      body,
      signal: AbortSignal.timeout(timeoutMs),
    });
    const text = await res.text();
    const ms = Number(process.hrtime.bigint() - tStart) / 1e6;
    const bytes = Buffer.byteLength(text);
    let meta = null;
    if (res.ok) {
      const data = validateJson(JSON.parse(text));
      const d = data.data[0];
      meta = {
        tokens: d.tokens ?? null,
        colbertRows: Array.isArray(d.colbert) ? d.colbert.length : null,
        sparseEntries: Array.isArray(d.sparse) ? d.sparse.length : null,
        promptTokens: data.usage?.prompt_tokens ?? null,
        truncated: data.usage?.truncated ?? null,
      };
    }
    rows.push({ status: res.status, ms: Math.round(ms * 10) / 10, bytes, meta });
    await new Promise((r) => setTimeout(r, 300));
  }
  const report = {
    benchVersion: 3,
    generatedAt: new Date().toISOString(),
    mode: 'probe',
    url,
    head: effectiveHead,
    text: textKind,
    textChars: input.length,
    requestBodyBytes: Buffer.byteLength(body),
    rows,
  };
  const json = JSON.stringify(report, null, 2);
  if (outPath) fs.writeFileSync(outPath, json);
  console.log(json);
}

async function latencyRun() {
  const pending = [];
  for (let i = 0; i < requests; i++) {
    const scheduled = t0All + BigInt(Math.round(((i * 1000) / rate) * 1e6));
    const waitMs = Number(scheduled - process.hrtime.bigint()) / 1e6;
    if (waitMs > 0) await new Promise((r) => setTimeout(r, waitMs));
    const drift = Math.abs(Number(process.hrtime.bigint() - scheduled)) / 1e6;
    if (drift > maxDriftMs) maxDriftMs = drift;
    pending.push(sendOne(i, scheduled));
  }
  await Promise.all(pending);
  const totalMs = performance.now() - startMs;
  const report = {
    benchVersion: 3,
    generatedAt: new Date().toISOString(),
    mode: 'latency',
    url,
    head: effectiveHead,
    text: textKind,
    textChars: input.length,
    requestBodyBytes: Buffer.byteLength(body),
    rate,
    requests,
    warmup,
    timeoutMs,
    measuredAll: latAll.length,
    measuredOk: latOk.length,
    errors: errors.length,
    errorSamples: errors.slice(0, 5),
    statusCounts: Object.fromEntries(statusCounts),
    maxDriftMs: Math.round(maxDriftMs * 100) / 100,
    totalTimeS: Math.round(totalMs) / 1000,
    latenciesAllMs: summarize(latAll),
    latenciesOkMs: summarize(latOk),
    payloadBytes: byteSummary(bytesRaw),
    payloadBytesRaw: bytesRaw.slice(0, 500),
    parseMs: summarize(parseMsRaw),
    sparseEntries: summarize(sparseEntryCounts),
    tokensSeen: summarize(tokenCounts),
    latenciesRawAllMs: latAll.map((x) => Math.round(x * 100) / 100),
    latenciesRawOkMs: latOk.map((x) => Math.round(x * 100) / 100),
  };
  const json = JSON.stringify(report, null, 2);
  if (outPath) fs.writeFileSync(outPath, json);
  console.log(JSON.stringify({
    ok: report.measuredOk,
    all: report.measuredAll,
    statuses: report.statusCounts,
    p50: report.latenciesOkMs.p50,
    p99: report.latenciesOkMs.p99,
    max: report.latenciesOkMs.max,
    drift: report.maxDriftMs,
    payloadP50: report.payloadBytes.p50,
    payloadMax: report.payloadBytes.max,
  }));
}

async function sequentialRun() {
  // Mode sequentiel (concurrency 1) : pour les textes longs ou chaque requete depasse
  // largement le budget d'une cadence open-loop (mesure du cout reel par document).
  const latAll = [];
  const latOk = [];
  for (let i = 0; i < requests; i++) {
    const tStart = process.hrtime.bigint();
    let ok = false;
    let status = 0;
    try {
      const res = await fetch(url, {
        method: 'POST',
        headers: { 'content-type': 'application/json', 'accept-encoding': 'identity' },
        body,
        signal: AbortSignal.timeout(timeoutMs),
      });
      status = res.status;
      statusCounts.set(status, (statusCounts.get(status) || 0) + 1);
      const text = await res.text();
      const bytes = Buffer.byteLength(text);
      if (res.ok) {
        const tParse = process.hrtime.bigint();
        const data = validateJson(JSON.parse(text));
        parseMsRaw.push(Number(process.hrtime.bigint() - tParse) / 1e6);
        ok = true;
        if (effectiveHead === 'sparse') sparseEntryCounts.push(data.data[0].sparse.length);
        if (effectiveHead === 'multivector') tokenCounts.push(data.data[0].tokens);
        if (typeof data.usage?.prompt_tokens === 'number') tokenCounts.push(data.usage.prompt_tokens);
      } else {
        errors.push('HTTP ' + status + ' : ' + text.slice(0, 200));
      }
      bytesRaw.push(bytes);
    } catch (e) {
      errors.push('transport : ' + (e.cause?.code || e.name || e.message));
      statusCounts.set(0, (statusCounts.get(0) || 0) + 1);
    }
    const ms = Number(process.hrtime.bigint() - tStart) / 1e6;
    if (i >= warmup) {
      latAll.push(ms);
      if (ok) latOk.push(ms);
    }
  }
  const totalMs = performance.now() - startMs;
  const report = {
    benchVersion: 3,
    generatedAt: new Date().toISOString(),
    mode: 'sequential',
    url,
    head: effectiveHead,
    text: textKind,
    textChars: input.length,
    requestBodyBytes: Buffer.byteLength(body),
    requests,
    warmup,
    timeoutMs,
    measuredAll: latAll.length,
    measuredOk: latOk.length,
    errors: errors.length,
    errorSamples: errors.slice(0, 5),
    statusCounts: Object.fromEntries(statusCounts),
    maxDriftMs: 0,
    totalTimeS: Math.round(totalMs) / 1000,
    latenciesAllMs: summarize(latAll),
    latenciesOkMs: summarize(latOk),
    payloadBytes: byteSummary(bytesRaw),
    payloadBytesRaw: bytesRaw.slice(0, 500),
    parseMs: summarize(parseMsRaw),
    sparseEntries: summarize(sparseEntryCounts),
    tokensSeen: summarize(tokenCounts),
    latenciesRawAllMs: latAll.map((x) => Math.round(x * 100) / 100),
    latenciesRawOkMs: latOk.map((x) => Math.round(x * 100) / 100),
  };
  const json = JSON.stringify(report, null, 2);
  if (outPath) fs.writeFileSync(outPath, json);
  console.log(JSON.stringify({
    ok: report.measuredOk,
    all: report.measuredAll,
    statuses: report.statusCounts,
    p50: report.latenciesOkMs.p50,
    p99: report.latenciesOkMs.p99,
    max: report.latenciesOkMs.max,
    payloadP50: report.payloadBytes.p50,
    payloadMax: report.payloadBytes.max,
  }));
}

if (probe) {
  await probeRun();
} else if (sequential) {
  await sequentialRun();
} else {
  await latencyRun();
}
