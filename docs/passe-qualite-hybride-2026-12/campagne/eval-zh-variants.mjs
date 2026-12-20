#!/usr/bin/env node
/**
 * eval-zh-variants.mjs — mission Champion 2026-12-19 : A/B des variantes de scoring CLIENT
 * du rerank, contre le binaire v0.2.3 GELÉ (tag 53b3d9c). Aucun changement au binaire : les
 * variantes recombinent côté client les MÊMES vecteurs servis par le serveur gelé.
 *
 * Variantes comparées par groupe (3 candidats banc-zh, 2 v9-rag) :
 *   raw      = MaxSim brut (recette actuelle scripts/hybrid.mjs) — reproduction attendue 22/26 ZH
 *   meanq    = raw / |requête|       (monotone intra-groupe → ordre identique à raw, contrôle anti-bug)
 *   sqrtd    = raw / sqrt(|doc|)     (anti-biais de longueur H1, variante douce)
 *   divd     = raw / |doc|           (anti-biais de longueur H1, variante dure)
 *   rrf3     = RRF k=60 sur 3 listes de rangs : dense + sparse + colbert
 *   guard-θ  = si marge_norm colbert (top1−top2)/(max−min) > θ alors ordre colbert, sinon ordre RRF ;
 *              θ ∈ {0.1, 0.2, 0.5}
 *   clsQ     = MaxSim en excluant le token 0 (CLS) de la REQUÊTE — aligne FlagEmbedding
 *              compute_score (q_mask[:, 1:], littérature 03 §3.2)
 *   clsQD    = MaxSim en excluant le token 0 (CLS) de la requête ET du document
 *   clsQDz   = clsQD + suppression des vecteurs tous-zéros (vecteur nul terminal servi par le
 *              binaire sur les textes courts, sonde 04 §3) — aligne la référence « CLS fix »
 *              de l'export a-ivanovitch (littérature 03 §6)
 *   dropZ    = MaxSim brut mais sans les vecteurs tous-zéros (isole l'effet du plancher zéro)
 * |requête| et |doc| = nombres de vecteurs colbert servis (1 vecteur par token réel).
 * Égalités départagées par id croissant (même convention que eval-zh.mjs / hybrid.mjs).
 *
 * Réutilise stricto sensu les fonctions d'encodage/scoring de campagne/eval-zh.mjs.
 * Usage :
 *   node eval-zh-variants.mjs --banc <banc.json> --src banc-zh|v9-rag
 *        [--url http://127.0.0.1:8858] [--k 60] [--json out.json]
 */
'use strict';
import fs from 'node:fs';
import { denseDot, maxSim, rankBy, sparseDot } from '../../../scripts/eval/scoring.mjs';

// Sortie propre sur erreur fatale (C4 2026-12-19) : un 400/503 doit donner exit 2 + message,
// pas un crash libuv (observé le 19/12 19:58, exit 0xC0000409 après le 400 sparse).
process.on('uncaughtException', (err) => {
  console.error('FATALE:', err && err.message ? err.message : err);
  process.exit(2);
});
process.on('unhandledRejection', (err) => {
  console.error('FATALE (rejection):', err && err.message ? err.message : err);
  process.exit(2);
});

const args = process.argv.slice(2);
const opt = (name, def) => {
  const i = args.indexOf('--' + name);
  return i >= 0 && i + 1 < args.length ? args[i + 1] : def;
};

const bancPath = opt('banc');
const src = opt('src', 'banc-zh');
const url = opt('url', 'http://127.0.0.1:8848').replace(/\/+$/, '');
const K = Number(opt('k', '60'));
const outJson = opt('json');
if (!bancPath) {
  console.error('usage: node eval-zh-variants.mjs --banc <banc.json> --src banc-zh|v9-rag [--url …] [--json out.json]');
  process.exit(2);
}

const rows = JSON.parse(fs.readFileSync(bancPath, 'utf8'));
if (!Array.isArray(rows)) { console.error('INTEGRITE-KO: le banc doit être un tableau'); process.exit(1); }

