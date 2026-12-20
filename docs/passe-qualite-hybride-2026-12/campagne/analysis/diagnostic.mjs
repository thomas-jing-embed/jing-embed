#!/usr/bin/env node
/**
 * diagnostic.mjs — analyse de données de la mission « réparation rerank » (fil Champion).
 *
 * Aucun serveur, aucun réseau : travaille UNIQUEMENT sur les JSON déjà mesurés
 * (docs/passe-qualite-hybride-2026-12/data/2026-12-19T131050-*.json).
 * Réimplémente rankBy / RRF exactement comme eval-zh.mjs l.126-161 :
 *   - classement par score décroissant, égalités départagées par id croissant ;
 *   - RRF k=60 = 1/(60+rang_dense) + 1/(60+rang_sparse).
 * Tout nombre calculé est écrit dans data/02-diagnostic-tables.json (horodatage ISO 8601).
 *
 * Usage : node diagnostic.mjs
 */
'use strict';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const DATA = path.resolve(__dirname, '..', '..', 'data');
const K = 60;

const zh = JSON.parse(fs.readFileSync(path.join(DATA, '2026-12-19T131050-banc-zh.json'), 'utf8'));
const fr = JSON.parse(fs.readFileSync(path.join(DATA, '2026-12-19T131050-v9-rag.json'), 'utf8'));

// ---------------- utilitaires (réimplémentations strictes de eval-zh.mjs) ----------------

// rankBy de eval-zh.mjs l.156-161 : rangs 1-indexés, égalités départagées par id croissant.
function rankBy(scores) {
  const order = scores.map((s, i) => ({ i, s })).sort((x, y) => y.s - x.s || x.i - y.i);
  const ranks = new Array(scores.length);
  order.forEach((e, pos) => { ranks[e.i] = pos + 1; });
  return ranks;
}

// indices classés du meilleur au moins bon (égalités → id croissant).
function orderBy(scores) {
  return scores.map((s, i) => ({ i, s })).sort((x, y) => y.s - x.s || x.i - y.i).map((e) => e.i);
}

const rrfScore = (denseRank, sparseRank) => 1 / (K + denseRank) + 1 / (K + sparseRank);
const rrf3Score = (denseRank, sparseRank, colbertRank) =>
  1 / (K + denseRank) + 1 / (K + sparseRank) + 1 / (K + colbertRank);

function pearson(xs, ys) {
  const n = xs.length;
  if (n === 0) return null;
  const mx = xs.reduce((s, v) => s + v, 0) / n;
  const my = ys.reduce((s, v) => s + v, 0) / n;
  let sxy = 0; let sxx = 0; let syy = 0;
  for (let i = 0; i < n; i++) {
    sxy += (xs[i] - mx) * (ys[i] - my);
    sxx += (xs[i] - mx) ** 2;
    syy += (ys[i] - my) ** 2;
  }
  if (sxx === 0 || syy === 0) return null;
  return sxy / Math.sqrt(sxx * syy);
}

// rangs avec égalités → rang moyen (méthode standard du Spearman).
function ranksWithTies(xs) {
  const idx = xs.map((_, i) => i).sort((a, b) => xs[a] - xs[b] || a - b);
  const ranks = new Array(xs.length);
  let i = 0;
  while (i < idx.length) {
    let j = i + 1;
    while (j < idx.length && xs[idx[j]] === xs[idx[i]]) j++;
    const avg = (i + 1 + j) / 2;
    for (let k = i; k < j; k++) ranks[idx[k]] = avg;
    i = j;
  }
  return ranks;
}

function spearman(xs, ys) {
  return pearson(ranksWithTies(xs), ranksWithTies(ys));
}

// ---------------- longueurs (proxy caractères ; PAS les tokens réels) ----------------
const isCjk = (ch) => { const cp = ch.codePointAt(0); return cp >= 0x4e00 && cp <= 0x9fff; };
const lenChars = (s) => Array.from(s).length;
const lenCjk = (s) => Array.from(s).filter(isCjk).length;
const cjkChars = (s) => Array.from(s).filter(isCjk);
function cjkCharSet(s) { return new Set(cjkChars(s)); }
function cjkBigramSet(s) {
  const chs = cjkChars(s);
  const out = new Set();
  for (let i = 0; i + 1 < chs.length; i++) out.add(chs[i] + chs[i + 1]);
  return out;
}
function overlapRatio(setDoc, setQuery) {
  if (setQuery.size === 0) return null;
  let hit = 0;
  for (const x of setQuery) if (setDoc.has(x)) hit++;
  return hit / setQuery.size;
}

