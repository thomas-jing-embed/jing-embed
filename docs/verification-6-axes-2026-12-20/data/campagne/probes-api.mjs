#!/usr/bin/env node
/**
 * probes-api.mjs — mission Champion 2026-12-20 (agent mesure) : sondes API sur un binaire donne
 * (F SEED : /v1/models, /v1/health, CORS, token /q/metrics) + F3 (headers durcis + gzip) +
 * F4 (corps 4 Mo) + SECU (path traversal, 405/415, metrics familles uniques, texte unique non
 * journalise). Serveur attendu : allow-remote=true + jingembed.api-token=<token> (loopback).
 * Utilise node:http brut (en-tetes exacts, pas de decompression transparente).
 * Usage : node probes-api.mjs --port 8858 --token T --label frozen --json out.json
 */
'use strict';
import http from 'node:http';
import fs from 'node:fs';
import zlib from 'node:zlib';

const args = process.argv.slice(2);
const opt = (name, def) => {
  const i = args.indexOf('--' + name);
  return i >= 0 && i + 1 < args.length ? args[i + 1] : def;
};
const port = parseInt(opt('port', '8858'), 10);
const token = opt('token', '');
const label = opt('label', 'leg');
const outJson = opt('json');

const UNIQUE = 'SECU-SONDE-UNIQUE-42';

function raw(path, { method = 'GET', headers = {}, body = null } = {}) {
  return new Promise((resolve, reject) => {
    const req = http.request({ host: '127.0.0.1', port, path, method, headers }, (res) => {
      const chunks = [];
      res.on('data', (c) => chunks.push(c));
      res.on('end', () => resolve({
        status: res.statusCode,
        headers: res.headers,
        body: Buffer.concat(chunks),
      }));
    });
    req.on('error', (e) => reject(e));
    if (body) req.write(body);
    req.end();
  });
}

const h = (r, name) => (r.headers[name] ?? r.headers[name.toLowerCase()] ?? null);
const slice = (r, n = 300) => r.body.toString('utf8').slice(0, n);

const report = { generatedAt: new Date().toISOString(), label, port, tokenUsed: token.length > 0 };
report.results = {};

// 1. GET /v1/models
const models = await raw('/v1/models', { headers: { Authorization: 'Bearer ' + token } });
report.results.models = {
  status: models.status,
  xContentTypeOptions: h(models, 'x-content-type-options'),
  cacheControl: h(models, 'cache-control'),
  contentType: h(models, 'content-type'),
  body: slice(models, 600),
};

// 2. GET /v1/health
const health = await raw('/v1/health', { headers: { Authorization: 'Bearer ' + token } });
report.results.health = {
  status: health.status,
  xContentTypeOptions: h(health, 'x-content-type-options'),
  cacheControl: h(health, 'cache-control'),
  body: slice(health, 300),
};

// 3. POST /v1/embeddings avec Accept-Encoding: gzip (F3)
const gz = await raw('/v1/embeddings', {
  method: 'POST',
  headers: {
    'content-type': 'application/json',
    'accept-encoding': 'gzip',
    Authorization: 'Bearer ' + token,
  },
  body: JSON.stringify({ input: ['The quick brown fox jumps over the lazy dog. '.repeat(20)], encoding_format: 'float' }),
});
let gzValid = null;
try { gzValid = (zlib.gunzipSync(gz.body).length > 0); } catch { gzValid = false; }
report.results.gzipPost = {
  status: gz.status,
  contentEncoding: h(gz, 'content-encoding'),
  xContentTypeOptions: h(gz, 'x-content-type-options'),
  cacheControl: h(gz, 'cache-control'),
  rawBytes: gz.body.length,
  gunzipOk: gzValid,
};

// 4. CORS POST avec origine hostile
const corsPost = await raw('/v1/embeddings', {
  method: 'POST',
  headers: { 'content-type': 'application/json', Origin: 'http://evil.example', Authorization: 'Bearer ' + token },
  body: JSON.stringify({ input: ['test'], encoding_format: 'float' }),
});
report.results.corsPostEvil = {
  status: corsPost.status,
  acao: h(corsPost, 'access-control-allow-origin'),
  body: slice(corsPost, 200),
};

// 5. CORS OPTIONS origine autorisee (localhost:5173)
const corsOptOk = await raw('/v1/embeddings', {
  method: 'OPTIONS',
  headers: {
    Origin: 'http://localhost:5173',
    'Access-Control-Request-Method': 'POST',
    'Access-Control-Request-Headers': 'content-type',
  },
});
report.results.corsOptionsLocalhost = {
  status: corsOptOk.status,
  acao: h(corsOptOk, 'access-control-allow-origin'),
  acam: h(corsOptOk, 'access-control-allow-methods'),
  acah: h(corsOptOk, 'access-control-allow-headers'),
  body: slice(corsOptOk, 200),
};

