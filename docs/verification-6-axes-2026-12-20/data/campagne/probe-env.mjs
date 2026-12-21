#!/usr/bin/env node
/**
 * probe-env.mjs — mission Champion 2026-12-20 (agent mesure) : sonde pour la campagne F10
 * (mapping JINGEMBED_*). Actions :
 *   models        GET /v1/models (status + corps)
 *   batch3        POST 3 textes float  -> 400 attendu si max-batch=2
 *   chars101      POST texte 101 chars -> 400 attendu si max-chars=100
 *   tokens64      POST texte long      -> usage attendu (max-tokens applique)
 *   metricsNoAuth GET /q/metrics sans Authorization
 *   metricsAuth   GET /q/metrics avec Authorization: Bearer <token>
 *   embNoAuth     POST float sans Authorization
 *   embAuth       POST float avec Authorization
 *   slotsFull     F5 : requete longue puis seconde concurrente -> 503 Retry-After attendu
 *   sparseOk      POST sparse court (modele 3 tetes) -> 200 + nb entrees
 * Usage : node probe-env.mjs <action> --url http://127.0.0.1:8858 [--token T] --json out.json
 */
'use strict';
import fs from 'node:fs';

const args = process.argv.slice(2);
const action = args[0];
const opt = (name, def) => {
  const i = args.indexOf('--' + name);
  return i >= 0 && i + 1 < args.length ? args[i + 1] : def;
};
const url = opt('url', 'http://127.0.0.1:8858').replace(/\/+$/, '');
const token = opt('token', '');
const outJson = opt('json');

const longText = '年休假应当按照日工资收入计算。'.repeat(300); // ~644 tokens (tokenizer local)

async function post(input, fmt = 'float', headers = {}) {
  const res = await fetch(url + '/v1/embeddings', {
    method: 'POST',
    headers: { 'content-type': 'application/json', ...headers },
    body: JSON.stringify({ input, encoding_format: fmt }),
  });
  const text = await res.text();
  let parsed = null;
  try { parsed = JSON.parse(text); } catch { /* non-JSON */ }
  return { status: res.status, parsed, raw: text.slice(0, 400) };
}

let out = { action, generatedAt: new Date().toISOString(), url };

if (action === 'models') {
  const res = await fetch(url + '/v1/models');
  out.status = res.status;
  out.body = await res.text();
} else if (action === 'batch3') {
  out.res = await post(['a', 'b', 'c']);
} else if (action === 'chars101') {
  out.res = await post(['x'.repeat(101)]);
} else if (action === 'tokens64') {
  out.res = await post([longText]);
  out.usage = out.res.parsed && out.res.parsed.usage ? out.res.parsed.usage : null;
} else if (action === 'metricsNoAuth') {
  const res = await fetch(url + '/q/metrics');
  out.status = res.status;
  out.body = (await res.text()).slice(0, 300);
} else if (action === 'metricsAuth') {
  const res = await fetch(url + '/q/metrics', { headers: { Authorization: 'Bearer ' + token } });
  out.status = res.status;
  out.bodyLen = (await res.text()).length;
} else if (action === 'embNoAuth') {
  out.res = await post(['probe']);
} else if (action === 'embAuth') {
  out.res = await post(['probe'], 'float', { Authorization: 'Bearer ' + token });
} else if (action === 'slotsFull') {
  const req1 = post([longText]);
  await new Promise((r) => setTimeout(r, 120));
  const req2 = await post(['second request']);
  out.req1 = { status: req1.status };
  out.req2 = { status: req2.status, retryAfter: null, raw: req2.raw };
  // retry-after via fetch headers n'est pas capture par post(); refait l'appel brut pour l'en-tete
  const res2 = await fetch(url + '/v1/embeddings', {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ input: ['third request'], encoding_format: 'float' }),
  });
  await res2.text();
  out.third = { status: res2.status, retryAfter: res2.headers.get('retry-after') ?? null, errorCause: null };
  const r2 = await fetch(url + '/v1/embeddings', {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ input: ['fourth request'], encoding_format: 'float' }),
  });
  const b4 = await r2.text();
  let p4 = null;
  try { p4 = JSON.parse(b4); } catch { /* non-JSON */ }
  out.fourth = {
    status: r2.status,
    retryAfter: r2.headers.get('retry-after') ?? null,
    errorCause: p4 && p4.error && p4.error.cause ? p4.error.cause : null,
    body: b4.slice(0, 300),
  };
} else if (action === 'sparseOk') {
  out.res = await post(['测试'], 'sparse');
  out.entries = out.res.parsed && out.res.parsed.data && out.res.parsed.data[0] && out.res.parsed.data[0].sparse
    ? out.res.parsed.data[0].sparse.length : null;
} else {
  out.error = 'action inconnue : ' + action;
}

const json = JSON.stringify(out, null, 2);
if (outJson) fs.writeFileSync(outJson, json, 'utf8');
console.log(json);
console.log('PROBE-ENV-' + action + '-OK');
