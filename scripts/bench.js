#!/usr/bin/env node
/**
 * bench.js — charge contre un serveur Jing-Embed (OpenAI /v1/embeddings).
 *
 * Usage : node scripts/bench.js [options]
 *   --url           http://127.0.0.1:8848/v1/embeddings   (défaut)
 *   --concurrency   requêtes simultanées EN BOUCLE FERMÉE (défaut 16)
 *   --requests      nombre total de requêtes (défaut 64)
 *   --batch         textes par requête (défaut 1)
 *   --timeout       timeout client en ms (défaut 70000 — aligné sur
 *                   jingembed.batching.wait-ms 60 s)
 *   --open-loop     cadence d'arrivée FIXE : un émetteur unique tire à intervalle
 *                   régulier, INDÉPENDANT des réponses (pas de famine d'émetteur) ;
 *                   la latence compte depuis l'instant d'envoi PRÉVU
 *   --rate          requêtes/s visées en open-loop (défaut 12)
 *   --warmup        requêtes de chauffe JETÉES avant la mesure (défaut 0)
 *   --warmup-sec    secondes écoulées jetées avant la mesure (défaut 0)
 *   --json          sortie JSON brute (pour scripts)
 *
 * Mesure (benchVersion 2) : latence APRÈS lecture du corps ; distribution de TOUTES
 * les tentatives (OK + 503 + timeouts) ET des OK seuls ; p50/p90/p95/p99/max ;
 * contexte (date ISO, node, hôte, commit git best-effort) ; dérive max d'émission ;
 * taux d'arrivée effectif en open-loop ; échantillons bruts exportés en --json.
 */
'use strict';

import fs from 'node:fs';
import os from 'node:os';

const args = process.argv.slice(2);
const opt = (name, def) => {
  const i = args.indexOf('--' + name);
  return i >= 0 && i + 1 < args.length ? args[i + 1] : def;
};
const url = opt('url', 'http://127.0.0.1:8848/v1/embeddings');
const concurrency = parseInt(opt('concurrency', '16'), 10);
const requests = parseInt(opt('requests', '64'), 10);
const batch = parseInt(opt('batch', '1'), 10);
const timeoutMs = parseInt(opt('timeout', '70000'), 10);
const openLoop = args.includes('--open-loop');
const rate = parseFloat(opt('rate', '12'));
const warmup = parseInt(opt('warmup', '0'), 10);
const warmupSec = parseFloat(opt('warmup-sec', '0'));
const asJson = args.includes('--json');

// Texte court représentatif d'une requête RAG (~29 tokens réels, mesurés via
// usage.prompt_tokens avec la révision épinglée).
const TEXT = 'Le modèle bge-m3 calcule des embeddings multilingues de haute qualité pour la recherche sémantique.';
const body = JSON.stringify({ model: 'bge-m3', input: new Array(batch).fill(TEXT) });

const statusCounts = new Map();
const startTime = process.hrtime.bigint();
const startMs = performance.now();
const latAll = []; // toutes les tentatives (OK + rejets + timeouts)
const latOk = [];  // réponses valides uniquement
const errors = [];
let next = 0;
let maxDriftMs = 0;

function record(i, ms, ok, scheduled) {
  const elapsedMs = Number(process.hrtime.bigint() - startTime) / 1e6;
  if (i < warmup || elapsedMs < warmupSec * 1000) {
    return; // chauffe JIT / rampe de remplissage : hors distribution
  }
  latAll.push(ms);
  if (ok) {
    latOk.push(ms);
  }
}

async function sendOne(i, scheduled) {
  const t0 = process.hrtime.bigint();
  let ok = false;
  try {
    const res = await fetch(url, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body,
      signal: AbortSignal.timeout(timeoutMs),
    });
    const key = res.status;
    statusCounts.set(key, (statusCounts.get(key) || 0) + 1);
    if (res.ok) {
      const data = await res.json();
      if (data.data && data.data.length === batch) {
        ok = true;
      } else {
        errors.push(`requête ${i} : ${data.data ? data.data.length : 0} vecteurs attendus ${batch}`);
      }
    } else {
      await res.text().catch(() => {});
      errors.push(`requête ${i} : HTTP ${res.status}`);
    }
  } catch (e) {
    errors.push(`requête ${i} : ${e.cause?.code || e.name || e.message}`);
  }
  // Latence APRÈS lecture du corps ; open-loop = depuis l'instant d'envoi PRÉVU.
  const ms = Number(process.hrtime.bigint() - (openLoop ? scheduled : t0)) / 1e6;
  record(i, ms, ok, scheduled);
}

// Émetteur open-loop : un seul timer tire à cadence fixe, SANS attendre les réponses
// (l'en-vol n'est plus plafonné par --concurrency — corrige la famine d'émetteur).
async function openLoopEmitter() {
  const pending = [];
  for (let i = 0; i < requests; i++) {
    const scheduled = startTime + BigInt(Math.round((i * 1000 / rate) * 1e6));
    const waitMs = Number(scheduled - process.hrtime.bigint()) / 1e6;
    if (waitMs > 0) {
      await new Promise((r) => setTimeout(r, waitMs));
    }
    const drift = Math.abs(Number(process.hrtime.bigint() - scheduled)) / 1e6;
    if (drift > maxDriftMs) {
      maxDriftMs = drift;
    }
    pending.push(sendOne(i, scheduled));
  }
  await Promise.all(pending);
}

