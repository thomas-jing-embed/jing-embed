#!/usr/bin/env node
/**
 * smoke-v022.mjs — smoke de l'artefact v0.2.2 (verification « APRES » du livrable production).
 *
 * Verifie, contre le serveur reel du commit tague 2febb54 :
 *   - /v1/health et /v1/ready (200)
 *   - dense court : 1024 dims, usage.truncated=false
 *   - dense long  : usage.truncated=true (correctif a16d977 jamais publie avant v0.2.2)
 *   - sparse      : entrees index croissants, valeurs > 0
 *   - multivector : 1 vecteur 1024 par token reel, tokens > 0
 *   - plafonds    : ColBERT 16 OK / 17 -> 400 ; dense 64 OK / 65 -> 400
 *   - erreurs     : encoding_format inconnu -> 400
 *   - payloads    : octets JSON (accept-encoding identity) par tete et par longueur
 *
 * Usage : node smoke-v022.mjs --url http://127.0.0.1:8858 --out smoke.json
 */
'use strict';

import fs from 'node:fs';

const args = process.argv.slice(2);
const opt = (name, def) => {
  const i = args.indexOf('--' + name);
  return i >= 0 && i + 1 < args.length ? args[i + 1] : def;
};
const baseUrl = opt('url', 'http://127.0.0.1:8858').replace(/\/$/, '');
const outPath = opt('out', null);

const SHORT = 'Le modèle bge-m3 calcule des embeddings multilingues de haute qualité pour la recherche sémantique.';
const LONG = ('La recherche sémantique multilingue exige des représentations denses et parcimonieuses fiables ; ' +
  'le modèle bge-m3 fournit trois têtes complémentaires pour la recherche hybride et le reranking tardif. ').repeat(20);
const SHORT16 = new Array(16).fill(SHORT);
const SHORT17 = new Array(17).fill(SHORT);
const SHORT64 = new Array(64).fill(SHORT);
const SHORT65 = new Array(65).fill(SHORT);

const results = [];
let failures = 0;

function check(name, condition, detail) {
  const pass = Boolean(condition);
  if (!pass) failures++;
  results.push({ name, pass, detail });
  return pass;
}

async function post(label, body, opts = {}) {
  const t0 = process.hrtime.bigint();
  const res = await fetch(baseUrl + '/v1/embeddings', {
    method: 'POST',
    headers: { 'content-type': 'application/json', 'accept-encoding': 'identity' },
    body: JSON.stringify(body),
    signal: AbortSignal.timeout(opts.timeoutMs ?? 120000),
  });
  const text = await res.text();
  const ms = Number(process.hrtime.bigint() - t0) / 1e6;
  let json = null;
  try {
    json = JSON.parse(text);
  } catch {
    // garde le texte brut pour le rapport si non-JSON
  }
  return { label, status: res.status, ms: Math.round(ms * 10) / 10, bytes: Buffer.byteLength(text), json, text };
}

async function get(path) {
  const res = await fetch(baseUrl + path, { headers: { 'accept-encoding': 'identity' } });
  const text = await res.text();
  let json = null;
  try {
    json = JSON.parse(text);
  } catch {}
  return { status: res.status, json, bytes: Buffer.byteLength(text) };
}

const summary = { generatedAt: new Date().toISOString(), baseUrl, results: {}, failures };

const health = await get('/v1/health');
check('health 200 + status ok', health.status === 200 && health.json?.status === 'ok', health.json);

const ready = await get('/v1/ready');
check('ready 200 + status ok', ready.status === 200 && ready.json?.status === 'ok', ready.json);

// --- dense court ---
const dShort = await post('dense-short', { model: 'bge-m3', input: [SHORT] });
summary.results['dense-short'] = { status: dShort.status, ms: dShort.ms, bytes: dShort.bytes };
check('dense court 200', dShort.status === 200, dShort.status);
check('dense court 1024 dims', dShort.json?.data?.[0]?.embedding?.length === 1024,
  dShort.json?.data?.[0]?.embedding?.length);
check('dense court truncated=false', dShort.json?.usage?.truncated === false, dShort.json?.usage);
check('dense court usage.prompt_tokens > 0', (dShort.json?.usage?.prompt_tokens ?? 0) > 0, dShort.json?.usage);

// --- dense long : la troncature doit etre SIGNALEE ---
const dLong = await post('dense-long', { model: 'bge-m3', input: [LONG] });
summary.results['dense-long'] = {
  status: dLong.status, ms: dLong.ms, bytes: dLong.bytes,
  usage: dLong.json?.usage ?? null, textChars: LONG.length,
};
check('dense long 200', dLong.status === 200, dLong.status);
check('dense long truncated=true (correctif a16d977)', dLong.json?.usage?.truncated === true, dLong.json?.usage);
check('dense long 1024 dims', dLong.json?.data?.[0]?.embedding?.length === 1024,
  dLong.json?.data?.[0]?.embedding?.length);

