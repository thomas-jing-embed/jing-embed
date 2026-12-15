#!/usr/bin/env node
/**
 * q2-first-requests.mjs — Q2/C-B1 : latences des PREMIERS appels réels après un warmup
 * réduit (1 texte court), SANS aucune chauffe supplémentaire.
 * Ordre : 5 × dense court (séquentiel), 1er sparse court, 1er ColBERT court, puis 2e de
 * chacun pour voir la stabilisation.
 * Usage : node q2-first-requests.mjs <baseUrl> <outFile>
 */
'use strict';
import fs from 'node:fs';

const [baseUrl, out] = process.argv.slice(2);
const SHORT = 'Le modèle bge-m3 calcule des embeddings multilingues de haute qualité pour la recherche sémantique.';
const results = [];

async function post(label, body, timeoutMs = 180000) {
  const t0 = process.hrtime.bigint();
  try {
    const res = await fetch(baseUrl.replace(/\/$/, '') + '/v1/embeddings', {
      method: 'POST',
      headers: { 'content-type': 'application/json', 'accept-encoding': 'identity' },
      body: JSON.stringify(body),
      signal: AbortSignal.timeout(timeoutMs),
    });
    const text = await res.text();
    const ms = Number(process.hrtime.bigint() - t0) / 1e6;
    let j = null;
    try { j = JSON.parse(text); } catch { /* brut */ }
    return {
      label, status: res.status, ms: Math.round(ms * 10) / 10, bytes: Buffer.byteLength(text),
      dims: j?.data?.[0]?.embedding?.length ?? null,
      tokens: j?.data?.[0]?.tokens ?? null,
      error: j?.error ?? null,
    };
  } catch (e) {
    const ms = Number(process.hrtime.bigint() - t0) / 1e6;
    return { label, status: -1, ms: Math.round(ms * 10) / 10, error: 'client: ' + (e && e.message ? e.message : e) };
  }
}

for (let i = 1; i <= 5; i++) {
  results.push(await post('dense-short-' + i, { input: [SHORT] }));
}
results.push(await post('sparse-short-1', { input: [SHORT], encoding_format: 'sparse' }));
results.push(await post('colbert-short-1', { input: [SHORT], encoding_format: 'multivector' }));
results.push(await post('sparse-short-2', { input: [SHORT], encoding_format: 'sparse' }));
results.push(await post('colbert-short-2', { input: [SHORT], encoding_format: 'multivector' }));

const report = { generatedAt: new Date().toISOString(), baseUrl, results };
fs.writeFileSync(out, JSON.stringify(report, null, 2));
for (const r of results) {
  console.log(r.label + ' status=' + r.status + ' ms=' + r.ms + (r.error ? ' error=' + JSON.stringify(r.error) : ''));
}
