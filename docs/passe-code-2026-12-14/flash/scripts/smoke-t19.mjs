#!/usr/bin/env node
/**
 * smoke-t19.mjs — smoke réel de la passe code 2026-12-14 (T19, C-C3 + MCP non-régression).
 *
 * Nouveau fichier de la session (les originaux du 13/12 ne sont pas modifiés) :
 *   Partie A = smoke-v022.mjs (27 assertions) + C-C3 :
 *     {"input":"a"×16384} → 200 + usage.truncated=true (pré-découpage signalé).
 *   Partie B = mcp-smoke.mjs (14 assertions) : initialize → tools/list → tools/call des 5 outils.
 *
 * Usage : node smoke-t19.mjs --url http://127.0.0.1:8858 --out smoke.json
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

const apiResults = [];
const mcpResults = [];
let failures = 0;

function check(list, name, condition, detail) {
  const pass = Boolean(condition);
  if (!pass) failures++;
  list.push({ name, pass, detail });
  return pass;
}

// ---------------- Partie A : API REST ----------------

const SHORT = 'Le modèle bge-m3 calcule des embeddings multilingues de haute qualité pour la recherche sémantique.';
const LONG = ('La recherche sémantique multilingue exige des représentations denses et parcimonieuses fiables ; ' +
  'le modèle bge-m3 fournit trois têtes complémentaires pour la recherche hybride et le reranking tardif. ').repeat(20);
const SHORT16 = new Array(16).fill(SHORT);
const SHORT17 = new Array(17).fill(SHORT);
const SHORT64 = new Array(64).fill(SHORT);
const SHORT65 = new Array(65).fill(SHORT);
const REP16384 = 'a'.repeat(16384);

const summary = { generatedAt: new Date().toISOString(), baseUrl, api: {}, mcp: {}, failures };

async function post(label, body, opts = {}) {
  const t0 = process.hrtime.bigint();
  const res = await fetch(baseUrl + '/v1/embeddings', {
    method: 'POST',
    headers: { 'content-type': 'application/json', 'accept-encoding': 'identity' },
    body: JSON.stringify(body),
    signal: AbortSignal.timeout(opts.timeoutMs ?? 300000),
  });
  const text = await res.text();
  const ms = Number(process.hrtime.bigint() - t0) / 1e6;
  let json = null;
  try { json = JSON.parse(text); } catch { /* garde le texte brut */ }
  return { label, status: res.status, ms: Math.round(ms * 10) / 10, bytes: Buffer.byteLength(text), json, text };
}

async function get(path) {
  const res = await fetch(baseUrl + path, { headers: { 'accept-encoding': 'identity' } });
  const text = await res.text();
  let json = null;
  try { json = JSON.parse(text); } catch { /* texte brut */ }
  return { status: res.status, json, bytes: Buffer.byteLength(text) };
}

const health = await get('/v1/health');
check(apiResults, 'health 200 + status ok', health.status === 200 && health.json?.status === 'ok', health.json);

const ready = await get('/v1/ready');
check(apiResults, 'ready 200 + status ok', ready.status === 200 && ready.json?.status === 'ok', ready.json);

// --- dense court ---
const dShort = await post('dense-short', { model: 'bge-m3', input: [SHORT] });
summary.api['dense-short'] = { status: dShort.status, ms: dShort.ms, bytes: dShort.bytes };
check(apiResults, 'dense court 200', dShort.status === 200, dShort.status);
check(apiResults, 'dense court 1024 dims', dShort.json?.data?.[0]?.embedding?.length === 1024,
  dShort.json?.data?.[0]?.embedding?.length);
check(apiResults, 'dense court truncated=false', dShort.json?.usage?.truncated === false, dShort.json?.usage);
check(apiResults, 'dense court usage.prompt_tokens > 0', (dShort.json?.usage?.prompt_tokens ?? 0) > 0, dShort.json?.usage);

