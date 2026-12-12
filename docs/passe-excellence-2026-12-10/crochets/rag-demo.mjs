#!/usr/bin/env node
/**
 * rag-demo.mjs — démo RAG 5 min : corpus chinois (高铁改签/退票) + recherche cosinus.
 *
 * Chaîne : Jing-Embed (POST /v1/embeddings, OpenAI-compatible, 127.0.0.1:8848)
 *          → cosinus calculé à la main (pas de bibliothèque) → top-N affiché.
 * Aucune dépendance : ESM pur, fetch natif (Node 18+). Même style que
 * scripts/bench.js (opt(), 'use strict', commentaires FR).
 *
 * Usage :
 *   node rag-demo.mjs "开车前三个小时改签要收多少钱？"     # requête en direct (serveur lancé)
 *   node rag-demo.mjs --selftest                          # ZÉRO réseau : vérifie les maths
 *   node rag-demo.mjs --corpus .\mon-corpus.json "…"      # corpus JSON externe
 *   node rag-demo.mjs --url http://127.0.0.1:8848/v1/embeddings --token A-REMPLACER "…"
 *   node rag-demo.mjs --top 5 --json "…"
 *
 * Le jeton (--token ou JINGEMBED_API_TOKEN) n'est nécessaire que si le serveur
 * tourne avec allow-remote=true (sinon laisser vide). Format du corpus JSON :
 *   [ {"id":"doc-01","title":"…","text":"…"}, … ]
 *
 * Corpus intégré : 10 règles simplifiées (12306) rédigées POUR LA DÉMO —
 * ce n'est PAS un texte juridique de référence. Vérifier toute règle réelle
 * sur 12306.cn avant de l'utiliser sérieusement.
 */
'use strict';

import fs from 'node:fs';

// ---------------------------------------------------------------- corpus par défaut
const DEFAULT_CORPUS = [
  { id: 'doc-01', title: '改签时间规则', text: '开车前48小时以上，可以改签预售期内的任意车次。开车前48小时以内，只能改签至票面乘车日期当日24时之前的其他车次。' },
  { id: 'doc-02', title: '改签费用', text: '同等票价车次之间改签不收取手续费。改签到更高票价车次需要补差价，改签到更低票价车次则退还差额。' },
  { id: 'doc-03', title: '退票手续费', text: '开车前8天以上退票不收费。开车前48小时以上但不足8天，收取票价的5%；开车前24小时至48小时，收取10%；开车前不足24小时，收取20%。' },
  { id: 'doc-04', title: '开车后改签与退票', text: '列车开车后，旅客仍可改签票面乘车日期当日24时之前的其他车次。开车后不能办理退票，但特殊情况下经站长同意可以例外处理。' },
  { id: 'doc-05', title: '退票渠道', text: '通过12306网站或App购买的车票，可以在线办理退票。已经换取纸质报销凭证的车票，需要到车站窗口办理退票。' },
  { id: 'doc-06', title: '改签次数', text: '一张车票只能办理一次改签。改签后的新车票不能再改签，但可以按照规定办理退票。' },
  { id: 'doc-07', title: '学生票', text: '学生票退票后，优惠次数会返还。改签学生票时，新车票仍须符合学生票优惠区间的要求。' },
  { id: 'doc-08', title: '重复购票', text: '同一乘车人、同一日期、同一车次，最多只能购买一张车票。开车前发现重复购票，可以免费退掉其中一张。' },
  { id: 'doc-09', title: '联程票', text: '因为前一段列车晚点导致无法换乘后续列车，可以免费办理后续联程车票的退票或改签。' },
  { id: 'doc-10', title: '跨境车票', text: '香港西九龙等跨境车票的退票改签规则与内地不同。跨境车票开车后不能办理退票，规则以车站公告为准。' },
];

// ---------------------------------------------------------------- maths : cosinus à la main
// Un vecteur = une liste de nombres (une flèche). Le cosinus mesure l'ANGLE entre
// deux flèches : 1 = même direction (même sens), 0 = sans rapport. Les vecteurs
// servis par Jing-Embed sont normalisés (longueur 1), le cosinus se lit donc
// presque comme un « % de proximité de sens » — presque, pas exactement.
function dot(a, b) {
  let s = 0;
  for (let i = 0; i < a.length; i++) s += a[i] * b[i];
  return s;
}

