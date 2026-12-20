#!/usr/bin/env node
/**
 * c3-dense.mjs — sanité dense sur l'export fp32 non renommé (campagne C3) : POST float
 * → 200 avec 1024 dims. Usage : node c3-dense.mjs <url> <out.json>
 */
import fs from 'node:fs';

const url = process.argv[2]?.replace(/\/+$/, '');
const out = process.argv[3];
const res = await fetch(url + '/v1/embeddings', {
  method: 'POST',
  headers: { 'content-type': 'application/json' },
  body: JSON.stringify({ input: ['测试'], encoding_format: 'float' }),
});
const body = await res.text();
if (out) fs.writeFileSync(out, body, 'utf8');
let dim = null;
try {
  const j = JSON.parse(body);
  dim = j.data?.[0]?.embedding?.length ?? null;
} catch { /* corps non JSON — laissé tel quel */ }
console.log(`HTTP ${res.status} dim=${dim}`);
if (res.status !== 200 || dim !== 1024) {
  console.error('C3-DENSE-KO', body.slice(0, 300));
  process.exit(3);
}
console.log('C3-DENSE-OK');