// ---------------- conversion en groupes + contrôle d'intégrité (idem eval-zh.mjs) ----------------
let integrity = null;
let groups;
if (src === 'banc-zh') {
  const byGroupe = new Map();
  for (const r of rows) {
    if (!byGroupe.has(r.groupe)) byGroupe.set(r.groupe, []);
    byGroupe.get(r.groupe).push(r);
  }
  integrity = {
    lignes: rows.length,
    groupes: byGroupe.size,
    positifs: rows.filter((r) => r.label === 1).length,
    negatifs: rows.filter((r) => r.label === 0).length,
  };
  if (integrity.groupes !== 26 || integrity.positifs !== 26 || integrity.negatifs !== 52 || integrity.lignes !== 78) {
    console.error('INTEGRITE-KO', JSON.stringify(integrity));
    process.exit(1);
  }
  groups = [...byGroupe.entries()].sort((a, b) => a[0] - b[0]).map(([g, rs]) => {
    const query = rs[0].b;
    if (rs.some((r) => r.b !== query)) { console.error('INTEGRITE-KO: requêtes incohérentes groupe ' + g); process.exit(1); }
    const candidates = rs.slice().sort((a, b) => a.id - b.id)
      .map((r) => ({ id: r.id, label: r.label, text: r.a }));
    const nbPos = candidates.filter((c) => c.label === 1).length;
    if (candidates.length !== 3 || nbPos !== 1) {
      console.error('INTEGRITE-KO: groupe ' + g + ' candidats=' + candidates.length + ' positifs=' + nbPos);
      process.exit(1);
    }
    return { groupe: g, registre: rs[0].registre, difficulte: rs[0].difficulte, query, candidates };
  });
  console.log('INTEGRITE-OK banc-zh: 26 groupes, 26 positifs, 52 negatifs, 78 lignes');
} else if (src === 'v9-rag') {
  const rag = rows.filter((r) => r.id >= 19 && r.id <= 28);
  if (rag.length !== 10) {
    console.error('INTEGRITE-KO: bloc RAG v9 attendu 10 lignes (ids 19-28), lu ' + rag.length);
    process.exit(1);
  }
  const pairs = [];
  for (let i = 0; i < rag.length; i += 2) pairs.push([rag[i], rag[i + 1]]);
  for (const [p, n] of pairs) {
    const ok = (p.label === 1 && n.label === 0.5) || (p.label === 0.5 && n.label === 1);
    if (!ok) { console.error('INTEGRITE-KO: paire RAG inattendue ids ' + p.id + ',' + n.id); process.exit(1); }
  }
  groups = pairs.map(([p, n], idx) => {
    const candidates = [p, n].sort((a, b) => a.id - b.id)
      .map((r) => ({ id: r.id, label: r.label === 1 ? 1 : 0, text: r.a }));
    return { groupe: 'FR-' + (idx + 1), registre: 'rag-fr', difficulte: 'moyenne', query: p.b, candidates };
  });
  integrity = { lignes: rag.length, groupes: groups.length, positifs: 5, negatifs: 5 };
  console.log('INTEGRITE-OK v9-rag: 5 groupes FR (ids 19-28), 5 positifs, 5 distracteurs');
} else {
  console.error('--src doit être banc-zh ou v9-rag');
  process.exit(2);
}

// ---------------- encodage (idem eval-zh.mjs ; pour multivector, on capture aussi les tokens) ----------------
async function encode(texts, format) {
  const size = format === 'multivector' ? 15 : 60;
  const vecs = [];
  const tokens = [];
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
    vecs.push(...data.data.map((d) => d.embedding ?? d.sparse ?? d.colbert));
    if (format === 'multivector') tokens.push(...data.data.map((d) => d.tokens ?? null));
  }
  return { vecs, tokens };
}

function maxSimSliced(q, d, qStart, dStart, dropZeros) {
  let total = 0;
  for (let i = qStart; i < q.length; i++) {
    const qt = q[i];
    if (dropZeros && qt.every((x) => Math.abs(x) < 1e-9)) continue;
    let best = -Infinity;
    for (let j = dStart; j < d.length; j++) {
      const dt = d[j];
      if (dropZeros && dt.every((x) => Math.abs(x) < 1e-9)) continue;
      let dot = 0;
      for (let k = 0; k < qt.length; k++) dot += qt[k] * dt[k];
      if (dot > best) best = dot;
    }
    if (best === -Infinity) best = 0;
    total += best;
  }
  return total;
}

const round = (x) => Math.round(x * 1e6) / 1e6;

