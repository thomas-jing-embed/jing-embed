#!/usr/bin/env node
/**
 * t17-fetch.mjs — récupère une URL et écrit le corps brut dans un fichier.
 * Usage : node t17-fetch.mjs <url> <out-file>
 */
'use strict';
import fs from 'node:fs';

const [url, out] = process.argv.slice(2);
if (!url || !out) {
  console.error('usage: node t17-fetch.mjs <url> <out-file>');
  process.exit(2);
}
try {
  const res = await fetch(url, { signal: AbortSignal.timeout(20000) });
  const text = await res.text();
  fs.writeFileSync(out, text);
  console.log('HTTP ' + res.status + ' bytes=' + Buffer.byteLength(text));
  process.exitCode = res.ok ? 0 : 1;
} catch (e) {
  console.error('FETCH-ERROR ' + (e && e.message ? e.message : e));
  process.exitCode = 1;
}
