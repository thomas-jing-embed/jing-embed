#!/usr/bin/env node
/**
 * fetch-helper.mjs — recupère une URL et ecrit le corps brut dans un fichier.
 * Copie de l'outil eprouve (passe-qualite-hybride-2026-12/campagne/fetch-helper.mjs).
 * Usage : node fetch-helper.mjs <url> <out-file>
 */
'use strict';
import fs from 'node:fs';

const [url, out] = process.argv.slice(2);
if (!url || !out) {
  console.error('usage: node fetch-helper.mjs <url> <out-file>');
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