function norm(a) {
  return Math.sqrt(dot(a, a));
}

function cosine(a, b) {
  const d = norm(a) * norm(b);
  if (d === 0) return 0; // vecteur nul : pas d'angle défini — jamais NaN
  return dot(a, b) / d;
}

function rank(queryVec, docs) {
  return docs
    .map((doc, i) => ({ doc, i, score: cosine(queryVec, doc.vec) }))
    .sort((x, y) => y.score - x.score);
}

// ---------------------------------------------------------------- HTTP (zéro dépendance)
async function embed(texts, opts) {
  const body = JSON.stringify({ model: opts.model, input: texts });
  const headers = { 'content-type': 'application/json' };
  if (opts.token) headers.authorization = `Bearer ${opts.token}`;
  const t0 = process.hrtime.bigint();
  let res;
  try {
    res = await fetch(opts.url, {
      method: 'POST',
      headers,
      body,
      signal: AbortSignal.timeout(opts.timeoutMs),
    });
  } catch (e) {
    if (e.name === 'TimeoutError') {
      throw new Error(`délai dépassé (${opts.timeoutMs} ms) — serveur saturé ou injoignable`);
    }
    throw new Error(`impossible de joindre ${opts.url} — lancez jing-embed.exe d'abord (cause : ${e.cause?.code || e.name})`);
  }
  const ms = Math.round(Number(process.hrtime.bigint() - t0) / 1e6);
  if (!res.ok) {
    const text = await res.text().catch(() => '');
    throw new Error(`HTTP ${res.status} — ${text.slice(0, 200)}`);
  }
  const data = await res.json();
  if (!data.data || data.data.length !== texts.length) {
    throw new Error(`réponse inattendue : ${data.data ? data.data.length : 0} vecteur(s) pour ${texts.length} texte(s)`);
  }
  return { vectors: data.data.map((d) => d.embedding), ms, usage: data.usage };
}

// ---------------------------------------------------------------- selftest (ZÉRO réseau)
function selftest() {
  let failures = 0;
  const check = (label, ok, detail) => {
    console.log(`${ok ? 'PASS' : 'FAIL'}  ${label}${detail ? ` — ${detail}` : ''}`);
    if (!ok) failures++;
  };
  const approx = (x, y, eps) => Math.abs(x - y) < eps;

  console.log('rag-demo.mjs --selftest (aucune requête réseau)');

  // 1. vecteurs identiques → cos = 1
  check('cos(v, v) = 1', cosine([1, 2, 3], [1, 2, 3]) === 1);
  // 2. vecteurs perpendiculaires → cos = 0
  check('cos perpendiculaire = 0', cosine([1, 0], [0, 1]) === 0);
  // 3. angle à 45° → cos = 1/√2 ≈ 0.7071
  check('cos 45° ≈ 0.7071', approx(cosine([1, 0], [1, 1]), Math.SQRT1_2, 1e-12), cosine([1, 0], [1, 1]).toFixed(6));
  // 4. multiplier un vecteur ne change pas l'angle (invariance d'échelle)
  check('invariance d\'échelle', approx(cosine([2, 0], [2, 2]), Math.SQRT1_2, 1e-12));
  // 5. classement : [1,0] contre [[1,0],[0,1],[1,1]] → ordre attendu
  const q = [1, 0];
  const fake = [
    { id: 'a', title: 'même direction', text: '', vec: [1, 0] },
    { id: 'b', title: 'perpendiculaire', text: '', vec: [0, 1] },
    { id: 'c', title: '45°', text: '', vec: [1, 1] },
  ];
  const r = rank(q, fake);
  check('classement top-1 = même direction', r[0].doc.id === 'a', r[0].doc.id);
  check('classement dernier = perpendiculaire', r[2].doc.id === 'b', r[2].doc.id);
  check('scores décroissants', r[0].score >= r[1].score && r[1].score >= r[2].score);
  // 6. vecteur nul : jamais NaN, jamais Infinity
  const z = cosine([0, 0], [1, 0]);
  check('vecteur nul → 0 (pas NaN)', z === 0);
  // 7. corpus intégré bien formé (10 documents, textes non vides, 1024 attendus côté serveur)
  check('corpus intégré : 10 documents', DEFAULT_CORPUS.length === 10, `${DEFAULT_CORPUS.length} documents`);
  check('corpus intégré : textes non vides', DEFAULT_CORPUS.every((d) => d.id && d.title && d.text && d.text.length > 10));
  // 8. câblage du flux principal : vecteurs bruts + corpus → documents {…, vec} (non-régression)
  const rawVecs = [[1, 0], [0, 1]];
  const corpusSlice = DEFAULT_CORPUS.slice(0, 2);
  const wired = rank([1, 0], corpusSlice.map((d, i) => ({ ...d, vec: rawVecs[i] })));
  check('câblage flux principal : top-1 = doc-01', wired[0].doc.id === 'doc-01', wired[0].doc.id);

  console.log(failures === 0 ? '\nSELFTEST PASS — les maths du classement sont vérifiées.' : `\nSELFTEST FAIL — ${failures} vérification(s) en échec.`);
  process.exitCode = failures === 0 ? 0 : 1;
}

