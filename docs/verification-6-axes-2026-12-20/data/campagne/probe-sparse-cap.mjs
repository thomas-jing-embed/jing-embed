#!/usr/bin/env node
/**
 * probe-sparse-cap.mjs — mission Champion 2026-12-20 (agent mesure) : sonde F7 (cap 2048 entrées
 * lexicales, jingembed.sparse.max-entries). Texte = 2500 caracteres chinois DISTINCTS (U+4E00+i)
 * -> ~2500 tokens distincts -> entrées lexicales > 2048 si la fenetre le permet. Controles :
 * index strictement croissants, valeurs >= 0, usage, et un texte temoin de 100 caracteres
 * distincts (sous le cap). Usage : node probe-sparse-cap.mjs --url http://127.0.0.1:8858 --json out.json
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
const corpusPath = opt('corpus', '');
const wordsCount = parseInt(opt('words', '4000'), 10);

function distinctCjk(n, start) {
  let s = '';
  for (let i = 0; i < n; i++) s += String.fromCodePoint(start + i);
  return s;
}
const big = distinctCjk(2500, 0x4E00);      // 2500 caracteres chinois distincts
const big2 = distinctCjk(12000, 0x4E00);    // 12000 caracteres distincts -> ~8500 tokens > 2048 entrees attendues
const control = distinctCjk(100, 0x9F00);   // 100 caracteres distincts (sous le cap)

async function post(text) {
  const res = await fetch(url + '/v1/embeddings', {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ input: [text], encoding_format: 'sparse' }),
  });
  const raw = await res.text();
  let parsed = null;
  try { parsed = JSON.parse(raw); } catch { /* non-JSON */ }
  return { status: res.status, parsed, raw: raw.slice(0, 400) };
}

function analyze(r, key, text) {
  const entries = r.parsed && r.parsed.data && r.parsed.data[0] && r.parsed.data[0].sparse ? r.parsed.data[0].sparse : null;
  let ascending = null;
  let nonNegative = null;
  if (Array.isArray(entries)) {
    ascending = entries.every((e, i) => i === 0 || entries[i - 1].index < e.index);
    nonNegative = entries.every((e) => e.value >= 0);
  }
  return {
    key,
    status: r.status,
    usage: r.parsed && r.parsed.usage ? r.parsed.usage : null,
    textChars: text.length,
    sparseEntries: Array.isArray(entries) ? entries.length : null,
    firstIndices: Array.isArray(entries) ? entries.slice(0, 5).map((e) => e.index) : null,
    lastIndex: Array.isArray(entries) && entries.length ? entries[entries.length - 1].index : null,
    ascending,
    nonNegative,
    raw: r.raw,
  };
}

const report = { generatedAt: new Date().toISOString(), label, url, results: {} };
const rBig = await post(big);
const rBig2 = await post(big2);
const rCtl = await post(control);
report.results.big2500 = analyze(rBig, 'big2500', big);
report.results.big12000 = analyze(rBig2, 'big12000', big2);
report.results.control100 = analyze(rCtl, 'control100', control);

// Mode mots distincts (F7c) : N mots DISTINCTS d'un corpus reel -> tokens distincts reels.
if (corpusPath) {
  const corpus = JSON.parse(fs.readFileSync(corpusPath, 'utf8'));
  const texts = Array.isArray(corpus) ? corpus : (corpus.texts || []);
  const seen = new Set();
  const words = [];
  for (const t of texts) {
    if (typeof t !== 'string') continue;
    for (const w of t.split(/\s+/)) {
      const clean = w.toLowerCase().replace(/[^a-zà-ÿ0-9-]/g, '');
      if (clean.length >= 3 && !seen.has(clean)) {
        seen.add(clean);
        words.push(clean);
        if (words.length >= wordsCount) break;
      }
    }
    if (words.length >= wordsCount) break;
  }
  const wordsText = words.join(' ');
  const rWords = await post(wordsText);
  report.results['words' + words.length] = analyze(rWords, 'words' + words.length, wordsText);
  report.results['words' + words.length].distinctWords = words.length;
}

const json = JSON.stringify(report, null, 2);
if (outJson) fs.writeFileSync(outJson, json, 'utf8');
console.log(json);
console.log('PROBE-SPARSE-CAP-OK');