// --- dense long : la troncature doit être SIGNALÉE ---
const dLong = await post('dense-long', { model: 'bge-m3', input: [LONG] });
summary.api['dense-long'] = {
  status: dLong.status, ms: dLong.ms, bytes: dLong.bytes,
  usage: dLong.json?.usage ?? null, textChars: LONG.length,
};
check(apiResults, 'dense long 200', dLong.status === 200, dLong.status);
check(apiResults, 'dense long truncated=true', dLong.json?.usage?.truncated === true, dLong.json?.usage);
check(apiResults, 'dense long 1024 dims', dLong.json?.data?.[0]?.embedding?.length === 1024,
  dLong.json?.data?.[0]?.embedding?.length);

// --- C-C3 : pré-découpage (16 384 chars) → usage.truncated=true ---
const dRep = await post('dense-16384-a', { model: 'bge-m3', input: [REP16384] });
summary.api['dense-16384-a'] = {
  status: dRep.status, ms: dRep.ms, bytes: dRep.bytes,
  usage: dRep.json?.usage ?? null, textChars: REP16384.length,
  dims: dRep.json?.data?.[0]?.embedding?.length ?? null,
};
check(apiResults, 'C-C3 dense 16384×"a" 200', dRep.status === 200, dRep.status);
check(apiResults, 'C-C3 dense 16384×"a" usage.truncated=true', dRep.json?.usage?.truncated === true, dRep.json?.usage);
check(apiResults, 'C-C3 dense 16384×"a" 1024 dims', dRep.json?.data?.[0]?.embedding?.length === 1024,
  dRep.json?.data?.[0]?.embedding?.length);

// --- sparse ---
const sShort = await post('sparse-short', { model: 'bge-m3', input: [SHORT], encoding_format: 'sparse' });
summary.api['sparse-short'] = {
  status: sShort.status, ms: sShort.ms, bytes: sShort.bytes,
  entries: sShort.json?.data?.[0]?.sparse?.length ?? null, usage: sShort.json?.usage ?? null,
};
check(apiResults, 'sparse court 200', sShort.status === 200, sShort.status);
const sparseEntries = sShort.json?.data?.[0]?.sparse ?? [];
check(apiResults, 'sparse entrees non vides', sparseEntries.length > 0, sparseEntries.length);
check(apiResults, 'sparse valeurs > 0', sparseEntries.every((e) => e.value > 0), null);
check(apiResults, 'sparse index strictement croissants',
  sparseEntries.every((e, i) => i === 0 || e.index > sparseEntries[i - 1].index), null);

const sLong = await post('sparse-long', { model: 'bge-m3', input: [LONG], encoding_format: 'sparse' });
summary.api['sparse-long'] = {
  status: sLong.status, ms: sLong.ms, bytes: sLong.bytes,
  entries: sLong.json?.data?.[0]?.sparse?.length ?? null, usage: sLong.json?.usage ?? null,
};
check(apiResults, 'sparse long 200 + entries <= 512',
  sLong.status === 200 && (sLong.json?.data?.[0]?.sparse?.length ?? 9999) <= 512,
  sLong.json?.data?.[0]?.sparse?.length);

// --- multivector (ColBERT) ---
const mShort = await post('colbert-short', { model: 'bge-m3', input: [SHORT], encoding_format: 'multivector' });
const mShortData = mShort.json?.data?.[0];
summary.api['colbert-short'] = {
  status: mShort.status, ms: mShort.ms, bytes: mShort.bytes,
  tokens: mShortData?.tokens ?? null, rows: mShortData?.colbert?.length ?? null, usage: mShort.json?.usage ?? null,
};
check(apiResults, 'colbert court 200', mShort.status === 200, mShort.status);
check(apiResults, 'colbert rows == tokens', (mShortData?.colbert?.length ?? -1) === mShortData?.tokens, mShortData?.tokens);
check(apiResults, 'colbert vecteurs 1024 dims', (mShortData?.colbert?.[0]?.length ?? 0) === 1024, mShortData?.colbert?.[0]?.length);