// ---------------- normalisation d'un groupe en scores alignés par id croissant ----------------
function alignGroup(g) {
  const cands = [...g.candidates].sort((a, b) => a.id - b.id);
  const byId = new Map(g.modes.rerank.candidates.map((c) => [c.id, c]));
  return {
    groupe: g.groupe,
    query: g.query,
    ids: cands.map((c) => c.id),
    labels: cands.map((c) => c.label),
    texts: cands.map((c) => c.text),
    dense: cands.map((c) => byId.get(c.id).dense),
    sparse: cands.map((c) => byId.get(c.id).sparse),
    rrf: cands.map((c) => byId.get(c.id).rrf),
    colbert: cands.map((c) => byId.get(c.id).colbert),
    storedOrders: {
      dense: g.modes.dense.order,
      hybrid: g.modes.hybrid.order,
      rerank: g.modes.rerank.order,
    },
  };
}

// résultat détaillé d'un classement (ordre, success@1, rang pertinent, marges).
function evalOrder(g, scores) {
  const order = orderBy(scores);
  const pertIdx = g.labels.indexOf(1);
  const rankPert = order.indexOf(pertIdx) + 1;
  const pertScore = scores[pertIdx];
  const bestDist = Math.max(...scores.filter((_, i) => i !== pertIdx));
  const smax = Math.max(...scores);
  const smin = Math.min(...scores);
  const margin = pertScore - bestDist;
  const marginNorm = (smax - smin) > 1e-12 ? margin / (smax - smin) : 0;
  return {
    order: order.map((i) => g.ids[i]),
    top1: g.ids[order[0]],
    success: g.labels[order[0]] === 1,
    rankPertinent: rankPert,
    margin,
    marginNorm,
  };
}

function aggregate(groups, evalFn) {
  const n = groups.length;
  const perGroup = groups.map((g) => ({ groupe: g.groupe, ...evalFn(g) }));
  const ok = perGroup.filter((x) => x.success);
  const mean = (f) => perGroup.reduce((s, x) => s + f(x), 0) / n;
  const r6 = (x) => Math.round(x * 1e6) / 1e6;
  return {
    successAt1: ok.length,
    total: n,
    failures: perGroup.filter((x) => !x.success).map((x) => x.groupe),
    meanRank: mean((x) => x.rankPertinent),
    meanRank6: r6(mean((x) => x.rankPertinent)),
    meanMargin: mean((x) => x.margin),
    meanMargin6: r6(mean((x) => x.margin)),
    meanMarginNorm: mean((x) => x.marginNorm),
    meanMarginNorm6: r6(mean((x) => x.marginNorm)),
    perGroup,
  };
}

// ---------------- 1. INTÉGRITÉ : recalcul des 3 modes depuis les scores stockés ----------------
const zhG = zh.groups.map(alignGroup);
const frG = fr.groups.map(alignGroup);

const modesRecalc = {};
for (const g of zhG) {
  const denseRanks = rankBy(g.dense);
  const sparseRanks = rankBy(g.sparse);
  const colbertRanks = rankBy(g.colbert);
  const rrfRecalc = g.ids.map((_, i) => rrfScore(denseRanks[i], sparseRanks[i]));
  modesRecalc[g.groupe] = {
    dense: evalOrder(g, g.dense),
    hybrid: evalOrder(g, rrfRecalc),
    rerank: evalOrder(g, g.colbert),
    rrfRecalc: g.ids.map((id, i) => ({ id, recalc: rrfRecalc[i], stored: g.rrf[i] })),
  };
}
const modesRecalcFR = {};
for (const g of frG) {
  const denseRanks = rankBy(g.dense);
  const sparseRanks = rankBy(g.sparse);
  const rrfRecalc = g.ids.map((_, i) => rrfScore(denseRanks[i], sparseRanks[i]));
  modesRecalcFR[g.groupe] = {
    dense: evalOrder(g, g.dense),
    hybrid: evalOrder(g, rrfRecalc),
    rerank: evalOrder(g, g.colbert),
  };
}

