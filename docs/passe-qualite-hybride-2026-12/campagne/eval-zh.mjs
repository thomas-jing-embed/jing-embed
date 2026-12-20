#!/usr/bin/env node
/**
 * eval-zh.mjs — campagne qualité hybride Jing-Embed (binaire v0.2.3 GELÉ, tag 53b3d9c).
 *
 * Mesure success@1 des 3 modes sur un banc de groupes requête → candidats :
 *   dense  : cosinus dense (vecteurs L2-normalisés → produit scalaire)
 *   hybrid : RRF k=60 sur rangs denses + rangs sparse (poids lexicaux, produit scalaire
 *            des poids partagés) — recette-hybride.md §2
 *   rerank : re-classement MaxSim ColBERT des candidats du groupe. Spec v03 §7.3 :
 *            « top-3 du RRF → MaxSim sur les 3 candidats » ; ici un groupe compte
 *            exactement 3 candidats (banc-zh) ou 2 (v9-rag), donc top-3 = tous.
 *
 * Métriques par groupe et par mode (spec v03 §7.2) :
 *   success@1 (le label 1 est classé 1er), rang du pertinent, marge =
 *   score(pertinent) − score(meilleur distracteur) dans l'échelle du mode, et
 *   marge_norm = marge / (score_max − score_min) du groupe pour comparer les modes
 *   entre eux (les échelles dense/RRF/MaxSim sont incomparables en brut).
 *
 * Sources : docs/recette-hybride.md, docs/passe-excellence-2026-12-10/v03-spec-agent.md
 * §7, docs/passe-perfection-2026-12-08/banc-zh.md. Usage :
 *   node eval-zh.mjs --banc <banc.json> --src banc-zh|v9-rag
 *        [--url http://127.0.0.1:8858] [--k 60] [--json out.json]
 *
 * Déterminisme : mêmes vecteurs → mêmes classements → 1 exécution suffit pour la qualité
 * (la règle des 3 répétitions vaut pour les latences, pas pour un classement). Égalités
 * départagées par id croissant (reproductible, même convention que scripts/hybrid.mjs).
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
  console.error('usage: node eval-zh.mjs --banc <banc.json> --src banc-zh|v9-rag [--url …] [--json out.json]');
  process.exit(2);
}

const rows = JSON.parse(fs.readFileSync(bancPath, 'utf8'));
if (!Array.isArray(rows)) { console.error('INTEGRITE-KO: le banc doit être un tableau'); process.exit(1); }

// ---------------- conversion en groupes + contrôle d'intégrité ----------------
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
} else if (src === 'banc-zh23') {
  // C6 (2026-12-19) : banc « solidifié » — mêmes règles que banc-zh, mais 23 groupes /
  // 69 lignes (paires 14, 16, 24 retirées par le protocole §6 : non tranchées ou contestées).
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
  if (integrity.groupes !== 23 || integrity.positifs !== 23 || integrity.negatifs !== 46 || integrity.lignes !== 69) {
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
  console.log('INTEGRITE-OK banc-zh23: 23 groupes, 23 positifs, 46 negatifs, 69 lignes (paires 14/16/24 retirees, C6)');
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
  console.error('--src doit être banc-zh, banc-zh23 ou v9-rag');
  process.exit(2);
}

// ---------------- encodage (paquets comme scripts/hybrid.mjs) ----------------
async function encode(texts, format) {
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

const round = (x) => Math.round(x * 1e6) / 1e6;

// ---------------- mesure : un groupe à la fois, les 3 formats ----------------
for (const g of groups) {
  const texts = [g.query, ...g.candidates.map((c) => c.text)];
  const denseVecs = await encode(texts, 'float');
  const sparseVecs = await encode(texts, 'sparse');
  const colbertVecs = await encode(texts, 'multivector');

  const denseScores = g.candidates.map((_, i) => denseDot(denseVecs[0], denseVecs[i + 1]));
  const sparseScores = g.candidates.map((_, i) => sparseDot(sparseVecs[0], sparseVecs[i + 1]));
  const denseRanks = rankBy(denseScores);
  const sparseRanks = rankBy(sparseScores);
  const rrfScores = g.candidates.map((_, i) => 1 / (K + denseRanks[i]) + 1 / (K + sparseRanks[i]));
  const colbertScores = g.candidates.map((_, i) => maxSim(colbertVecs[0], colbertVecs[i + 1]));

  const scoresOf = {
    dense: denseScores,
    hybrid: rrfScores,
    rerank: colbertScores,
  };

  g.modes = {};
  for (const mode of ['dense', 'hybrid', 'rerank']) {
    const scores = scoresOf[mode];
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
    g.modes[mode] = {
      order: order.map((e) => g.candidates[e.i].id),
      top1: top.id,
      success: top.label === 1,
      rankPertinent: rankPert,
      margin: round(margin),
      marginNorm: round(marginNorm),
      candidates: g.candidates.map((c, i) => ({
        id: c.id,
        label: c.label,
        dense: round(denseScores[i]),
        sparse: round(sparseScores[i]),
        rrf: round(rrfScores[i]),
        colbert: round(colbertScores[i]),
      })),
    };
  }
}

// ---------------- agrégats ----------------
const MODES = ['dense', 'hybrid', 'rerank'];
function agg(mode) {
  const n = groups.length;
  const ok = groups.filter((g) => g.modes[mode].success).length;
  return {
    successAt1: ok,
    total: n,
    ratio: round(ok / n),
    meanRank: round(groups.reduce((s, g) => s + g.modes[mode].rankPertinent, 0) / n),
    meanMargin: round(groups.reduce((s, g) => s + g.modes[mode].margin, 0) / n),
    meanMarginNorm: round(groups.reduce((s, g) => s + g.modes[mode].marginNorm, 0) / n),
    failures: groups.filter((g) => !g.modes[mode].success).map((g) => g.groupe),
  };
}

function ventile(key) {
  const out = {};
  for (const g of groups) {
    const k = g[key];
    if (!out[k]) out[k] = { n: 0, dense: 0, hybrid: 0, rerank: 0 };
    out[k].n += 1;
    for (const m of MODES) if (g.modes[m].success) out[k][m] += 1;
  }
  return out;
}

const disagreements = {};
disagreements.denseVshybrid = groups.filter((g) => g.modes.dense.top1 !== g.modes.hybrid.top1).map((g) => g.groupe);
disagreements.hybridVsrerank = groups.filter((g) => g.modes.hybrid.top1 !== g.modes.rerank.top1).map((g) => g.groupe);
disagreements.denseVsrerank = groups.filter((g) => g.modes.dense.top1 !== g.modes.rerank.top1).map((g) => g.groupe);
const litiges = [...new Set(groups
  .filter((g) => MODES.some((m) => !g.modes[m].success) || g.modes.dense.top1 !== g.modes.hybrid.top1
    || g.modes.hybrid.top1 !== g.modes.rerank.top1)
  .map((g) => g.groupe))].sort((a, b) => a - b);

const pairesLexicales = [5, 14, 16, 20, 25];
const lexical = {};
for (const g of groups.filter((x) => pairesLexicales.includes(x.groupe))) {
  lexical[g.groupe] = {};
  for (const m of MODES) {
    lexical[g.groupe][m] = {
      success: g.modes[m].success,
      rankPertinent: g.modes[m].rankPertinent,
      margin: g.modes[m].margin,
      marginNorm: g.modes[m].marginNorm,
    };
  }
}

const result = {
  generatedAt: new Date().toISOString(),
  script: 'eval-zh.mjs (docs/passe-qualite-hybride-2026-12/campagne/)',
  source: src,
  sourcePath: bancPath,
  url,
  k: K,
  modes: MODES,
  integrity,
  groups,
  aggregates: {
    byMode: { dense: agg('dense'), hybrid: agg('hybrid'), rerank: agg('rerank') },
    byRegistre: ventile('registre'),
    byDifficulte: ventile('difficulte'),
    pairesLexicales: lexical,
    disagreements,
    litiges,
  },
};

if (outJson) {
  fs.writeFileSync(outJson, JSON.stringify(result, null, 2), 'utf8');
}
console.log('RESUME success@1 - dense=' + agg('dense').successAt1 + '/' + agg('dense').total
  + ' hybrid=' + agg('hybrid').successAt1 + '/' + agg('hybrid').total
  + ' rerank=' + agg('rerank').successAt1 + '/' + agg('rerank').total);
console.log('RESUME rangs moyens - dense=' + agg('dense').meanRank
  + ' hybrid=' + agg('hybrid').meanRank + ' rerank=' + agg('rerank').meanRank);
console.log('RESUME litiges (top-1 divergent ou echec) = [' + litiges.join(', ') + ']');
console.log('RESUME desaccords - denseVsHybrid=[' + disagreements.denseVshybrid.join(', ')
  + '] hybridVsRerank=[' + disagreements.hybridVsrerank.join(', ')
  + '] denseVsRerank=[' + disagreements.denseVsrerank.join(', ') + ']');
if (outJson) console.log('ECRIT ' + outJson);
