#!/usr/bin/env node
/**
 * t20-rerank.mjs — T20 / C-D1 : saturation rerank MCP (protocole securite-agent §3.5).
 *
 *  1) témoin `embed` au repos (20 appels séquentiels) → p50/p99 ;
 *  2) 3 répétitions du pire cas : rerank MCP, query 512 tokens + 20 docs × 512 tokens
 *     (corpus généré non sémantique) → temps de l'appel complet + temps d'inférence réel
 *     (delta jingembed_inference_duration_seconds_sum / count via /q/metrics) ;
 *  3) concurrence 1 / 5 / 10 / 20 reranks simultanés → 10 témoins `embed` 1 texte
 *     lancés pendant la saturation (latence p50/p99 + erreurs), CPU/heap via le wrapper PS.
 *
 * Usage : node t20-rerank.mjs --url http://127.0.0.1:8858 --out t20.json
 */
'use strict';

import fs from 'node:fs';

const args = process.argv.slice(2);
const opt = (name, def) => {
  const i = args.indexOf('--' + name);
  return i >= 0 && i + 1 < args.length ? args[i + 1] : def;
};
const base = opt('url', 'http://127.0.0.1:8858').replace(/\/$/, '');
const outPath = opt('out', 't20.json');

const LONG = ('La recherche sémantique multilingue exige des représentations denses et parcimonieuses fiables ; ' +
  'le modèle bge-m3 fournit trois têtes complémentaires pour la recherche hybride et le reranking tardif. ').repeat(20);
const QUERY = LONG;
const DOCS = Array.from({ length: 20 }, (_, i) => 'document ' + i + ' ' + LONG);
const WITNESS = 'Le modèle bge-m3 calcule des embeddings multilingues de haute qualité.';

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

// ---------- client MCP (protocole du smoke 13/12) ----------
let sessionId = null;
let protocolVersion = '2025-06-18';
let nextId = 1;

function mcpHeaders() {
  const h = {
    'content-type': 'application/json',
    accept: 'application/json, text/event-stream',
    'MCP-Protocol-Version': protocolVersion,
  };
  if (sessionId) h['Mcp-Session-Id'] = sessionId;
  return h;
}

function parseBody(text, contentType) {
  if (!text) return null;
  if (contentType && contentType.includes('text/event-stream')) {
    let last = null;
    for (const line of text.split(/\r?\n/)) {
      if (line.startsWith('data:')) {
        const payload = line.slice(5).trim();
        if (!payload) continue;
        try { last = JSON.parse(payload); } catch { /* keep last */ }
      }
    }
    return last;
  }
  try { return JSON.parse(text); } catch { return null; }
}

async function rpc(method, params, id = nextId++) {
  const body = { jsonrpc: '2.0', method };
  if (id !== null) body.id = id;
  if (params !== undefined) body.params = params;
  const res = await fetch(base + '/mcp', {
    method: 'POST',
    headers: mcpHeaders(),
    body: JSON.stringify(body),
    signal: AbortSignal.timeout(180000),
  });
  const sid = res.headers.get('mcp-session-id');
  if (sid) sessionId = sid;
  const text = await res.text();
  return parseBody(text, res.headers.get('content-type') || '');
}

async function ensureInit() {
  const init = await rpc('initialize', {
    protocolVersion,
    capabilities: {},
    clientInfo: { name: 'jing-embed-t20', version: '1.0' },
  });
  const res = init?.result;
  if (res?.protocolVersion) protocolVersion = res.protocolVersion;
  await rpc('notifications/initialized', {}, null).catch(() => null);
}

async function callTool(name, toolArgs) {
  const t0 = performance.now();
  try {
    const r = await rpc('tools/call', { name, arguments: toolArgs });
    const ms = Math.round((performance.now() - t0) * 10) / 10;
    const content = r?.result?.content || [];
    const textPart = content.find((c) => c.type === 'text')?.text;
    let parsed = null;
    try { parsed = textPart ? JSON.parse(textPart) : null; } catch { parsed = textPart; }
    return { ms, parsed, isError: r?.result?.isError === true };
  } catch (e) {
    const ms = Math.round((performance.now() - t0) * 10) / 10;
    return { ms, parsed: { error: 'client: ' + (e && e.message ? e.message : e) }, isError: true };
  }
}

