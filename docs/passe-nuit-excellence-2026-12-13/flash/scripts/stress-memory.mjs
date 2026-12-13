#!/usr/bin/env node
/**
 * stress-memory.mjs — bornes memoire v0.3 sous charge (arene ColBERT, tete sparse, file).
 *
 * Mesure serveur uniquement ; le pic RSS est echantillonne cote PowerShell pendant le run.
 * Scenarios (tous contre le serveur reel du commit tague) :
 *   A. colbert-arena   : 3 requetes sequentielles de 16 textes longs (512 tokens) —
 *                        arene 16 x 512 x 1024 f32 = 32 MiB/doc-batch (plafond calcule).
 *   B. colbert-cap     : lot 17 -> 400 (plafond applique).
 *   C. sparse-load     : 4 requetes de 64 textes longs — entrees sparse par doc.
 *   D. queue-chars     : 64 requetes concurrentes de 64 textes x 16384 caracteres
 *                        (1,05 M caracteres/requete) -> depasse queue-char-limit 2^25 :
 *                        compte les 200 / 503 queue_full / wait_timeout + Retry-After.
 *   E. dense-control   : 16 concurrents x 64 courts (temoin sain).
 *
 * Usage : node stress-memory.mjs --url http://127.0.0.1:8858 --out stress.json
 */
'use strict';

import fs from 'node:fs';

const args = process.argv.slice(2);
const opt = (name, def) => {
  const i = args.indexOf('--' + name);
  return i >= 0 && i + 1 < args.length ? args[i + 1] : def;
};
const baseUrl = opt('url', 'http://127.0.0.1:8858')
  .replace(/\/$/, '')
  .replace(/\/v1\/embeddings$/, '');
const outPath = opt('out', null);

const SHORT = 'Le modèle bge-m3 calcule des embeddings multilingues de haute qualité pour la recherche sémantique.';
const LONG = ('La recherche sémantique multilingue exige des représentations denses et parcimonieuses fiables ; ' +
  'le modèle bge-m3 fournit trois têtes complémentaires pour la recherche hybride et le reranking tardif. ').repeat(20);
const LONG16 = new Array(16).fill(LONG);
const LONG64 = new Array(64).fill(LONG);
const SHORT16 = new Array(16).fill(SHORT);
const SHORT64 = new Array(64).fill(SHORT);

function hugeText() {
  let s = '';
  while (s.length < 16384) s += LONG + ' ';
  return s.slice(0, 16384);
}
const HUGE = hugeText();
const HUGE64 = new Array(64).fill(HUGE);

const results = [];

async function timedPost(label, body, opts = {}) {
  const t0 = process.hrtime.bigint();
  let status = 0;
  let bytes = 0;
  let retryAfter = null;
  let cause = null;
  let error = null;
  try {
    const res = await fetch(baseUrl + '/v1/embeddings', {
      method: 'POST',
      headers: { 'content-type': 'application/json', 'accept-encoding': 'identity' },
      body: JSON.stringify(body),
      signal: AbortSignal.timeout(opts.timeoutMs ?? 120000),
    });
    status = res.status;
    retryAfter = res.headers.get('retry-after');
    const text = await res.text();
    bytes = Buffer.byteLength(text);
    try {
      const json = JSON.parse(text);
      cause = json?.error?.cause ?? json?.cause ?? null;
      if (res.ok) {
        const d = json.data?.[0];
        if (label.startsWith('sparse')) {
          results.push({ label, status, ms: r7(t0), bytes, entries: d?.sparse?.length ?? null });
          return;
        }
        if (label.startsWith('colbert')) {
          results.push({ label, status, ms: r7(t0), bytes, tokens: d?.tokens ?? null, rows: d?.colbert?.length ?? null });
          return;
        }
      }
    } catch {
      // reponse non JSON : conserve le status
    }
  } catch (e) {
    error = e.cause?.code || e.name || e.message;
  }
  results.push({ label, status, ms: r7(t0), bytes, retryAfter, cause, error });
}

function r7(t0) {
  return Math.round((Number(process.hrtime.bigint() - t0) / 1e6) * 10) / 10;
}

function summarize(rows) {
  const statuses = {};
  for (const r of rows) statuses[r.status] = (statuses[r.status] || 0) + 1;
  const lat = rows.filter((r) => r.status === 200).map((r) => r.ms).sort((a, b) => a - b);
  const pick = (p) => (lat.length ? lat[Math.min(lat.length - 1, Math.floor((lat.length * p) / 100))] : null);
  return {
    count: rows.length,
    statuses,
    ok: lat.length,
    okP50: pick(50),
    okP95: pick(95),
    okMax: lat.length ? lat[lat.length - 1] : null,
    retryAfter: [...new Set(rows.map((r) => r.retryAfter).filter(Boolean))],
    causes: [...new Set(rows.map((r) => r.cause).filter(Boolean))],
    errors: [...new Set(rows.map((r) => r.error).filter(Boolean))],
  };
}

async function scenarioA() {
  const rows = [];
  for (let i = 0; i < 3; i++) {
    await timedPost('colbert-arena', { model: 'bge-m3', input: LONG16, encoding_format: 'multivector' }, { timeoutMs: 180000 });
  }
  for (const r of results.filter((x) => x.label === 'colbert-arena')) rows.push(r);
  return summarize(rows);
}

async function scenarioB() {
  await timedPost('colbert-cap-17', { model: 'bge-m3', input: new Array(17).fill(SHORT), encoding_format: 'multivector' });
  return summarize(results.filter((x) => x.label === 'colbert-cap-17'));
}

async function scenarioC() {
  for (let i = 0; i < 4; i++) {
    await timedPost('sparse-load', { model: 'bge-m3', input: LONG64, encoding_format: 'sparse' }, { timeoutMs: 180000 });
  }
  return summarize(results.filter((x) => x.label === 'sparse-load'));
}

async function scenarioD() {
  const tasks = [];
  for (let i = 0; i < 64; i++) {
    tasks.push(timedPost('queue-64x16k', { model: 'bge-m3', input: HUGE64 }, { timeoutMs: 150000 }));
  }
  await Promise.all(tasks);
  return summarize(results.filter((x) => x.label === 'queue-64x16k'));
}

async function scenarioE() {
  const tasks = [];
  for (let i = 0; i < 16; i++) {
    tasks.push(timedPost('dense-control', { model: 'bge-m3', input: SHORT64 }, { timeoutMs: 120000 }));
  }
  await Promise.all(tasks);
  return summarize(results.filter((x) => x.label === 'dense-control'));
}

const summary = {
  generatedAt: new Date().toISOString(),
  baseUrl,
  lengths: { short: SHORT.length, long: LONG.length, huge: HUGE.length },
  scenarios: {},
  samples: results,
};

summary.scenarios['A-colbert-arena'] = await scenarioA();
summary.scenarios['B-colbert-cap'] = await scenarioB();
summary.scenarios['C-sparse-load'] = await scenarioC();
summary.scenarios['D-queue-chars'] = await scenarioD();
summary.scenarios['E-dense-control'] = await scenarioE();

const json = JSON.stringify(summary, null, 2);
if (outPath) fs.writeFileSync(outPath, json);
console.log(JSON.stringify(Object.fromEntries(
  Object.entries(summary.scenarios).map(([k, v]) => [k, { statuses: v.statuses, ok: v.ok, p50: v.okP50, p95: v.okP95, max: v.okMax, retryAfter: v.retryAfter, causes: v.causes }])
), null, 2));