const reportExpected = {
  // valeurs consignées dans 01-resultats.md §3 (calculées sur scores NON arrondis)
  dense: { successAt1: 23, meanRank: 1.115, meanMargin: 0.0894, meanMarginNorm: 0.5233 },
  hybrid: { successAt1: 26, meanRank: 1.0, meanMargin: 0.000476, meanMarginNorm: 0.5233 },
  rerank: { successAt1: 22, meanRank: 1.154, meanMargin: 1.7589, meanMarginNorm: 0.4735 },
};

const integrite = { zh: {}, fr: {} };
for (const mode of ['dense', 'hybrid', 'rerank']) {
  const agg = aggregate(zhG, (g) => modesRecalc[g.groupe][mode]);
  const exp = reportExpected[mode];
  integrite.zh[mode] = {
    agg,
    expected: exp,
    successOk: agg.successAt1 === exp.successAt1,
    meanRankOk: Math.abs(agg.meanRank - exp.meanRank) < 1e-3,
    meanMarginOk: Math.abs(agg.meanMargin - exp.meanMargin) < 1e-3,
    meanMarginNormOk: Math.abs(agg.meanMarginNorm - exp.meanMarginNorm) < 1e-3,
  };
  const aggF = aggregate(frG, (g) => modesRecalcFR[g.groupe][mode]);
  integrite.fr[mode] = { agg: aggF, expected: { successAt1: 5 }, successOk: aggF.successAt1 === 5 };
}

// écarts ordres recalculés vs ordres stockés dans le JSON
const orderMismatches = [];
for (const g of zhG) {
  for (const mode of ['dense', 'hybrid', 'rerank']) {
    const rec = modesRecalc[g.groupe][mode].order.join(',');
    const sto = g.storedOrders[mode].join(',');
    if (rec !== sto) orderMismatches.push({ banc: 'zh', groupe: g.groupe, mode, recalc: rec, stored: sto });
  }
}
for (const g of frG) {
  for (const mode of ['dense', 'hybrid', 'rerank']) {
    const rec = modesRecalcFR[g.groupe][mode].order.join(',');
    const sto = g.storedOrders[mode].join(',');
    if (rec !== sto) orderMismatches.push({ banc: 'fr', groupe: g.groupe, mode, recalc: rec, stored: sto });
  }
}

// écarts RRF recalculé vs rrf stocké (au-delà de l'arrondi 1e-6)
const rrfDiffs = [];
for (const g of zhG) {
  for (const r of modesRecalc[g.groupe].rrfRecalc) {
    if (Math.abs(r.recalc - r.stored) > 1e-6) rrfDiffs.push({ groupe: g.groupe, id: r.id, recalc: r.recalc, stored: r.stored });
  }
}

// litiges et désaccords (mêmes définitions que eval-zh.mjs l.244-251)
const top1 = (g, mode) => (String(g.groupe).startsWith('FR') ? modesRecalcFR : modesRecalc)[g.groupe][mode].top1;
const disagreements = {
  denseVsHybrid: zhG.filter((g) => top1(g, 'dense') !== top1(g, 'hybrid')).map((g) => g.groupe),
  hybridVsRerank: zhG.filter((g) => top1(g, 'hybrid') !== top1(g, 'rerank')).map((g) => g.groupe),
  denseVsRerank: zhG.filter((g) => top1(g, 'dense') !== top1(g, 'rerank')).map((g) => g.groupe),
};
const litiges = [...new Set(zhG
  .filter((g) => ['dense', 'hybrid', 'rerank'].some((m) => !modesRecalc[g.groupe][m].success)
    || top1(g, 'dense') !== top1(g, 'hybrid') || top1(g, 'hybrid') !== top1(g, 'rerank'))
  .map((g) => g.groupe))].sort((a, b) => a - b);

// ---------------- 2. H1 — biais de longueur ----------------
const rows78 = zhG.flatMap((g) => g.ids.map((id, i) => ({
  groupe: g.groupe, id, label: g.labels[i],
  text: g.texts[i],
  lenTotal: lenChars(g.texts[i]),
  lenCjk: lenCjk(g.texts[i]),
  dense: g.dense[i],
  colbert: g.colbert[i],
  isTop1Rerank: modesRecalc[g.groupe].rerank.top1 === id,
  isTop1Dense: modesRecalc[g.groupe].dense.top1 === id,
})));

