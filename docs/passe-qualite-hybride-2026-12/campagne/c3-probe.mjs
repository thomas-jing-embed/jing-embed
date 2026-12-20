#!/usr/bin/env node
/**
 * c3-probe.mjs — mission Champion C3 (2026-12-19) : vérifie le nouveau message 400
 * « tête absente » sur un modèle qui n'expose PAS les noms dense_vecs/sparse_vecs/colbert_vecs
 * (export a-ivanovitch NON renommé : sorties dense/sparse/colbert → seule la tête DENSE est
 * reconnue). Attend le 400 avec « model outputs » listant les sorties réelles du graphe.
 * Usage : node c3-probe.mjs --url http://127.0.0.1:8858
 */
'use strict';

const args = process.argv.slice(2);
const opt = (name, def) => {
  const i = args.indexOf('--' + name);
  return i >= 0 && i + 1 < args.length ? args[i + 1] : def;
};
const url = opt('url', 'http://127.0.0.1:8858').replace(/\/+$/, '');

let ok = true;
for (const format of ['sparse', 'multivector']) {
  const res = await fetch(url + '/v1/embeddings', {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ input: ['测试'], encoding_format: format }),
  });
  const body = await res.text();
  console.log(`format=${format} HTTP ${res.status}`);
  console.log(body.slice(0, 400));
  const expected = res.status === 400
    && body.includes('model outputs')
    && body.includes('dense')
    && (format === 'sparse' ? body.includes('sparse') : body.includes('colbert'));
  if (!expected) {
    console.error(`C3-KO: message inattendu pour ${format}`);
    ok = false;
  }
}
console.log(ok ? 'C3-OK: le 400 liste les sorties reelles du graphe' : 'C3-KO');
process.exit(ok ? 0 : 3);
