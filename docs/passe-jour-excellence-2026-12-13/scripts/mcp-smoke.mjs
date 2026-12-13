#!/usr/bin/env node
/**
 * mcp-smoke.mjs — smoke réel des 5 outils MCP de Jing-Embed (Streamable HTTP /mcp).
 *
 * Vérifie : initialize -> tools/list (5 outils) -> tools/call sur embed, similarity,
 * embed_sparse, similarity_sparse, rerank. Prouve les schémas, les bornes et la sémantique
 * (score sparse non borné, rerank trié décroissant, top_k respecté).
 *
 * Usage : node mcp-smoke.mjs --url http://127.0.0.1:8858 --out mcp-smoke.json
 */
'use strict';

import fs from 'node:fs';

const args = process.argv.slice(2);
const opt = (name, def) => {
  const i = args.indexOf('--' + name);
  return i >= 0 && i + 1 < args.length ? args[i + 1] : def;
};
const base = opt('url', 'http://127.0.0.1:8858').replace(/\/$/, '');
const outPath = opt('out', null);
const endpoint = base + '/mcp';

let sessionId = null;
let protocolVersion = '2025-06-18';
let nextId = 1;
const transcript = [];

function headers() {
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
  const res = await fetch(endpoint, {
    method: 'POST',
    headers: headers(),
    body: JSON.stringify(body),
    signal: AbortSignal.timeout(120000),
  });
  const sid = res.headers.get('mcp-session-id');
  if (sid) sessionId = sid;
  const text = await res.text();
  const json = parseBody(text, res.headers.get('content-type') || '');
  const entry = { method, id, status: res.status, response: json, raw: json ? undefined : text.slice(0, 500) };
  transcript.push(entry);
  if (!res.ok && json === null) {
    throw new Error(`${method}: HTTP ${res.status} — ${text.slice(0, 300)}`);
  }
  return json;
}

const results = [];
function check(name, pass, detail) {
  results.push({ name, pass: Boolean(pass), detail });
  return Boolean(pass);
}

const init = await rpc('initialize', {
  protocolVersion,
  capabilities: {},
  clientInfo: { name: 'jing-embed-smoke', version: '1.0' },
});
const initResult = init?.result;
if (initResult?.protocolVersion) protocolVersion = initResult.protocolVersion;
check('initialize: serverInfo présent', Boolean(initResult?.serverInfo), initResult?.serverInfo);
check('initialize: protocolVersion', Boolean(initResult?.protocolVersion), initResult?.protocolVersion);

// notification initialized (pas d'id, pas de réponse attendue)
try {
  await rpc('notifications/initialized', {}, null);
} catch {
  // toléré : certains serveurs répondent 202/204 sans corps
}

const list = await rpc('tools/list', {});
const tools = list?.result?.tools || [];
const names = tools.map((t) => t.name).sort();
check('tools/list: 5 outils', names.length === 5, names);
const expected = ['embed', 'similarity', 'embed_sparse', 'similarity_sparse', 'rerank'];
check('tools/list: noms attendus', expected.every((n) => names.includes(n)), names);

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
check('embed: pas d’erreur', !embed.isError && embed.parsed && !embed.parsed.error, embed.parsed?.error);
check('embed: 1024 dimensions', Array.isArray(embed.parsed?.embedding) && embed.parsed.embedding.length === 1024,
  embed.parsed?.embedding?.length);

const sim = await callTool('similarity', { a: A, b: B });
check('similarity: score dans [0,1]', typeof sim.parsed?.similarity === 'number'
  && sim.parsed.similarity >= 0 && sim.parsed.similarity <= 1, sim.parsed?.similarity);

const sparse = await callTool('embed_sparse', { text: A });
const entries = sparse.parsed?.sparse || [];
check('embed_sparse: entrées non vides', entries.length > 0, entries.length);
check('embed_sparse: index croissants', entries.every((e, i) => i === 0 || e.index > entries[i - 1].index), null);
check('embed_sparse: valeurs > 0', entries.every((e) => e.value > 0), null);

const ssim = await callTool('similarity_sparse', { a: A, b: B });
check('similarity_sparse: score numérique (non borné)', typeof ssim.parsed?.similarity_sparse === 'number'
  && ssim.parsed.similarity_sparse > 0, ssim.parsed?.similarity_sparse);

const rerank = await callTool('rerank', { query: A, documents: [A, B, C], top_k: 2 });
const scores = rerank.parsed?.scores || [];
check('rerank: top_k=2 respecté', scores.length === 2, scores.length);
check('rerank: scores triés décroissants', scores.every((s, i) => i === 0 || s.score <= scores[i - 1].score),
  scores.map((s) => s.score));
check('rerank: index valides', scores.every((s) => Number.isInteger(s.index) && s.index >= 0 && s.index < 3),
  scores.map((s) => s.index));

const failures = results.filter((r) => !r.pass).length;
const report = {
  generatedAt: new Date().toISOString(),
  endpoint,
  protocolVersion,
  sessionId,
  tools: tools.map((t) => ({ name: t.name, description: t.description, inputSchema: t.inputSchema })),
  checks: results,
  failures,
  ok: failures === 0,
  transcript,
};
const json = JSON.stringify(report, null, 2);
if (outPath) fs.writeFileSync(outPath, json);
for (const r of results) console.log((r.pass ? 'PASS' : 'FAIL') + '  ' + r.name + (r.pass ? '' : '  => ' + JSON.stringify(r.detail)));
console.log('FAILURES=' + failures);
process.exitCode = failures === 0 ? 0 : 1;