const corr = (xs, ys) => ({ pearson: pearson(xs, ys), spearman: spearman(xs, ys) });
const longestIsPertinent = (g, lenFn) => {
  const lens = g.ids.map((_, i) => lenFn(g.texts[i]));
  const m = Math.max(...lens);
  return lens.map((l, i) => (l === m ? i : -1)).filter((i) => i >= 0).some((i) => g.labels[i] === 1);
};
const h1 = {
  n: rows78.length,
  correlations: {
    colbert_lenTotal: corr(rows78.map((r) => r.colbert), rows78.map((r) => r.lenTotal)),
    colbert_lenCjk: corr(rows78.map((r) => r.colbert), rows78.map((r) => r.lenCjk)),
    dense_lenTotal: corr(rows78.map((r) => r.dense), rows78.map((r) => r.lenTotal)),
    dense_lenCjk: corr(rows78.map((r) => r.dense), rows78.map((r) => r.lenCjk)),
  },
  meanLengths: {
    all78: {
      total: rows78.reduce((s, r) => s + r.lenTotal, 0) / 78,
      cjk: rows78.reduce((s, r) => s + r.lenCjk, 0) / 78,
    },
    pertinents26: (() => {
      const p = rows78.filter((r) => r.label === 1);
      return { total: p.reduce((s, r) => s + r.lenTotal, 0) / 26, cjk: p.reduce((s, r) => s + r.lenCjk, 0) / 26 };
    })(),
    distracteurs52: (() => {
      const d = rows78.filter((r) => r.label === 0);
      return { total: d.reduce((s, r) => s + r.lenTotal, 0) / 52, cjk: d.reduce((s, r) => s + r.lenCjk, 0) / 52 };
    })(),
  },
  longestIsPertinent: {
    total: zhG.filter((g) => longestIsPertinent(g, lenChars)).length,
    cjk: zhG.filter((g) => longestIsPertinent(g, lenCjk)).length,
    groupsWhereNotTotal: zhG.filter((g) => !longestIsPertinent(g, lenChars)).map((g) => g.groupe),
    groupsWhereNotCjk: zhG.filter((g) => !longestIsPertinent(g, lenCjk)).map((g) => g.groupe),
  },
  longestDocWins: {
    // par groupe, le candidat le plus long (total, puis CJK) est-il le top1 du mode ?
    rerank_total: zhG.filter((g) => {
      const lens = g.texts.map(lenChars);
      return g.ids[lens.indexOf(Math.max(...lens))] === modesRecalc[g.groupe].rerank.top1;
    }).length,
    rerank_cjk: zhG.filter((g) => {
      const lens = g.texts.map(lenCjk);
      return g.ids[lens.indexOf(Math.max(...lens))] === modesRecalc[g.groupe].rerank.top1;
    }).length,
    dense_total: zhG.filter((g) => {
      const lens = g.texts.map(lenChars);
      return g.ids[lens.indexOf(Math.max(...lens))] === modesRecalc[g.groupe].dense.top1;
    }).length,
    dense_cjk: zhG.filter((g) => {
      const lens = g.texts.map(lenCjk);
      return g.ids[lens.indexOf(Math.max(...lens))] === modesRecalc[g.groupe].dense.top1;
    }).length,
    nGroups: zhG.length,
  },
};

