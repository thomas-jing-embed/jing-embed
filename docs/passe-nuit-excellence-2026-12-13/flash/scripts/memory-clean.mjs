#!/usr/bin/env node
/**
 * memory-clean.mjs — bornes memoire v0.3, sequence PROPRE (chaque etape attend le drain).
 *
 * Constat de la premiere passe (2026-12-13 01:16-01:26, JSON archive) : envoyer 64 textes
 * longs (512 tokens) dans UN lot depasse le wait-ms de 60 s -> 503 wait_timeout, et le
 * lot reste en cours d'execution, contaminant le scenario suivant. Ce script sequence :
 *   S1 dense-control  : 8 requetes de 16 courts (temoin sain)
 *   S2 colbert-arena  : 1 requete de 16 textes longs = plafond ColBERT en charge
 *                       (reponse attendue ~104 Mo de JSON, 16 x 6,48 Mo)
 *   S3 sparse-64long  : 1 requete de 64 textes longs (test de la borne wait-ms)
 *   S4 dense-control  : temoin apres drain
 *   S5 queue-64x16k   : 64 requetes concurrentes de 64 x 16384 caracteres (queue-char-limit)
 *   S6 dense-control  : temoin de recuperation apres drain
 *
 * Usage : node memory-clean.mjs --url http://127.0.0.1:8858 --out memclean.json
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
let huge = '';
while (huge.length < 16384) huge += LONG + ' ';
huge = huge.slice(0, 16384);

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

async function one(label, body, timeoutMs) {
  const t0 = process.hrtime.bigint();
  let status = 0;
  let bytes = 0;
  let msBody = null;
  let msParse = null;
  let meta = {};
  let retryAfter = null;
  let cause = null;
  let error = null;
  try {
    const res = await fetch(baseUrl + '/v1/embeddings', {
      method: 'POST',
      headers: { 'content-type': 'application/json', 'accept-encoding': 'identity' },
      body: JSON.stringify(body),
      signal: AbortSignal.timeout(timeoutMs),
    });
    status = res.status;
    retryAfter = res.headers.get('retry-after');
    const text = await res.text();
    msBody = Number(process.hrtime.bigint() - t0) / 1e6;
    bytes = Buffer.byteLength(text);
    const tP = process.hrtime.bigint();
    try {
      const json = JSON.parse(text);
      msParse = Number(process.hrtime.bigint() - tP) / 1e6;
      cause = json?.error?.cause ?? null;
      const d = json?.data?.[0];
      if (d) {
        meta = {
          tokens: d.tokens ?? null,
          rows: Array.isArray(d.colbert) ? d.colbert.length : null,
          entries: Array.isArray(d.sparse) ? d.sparse.length : null,
          embeddingLen: Array.isArray(d.embedding) ? d.embedding.length : null,
          truncated: json.usage?.truncated ?? null,
        };
      }
      if (res.ok && meta.embeddingLen && meta.embeddingLen !== 1024) throw new Error('dim dense inattendue');
    } catch (e) {
      if (!(e instanceof SyntaxError)) throw e;
    }
  } catch (e) {
    error = e.cause?.code || e.name || e.message;
  }
  return {
    label,
    status,
    msTotal: Math.round((Number(process.hrtime.bigint() - t0) / 1e6) * 10) / 10,
    msBody: msBody == null ? null : Math.round(msBody * 10) / 10,
    msParse: msParse == null ? null : Math.round(msParse * 10) / 10,
    bytes,
    retryAfter,
    cause,
    error,
    ...meta,
  };
}

async function control(tag) {
  const t0 = process.hrtime.bigint();
  const rows = await Promise.all(
    Array.from({ length: 8 }, () => one(tag, { model: 'bge-m3', input: new Array(16).fill(SHORT) }, 120000)),
  );
  const statuses = {};
  for (const r of rows) statuses[r.status] = (statuses[r.status] || 0) + 1;
  return {
    label: tag,
    statuses,
    msP50: median(rows.map((r) => r.msTotal)),
    msMax: Math.max(...rows.map((r) => r.msTotal)),
  };
}

function median(a) {
  const s = a.slice().sort((x, y) => x - y);
  return s.length ? Math.round(s[Math.floor(s.length / 2)] * 10) / 10 : null;
}

const report = { generatedAt: new Date().toISOString(), baseUrl, steps: {} };

report.steps['S1-dense-control-avant'] = await control('S1-dense-control');
await sleep(3000);

report.steps['S2-colbert-arena-16long'] = await one(
  'S2-colbert-arena',
  { model: 'bge-m3', input: new Array(16).fill(LONG), encoding_format: 'multivector' },
  240000,
);
await sleep(8000);

report.steps['S3-sparse-64long'] = await one(
  'S3-sparse-64long',
  { model: 'bge-m3', input: new Array(64).fill(LONG), encoding_format: 'sparse' },
  200000,
);
await sleep(8000);

report.steps['S4-dense-control-apres-sparse'] = await control('S4-dense-control');
await sleep(3000);

// S5 : 64 requetes concurrentes de 64 textes x 16384 caracteres (1,05 Mo de corps chacune)
const queueRows = await Promise.all(
  Array.from({ length: 64 }, () => one('S5-queue', { model: 'bge-m3', input: new Array(64).fill(huge) }, 150000)),
);
const qStatuses = {};
const qCauses = {};
const qRetry = {};
for (const r of queueRows) {
  qStatuses[r.status] = (qStatuses[r.status] || 0) + 1;
  if (r.cause) qCauses[r.cause] = (qCauses[r.cause] || 0) + 1;
  if (r.retryAfter) qRetry[r.retryAfter] = (qRetry[r.retryAfter] || 0) + 1;
}
report.steps['S5-queue-64x16k'] = { count: queueRows.length, statuses: qStatuses, causes: qCauses, retryAfter: qRetry };

// Attente du drain puis temoin de recuperation.
await sleep(45000);
report.steps['S6-dense-control-recuperation'] = await control('S6-dense-control');

const json = JSON.stringify(report, null, 2);
if (outPath) fs.writeFileSync(outPath, json);
console.log(JSON.stringify(report, null, 2));
