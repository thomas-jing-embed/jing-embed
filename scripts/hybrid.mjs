#!/usr/bin/env node
/**
 * hybrid.mjs — recette de recherche hybride Jing-Embed (v0.3) : fusion RRF k=60
 * du classement dense + sparse, puis rerank ColBERT MaxSim optionnel du top-K.
 *
 * C'est une RECETTE, pas un index : l'utilisateur fournit son corpus en JSON, le
 * script parle au binaire REST et rend un classement. Aucun état conservé nulle part.
 *
 * Usage :
 *   node scripts/hybrid.mjs --query "…" --docs corpus.json \
 *        [--url http://127.0.0.1:8848] [--k 60] [--top 10] [--rerank] [--rerank-k 20] [--json out.json]
 *   corpus.json = [ {"id": "…", "text": "…"}, … ]
 *   node scripts/hybrid.mjs --selftest   (zéro réseau, exemple calculé à la main)
 *
 * Références datées : RRF k=60 — Cormack, Clarke & Büttcher, SIGIR 2009
 * (plg.uwaterloo.ca/~gvcormac/cormacksigir09-rrf.pdf) ; MaxSim — Khattab & Zaharia,
 * SIGIR 2020 (arXiv:2004.12832). bge-m3 colbert = 1024 floats/token (mesuré 2026-12-07).
 */
'use strict';
import fs from 'node:fs';

const args = process.argv.slice(2);
const opt = (name, def) => {
  const i = args.indexOf('--' + name);
  return i >= 0 && i + 1 < args.length ? args[i + 1] : def;
};

// ---------- selftest (exemple §5.3 de la spec v0.3, calculé à la main) ----------
if (args.includes('--selftest')) {
  // 3 documents A, B, C. Rangs denses : A=1, B=2, C=3. Rangs sparse : A=3, B=1, C=2. k=60.
  const rrf = (denseRank, sparseRank) => 1 / (60 + denseRank) + 1 / (60 + sparseRank);
  const a = rrf(1, 3); // 1/61 + 1/63 = 0,032266
  const b = rrf(2, 1); // 1/62 + 1/61 = 0,032522 ← 1er
  const c = rrf(3, 2); // 1/63 + 1/62 = 0,032002
  const expected = { A: 0.032266, B: 0.032522, C: 0.032002 };
  const actual = { A: a, B: b, C: c };
  const ok = ['A', 'B', 'C'].every((doc) => Math.abs(actual[doc] - expected[doc]) < 1e-5)
    && b > a && a > c;
  // maxSim jouet : requête 1 token [1,0], docs [[1,0]] → 1 ; [[0,1]] → 0 ; [[0.6,0.8]] → 0.6.
  const maxSim = (q, d) => {
    let total = 0;
    for (const qt of q) {
      let best = -Infinity;
      for (const dt of d) {
        let dot = 0;
        for (let k = 0; k < qt.length; k++) dot += qt[k] * dt[k];
        if (dot > best) best = dot;
      }
      total += best;
    }
    return total;
  };
  const msOk = Math.abs(maxSim([[1, 0]], [[1, 0]]) - 1) < 1e-9
    && Math.abs(maxSim([[1, 0]], [[0, 1]]) - 0) < 1e-9
    && Math.abs(maxSim([[1, 0]], [[0.6, 0.8]]) - 0.6) < 1e-9;
  if (ok && msOk) {
    console.log('SELFTEST-OK: RRF k=60 (B > A > C) + MaxSim (1, 0, 0.6)');
    process.exit(0);
  }
  console.error('SELFTEST-FAILED', { a, b, c, expected });
  process.exit(1);
}

// ---------- campagne réelle ----------
const queryText = opt('query');
const docsPath = opt('docs');
if (!queryText || !docsPath) {
  console.error('usage: node hybrid.mjs --query "…" --docs corpus.json [options]');
  process.exit(1);
}
const url = opt('url', 'http://127.0.0.1:8848').replace(/\/+$/, '');
const K = Number(opt('k', '60'));
const TOP = Number(opt('top', '10'));
const RERANK = args.includes('--rerank');
const RERANK_K = Number(opt('rerank-k', '20'));
const docs = JSON.parse(fs.readFileSync(docsPath, 'utf8'));
if (!Array.isArray(docs) || docs.some((d) => !d.id || !d.text)) {
  console.error('corpus.json doit être un tableau [{id, text}, …]');
  process.exit(1);
}