const mLong = await post('colbert-long', { model: 'bge-m3', input: [LONG], encoding_format: 'multivector' });
const mLongData = mLong.json?.data?.[0];
summary.api['colbert-long'] = {
  status: mLong.status, ms: mLong.ms, bytes: mLong.bytes,
  tokens: mLongData?.tokens ?? null, rows: mLongData?.colbert?.length ?? null, usage: mLong.json?.usage ?? null,
  textChars: LONG.length,
};
check(apiResults, 'colbert long 200', mLong.status === 200, mLong.status);
check(apiResults, 'colbert long tronque a 511-512 tokens',
  (mLongData?.tokens ?? 0) >= 511 && (mLongData?.tokens ?? 0) <= 512, mLongData?.tokens);
check(apiResults, 'colbert long rows == tokens', (mLongData?.colbert?.length ?? -1) === mLongData?.tokens, mLongData?.tokens);
check(apiResults, 'colbert long truncated=true', mLong.json?.usage?.truncated === true, mLong.json?.usage);

// --- plafonds de lots ---
const c16 = await post('colbert-16', { model: 'bge-m3', input: SHORT16, encoding_format: 'multivector' });
summary.api['colbert-16'] = { status: c16.status, ms: c16.ms, bytes: c16.bytes };
check(apiResults, 'colbert lot 16 accepte (plafond calcule)', c16.status === 200, c16.status);
const c17 = await post('colbert-17', { model: 'bge-m3', input: SHORT17, encoding_format: 'multivector' });
summary.api['colbert-17'] = { status: c17.status, bytes: c17.bytes, body: c17.json };
check(apiResults, 'colbert lot 17 refuse 400', c17.status === 400, c17.status);
check(apiResults, 'colbert 17 message nomme le plafond', String(c17.json?.error?.message ?? '').includes('16'), c17.json?.error?.message);

const d64 = await post('dense-64', { model: 'bge-m3', input: SHORT64 });
summary.api['dense-64'] = { status: d64.status, ms: d64.ms, bytes: d64.bytes };
check(apiResults, 'dense lot 64 accepte', d64.status === 200, d64.status);
const d65 = await post('dense-65', { model: 'bge-m3', input: SHORT65 });
summary.api['dense-65'] = { status: d65.status, bytes: d65.bytes, body: d65.json };
check(apiResults, 'dense lot 65 refuse 400', d65.status === 400, d65.status);

// --- erreur de format ---
const bad = await post('bad-format', { model: 'bge-m3', input: [SHORT], encoding_format: 'base64' });
summary.api['bad-format'] = { status: bad.status, body: bad.json };
check(apiResults, 'encoding_format inconnu refuse 400', bad.status === 400, bad.status);

