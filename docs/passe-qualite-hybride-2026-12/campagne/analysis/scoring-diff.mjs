#!/usr/bin/env node
/**
 * scoring-diff.mjs — preuve différentielle C5 (2026-12-20) : compare les fonctions importées
 * de scripts/eval/scoring.mjs avec des RÉIMPLÉMENTATIONS INLINE des anciennes copies, sur des
 * entrées aléatoires déterministes (seed fixe). 0 écart attendu = la factorisation n'a rien
 * changé. Aucun serveur, aucun réseau.
 */
import { denseDot, maxSim, rankBy, sparseDot } from '../../../../scripts/eval/scoring.mjs';

// Anciennes copies inline (avant C5) — à garder IDENTIQUES aux originales.
function oldSparseDot(a, b) {
  let i = 0; let j = 0; let sum = 0;
  while (i < a.length && j < b.length) {
    if (a[i].index === b[j].index) { sum += a[i].value * b[j].value; i++; j++; }
    else if (a[i].index < b[j].index) { i++; }
    else { j++; }
  }
  return sum;
}
function oldDenseDot(a, b) {
  let s = 0;
  for (let k = 0; k < a.length; k++) s += a[k] * b[k];
  return s;
}
function oldMaxSim(q, d) {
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
function oldRankBy(scores) {
  const order = scores.map((s, i) => ({ i, s })).sort((x, y) => y.s - x.s || x.i - y.i);
  const ranks = new Array(scores.length);
  order.forEach((e, pos) => { ranks[e.i] = pos + 1; });
  return ranks;
}

// PRNG déterministe (mulberry32, seed fixe).
function rng(seed) {
  return () => {
    seed |= 0; seed = (seed + 0x6D2B79F5) | 0;
    let t = Math.imul(seed ^ (seed >>> 15), 1 | seed);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

const rand = rng(20261220);
const vec = (n) => Array.from({ length: n }, () => rand() * 2 - 1);
let checked = 0;

// dense : 500 paires aléatoires (dimensions variées, y compris 0)
for (let i = 0; i < 500; i++) {
  const n = Math.floor(rand() * 130);
  const a = vec(n);
  const b = vec(n);
  if (oldDenseDot(a, b) !== denseDot(a, b)) {
    console.error('DENSE-DIFF', i);
    process.exit(3);
  }
  checked++;
}

// sparse : 500 paires (index triés croissants, valeurs variées, doublons interdits)
for (let i = 0; i < 500; i++) {
  const mk = () => {
    const out = [];
    let idx = 0;
    const len = Math.floor(rand() * 40);
    for (let k = 0; k < len; k++) {
      idx += 1 + Math.floor(rand() * 30);
      out.push({ index: idx, value: rand() * 6 - 3 });
    }
    return out;
  };
  const a = mk();
  const b = mk();
  if (oldSparseDot(a, b) !== sparseDot(a, b)) {
    console.error('SPARSE-DIFF', i);
    process.exit(3);
  }
  checked++;
}

// maxSim : 500 paires requête/doc (longueurs variées, dim 1024 réduite à 16 pour la vitesse,
// valeurs positives/négatives, y compris vecteurs nuls)
for (let i = 0; i < 500; i++) {
  const qLen = Math.floor(rand() * 12);
  const dLen = Math.floor(rand() * 20);
  const dim = 1 + Math.floor(rand() * 16);
  const q = Array.from({ length: qLen }, () => vec(dim));
  const d = Array.from({ length: dLen }, () => vec(dim));
  if (rand() < 0.1) d.push(new Array(dim).fill(0)); // vecteur nul : cas réel (EOS int8)
  if (oldMaxSim(q, d) !== maxSim(q, d)) {
    console.error('MAXSIM-DIFF', i);
    process.exit(3);
  }
  checked++;
}

// rankBy : 500 listes (égalités fréquentes pour tester le départage par index croissant)
for (let i = 0; i < 500; i++) {
  const n = 1 + Math.floor(rand() * 12);
  const scores = Array.from({ length: n }, () => rand() < 0.4 ? 0.5 : Math.floor(rand() * 5) / 4);
  const a = oldRankBy(scores);
  const b = rankBy(scores);
  if (JSON.stringify(a) !== JSON.stringify(b)) {
    console.error('RANKBY-DIFF', i, a, b);
    process.exit(3);
  }
  checked++;
}

console.log(`SCORING-DIFF-OK : ${checked} comparaisons, 0 ecart`);
