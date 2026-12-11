// introspection-model.mjs — télécharge le modèle int8 épinglé et imprime ses sorties.
// Usage (APRÈS la fin de toute campagne — un seul serveur à la fois) :
//   node docs/passe-excellence-2026-12-10/tei/introspection-model.mjs <dir-destination>
// Téléchargement : node fetch (TLS Node, fonctionne sous sandbox — schannel/curl bloqués).
'use strict';
import fs from 'node:fs';
import path from 'node:path';

const destDir = process.argv[2] || 'docs/passe-excellence-2026-12-10/data/introspection';
const files = [
  { name: 'model_quantized.onnx', sha256: '16de7ea1146ca427e13938ec3e9abfdcaff0e6ac76434cd693ac35d761250bcb' },
  { name: 'tokenizer.json', sha256: '249df0778f236f6ece390de0de746838ef25b9d6954b68c2ee71249e0a9d8fd4' },
  { name: 'sentencepiece.bpe.model', sha256: 'cfc8146abe2a0488e9e2a0c56de7952f7c11ab059eca145a0a727afce0db2865' },
];
const base = 'https://huggingface.co/gpahal/bge-m3-onnx-int8/resolve/2b34e84df040034d4b9eabb62383a87c18955822';
const { createHash } = await import('node:crypto');

fs.mkdirSync(destDir, { recursive: true });
for (const f of files) {
  const dest = path.join(destDir, f.name);
  if (fs.existsSync(dest)) {
    const h = createHash('sha256').update(fs.readFileSync(dest)).digest('hex');
    if (h === f.sha256) {
      console.log(`${f.name} déjà présent (SHA-256 OK)`);
      continue;
    }
    console.log(`${f.name} présent mais SHA-256 incorrect — re-téléchargement`);
  }
  console.log(`téléchargement ${f.name} ...`);
  const res = await fetch(`${base}/${f.name}`);
  if (!res.ok) throw new Error(`HTTP ${res.status} pour ${f.name}`);
  const buf = Buffer.from(await res.arrayBuffer());
  const h = createHash('sha256').update(buf).digest('hex');
  if (h !== f.sha256) throw new Error(`SHA-256 KO pour ${f.name} : ${h}`);
  fs.writeFileSync(dest, buf);
  console.log(`${f.name} OK (${buf.length} o, SHA-256 vérifié)`);
}
console.log(`Fichiers prêts sous ${destDir}`);