// ---------- métriques serveur ----------
async function scrapeMetrics() {
  const res = await fetch(base + '/q/metrics', { signal: AbortSignal.timeout(10000) });
  const text = await res.text();
  const num = (re) => {
    const m = text.match(re);
    return m ? Number(m[1]) : null;
  };
  return {
    inferenceSumSeconds: num(/^jingembed_inference_duration_seconds_sum\{[^}]*\}\s+([0-9.eE+-]+)/m),
    inferenceCount: num(/^jingembed_inference_duration_seconds_count\{[^}]*\}\s+([0-9.eE+-]+)/m),
    batchSizeSum: num(/^jingembed_batch_size_sum\{[^}]*\}\s+([0-9.eE+-]+)/m),
    batchSizeCount: num(/^jingembed_batch_size_count\{[^}]*\}\s+([0-9.eE+-]+)/m),
    queueDepth: num(/^jingembed_queue_depth\{[^}]*\}\s+([0-9.eE+-]+)/m),
    batchSizeCurrent: num(/^jingembed_batch_size_current\{[^}]*\}\s+([0-9.eE+-]+)/m),
    tokensTotal: num(/^jingembed_tokens_total\{[^}]*\}\s+([0-9.eE+-]+)/m),
    overloadedTimeout: num(/^jingembed_overloaded_total\{[^}]*reason="timeout"[^}]*\}\s+([0-9.eE+-]+)/m),
    heapUsedBytes: num(/^jvm_memory_used_bytes\{[^}]*area="heap"[^}]*\}\s+([0-9.eE+-]+)/m),
  };
}

async function waitIdle(timeoutMs = 300000) {
  const t0 = Date.now();
  await sleep(300);
  while (Date.now() - t0 < timeoutMs) {
    try {
      const m = await scrapeMetrics();
      if (m.queueDepth === 0 && m.batchSizeCurrent === 0) return Date.now() - t0;
    } catch { /* réessaie */ }
    await sleep(1000);
  }
  return -1;
}

function percentile(values, p) {
  if (!values.length) return null;
  const sorted = [...values].sort((a, b) => a - b);
  const idx = Math.min(sorted.length - 1, Math.max(0, Math.ceil((p / 100) * sorted.length) - 1));
  return Math.round(sorted[idx] * 10) / 10;
}

function summarise(latencies, errors) {
  return {
    count: latencies.length,
    errors,
    latenciesMs: latencies,
    p50: percentile(latencies, 50),
    p99: percentile(latencies, 99),
  };
}

// ---------- campagne ----------
const report = {
  generatedAt: new Date().toISOString(),
  baseUrl: base,
  config: {
    queryChars: QUERY.length,
    documents: DOCS.length,
    docChars: DOCS[0].length,
    witnessText: WITNESS,
    witnessTextChars: WITNESS.length,
  },
};

await ensureInit();

// 1) témoin au repos
const restLatencies = [];
let restErrors = 0;
for (let i = 0; i < 20; i++) {
  const r = await callTool('embed', { text: WITNESS });
  if (r.parsed && !r.parsed.error) restLatencies.push(r.ms);
  else restErrors++;
}
report.restWitness = summarise(restLatencies, restErrors);
const restP50 = report.restWitness.p50;
report.restMetrics = await scrapeMetrics();
console.log('REST witness p50=' + report.restWitness.p50 + ' ms p99=' + report.restWitness.p99 + ' errors=' + restErrors);

