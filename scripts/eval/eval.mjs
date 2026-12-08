#!/usr/bin/env node
/**
 * eval.mjs — banc d'évaluation de similarité sémantique.
 * Lit un JSON de paires [{id, label, a, b}] (label : 1 = équivalentes,
 * 0.5 = liées mais différentes), envoie tous les textes en UN lot au serveur
 * Jing-Embed local et confronte les scores cosinus aux jugements humains.
 *
 * Usage : node scripts/eval/eval.mjs [chemin.json] [--url http://127.0.0.1:8848]
 */
import fs from 'fs';

const args = process.argv.slice(2);
const file = args.find(a => !a.startsWith('--')) || 'scripts/eval/benchmark-similarite-v1.json';
const urlIdx = args.indexOf('--url');
const base = (urlIdx >= 0 ? args[urlIdx + 1] : 'http://127.0.0.1:8848') + '/v1/embeddings';

const pairs = JSON.parse(fs.readFileSync(file, 'utf8'));

function cos(a, b) {
  let dot = 0, na = 0, nb = 0;
  for (let i = 0; i < a.length; i++) { dot += a[i] * b[i]; na += a[i] * a[i]; nb += b[i] * b[i]; }
  return dot / (Math.sqrt(na) * Math.sqrt(nb));
}

const texts = pairs.flatMap(p => [p.a, p.b]);
// Le serveur borne les lots (jingembed.max-batch, défaut 64 textes) :
// on découpe en paquets et on recolle les vecteurs dans l'ordre.
const CHUNK = 60;
const vectors = new Array(texts.length);
let modelName = '?';
for (let from = 0; from < texts.length; from += CHUNK) {
  const slice = texts.slice(from, from + CHUNK);
  const res = await fetch(base, {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ input: slice }),
  });
  if (!res.ok) {
    console.error("Serveur indisponible ou erreur : HTTP " + res.status + " — lance-le d'abord (java -jar target/quarkus-app/quarkus-run.jar).");
    process.exit(1);
  }
  const data = await res.json();
  if (!data.data || data.data.length !== slice.length) {
    console.error('Réponse inattendue du serveur.');
    process.exit(1);
  }
  modelName = data.model;
  for (let i = 0; i < slice.length; i++) {
    vectors[from + i] = data.data[i].embedding;
  }
}

const rows = pairs.map((p, i) => ({
  id: p.id,
  label: p.label,
  score: cos(vectors[2 * i], vectors[2 * i + 1]),
  a: p.a,
  b: p.b,
  note: p.note || '',
}));

const eq = rows.filter(r => r.label === 1);
const linked = rows.filter(r => r.label === 0.5);
const avg = xs => xs.reduce((s, r) => s + r.score, 0) / xs.length;

console.log(`Banc « ${file} » — ${rows.length} paires, modèle ${modelName}`);
console.log('');
console.log(' id | label | score | a => b');
console.log('----|-------|-------|------------------------------------------');
for (const r of rows.slice().sort((x, y) => y.score - x.score)) {
  const verdict = r.label === 1 ? (r.score >= 0.60 ? 'OK ' : 'FAIBLE') : (r.score <= 0.85 ? 'OK ' : 'TROP PROCHE');
  console.log(` ${String(r.id).padStart(2)} |  ${r.label}  | ${r.score.toFixed(3)} | ${verdict}  ${r.a.slice(0, 40)} => ${r.b.slice(0, 40)}`);
}
console.log('');
console.log(`Score moyen paires équivalentes (label 1) : ${eq.length ? avg(eq).toFixed(3) : '—'}  (n=${eq.length})`);
if (eq.length > 0 && linked.length > 0) {
  console.log(`Score moyen paires liées-différentes (0.5) : ${avg(linked).toFixed(3)}  (n=${linked.length})`);
  console.log(`Écart de séparation des deux groupes   : ${(avg(eq) - avg(linked)).toFixed(3)} (positif = le modèle distingue bien)`);
  const worstEq = eq.reduce((m, r) => (r.score < m.score ? r : m), eq[0]);
  const worstLinked = linked.reduce((m, r) => (r.score > m.score ? r : m), linked[0]);
  console.log(`Chevauchement : pire équivalence ${worstEq.id} (${worstEq.score.toFixed(3)}) vs paire liée la plus proche ${worstLinked.id} (${worstLinked.score.toFixed(3)})`);
} else {
  const group = eq.length ? eq : linked;
  console.log(`Score moyen du groupe (${group === eq ? '1' : '0.5'}) : ${avg(group).toFixed(3)}  (n=${group.length})`);
  console.log('Banc à un seul groupe : pas d\'écart de séparation calculable.');
}
