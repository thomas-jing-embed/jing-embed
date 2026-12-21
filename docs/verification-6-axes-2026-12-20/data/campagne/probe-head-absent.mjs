#!/usr/bin/env node
/**
 * probe-head-absent.mjs — mission Champion 2026-12-20 (agent mesure) : sonde du 400 « tete
 * absente » sur l'export fp32 NON renomme (a-ivanovitch, model_fp32.onnx) : sorties du graphe
 * = dense/sparse/colbert (noms BAAI/FlagEmbedding) -> seule la tete DENSE est reconnue.
 * Capture les corps complets : gelé v0.2.3 = message historique ; main = liste les sorties
 * reelles (« model outputs »). Usage : node probe-head-absent.mjs --url http://127.0.0.1:8858 --json out.json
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
const label = opt('label', 'leg');

const report = { generatedAt: new Date().toISOString(), label, url, results: {} };

async function post(fmt) {
  const res = await fetch(url + '/v1/embeddings', {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ input: ['测试'], encoding_format: fmt }),
  });
  const body = await res.text();
  return { status: res.status, body };
}

for (const fmt of ['sparse', 'multivector', 'float']) {
  const r = await post(fmt);
  report.results[fmt] = r;
  report.results[fmt].hasModelOutputs = r.body.includes('model outputs');
  report.results[fmt].hasAvailableHeads = r.body.includes('available heads');
  report.results[fmt].mentionsDense = r.body.includes('dense');
  report.results[fmt].mentionsSparse = r.body.includes('sparse');
  report.results[fmt].mentionsColbert = r.body.includes('colbert');
}

// /v1/models sur le modele fp32 non renomme
const m = await fetch(url + '/v1/models');
report.models = { status: m.status, body: await m.text() };

const json = JSON.stringify(report, null, 2);
if (outJson) fs.writeFileSync(outJson, json, 'utf8');
console.log(json);
console.log('PROBE-HEAD-ABSENT-OK');
