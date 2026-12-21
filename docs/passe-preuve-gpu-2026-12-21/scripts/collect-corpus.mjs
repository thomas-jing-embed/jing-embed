#!/usr/bin/env node
// collect-corpus.mjs — collecte les 60 vecteurs denses du corpus Jing-Embed (mode cpu OU cuda)
// pour la comparaison cosinus CPU<->GPU. Rédigé 2026-12-21 (dossier passe-preuve-gpu-2026-12-21).
// Statut : aucun résultat GPU à ce jour — script de campagne, exécution en attente de l'accord
// de dépense de Thomas.
//
// Pourquoi les 60 textes sont EMBARQUÉS ici : corpus-60.json est ignoré par git
// (.gitignore ligne « docs/passe-perfection-2026-12-08/data/ » — vérifié le 2026-12-21),
// donc absent du clone au tag v0.2.3. Les textes ci-dessous sont la copie verbatim du fichier
// docs/passe-perfection-2026-12-08/data/perf-comparatif/corpus/corpus-60.json (2026-12-08,
// 20 FR / 20 EN / 20 ZH, textes courts type RAG).
//
// Usage :
//   node scripts/collect-corpus.mjs --url http://127.0.0.1:8858/v1/embeddings \
//        --out corpus-cuda.json --engine jing-embed-v0.2.3-cuda
// Sortie : { generatedAt, engine, texts: [{lang, vector}] } — format attendu par
// docs/passe-excellence-2026-12-10/tei/compare-cos.mjs (présent au tag v0.2.3).
'use strict';
import fs from 'node:fs';

const opt = (name, def) => {
  const i = process.argv.indexOf('--' + name);
  return i >= 0 && i + 1 < process.argv.length ? process.argv[i + 1] : def;
};
const url = opt('url', 'http://127.0.0.1:8858/v1/embeddings');
const out = opt('out', 'corpus.json');
const engine = opt('engine', 'jing-embed-v0.2.3');

const FR = [
  "Le serveur d'embeddings calcule des vecteurs pour la recherche sémantique.",
  "Les modèles multilingues comprennent le français, l'anglais et le chinois.",
  "La troncature limite les textes à cinq cent douze jetons.",
  "Un seul binaire Java suffit pour démarrer le service.",
  "Le batching dynamique regroupe les requêtes concurrentes.",
  "La file d'attente protège le serveur contre les surcharges.",
  "Le jeton d'authentification sécurise l'accès au service.",
  "La précision int8 est proche de la précision fp32.",
  "Le modèle bge-m3 produit trois sorties différentes.",
  "Les vecteurs creux représentent l'importance des mots.",
  "Les vecteurs ColBERT encodent chaque jeton séparément.",
  "La latence médiane mesure la moitié des requêtes.",
  "Le débit en textes par seconde caractérise la capacité.",
  "La boucle fermée maintient un nombre fixe de requêtes en vol.",
  "La boucle ouverte émet à une cadence fixe indépendante des réponses.",
  "La mémoire vive du processus atteint quatre gigaoctets au pire cas.",
  "Le système d'exploitation Windows accueille tous les concurrents.",
  "La quantification réduit la taille du modèle de moitié.",
  "Le moteur ONNX Runtime exécute le réseau de neurones.",
  "La similarité cosinus compare deux vecteurs normalisés.",
];
const EN = [
  "The embedding server computes vectors for semantic search.",
  "Multilingual models understand French, English, and Chinese.",
  "Truncation limits texts to five hundred and twelve tokens.",
  "A single Java binary is enough to start the service.",
  "Dynamic batching groups concurrent requests together.",
  "The queue protects the server from overload.",
  "An authentication token secures access to the service.",
  "Int8 precision is close to fp32 precision.",
  "The bge-m3 model produces three different outputs.",
  "Sparse vectors represent the importance of each word.",
  "ColBERT vectors encode every token separately.",
  "Median latency covers half of the requests.",
  "Throughput in texts per second describes capacity.",
  "Closed loop keeps a fixed number of requests in flight.",
  "Open loop emits at a fixed rate independent of responses.",
  "The process memory reaches four gigabytes in the worst case.",
  "The Windows operating system hosts all the competitors.",
  "Quantization cuts the model size in half.",
  "The ONNX Runtime engine executes the neural network.",
  "Cosine similarity compares two normalized vectors.",
];
const ZH = [
  "嵌入服务器为语义搜索计算向量。",
  "多语言模型理解法语、英语和中文。",
  "截断将文本限制在五百一十二个标记以内。",
  "一个 Java 二进制文件就足以启动服务。",
  "动态批处理将并发请求合并在一起。",
  "队列保护服务器免于过载。",
  "身份验证令牌保护对服务的访问。",
  "int8 精度接近 fp32 精度。",
  "bge-m3 模型产生三种不同的输出。",
  "稀疏向量表示每个单词的重要性。",
  "ColBERT 向量分别编码每个标记。",
  "中位延迟覆盖一半的请求。",
  "每秒文本数的吞吐量描述容量。",
  "闭环保持固定数量的在途请求。",
  "开环以独立于响应的固定速率发射请求。",
  "最坏情况下进程内存达到四吉字节。",
  "Windows 操作系统承载所有竞争对手。",
  "量化将模型大小减少一半。",
  "ONNX Runtime 引擎执行神经网络。",
  "余弦相似度比较两个归一化向量。",
];
const texts = [
  ...FR.map((t) => ({ lang: 'fr', text: t })),
  ...EN.map((t) => ({ lang: 'en', text: t })),
  ...ZH.map((t) => ({ lang: 'zh', text: t })),
];

const outTexts = [];
let failed = 0;
for (let i = 0; i < texts.length; i++) {
  const t = texts[i];
  let vector = null;
  try {
    const res = await fetch(url, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ model: 'bge-m3', input: [t.text] }),
      signal: AbortSignal.timeout(120000),
    });
    if (!res.ok) throw new Error('HTTP ' + res.status);
    const data = await res.json();
    vector = data && data.data && data.data[0] ? data.data[0].embedding : null;
    if (!vector || !Array.isArray(vector)) throw new Error('pas de vecteur dense dans la réponse');
  } catch (e) {
    failed++;
    console.error(`\n[collect-corpus] texte ${i} (${t.lang}) échoué : ${e.cause?.code || e.name || e.message}`);
  }
  outTexts.push({ lang: t.lang, vector });
  process.stdout.write(`\r[collect-corpus] ${i + 1}/${texts.length} (${t.lang})`);
}
process.stdout.write('\n');
const report = { generatedAt: new Date().toISOString(), engine, compared: outTexts.length, texts: outTexts };
fs.writeFileSync(out, JSON.stringify(report, null, 2), 'utf8');
if (failed > 0) {
  console.error(`[collect-corpus] ${failed} texte(s) échoué(s) — ne PAS comparer un corpus incomplet (vecteur null).`);
  process.exit(1);
}
console.log(`[collect-corpus] ${report.compared} vecteurs écrits dans ${out}`);