// ---------------------------------------------------------------- CLI
const args = process.argv.slice(2);
const opt = (name, def) => {
  const i = args.indexOf('--' + name);
  return i >= 0 && i + 1 < args.length ? args[i + 1] : def;
};

if (args.includes('--selftest')) {
  selftest();
} else {
  // Positionnels = la requête (les valeurs des options sont sautées explicitement —
  // pas d'heuristique fragile sur l'argument précédent).
  const VALUED = new Set(['--url', '--token', '--model', '--top', '--timeout', '--corpus']);
  const parts = [];
  for (let i = 0; i < args.length; i++) {
    const a = args[i];
    if (a.startsWith('--')) {
      if (VALUED.has(a)) i++;
      continue;
    }
    parts.push(a);
  }
  const query = parts.join(' ');
  if (!query) {
    console.error('Usage : node rag-demo.mjs "<requête>" [--corpus fichier.json] [--url …] [--token …] [--top N] [--json]');
    console.error('        node rag-demo.mjs --selftest');
    process.exit(1);
  }
  const opts = {
    url: opt('url', 'http://127.0.0.1:8848/v1/embeddings'),
    token: opt('token', process.env.JINGEMBED_API_TOKEN || ''),
    model: opt('model', 'bge-m3'),
    top: parseInt(opt('top', '3'), 10),
    timeoutMs: parseInt(opt('timeout', '60000'), 10),
  };
  const corpusPath = opt('corpus', '');
  let corpus = DEFAULT_CORPUS;
  if (corpusPath) {
    corpus = JSON.parse(fs.readFileSync(corpusPath, 'utf8'));
  }

  try {
    // UNE seule requête = un seul batch : le corpus + la requête vectorisés
    // ensemble (le serveur fusionne en une passe d'inférence — max 64 textes).
    const { vectors, ms, usage } = await embed(
      corpus.map((d) => d.text).concat([query]),
      opts
    );
    const docVecs = vectors.slice(0, corpus.length);
    const queryVec = vectors[corpus.length];
    // rank() attend les documents avec leur vecteur au premier niveau ({…, vec}).
    const ranked = rank(queryVec, corpus.map((d, i) => ({ ...d, vec: docVecs[i] })));

    console.log(`Jing-Embed RAG démo — ${corpus.length} documents + 1 requête vectorisés en un batch`);
    console.log(`${opts.url} → ${ms} ms (tokens : ${usage ? usage.total_tokens : '?'})\n`);
    console.log(`Requête : ${query}\n`);
    console.log(`Top ${opts.top} :`);
    const results = ranked.slice(0, opts.top).map((r, idx) => ({
      rank: idx + 1,
      score: Math.round(r.score * 10000) / 10000,
      id: r.doc.id,
      title: r.doc.title,
      text: r.doc.text,
    }));
    if (args.includes('--json')) {
      console.log(JSON.stringify({ query, results }, null, 2));
    } else {
      for (const r of results) {
        console.log(`  ${r.rank}. ${r.score.toFixed(4)}  ${r.id} ${r.title}`);
        console.log(`     ${r.text}`);
      }
    }
  } catch (e) {
    console.error(`ERREUR : ${e.message}`);
    process.exitCode = 1;
  }
}