// tableaux des 4 groupes en échec rerank
const failGroups = [10, 14, 16, 24];
const h1_failTables = {};
for (const fg of failGroups) {
  const g = zhG.find((x) => x.groupe === fg);
  const rerankOrder = modesRecalc[fg].rerank.order;
  const top1RerankId = modesRecalc[fg].rerank.top1;
  const pertIdx = g.labels.indexOf(1);
  const pertId = g.ids[pertIdx];
  h1_failTables[fg] = {
    query: g.query,
    queryLenTotal: lenChars(g.query),
    queryLenCjk: lenCjk(g.query),
    top1Rerank: top1RerankId,
    top1RerankIsPertinent: modesRecalc[fg].rerank.success,
    top1RerankIsLongestTotal: (() => {
      const lens = g.texts.map(lenChars);
      return lens[g.ids.indexOf(top1RerankId)] === Math.max(...lens);
    })(),
    top1RerankIsLongestCjk: (() => {
      const lens = g.texts.map(lenCjk);
      return lens[g.ids.indexOf(top1RerankId)] === Math.max(...lens);
    })(),
    longestDocId: (() => {
      const lens = g.texts.map(lenChars);
      return g.ids[lens.indexOf(Math.max(...lens))];
    })(),
    candidates: g.ids.map((id, i) => {
      const isPert = g.labels[i] === 1;
      const colbertMargin = isPert ? modesRecalc[fg].rerank.margin : null;
      const denseMargin = isPert ? modesRecalc[fg].dense.margin : null;
      return {
        id,
        label: g.labels[i],
        role: isPert ? 'pertinent' : (id === top1RerankId ? 'choisi-par-rerank' : 'distracteur'),
        lenTotal: lenChars(g.texts[i]),
        lenCjk: lenCjk(g.texts[i]),
        colbert: g.colbert[i],
        dense: g.dense[i],
        rankColbert: modesRecalc[fg].rerank.order.indexOf(id) + 1,
        rankDense: modesRecalc[fg].dense.order.indexOf(id) + 1,
        colbertMargin: colbertMargin,
        denseMargin: denseMargin,
      };
    }),
    rerankOrder: rerankOrder,
  };
}

// ---------------- 3. variantes simulables SANS serveur ----------------
// 3a. rrf3 : RRF k=60 sur TROIS listes (dense, sparse, colbert)
const rrf3 = {
  zh: aggregate(zhG, (g) => {
    const dr = rankBy(g.dense); const sr = rankBy(g.sparse); const cr = rankBy(g.colbert);
    return evalOrder(g, g.ids.map((_, i) => rrf3Score(dr[i], sr[i], cr[i])));
  }),
  fr: aggregate(frG, (g) => {
    const dr = rankBy(g.dense); const sr = rankBy(g.sparse); const cr = rankBy(g.colbert);
    return evalOrder(g, g.ids.map((_, i) => rrf3Score(dr[i], sr[i], cr[i])));
  }),
};

// 3b. guard θ : si marge colbert normalisée (top1−top2)/(max−min) > θ → ordre colbert, sinon RRF
function guard(g, theta) {
  const colbertOrder = orderBy(g.colbert);
  const smax = Math.max(...g.colbert);
  const smin = Math.min(...g.colbert);
  const marginNorm = (smax - smin) > 1e-12
    ? (g.colbert[colbertOrder[0]] - g.colbert[colbertOrder[1]]) / (smax - smin)
    : 0;
  const useColbert = marginNorm > theta;
  if (useColbert) return { ...evalOrder(g, g.colbert), guardMarginNorm: marginNorm, branch: 'colbert' };
  const dr = rankBy(g.dense); const sr = rankBy(g.sparse);
  return { ...evalOrder(g, g.ids.map((_, i) => rrfScore(dr[i], sr[i]))), guardMarginNorm: marginNorm, branch: 'rrf' };
}
const guardRes = {};
for (const theta of [0.1, 0.2, 0.5]) {
  guardRes[theta] = {
    zh: aggregate(zhG, (g) => guard(g, theta)),
    fr: aggregate(frG, (g) => guard(g, theta)),
  };
}

// 3c. meanq : colbert / |requête| → ordre intra-groupe IDENTIQUE au brut (contrôle anti-bug)
const meanq = {};
for (const [name, gs] of [['zh', zhG], ['fr', frG]]) {
  const ordersIdentical = [];
  const agg = aggregate(gs, (g) => {
    const qLen = lenChars(g.query);
    const scores = g.colbert.map((s) => s / qLen);
    return evalOrder(g, scores);
  });
  for (const g of gs) {
    const qLen = lenChars(g.query);
    const rawOrder = orderBy(g.colbert);
    const divOrder = orderBy(g.colbert.map((s) => s / qLen));
    ordersIdentical.push({
      groupe: g.groupe,
      identical: rawOrder.join(',') === divOrder.join(','),
      queryLen: qLen,
    });
  }
  meanq[name] = { agg, ordersIdentical, allIdentical: ordersIdentical.every((x) => x.identical) };
}

