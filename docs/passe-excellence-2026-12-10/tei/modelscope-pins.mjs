// modelscope-pins.mjs — connectivité ModelScope + récupération des SHA-256 officiels
// des 4 fichiers du chemin Chine (BAAI/bge-m3, révision épinglée). Écrit pins.json.
// Usage : node modelscope-pins.mjs <out-dir>
'use strict';
import fs from 'node:fs';
import path from 'node:path';

const outDir = process.argv[2] || 'docs/passe-excellence-2026-12-10/data/china-test';
fs.mkdirSync(outDir, { recursive: true });
const REV = 'e44369c5623cc146f016da906583db4ee0e3488d';
const FILES = ['onnx/model.onnx', 'onnx/model.onnx_data', 'tokenizer.json', 'sentencepiece.bpe.model'];

// 1) Connectivité
try {
  const t0 = Date.now();
  const r = await fetch('https://modelscope.cn', { method: 'HEAD' });
  console.log(`connectivite modelscope.cn: HTTP ${r.status} en ${Date.now() - t0} ms`);
} catch (e) {
  console.log('connectivite modelscope.cn: ERREUR ' + (e.cause?.code || e.message));
  process.exit(1);
}

// 2) Liste des fichiers avec empreintes (API repo files)
const url = `https://modelscope.cn/api/v1/models/BAAI/bge-m3/repo/files?Revision=${REV}&Recursive=true`;
let pins = {};
try {
  const r = await fetch(url);
  const j = await r.json();
  const list = j?.Data?.Files || j?.Data?.files || [];
  for (const f of list) {
    const p = f.Path || f.path;
    if (FILES.includes(p)) {
      const sha = (f.Sha256 || f.sha256 || '').toLowerCase();
      if (sha) pins[p] = sha;
    }
  }
  fs.writeFileSync(path.join(outDir, 'pins.json'), JSON.stringify({ revision: REV, pins, fetchedAt: new Date().toISOString() }, null, 2));
  console.log('pins: ' + JSON.stringify(pins, null, 1));
} catch (e) {
  console.log('API repo files indisponible: ' + e.message + ' — pas de pins (test SANS verification SHA possible, a declarer)');
  fs.writeFileSync(path.join(outDir, 'pins.json'), JSON.stringify({ revision: REV, pins: {}, error: e.message }, null, 2));
}