async function encode(texts, format) {
  // Découpe par paquets (même esprit que scripts/eval/eval.mjs) : 60 pour float,
  // 15 pour multivector (plafond serveur 16, on garde une marge).
  const size = format === 'multivector' ? 15 : 60;
  const out = [];
  for (let from = 0; from < texts.length; from += size) {
    const chunk = texts.slice(from, from + size);
    const res = await fetch(`${url}/v1/embeddings`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ input: chunk, encoding_format: format }),
    });
    if (!res.ok) {
      throw new Error(`HTTP ${res.status} (encoding_format=${format}): ${await res.text()}`);
    }
    const data = await res.json();
    out.push(...data.data.map((d) => d.embedding ?? d.sparse ?? d.colbert));
  }
  return out;
}

function sparseDot(a, b) {
  let i = 0;
  let j = 0;
  let sum = 0;
  while (i < a.length && j < b.length) {
    if (a[i].index === b[j].index) {
      sum += a[i].value * b[j].value;
      i++;
      j++;
    } else if (a[i].index < b[j].index) {
      i++;
    } else {
      j++;
    }
  }
  return sum;
}

function denseDot(a, b) {
  let s = 0;
  for (let k = 0; k < a.length; k++) s += a[k] * b[k];
  return s;
}

function maxSim(q, d) {
  let total = 0;
  for (const qt of q) {
    let best = -Infinity;
    for (const dt of d) {
      let dot = 0;
      for (let k = 0; k < qt.length; k++) dot += qt[k] * dt[k];
      if (dot > best) best = dot;
    }
    total += best;
  }
  return total;
}

function rankBy(scores) {
  const order = scores.map((s, i) => ({ i, s })).sort((x, y) => y.s - x.s);
  const ranks = new Array(scores.length);
  order.forEach((e, pos) => {
    ranks[e.i] = pos + 1; // rang 1-indexé
  });
  return ranks;
}

// 1) Dense : cosinus requête↔docs (vecteurs L2-normalisés → produit scalaire).
const denseVecs = await encode([queryText, ...docs.map((d) => d.text)], 'float');
const denseScores = docs.map((_, i) => denseDot(denseVecs[0], denseVecs[i + 1]));
const denseRanks = rankBy(denseScores);

// 2) Sparse : produit scalaire des poids partagés.
const sparseVecs = await encode([queryText, ...docs.map((d) => d.text)], 'sparse');
const sparseScores = docs.map((_, i) => sparseDot(sparseVecs[0], sparseVecs[i + 1]));
const sparseRanks = rankBy(sparseScores);

// 3) Fusion RRF k=60 (un document absent d'une liste contribue 0 — ici tout est classé).
const rrfScores = docs.map((_, i) => 1 / (K + denseRanks[i]) + 1 / (K + sparseRanks[i]));
let order = rrfScores
  .map((s, i) => ({ i, s }))
  .sort((x, y) => y.s - x.s || x.i - y.i); // départage déterministe par id (reproductible)

// 4) Rerank ColBERT optionnel du top-K RRF.
let colbertScores = null;
if (RERANK) {
  const candidates = order.slice(0, RERANK_K);
  const colbertVecs = await encode(
    [queryText, ...candidates.map((c) => docs[c.i].text)], 'multivector');
  const q = colbertVecs[0];
  const byIndex = new Map();
  candidates.forEach((c, pos) => byIndex.set(c.i, pos));
  colbertScores = new Array(docs.length).fill(null);
  for (const c of candidates) {
    colbertScores[c.i] = maxSim(q, colbertVecs[byIndex.get(c.i) + 1]);
  }
  order = candidates
    .map((c) => ({ i: c.i, s: colbertScores[c.i] }))
    .sort((x, y) => y.s - x.s || x.i - y.i);
}

// 5) Sortie.
const result = order.slice(0, TOP).map((e, pos) => ({
  id: docs[e.i].id,
  rank: pos + 1,
  rrf: Number(rrfScores[e.i].toFixed(6)),
  dense_rank: denseRanks[e.i],
  sparse_rank: sparseRanks[e.i],
  dense_score: denseScores[e.i],
  sparse_score: sparseScores[e.i],
  ...(RERANK ? { colbert_score: colbertScores[e.i] } : {}),
}));
const outJson = opt('json');
if (outJson) {
  fs.writeFileSync(outJson, JSON.stringify(result, null, 2), 'utf8');
  console.log(`hybrid: ${result.length} résultats -> ${outJson}`);
} else {
  console.log(JSON.stringify(result, null, 2));
}