// ---------------- 4. normalisations par longueur (PROXY caractères, PAS tokens) ----------------
function lenNormPreview(g, lenFn, exponent) {
  const lens = g.ids.map((_, i) => lenFn(g.texts[i]));
  if (lens.some((l) => l === 0)) return null; // division par zéro → variante indéfinissable sur ce groupe
  const scores = g.ids.map((_, i) => g.colbert[i] / Math.pow(lens[i], exponent));
  return evalOrder(g, scores);
}
const proxy = {};
for (const [name, gs] of [['zh', zhG], ['fr', frG]]) {
  proxy[name] = {};
  for (const [normName, fn] of [
    ['colbert_sqrt_charsTotal', (t) => lenChars(t)],
    ['colbert_charsTotal', (t) => lenChars(t)],
    ['colbert_sqrt_charsCjk', (t) => lenCjk(t)],
    ['colbert_charsCjk', (t) => lenCjk(t)],
  ]) {
    const exp = normName.includes('sqrt') ? 0.5 : 1;
    const results = gs.map((g) => ({ groupe: g.groupe, res: lenNormPreview(g, fn, exp) }));
    const invalidGroups = results.filter((x) => x.res === null).map((x) => x.groupe);
    if (invalidGroups.length > 0) {
      proxy[name][normName] = {
        invalid: true,
        raison: 'division par zéro : au moins un document a 0 caractère dans cette définition de longueur (textes FR sans caractère CJK)',
        groupesInvalides: invalidGroups,
        successAt1: null,
      };
      continue;
    }
    const perGroup = results.map((x) => ({ groupe: x.groupe, ...x.res }));
    const agg = {
      successAt1: perGroup.filter((x) => x.success).length,
      total: perGroup.length,
      failures: perGroup.filter((x) => !x.success).map((x) => x.groupe),
      perGroup,
    };
    const flipsVsRaw = perGroup.filter((x) => {
      const g = gs.find((gg) => gg.groupe === x.groupe);
      return x.order.join(',') !== orderBy(g.colbert).map((i) => g.ids[i]).join(',');
    }).map((x) => x.groupe);
    const top1FlipsVsRRF = perGroup.filter((x) => {
      const g = gs.find((gg) => gg.groupe === x.groupe);
      return x.top1 !== top1(g, 'hybrid');
    }).map((x) => ({ groupe: x.groupe, rrfTop1: top1(gs.find((g) => g.groupe === x.groupe), 'hybrid'), proxyTop1: x.top1 }));
    proxy[name][normName] = { invalid: false, agg, flipsVsRaw, top1FlipsVsRRF };
  }
}

// ---------------- 5. anatomie des 4 échecs rerank ----------------
const anatomy = {};
for (const fg of failGroups) {
  const g = zhG.find((x) => x.groupe === fg);
  const qChars = cjkCharSet(g.query);
  const qBigrams = cjkBigramSet(g.query);
  anatomy[fg] = {
    query: g.query,
    queryLenTotal: lenChars(g.query),
    queryLenCjk: lenCjk(g.query),
    candidates: g.ids.map((id, i) => ({
      id,
      label: g.labels[i],
      text80: Array.from(g.texts[i]).slice(0, 80).join(''),
      lenTotal: lenChars(g.texts[i]),
      lenCjk: lenCjk(g.texts[i]),
      dense: g.dense[i],
      sparse: g.sparse[i],
      rrf: g.rrf[i],
      colbert: g.colbert[i],
      charOverlapRatio: overlapRatio(cjkCharSet(g.texts[i]), qChars),
      bigramOverlapRatio: overlapRatio(cjkBigramSet(g.texts[i]), qBigrams),
      rankColbert: modesRecalc[fg].rerank.order.indexOf(id) + 1,
    })),
  };
}

