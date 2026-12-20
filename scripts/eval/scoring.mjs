#!/usr/bin/env node
/**
 * scoring.mjs — fonctions de scoring partagées de la recherche hybride Jing-Embed (C5,
 * 2026-12-19/20). Source unique : MaxSim ColBERT, produit scalaire sparse, produit scalaire
 * dense, classement par score décroissant (égalités départagées par index croissant —
 * convention reproductible de scripts/hybrid.mjs et des outils de campagne).
 *
 * Ces fonctions sont ÉQUIVALENTES ligne à ligne aux copies qui vivaient en double dans
 * scripts/hybrid.mjs, docs/passe-qualite-hybride-2026-12/campagne/eval-zh.mjs et
 * eval-zh-variants.mjs — seul rankBy explicite le départage par index croissant (comportement
 * identique au sort stable de V8) ; l'équivalence est prouvée par
 * campagne/analysis/scoring-diff.mjs (comparaison différentielle sur entrées aléatoires, 0 écart).
 *
 * scripts/hybrid.mjs sera branché sur ce module APRÈS le gel du 22/12 (C5/C7) — pas avant,
 * pour ne rien changer au dépôt pendant la fenêtre de gel.
 *
 * Import ESM :
 *   import { maxSim, sparseDot, denseDot, rankBy } from './scoring.mjs';
 * Selftest (zéro réseau) :
 *   node scripts/eval/scoring.mjs --selftest
 */
'use strict';
import { pathToFileURL } from 'node:url';

/** Produit scalaire de deux vecteurs sparse triés par index croissant (poids partagés). */
export function sparseDot(a, b) {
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

/** Produit scalaire dense (vecteurs L2-normalisés → cosinus). */
export function denseDot(a, b) {
  let s = 0;
  for (let k = 0; k < a.length; k++) s += a[k] * b[k];
  return s;
}

/** MaxSim ColBERT : Σ_{i∈requête} max_{j∈doc} q_i·d_j (Khattab & Zaharia, SIGIR 2020). */
export function maxSim(q, d) {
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

/** Rangs 1-indexés par score décroissant ; égalités départagées par index croissant. */
export function rankBy(scores) {
  const order = scores.map((s, i) => ({ i, s })).sort((x, y) => y.s - x.s || x.i - y.i);
  const ranks = new Array(scores.length);
  order.forEach((e, pos) => {
    ranks[e.i] = pos + 1;
  });
  return ranks;
}

// --- selftest : exécuté seulement quand le fichier est lancé directement ---
if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href
    && process.argv.includes('--selftest')) {
  const msOk = Math.abs(maxSim([[1, 0]], [[1, 0]]) - 1) < 1e-9
    && Math.abs(maxSim([[1, 0]], [[0, 1]]) - 0) < 1e-9
    && Math.abs(maxSim([[1, 0]], [[0.6, 0.8]]) - 0.6) < 1e-9;
  const dotOk = Math.abs(denseDot([0.5, 0.5], [1, 0]) - 0.5) < 1e-9;
  const spOk = Math.abs(sparseDot([{ index: 1, value: 2 }, { index: 3, value: 0.5 }],
    [{ index: 3, value: 4 }]) - 2) < 1e-9;
  const rk = rankBy([0.6, 0.9, 0.6]);
  const rkOk = rk[0] === 2 && rk[1] === 1 && rk[2] === 3;
  if (msOk && dotOk && spOk && rkOk) {
    console.log('SELFTEST-OK: maxSim + denseDot + sparseDot + rankBy (egalites par index croissant)');
    process.exit(0);
  }
  console.error('SELFTEST-FAILED', { msOk, dotOk, spOk, rkOk, rk });
  process.exit(1);
}
