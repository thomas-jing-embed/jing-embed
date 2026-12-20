// probe-onnx.mjs — mission Champion 2026-12-19 : inspecte les noms d'entrées/sorties d'un
// graphe ONNX (les chaînes ASCII du protobuf sont lisibles telles quelles, poids externes mis
// à part). Usage : node probe-onnx.mjs <chemin.onnx>
import fs from 'node:fs';

const p = process.argv[2];
if (!p) { console.error('usage: node probe-onnx.mjs <fichier.onnx>'); process.exit(2); }
const buf = fs.readFileSync(p);
const text = buf.toString('latin1');
const names = new Set();
for (const m of text.matchAll(/[A-Za-z_][A-Za-z0-9_.:/]{2,60}/g)) {
  const s = m[0];
  if (/vec|embed|hidden|sparse|colbert|dense|token|output|input|mask|ids/i.test(s)) names.add(s);
}
console.log('TAILLE ' + buf.length + ' octets');
console.log('NOMS DETECTES (entrees/sorties/ops candidats) :');
console.log([...names].sort().join('\n'));