// ---------------- Partie B : MCP (mcp-smoke.mjs du 13/12) ----------------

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
    const lines = text.split(/\r?\n/);
    let last = null;
    for (const line of lines) {
      if (line.startsWith('data:')) {
        const payload = line.slice(5).trim();
        if (!payload) continue;
        try { last = JSON.parse(payload); } catch { /* keep last valid */ }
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
  const res = await fetch(baseUrl + '/mcp', {
    method: 'POST',
    headers: mcpHeaders(),
    body: JSON.stringify(body),
    signal: AbortSignal.timeout(120000),
  });
  const sid = res.headers.get('mcp-session-id');
  if (sid) sessionId = sid;
  const text = await res.text();
  return parseBody(text, res.headers.get('content-type') || '');
}

const init = await rpc('initialize', {
  protocolVersion,
  capabilities: {},
  clientInfo: { name: 'jing-embed-smoke-t19', version: '1.0' },
});
const initResult = init?.result;
if (initResult?.protocolVersion) protocolVersion = initResult.protocolVersion;
check(mcpResults, 'initialize: serverInfo présent', Boolean(initResult?.serverInfo), initResult?.serverInfo);
check(mcpResults, 'initialize: protocolVersion', Boolean(initResult?.protocolVersion), initResult?.protocolVersion);

try {
  await rpc('notifications/initialized', {}, null);
} catch {
  // toléré : notification sans réponse
}

const list = await rpc('tools/list', {});
const tools = list?.result?.tools || [];
const names = tools.map((t) => t.name).sort();
check(mcpResults, 'tools/list: 5 outils', names.length === 5, names);
const expectedTools = ['embed', 'similarity', 'embed_sparse', 'similarity_sparse', 'rerank'];
check(mcpResults, 'tools/list: noms attendus', expectedTools.every((n) => names.includes(n)), names);

async function callTool(name, toolArgs) {
  const r = await rpc('tools/call', { name, arguments: toolArgs });
  const content = r?.result?.content || [];
  const textPart = content.find((c) => c.type === 'text')?.text;
  let parsed = null;
  try { parsed = textPart ? JSON.parse(textPart) : null; } catch { parsed = textPart; }
  return { raw: r, parsed, isError: r?.result?.isError === true };
}

const A = 'Le modèle bge-m3 calcule des embeddings multilingues de haute qualité.';
const B = 'bge-m3 produit des représentations vectorielles pour la recherche sémantique.';
const C = 'La batterie de l’iPhone 15 porte la référence A2660.';

const embed = await callTool('embed', { text: A });
check(mcpResults, 'embed: pas d’erreur', !embed.isError && embed.parsed && !embed.parsed.error, embed.parsed?.error);
check(mcpResults, 'embed: 1024 dimensions',
  Array.isArray(embed.parsed?.embedding) && embed.parsed.embedding.length === 1024,
  embed.parsed?.embedding?.length);

const sim = await callTool('similarity', { a: A, b: B });
check(mcpResults, 'similarity: score dans [0,1]', typeof sim.parsed?.similarity === 'number'
  && sim.parsed.similarity >= 0 && sim.parsed.similarity <= 1, sim.parsed?.similarity);

const sparse = await callTool('embed_sparse', { text: A });
const entries = sparse.parsed?.sparse || [];
check(mcpResults, 'embed_sparse: entrées non vides', entries.length > 0, entries.length);
check(mcpResults, 'embed_sparse: index croissants',
  entries.every((e, i) => i === 0 || e.index > entries[i - 1].index), null);
check(mcpResults, 'embed_sparse: valeurs > 0', entries.every((e) => e.value > 0), null);

const ssim = await callTool('similarity_sparse', { a: A, b: B });
check(mcpResults, 'similarity_sparse: score numérique (non borné)',
  typeof ssim.parsed?.similarity_sparse === 'number' && ssim.parsed.similarity_sparse > 0,
  ssim.parsed?.similarity_sparse);

const rerank = await callTool('rerank', { query: A, documents: [A, B, C], top_k: 2 });
const scores = rerank.parsed?.scores || [];
check(mcpResults, 'rerank: top_k=2 respecté', scores.length === 2, scores.length);
check(mcpResults, 'rerank: scores triés décroissants',
  scores.every((s, i) => i === 0 || s.score <= scores[i - 1].score), scores.map((s) => s.score));
check(mcpResults, 'rerank: index valides',
  scores.every((s) => Number.isInteger(s.index) && s.index >= 0 && s.index < 3), scores.map((s) => s.index));

summary.api = summary.api;
summary.mcp = { protocolVersion, sessionId, tools: tools.map((t) => ({ name: t.name })), checks: mcpResults };
summary.apiChecks = apiResults;
summary.mcpChecks = mcpResults;
summary.failures = failures;
summary.pass = failures === 0;
summary.counts = { api: apiResults.length, mcp: mcpResults.length };

const json = JSON.stringify(summary, null, 2);
if (outPath) fs.writeFileSync(outPath, json);
for (const r of apiResults) console.log((r.pass ? 'PASS' : 'FAIL') + '  [api] ' + r.name + (r.pass ? '' : '  => ' + JSON.stringify(r.detail)));
for (const r of mcpResults) console.log((r.pass ? 'PASS' : 'FAIL') + '  [mcp] ' + r.name + (r.pass ? '' : '  => ' + JSON.stringify(r.detail)));
console.log('FAILURES=' + failures + ' (api=' + apiResults.length + ', mcp=' + mcpResults.length + ')');
process.exitCode = failures === 0 ? 0 : 1;