// 2) pire cas ×3
report.worstCase = [];
for (let rep = 1; rep <= 3; rep++) {
  const before = await scrapeMetrics();
  const r = await callTool('rerank', { query: QUERY, documents: DOCS, top_k: 5 });
  const idleWaitMs = await waitIdle();
  const after = await scrapeMetrics();
  const entry = {
    rep,
    callMs: r.ms,
    result: r.parsed?.error ? 'error' : 'ok',
    error: r.parsed?.error ?? null,
    scoresCount: Array.isArray(r.parsed?.scores) ? r.parsed.scores.length : null,
    inferenceDeltaSeconds: before.inferenceSumSeconds != null && after.inferenceSumSeconds != null
      ? Math.round((after.inferenceSumSeconds - before.inferenceSumSeconds) * 100) / 100 : null,
    inferencesDeltaCount: before.inferenceCount != null && after.inferenceCount != null
      ? after.inferenceCount - before.inferenceCount : null,
    batchTextsDelta: before.batchSizeSum != null && after.batchSizeSum != null
      ? after.batchSizeSum - before.batchSizeSum : null,
    overloadedTimeoutDelta: before.overloadedTimeout != null && after.overloadedTimeout != null
      ? after.overloadedTimeout - before.overloadedTimeout : null,
    idleWaitMs,
    heapUsedBytesAfter: after.heapUsedBytes,
  };
  report.worstCase.push(entry);
  console.log('WORST rep' + rep + ': call=' + entry.callMs + ' ms result=' + entry.result
    + ' inferenceDelta=' + entry.inferenceDeltaSeconds + ' s idleWait=' + idleWaitMs + ' ms');
}

// 3) concurrence 1 / 5 / 10 / 20
report.concurrency = [];
for (const c of [1, 5, 10, 20]) {
  const before = await scrapeMetrics();
  const startedAt = new Date().toISOString();
  const rerankPromises = Array.from({ length: c }, () =>
    callTool('rerank', { query: QUERY, documents: DOCS, top_k: 5 }));
  await sleep(1000);
  // 10 témoins `embed` 1 texte lancés pendant la saturation (concurrents)
  const witnessPromises = Array.from({ length: 10 }, () => callTool('embed', { text: WITNESS }));
  const witness = await Promise.all(witnessPromises);
  const reranks = await Promise.all(rerankPromises);
  const idleWaitMs = await waitIdle();
  const after = await scrapeMetrics();
  const endedAt = new Date().toISOString();

  const witnessLat = witness.filter((w) => w.parsed && !w.parsed.error).map((w) => w.ms);
  const witnessErr = witness.length - witnessLat.length;
  const witnessSum = summarise(witnessLat, witnessErr);
  const rerankLat = reranks.map((r) => r.ms);
  const rerankOk = reranks.filter((r) => r.parsed && !r.parsed.error).length;
  const rerankErrors = reranks.map((r) => (r.parsed?.error ? JSON.stringify(r.parsed.error) : null)).filter(Boolean);

  const level = {
    concurrency: c,
    startedAt,
    endedAt,
    rerank: {
      calls: c,
      ok: rerankOk,
      errors: rerankErrors,
      latenciesMs: rerankLat,
      p50: percentile(rerankLat, 50),
      p99: percentile(rerankLat, 99),
    },
    witness: {
      ...witnessSum,
      errorCount: witnessErr,
      // dégradation = p50 témoin / p50 repos (les erreurs/timeouts comptent comme non-servis)
      degradationRatioP50: witnessSum.p50 != null && restP50 ? Math.round((witnessSum.p50 / restP50) * 100) / 100 : null,
    },
    // si le témoin a expiré (aucune latence), la dégradation est « indisponibilité »
    witnessUnavailable: witnessSum.p50 == null,
    inferenceDeltaSeconds: before.inferenceSumSeconds != null && after.inferenceSumSeconds != null
      ? Math.round((after.inferenceSumSeconds - before.inferenceSumSeconds) * 100) / 100 : null,
    inferencesDeltaCount: before.inferenceCount != null && after.inferenceCount != null
      ? after.inferenceCount - before.inferenceCount : null,
    overloadedTimeoutDelta: before.overloadedTimeout != null && after.overloadedTimeout != null
      ? after.overloadedTimeout - before.overloadedTimeout : null,
    heapUsedBytesAfter: after.heapUsedBytes,
    idleWaitMs,
  };
  report.concurrency.push(level);
  console.log('CONC ' + c + ': rerank ok=' + rerankOk + '/' + c + ' p50=' + level.rerank.p50 + ' ms | witness p50='
    + witnessSum.p50 + ' ms p99=' + witnessSum.p99 + ' errors=' + witnessErr
    + ' ratio=' + level.witness.degradationRatioP50 + ' idleWait=' + idleWaitMs + ' ms');
}

report.generatedAtEnd = new Date().toISOString();
fs.writeFileSync(outPath, JSON.stringify(report, null, 2));
console.log('T20-DONE ' + outPath);