// 6. CORS OPTIONS origine hostile
const corsOptEvil = await raw('/v1/embeddings', {
  method: 'OPTIONS',
  headers: {
    Origin: 'https://evil.example',
    'Access-Control-Request-Method': 'POST',
    'Access-Control-Request-Headers': 'content-type',
  },
});
report.results.corsOptionsEvil = {
  status: corsOptEvil.status,
  acao: h(corsOptEvil, 'access-control-allow-origin'),
  body: slice(corsOptEvil, 200),
};

// 7. Corps ~4,1 Mo (F4 + SECU body)
const bigInput = 'x'.repeat(4100 * 1024);
const big = await raw('/v1/embeddings', {
  method: 'POST',
  headers: { 'content-type': 'application/json', Authorization: 'Bearer ' + token },
  body: JSON.stringify({ input: [bigInput], encoding_format: 'float' }),
});
report.results.body4MB = {
  status: big.status,
  retryAfter: h(big, 'retry-after'),
  body: slice(big, 300),
};

// 8. Path traversal (SECU)
report.results.traversal = {};
for (const [key, p] of Object.entries({
  encSlashEmbeddings: '/v1/embeddings%2F..%2F..%2Fetc%2Fpasswd',
  encV1Models: '/v1%2F..%2Fmodels',
  mcpDotDot: '/mcp/../v1/models',
  encDotDotHealth: '/%2e%2e/%2e%2e/v1/health',
})) {
  const r = await raw(p, { headers: { Authorization: 'Bearer ' + token } });
  report.results.traversal[key] = { path: p, status: r.status, body: slice(r, 150) };
}

// 9. 405 / 415 (SECU)
const putEmb = await raw('/v1/embeddings', { method: 'PUT', headers: { Authorization: 'Bearer ' + token }, body: '{}' });
const delModels = await raw('/v1/models', { method: 'DELETE', headers: { Authorization: 'Bearer ' + token } });
const plainPost = await raw('/v1/embeddings', {
  method: 'POST',
  headers: { 'content-type': 'text/plain', Authorization: 'Bearer ' + token },
  body: 'hello',
});
report.results.methods = {
  putEmbeddings: { status: putEmb.status, body: slice(putEmb, 250) },
  deleteModels: { status: delModels.status, body: slice(delModels, 250) },
  postTextPlain: { status: plainPost.status, body: slice(plainPost, 250) },
};

// 10. /q/metrics SANS Authorization (token requis, SEED F)
const metricsNoAuth = await raw('/q/metrics');
report.results.metricsNoAuth = {
  status: metricsNoAuth.status,
  body: slice(metricsNoAuth, 250),
};

// 11. /q/metrics AVEC Authorization + familles uniques (SECU)
const metricsAuth = await raw('/q/metrics', { headers: { Authorization: 'Bearer ' + token } });
const mBody = metricsAuth.body.toString('utf8');
const typeLines = mBody.split('\n').filter((l) => l.startsWith('# TYPE'));
const typeNames = typeLines.map((l) => l.split(' ')[2]);
const dupTypes = typeNames.filter((n, i) => typeNames.indexOf(n) !== i);
const gcPauseTypeCount = typeNames.filter((n) => n === 'jvm_gc_pause_seconds').length;
const gcPauseSeriesCount = mBody.split('\n').filter((l) => l.startsWith('jvm_gc_pause_seconds{')).length;
report.results.metricsAuth = {
  status: metricsAuth.status,
  typeFamilyCount: typeNames.length,
  duplicateTypeFamilies: [...new Set(dupTypes)],
  jvmGcPauseTypeLines: gcPauseTypeCount,
  jvmGcPauseSeriesLines: gcPauseSeriesCount,
  contentLength: mBody.length,
};

// 12. Texte unique envoye (verification de non-journalisation faite par grep des logs console)
const unique = await raw('/v1/embeddings', {
  method: 'POST',
  headers: { 'content-type': 'application/json', Authorization: 'Bearer ' + token },
  body: JSON.stringify({ input: [UNIQUE + ' probe text'], encoding_format: 'float' }),
});
report.results.uniqueTextSent = { status: unique.status, text: UNIQUE };

// 13. Serveur vivant apres le 4 Mo
const healthAfter = await raw('/v1/health', { headers: { Authorization: 'Bearer ' + token } });
report.results.healthAfter = { status: healthAfter.status, body: slice(healthAfter, 200) };

const json = JSON.stringify(report, null, 2);
if (outJson) fs.writeFileSync(outJson, json, 'utf8');
console.log(json);
console.log('PROBES-API-OK');