// ---------------- mesure : un groupe à la fois, les 3 formats, puis toutes les variantes ----------------
for (const g of groups) {
  const texts = [g.query, ...g.candidates.map((c) => c.text)];
  const denseVecs = (await encode(texts, 'float')).vecs;
  const sparseVecs = (await encode(texts, 'sparse')).vecs;
  const colb = await encode(texts, 'multivector');
  const colbertVecs = colb.vecs;
  const qLen = colbertVecs[0].length;
  const dLens = g.candidates.map((_, i) => colbertVecs[i + 1].length);

  const denseScores = g.candidates.map((_, i) => denseDot(denseVecs[0], denseVecs[i + 1]));
  const sparseScores = g.candidates.map((_, i) => sparseDot(sparseVecs[0], sparseVecs[i + 1]));
  const denseRanks = rankBy(denseScores);
  const sparseRanks = rankBy(sparseScores);
  const rrfScores = g.candidates.map((_, i) => 1 / (K + denseRanks[i]) + 1 / (K + sparseRanks[i]));
  const colbertScores = g.candidates.map((_, i) => maxSim(colbertVecs[0], colbertVecs[i + 1]));
  const colbertRanks = rankBy(colbertScores);

  const colOrder = colbertScores.map((s, i) => ({ i, s })).sort((x, y) => y.s - x.s || x.i - y.i);
  const rrfOrder = rrfScores.map((s, i) => ({ i, s })).sort((x, y) => y.s - x.s || x.i - y.i);
  const colSMax = Math.max(...colbertScores);
  const colSMin = Math.min(...colbertScores);
  const colSpread = colSMax - colSMin;
  const colMarginNorm = colSpread > 1e-12 ? (colOrder[0].s - colOrder[1].s) / colSpread : 0;

  const scoreSets = {
    raw: colbertScores,
    meanq: colbertScores.map((s) => s / qLen),
    sqrtd: colbertScores.map((s, i) => s / Math.sqrt(dLens[i])),
    divd: colbertScores.map((s, i) => s / dLens[i]),
    rrf3: g.candidates.map((_, i) => 1 / (K + denseRanks[i]) + 1 / (K + sparseRanks[i]) + 1 / (K + colbertRanks[i])),
    clsQ: g.candidates.map((_, i) => maxSimSliced(colbertVecs[0], colbertVecs[i + 1], 1, 0, false)),
    clsQD: g.candidates.map((_, i) => maxSimSliced(colbertVecs[0], colbertVecs[i + 1], 1, 1, false)),
    clsQDz: g.candidates.map((_, i) => maxSimSliced(colbertVecs[0], colbertVecs[i + 1], 1, 1, true)),
    dropZ: g.candidates.map((_, i) => maxSimSliced(colbertVecs[0], colbertVecs[i + 1], 0, 0, true)),
  };
  for (const th of [0.1, 0.2, 0.5]) {
    scoreSets['guard-' + th] = colMarginNorm > th ? colbertScores : rrfScores;
  }

  g.variants = {};
  for (const [name, scores] of Object.entries(scoreSets)) {
    const order = scores.map((s, i) => ({ i, s })).sort((x, y) => y.s - x.s || x.i - y.i);
    const pertIdx = g.candidates.findIndex((c) => c.label === 1);
    const top = g.candidates[order[0].i];
    const rankPert = order.findIndex((e) => e.i === pertIdx) + 1;
    const pertScore = scores[pertIdx];
    const bestDist = Math.max(...scores.filter((_, i) => i !== pertIdx));
    const smax = Math.max(...scores);
    const smin = Math.min(...scores);
    const margin = pertScore - bestDist;
    const marginNorm = (smax - smin) > 1e-12 ? margin / (smax - smin) : 0;
    g.variants[name] = {
      order: order.map((e) => g.candidates[e.i].id),
      top1: top.id,
      success: top.label === 1,
      rankPertinent: rankPert,
      margin: round(margin),
      marginNorm: round(marginNorm),
    };
  }

  g.qLen = qLen;
  g.dLens = dLens;
  g.rrfTop1 = g.candidates[rrfOrder[0].i].id;
  g.colbertMarginNorm = round(colMarginNorm);
  g.baseScores = g.candidates.map((c, i) => ({
    id: c.id,
    label: c.label,
    dense: round(denseScores[i]),
    sparse: round(sparseScores[i]),
    rrf: round(rrfScores[i]),
    colbert: round(colbertScores[i]),
  }));
}

// ---------------- agrégats ----------------
const VARIANT_NAMES = Object.keys(groups[0].variants);
function agg(name) {
  const n = groups.length;
  const ok = groups.filter((g) => g.variants[name].success).length;
  return {
    successAt1: ok,
    total: n,
    ratio: round(ok / n),
    meanRank: round(groups.reduce((s, g) => s + g.variants[name].rankPertinent, 0) / n),
    meanMarginNorm: round(groups.reduce((s, g) => s + g.variants[name].marginNorm, 0) / n),
    failures: groups.filter((g) => !g.variants[name].success).map((g) => g.groupe),
  };
}
const byVariant = {};
const disagreements = {};
for (const name of VARIANT_NAMES) {
  byVariant[name] = agg(name);
  disagreements[name] = groups.filter((g) => g.rrfTop1 !== g.variants[name].top1).map((g) => g.groupe);
}

// Contrôle anti-bug : meanq est une transformation monotone de raw → ordres strictement identiques.
let meanqControl = 'OK';
for (const g of groups) {
  if (JSON.stringify(g.variants.raw.order) !== JSON.stringify(g.variants.meanq.order)) {
    meanqControl = 'DIFFERENCE sur groupe ' + g.groupe;
  }
}

const result = {
  generatedAt: new Date().toISOString(),
  script: 'eval-zh-variants.mjs (docs/passe-qualite-hybride-2026-12/campagne/)',
  source: src,
  sourcePath: bancPath,
  url,
  k: K,
  variants: VARIANT_NAMES,
  integrity,
  groups,
  aggregates: { byVariant, disagreements },
  controls: { meanqEqualsRaw: meanqControl },
};

if (outJson) {
  fs.writeFileSync(outJson, JSON.stringify(result, null, 2), 'utf8');
}
for (const name of VARIANT_NAMES) {
  console.log('RESUME ' + name + ': success=' + byVariant[name].successAt1 + '/' + byVariant[name].total
    + ' meanRank=' + byVariant[name].meanRank
    + ' meanMarginNorm=' + byVariant[name].meanMarginNorm
    + ' failures=[' + byVariant[name].failures.join(', ') + ']'
    + ' desaccordsVsRRF=[' + disagreements[name].join(', ') + ']');
}
console.log('CONTROLE meanq≡raw: ' + meanqControl);
if (outJson) console.log('ECRIT ' + outJson);