async function closedLoopWorker() {
  while (true) {
    const i = next++;
    if (i >= requests) return;
    await sendOne(i, null);
  }
}

if (openLoop) {
  await openLoopEmitter();
} else {
  await Promise.all(new Array(concurrency).fill(0).map(() => closedLoopWorker()));
}
const totalMs = performance.now() - startMs;

const pct = (arr, p) => {
  if (arr.length === 0) return NaN;
  const idx = Math.min(arr.length - 1, Math.floor(arr.length * p / 100));
  return arr[idx];
};
const p99v = pct(latAll, 99);
const summarize = (arr) => {
  arr.sort((a, b) => a - b);
  const p = pct(arr, 99);
  return {
    min: arr.length ? arr[0] : null,
    p50: pct(arr, 50),
    p90: pct(arr, 90),
    p95: pct(arr, 95),
    p99: p,
    max: arr.length ? arr[arr.length - 1] : null,
    tailSamples: p === null || Number.isNaN(p) ? 0 : arr.filter((x) => x > p).length,
  };
};
let gitCommit = null;
try {
  // Lecture directe de .git (pas de spawn — sandbox-friendly) : HEAD puis ref pointée.
  const head = fs.readFileSync('.git/HEAD', 'utf8').trim();
  const ref = head.startsWith('ref: ') ? head.slice(5).trim() : head;
  gitCommit = fs.readFileSync('.git/' + ref, 'utf8').trim();
} catch {
  // hors repo ou sandbox : best-effort
}

const report = {
  benchVersion: 2,
  generatedAt: new Date().toISOString(),
  nodeVersion: process.version,
  hostname: os.hostname(),
  gitCommit,
  url,
  concurrency,
  requests,
  batch,
  openLoop,
  rate,
  warmup,
  warmupSec,
  timeoutMs,
  measuredAll: latAll.length,
  measuredOk: latOk.length,
  errors: errors.length,
  statusCounts: Object.fromEntries(statusCounts),
  maxDriftMs: Math.round(maxDriftMs * 100) / 100,
  // Fenêtre d'émission (1re → dernière émission prévue) : la cadence se contrôle par
  // maxDriftMs (dérive vs instants prévus), PAS par un « taux effectif » qui inclurait
  // le drain final des réponses (≈ 10 req/s affichés à R=12 sans aucune famine).
  emissionWindowS: openLoop ? ((requests - 1) * (1000 / rate)) / 1000 : null,
  latenciesAllMs: summarize(latAll),
  latenciesOkMs: summarize(latOk),
  goodputReqS: latOk.length / (totalMs / 1000),
  goodputTextsS: (latOk.length * batch) / (totalMs / 1000),
  totalTimeS: totalMs / 1000,
  latenciesRawAllMs: latAll,
  latenciesRawOkMs: latOk,
};

if (asJson) {
  console.log(JSON.stringify(report, null, 2));
} else {
  const f = (x) => (x == null || Number.isNaN(x) ? '-' : Math.round(x * 10) / 10);
  const mode = openLoop ? `open-loop ${rate} req/s` : 'boucle fermée';
  console.log(`Jing-Embed bench v2 — ${requests} requêtes × ${batch} texte(s), ${concurrency} en parallèle, ${mode}, warmup ${warmup} req / ${warmupSec} s`);
  console.log(`OK: ${latOk.length}/${requests}  erreurs: ${errors.length} ${statusCounts.size ? JSON.stringify(report.statusCounts) : ''}`);
  console.log(`Latence OK (ms): p50 ${f(report.latenciesOkMs.p50)} | p90 ${f(report.latenciesOkMs.p90)} | p95 ${f(report.latenciesOkMs.p95)} | p99 ${f(report.latenciesOkMs.p99)} | max ${f(report.latenciesOkMs.max)}`);
  console.log(`Latence toutes tentatives (ms): p50 ${f(report.latenciesAllMs.p50)} | p99 ${f(report.latenciesAllMs.p99)} | max ${f(report.latenciesAllMs.max)}`);
  console.log(`Goodput: ${f(report.goodputReqS)} req/s — ${f(report.goodputTextsS)} textes/s (durée ${f(report.totalTimeS)} s)`);
  if (openLoop) {
    console.log(`Fenêtre d'émission: ${f(report.emissionWindowS)} s (visée ${rate} req/s) — dérive d'émission max: ${f(report.maxDriftMs)} ms (cadence tenue si < 50 ms)`);
  }
  if (errors.length && !asJson) {
    const sample = errors.slice(0, 5);
    console.log('Erreurs (échantillon):');
    for (const e of sample) console.log('  ' + e);
  }
}
