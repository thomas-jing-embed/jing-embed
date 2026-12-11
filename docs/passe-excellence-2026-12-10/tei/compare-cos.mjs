// compare-cos.mjs — cosinus TEI-corpus vs ancre torch fp32 (60 textes, ordre FR/EN/ZH identique).
// Usage : node compare-cos.mjs <tei-corpus.json> <torch-corpus.json> <out.json>
// L'ancre torch = dense CLS fp32 (cos 1,000000 vs fastembed, mesuré 2026-12-09).
'use strict';
import fs from 'node:fs';

const [aPath, bPath, outPath] = process.argv.slice(2);
if (!aPath || !bPath || !outPath) {
  console.error('usage: node compare-cos.mjs <tei.json> <torch.json> <out.json>');
  process.exit(1);
}
const a = JSON.parse(fs.readFileSync(aPath, 'utf8'));
const b = JSON.parse(fs.readFileSync(bPath, 'utf8'));
const bVecs = b.texts.map((t) => t.vector ?? t.embedding ?? t.dense);

function dot(x, y) { let s = 0; for (let i = 0; i < x.length; i++) s += x[i] * y[i]; return s; }
function norm(x) { let s = 0; for (let i = 0; i < x.length; i++) s += x[i] * x[i]; return Math.sqrt(s); }
function cos(x, y) { return dot(x, y) / (norm(x) * norm(y)); }

const n = Math.min(a.texts.length, bVecs.length);
const groups = { fr: [], en: [], zh: [] };
const perText = [];
for (let i = 0; i < n; i++) {
  if (!a.texts[i].vector || !bVecs[i]) { perText.push({ i, lang: a.texts[i].lang, cos: null }); continue; }
  const c = cos(a.texts[i].vector, bVecs[i]);
  perText.push({ i, lang: a.texts[i].lang, cos: c });
  groups[a.texts[i].lang].push(c);
}
const mean = (arr) => arr.length ? arr.reduce((x, y) => x + y, 0) / arr.length : null;
const min = (arr) => arr.length ? Math.min(...arr) : null;
const report = {
  generatedAt: new Date().toISOString(),
  compared: n,
  aEngine: a.engine,
  bEngine: b.engine ?? 'torch-fp32-CLS',
  meanCos: mean(perText.filter((t) => t.cos !== null).map((t) => t.cos)),
  byLang: {
    fr: { mean: mean(groups.fr), min: min(groups.fr), n: groups.fr.length },
    en: { mean: mean(groups.en), min: min(groups.en), n: groups.en.length },
    zh: { mean: mean(groups.zh), min: min(groups.zh), n: groups.zh.length },
  },
  perText,
};
fs.writeFileSync(outPath, JSON.stringify(report, null, 2), 'utf8');
console.error(JSON.stringify({ meanCos: report.meanCos?.toFixed(6), fr: report.byLang.fr.mean?.toFixed(6), en: report.byLang.en.mean?.toFixed(6), zh: report.byLang.zh.mean?.toFixed(6) }));
