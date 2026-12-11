// tei-corpus.mjs — capture du corpus 60 textes (20 FR/20 EN/20 ZH) sur TEI, batch 1.
// Usage : node docs/passe-excellence-2026-12-10/tei/tei-corpus.mjs <url-embeddings> <corpus.json> <out.json>
// Aucune modification du code produit. Outil de campagne (passe Excellence 2026-12-10).
'use strict';
import fs from 'node:fs';

const [url, corpusPath, outPath] = process.argv.slice(2);
if (!url || !corpusPath || !outPath) {
  console.error('usage: node tei-corpus.mjs <url> <corpus-60.json> <out.json>');
  process.exit(1);
}
const corpus = JSON.parse(fs.readFileSync(corpusPath, 'utf8'));
const texts = [...corpus.fr, ...corpus.en, ...corpus.zh]; // ordre = 20 FR, 20 EN, 20 ZH

const out = { engine: 'TEI', generatedAt: new Date().toISOString(), url, totalTexts: texts.length, texts: [] };
for (const [i, text] of texts.entries()) {
  let lastErr = null;
  for (let attempt = 0; attempt < 3; attempt++) {
    try {
      const res = await fetch(url, {
        method: 'POST',
        headers: { 'content-type': 'application/json' },
        body: JSON.stringify({ input: [text] }),
      });
      if (!res.ok) throw new Error('HTTP ' + res.status);
      const data = await res.json();
      const embedding = data.data && data.data[0] && data.data[0].embedding;
      if (!Array.isArray(embedding) || embedding.length !== 1024) {
        throw new Error('dim inattendue: ' + (embedding && embedding.length));
      }
      out.texts.push({ lang: i < 20 ? 'fr' : i < 40 ? 'en' : 'zh', text, vector: embedding, tokens: data.usage?.prompt_tokens ?? null });
      lastErr = null;
      break;
    } catch (e) {
      lastErr = e.message || String(e);
      await new Promise((r) => setTimeout(r, 2000 * (attempt + 1)));
    }
  }
  if (lastErr) {
    out.texts.push({ lang: i < 20 ? 'fr' : i < 40 ? 'en' : 'zh', text, vector: null, tokens: null, error: lastErr });
  }
  if ((i + 1) % 20 === 0) console.error(`tei-corpus: ${i + 1}/${texts.length}`);
}
out.ok = out.texts.filter((t) => t.vector).length;
fs.writeFileSync(outPath, JSON.stringify(out, null, 2), 'utf8');
console.error(`tei-corpus: OK=${out.ok}/${out.totalTexts} -> ${outPath}`);