// ---------------- 1bis. déterminisme entre les 2 exécutions (130816 vs 131050) ----------------
const zh816 = JSON.parse(fs.readFileSync(path.join(DATA, '2026-12-19T130816-banc-zh.json'), 'utf8'));
const compareRuns = (a, b) => {
  const aG = new Map(a.groups.map((g) => [g.groupe, g]));
  const bG = new Map(b.groups.map((g) => [g.groupe, g]));
  const diffs = [];
  for (const [gid, ga] of aG) {
    const gb = bG.get(gid);
    if (!gb) { diffs.push({ groupe: gid, type: 'groupe-manquant-dans-b' }); continue; }
    for (const mode of ['dense', 'hybrid', 'rerank']) {
      const oa = ga.modes[mode].order.join(',');
      const ob = gb.modes[mode].order.join(',');
      if (oa !== ob) diffs.push({ groupe: gid, mode, type: 'ordre', a: oa, b: ob });
      const byId = (m) => new Map(m.candidates.map((c) => [c.id, c]));
      const ca = byId(ga.modes[mode]);
      const cb = byId(gb.modes[mode]);
      for (const [id, va] of ca) {
        const vb = cb.get(id);
        if (!vb) { diffs.push({ groupe: gid, mode, id, type: 'candidat-manquant-dans-b' }); continue; }
        for (const f of ['dense', 'sparse', 'rrf', 'colbert']) {
          if (Math.abs(va[f] - vb[f]) > 1e-9) diffs.push({ groupe: gid, mode, id, champ: f, a: va[f], b: vb[f] });
        }
      }
    }
  }
  return { nDiffs: diffs.length, diffs: diffs.slice(0, 20), identical: diffs.length === 0 };
};
const runComparison = compareRuns(zh816, zh);

// ---------------- écriture JSON ----------------
const now = new Date();
const out = {
  generatedAtUtc: now.toISOString(),
  generatedAtParis: now.toLocaleString('fr-FR', { timeZone: 'Europe/Paris' }) + ' (Europe/Paris)',
  sources: {
    zh: 'docs/passe-qualite-hybride-2026-12/data/2026-12-19T131050-banc-zh.json',
    fr: 'docs/passe-qualite-hybride-2026-12/data/2026-12-19T131050-v9-rag.json',
    script: 'docs/passe-qualite-hybride-2026-12/campagne/analysis/diagnostic.mjs',
  },
  note: 'Tout est recalculé depuis les scores STOCKÉS (arrondis à 1e-6) des JSON mesurés — aucun serveur, aucun réseau. Les normalisations par longueur de la section proxy utilisent un PROXY « nombre de caractères » (total et CJK U+4E00–U+9FFF), PAS les tokens réels — à confirmer par rejeu live.',
  '1_integrite': {
    zh: integrite.zh,
    fr: integrite.fr,
    orderMismatchesVsStoredJson: orderMismatches,
    rrfRecalcDiffsBeyondRounding: rrfDiffs,
    disagreements,
    litiges,
    run130816Vs131050: runComparison,
  },
  '2_h1_longueur': {
    rows78: rows78.map((r) => ({ groupe: r.groupe, id: r.id, label: r.label, lenTotal: r.lenTotal, lenCjk: r.lenCjk, dense: r.dense, colbert: r.colbert, isTop1Rerank: r.isTop1Rerank, isTop1Dense: r.isTop1Dense })),
    ...h1,
    failTables: h1_failTables,
  },
  '3_variantes': {
    rrf3,
    guard: guardRes,
    meanq,
  },
  '4_proxy_normalisation': proxy,
  '5_anatomie_echecs': anatomy,
};
fs.writeFileSync(path.join(DATA, '02-diagnostic-tables.json'), JSON.stringify(out, null, 2), 'utf8');

