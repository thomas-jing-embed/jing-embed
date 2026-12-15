#!/usr/bin/env node
/**
 * t18-request.mjs — requête dense 64 × ~512 tokens (textes longs du smoke v0.2.2),
 * chronométrée, résultat en JSON. Usage : node t18-request.mjs <baseUrl> <outFile>
 */
'use strict';
import fs from 'node:fs';

const [baseUrl, out] = process.argv.slice(2);
if (!baseUrl || !out) {
  console.error('usage: node t18-request.mjs <baseUrl> <outFile>');
  process.exit(2);
}
const LONG = ('La recherche sémantique multilingue exige des représentations denses et parcimonieuses fiables ; ' +
  'le modèle bge-m3 fournit trois têtes complémentaires pour la recherche hybride et le reranking tardif. ').repeat(20);
const inputs = new Array(64).fill(LONG);
const t0 = process.hrtime.bigint();
let status = 0;
let text = '';
try {
  const res = await fetch(baseUrl.replace(/\/$/, '') + '/v1/embeddings', {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ input: inputs }),
    signal: AbortSignal.timeout(600000),
  });
  status = res.status;
  text = await res.text();
} catch (e) {
  status = -1;
  text = 'FETCH-ERROR ' + (e && e.message ? e.message : e);
}
const ms = Number(process.hrtime.bigint() - t0) / 1e6;
let json = null;
try { json = JSON.parse(text); } catch { /* garde le texte */ }
const summary = {
  generatedAt: new Date().toISOString(),
  baseUrl,
  status,
  ms: Math.round(ms * 10) / 10,
  bytes: Buffer.byteLength(text),
  texts: inputs.length,
  charsPerText: LONG.length,
  dims: json?.data?.[0]?.embedding?.length ?? null,
  usage: json?.usage ?? null,
  error: json?.error ?? null,
};
fs.writeFileSync(out, JSON.stringify(summary, null, 2));
console.log('REQUEST status=' + status + ' ms=' + summary.ms + ' dims=' + summary.dims
  + ' usage=' + JSON.stringify(summary.usage) + ' error=' + JSON.stringify(summary.error));
process.exitCode = status === 200 ? 0 : 1;
