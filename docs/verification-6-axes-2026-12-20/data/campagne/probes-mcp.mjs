#!/usr/bin/env node
/**
 * probes-mcp.mjs — mission Champion 2026-12-20 (agent mesure) : sondes MCP sur le binaire GELÉ
 * (config par defaut : loopback, sans jeton).
 *   F9/SECU DNS-rebinding : POST /mcp initialize avec Origin https://evil.example -> 403 attendu ;
 *                           Origin http://localhost:5173 -> pas 403 ; sans Origin -> pas 403.
 *   F6 : tools/call embed avec text de 16 385 caracteres -> erreur « text too long », latence ~0
 *        (aucun appel moteur) ; temoin : embed court -> vecteur servi.
 * Usage : node probes-mcp.mjs --url http://127.0.0.1:8858 --json out.json
 */
'use strict';
import fs from 'node:fs';

const args = process.argv.slice(2);
const opt = (name, def) => {
  const i = args.indexOf('--' + name);
  return i >= 0 && i + 1 < args.length ? args[i + 1] : def;
};
const url = opt('url', 'http://127.0.0.1:8858').replace(/\/+$/, '');
const outJson = opt('json');

const INIT = {
  jsonrpc: '2.0',
  id: 1,
  method: 'initialize',
  params: {
    protocolVersion: '2025-03-26',
    capabilities: {},
    clientInfo: { name: 'sonde-mesure-2026-12-20', version: '1.0' },
  },
};

async function mcp(body, headers = {}, timeoutMs = 120000) {
  const t0 = Date.now();
  const res = await fetch(url + '/mcp', {
    method: 'POST',
    headers: {
      'content-type': 'application/json',
      accept: 'application/json, text/event-stream',
      ...headers,
    },
    body: JSON.stringify(body),
    signal: AbortSignal.timeout(timeoutMs),
  });
  const text = await res.text();
  return {
    status: res.status,
    ms: Date.now() - t0,
    mcpSessionId: res.headers.get('mcp-session-id') ?? null,
    contentType: res.headers.get('content-type') ?? null,
    body: text.slice(0, 500),
  };
}

const report = { generatedAt: new Date().toISOString(), url, results: {} };

// 1. Initialize, Origin hostile (F9 + SECU)
report.results.initEvil = await mcp(INIT, { Origin: 'https://evil.example' });
// 2. Initialize, Origin localhost:5173
report.results.initLocalhost = await mcp({ ...INIT, id: 2 }, { Origin: 'http://localhost:5173' });
// 3. Initialize, sans Origin
report.results.initNoOrigin = await mcp({ ...INIT, id: 3 });
const session = report.results.initNoOrigin.mcpSessionId;

// 4. F6 : tools/call embed 16 385 caracteres
const longText = 'x'.repeat(16385);
const hdrs = session ? { 'mcp-session-id': session } : {};
report.results.toolEmbedTooLong = await mcp({
  jsonrpc: '2.0',
  id: 4,
  method: 'tools/call',
  params: { name: 'embed', arguments: { text: longText } },
}, hdrs);

// 5. Temoin : embed court (le moteur est bien appele)
report.results.toolEmbedShort = await mcp({
  jsonrpc: '2.0',
  id: 5,
  method: 'tools/call',
  params: { name: 'embed', arguments: { text: 'The quick brown fox jumps over the lazy dog.' } },
}, hdrs);

const json = JSON.stringify(report, null, 2);
if (outJson) fs.writeFileSync(outJson, json, 'utf8');
console.log(json);
console.log('PROBES-MCP-OK');