// --- sparse ---
const sShort = await post('sparse-short', { model: 'bge-m3', input: [SHORT], encoding_format: 'sparse' });
summary.results['sparse-short'] = {
  status: sShort.status, ms: sShort.ms, bytes: sShort.bytes,
  entries: sShort.json?.data?.[0]?.sparse?.length ?? null, usage: sShort.json?.usage ?? null,
};
check('sparse court 200', sShort.status === 200, sShort.status);
const sparseEntries = sShort.json?.data?.[0]?.sparse ?? [];
check('sparse entrees non vides', sparseEntries.length > 0, sparseEntries.length);
check('sparse valeurs > 0', sparseEntries.every((e) => e.value > 0), null);
check('sparse index strictement croissants',
  sparseEntries.every((e, i) => i === 0 || e.index > sparseEntries[i - 1].index), null);

const sLong = await post('sparse-long', { model: 'bge-m3', input: [LONG], encoding_format: 'sparse' });
summary.results['sparse-long'] = {
  status: sLong.status, ms: sLong.ms, bytes: sLong.bytes,
  entries: sLong.json?.data?.[0]?.sparse?.length ?? null, usage: sLong.json?.usage ?? null,
};
check('sparse long 200 + entries <= 512', sLong.status === 200 && (sLong.json?.data?.[0]?.sparse?.length ?? 9999) <= 512,
  sLong.json?.data?.[0]?.sparse?.length);

// --- multivector (ColBERT) ---
const mShort = await post('colbert-short', { model: 'bge-m3', input: [SHORT], encoding_format: 'multivector' });
const mShortData = mShort.json?.data?.[0];
summary.results['colbert-short'] = {
  status: mShort.status, ms: mShort.ms, bytes: mShort.bytes,
  tokens: mShortData?.tokens ?? null, rows: mShortData?.colbert?.length ?? null, usage: mShort.json?.usage ?? null,
};
check('colbert court 200', mShort.status === 200, mShort.status);
check('colbert rows == tokens', (mShortData?.colbert?.length ?? -1) === mShortData?.tokens, mShortData?.tokens);
check('colbert vecteurs 1024 dims', (mShortData?.colbert?.[0]?.length ?? 0) === 1024, mShortData?.colbert?.[0]?.length);

const mLong = await post('colbert-long', { model: 'bge-m3', input: [LONG], encoding_format: 'multivector' });
const mLongData = mLong.json?.data?.[0];
summary.results['colbert-long'] = {
  status: mLong.status, ms: mLong.ms, bytes: mLong.bytes,
  tokens: mLongData?.tokens ?? null, rows: mLongData?.colbert?.length ?? null, usage: mLong.json?.usage ?? null,
  textChars: LONG.length,
};
check('colbert long 200', mLong.status === 200, mLong.status);
// Mesure reelle : 511 vecteurs utiles (la position 512 est un token special exclu par le mask),
// usage.prompt_tokens = 512 -> on verifie la borne, pas une valeur magique.
check('colbert long tronque a 511-512 tokens', (mLongData?.tokens ?? 0) >= 511 && (mLongData?.tokens ?? 0) <= 512, mLongData?.tokens);
check('colbert long rows == tokens', (mLongData?.colbert?.length ?? -1) === mLongData?.tokens, mLongData?.tokens);
check('colbert long truncated=true', mLong.json?.usage?.truncated === true, mLong.json?.usage);

// --- plafonds de lots ---
const c16 = await post('colbert-16', { model: 'bge-m3', input: SHORT16, encoding_format: 'multivector' });
summary.results['colbert-16'] = { status: c16.status, ms: c16.ms, bytes: c16.bytes };
check('colbert lot 16 accepte (plafond calcule)', c16.status === 200, c16.status);
const c17 = await post('colbert-17', { model: 'bge-m3', input: SHORT17, encoding_format: 'multivector' });
summary.results['colbert-17'] = { status: c17.status, bytes: c17.bytes, body: c17.json };
check('colbert lot 17 refuse 400', c17.status === 400, c17.status);
// Format d'erreur Quarkus : { error: { code, message, type } } — le plafond doit etre nomme.
check('colbert 17 message nomme le plafond', String(c17.json?.error?.message ?? '').includes('16'), c17.json?.error?.message);

const d64 = await post('dense-64', { model: 'bge-m3', input: SHORT64 });
summary.results['dense-64'] = { status: d64.status, ms: d64.ms, bytes: d64.bytes };
check('dense lot 64 accepte', d64.status === 200, d64.status);
const d65 = await post('dense-65', { model: 'bge-m3', input: SHORT65 });
summary.results['dense-65'] = { status: d65.status, bytes: d65.bytes, body: d65.json };
check('dense lot 65 refuse 400', d65.status === 400, d65.status);

// --- erreur de format ---
const bad = await post('bad-format', { model: 'bge-m3', input: [SHORT], encoding_format: 'base64' });
summary.results['bad-format'] = { status: bad.status, body: bad.json };
check('encoding_format inconnu refuse 400', bad.status === 400, bad.status);

summary.failures = failures;
summary.pass = failures === 0;
const json = JSON.stringify(summary, null, 2);
if (outPath) fs.writeFileSync(outPath, json);
// resume lisible
const lines = results.map((r) => (r.pass ? 'PASS' : 'FAIL') + '  ' + r.name + (r.pass ? '' : '  => ' + JSON.stringify(r.detail)));
console.log(lines.join('\n'));
console.log('FAILURES=' + failures);
process.exitCode = failures === 0 ? 0 : 1;