// ---------------- résumé console ----------------
const r4 = (x) => (x === null ? 'null' : Math.round(x * 1e4) / 1e4);
console.log('=== 1. INTEGRITE ZH (recalcul depuis scores stockés) ===');
for (const mode of ['dense', 'hybrid', 'rerank']) {
  const a = integrite.zh[mode].agg;
  console.log(`${mode}: success@1=${a.successAt1}/${a.total} (attendu ${reportExpected[mode].successAt1}) meanRank=${r4(a.meanRank)} (att. ${reportExpected[mode].meanRank}) meanMargin6=${a.meanMargin6} (att. ${reportExpected[mode].meanMargin}) meanMarginNorm6=${a.meanMarginNorm6} (att. ${reportExpected[mode].meanMarginNorm}) échecs=[${a.failures.join(',')}]`);
}
console.log('FR: ' + ['dense', 'hybrid', 'rerank'].map((m) => `${m}=${integrite.fr[m].agg.successAt1}/5`).join(' '));
console.log('orderMismatchesVsStoredJson:', orderMismatches.length, JSON.stringify(orderMismatches));
console.log('rrfRecalcDiffsBeyondRounding:', rrfDiffs.length, JSON.stringify(rrfDiffs));
console.log('disagreements:', JSON.stringify(disagreements), 'litiges:', JSON.stringify(litiges));
console.log('run130816Vs131050: nDiffs=' + runComparison.nDiffs + ' identical=' + runComparison.identical);
console.log('');
console.log('=== 2. H1 LONGUEUR (78 lignes) ===');
for (const [k, v] of Object.entries(h1.correlations)) {
  console.log(`${k}: pearson=${r4(v.pearson)} spearman=${r4(v.spearman)}`);
}
console.log('meanLengths:', JSON.stringify(h1.meanLengths));
console.log('longestIsPertinent:', JSON.stringify(h1.longestIsPertinent));
console.log('longestDocWins:', JSON.stringify(h1.longestDocWins));
for (const fg of failGroups) {
  const t = h1_failTables[fg];
  console.log(`--- groupe ${fg}: top1 rerank=${t.top1Rerank} (pertinent=${t.top1RerankIsPertinent}) top1IsLongestTotal=${t.top1RerankIsLongestTotal} longest=${t.longestDocId} queryLen=${t.queryLenTotal}/${t.queryLenCjk}`);
  for (const c of t.candidates) {
    console.log(`   id=${c.id} label=${c.label} role=${c.role} len=${c.lenTotal}/${c.lenCjk} colbert=${c.colbert} dense=${c.dense} rkColbert=${c.rankColbert} rkDense=${c.rankDense}${c.colbertMargin !== null ? ' colbertMargin=' + r4(c.colbertMargin) : ''}${c.denseMargin !== null ? ' denseMargin=' + r4(c.denseMargin) : ''}`);
  }
}
console.log('');
console.log('=== 3. VARIANTES ===');
console.log('rrf3: ZH=' + rrf3.zh.successAt1 + '/26 FR=' + rrf3.fr.successAt1 + '/5 (échecs ZH=[' + rrf3.zh.failures.join(',') + '])');
for (const theta of [0.1, 0.2, 0.5]) {
  console.log(`guard theta=${theta}: ZH=${guardRes[theta].zh.successAt1}/26 FR=${guardRes[theta].fr.successAt1}/5 (échecs ZH=[${guardRes[theta].zh.failures.join(',')}])`);
}
console.log('meanq: ZH=' + meanq.zh.agg.successAt1 + '/26 ordresIdentiques=' + meanq.zh.allIdentical + ' | FR=' + meanq.fr.agg.successAt1 + '/5 ordresIdentiques=' + meanq.fr.allIdentical);
console.log('');
console.log('=== 4. PROXY NORMALISATION LONGEUR ===');
for (const [banc, norms] of Object.entries(proxy)) {
  for (const [n, v] of Object.entries(norms)) {
    if (v.invalid) {
      console.log(`${banc} ${n}: INVALIDE (${v.raison})`);
    } else {
      console.log(`${banc} ${n}: success@1=${v.agg.successAt1}/${v.agg.total} échecs=[${v.agg.failures.join(',')}] flipsVsRaw=[${v.flipsVsRaw.join(',')}] top1FlipsVsRRF=${JSON.stringify(v.top1FlipsVsRRF)}`);
    }
  }
}
console.log('');
console.log('=== 5. ANATOMIE (textes tronqués 80 car.) ===');
for (const fg of failGroups) {
  const a = anatomy[fg];
  console.log(`--- groupe ${fg} | query(${a.queryLenTotal}/${a.queryLenCjk}): ${a.query}`);
  for (const c of a.candidates) {
    console.log(`  id=${c.id} label=${c.label} len=${c.lenTotal}/${c.lenCjk} d=${c.dense} s=${c.sparse} r=${c.rrf} col=${c.colbert} charOv=${r4(c.charOverlapRatio)} bigramOv=${r4(c.bigramOverlapRatio)}`);
    console.log(`    ${c.text80}`);
  }
}
console.log('');
console.log('ECRIT data/02-diagnostic-tables.json');
