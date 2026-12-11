// probe-tei.mjs — sonde /v1/embeddings de TEI et imprime statut + corps du 404.
'use strict';
const url = process.argv[2] || 'http://127.0.0.1:8090/v1/embeddings';
try {
  const res = await fetch(url, {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ input: ['smoke test'] }),
  });
  const text = await res.text();
  console.log(`node-fetch -> ${res.status} : ${text.slice(0, 300)}`);
} catch (e) {
  console.log('node-fetch erreur: ' + (e.message || e));
}
