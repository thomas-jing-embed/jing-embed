#!/usr/bin/env node
/**
 * download-fp32.mjs — mission Champion 2026-12-19 : téléchargement streaming de l'export
 * fp32 3-têtes a-ivanovitch/bge-m3-onnx (HF, révision épinglée 4a0a20c5…) vers
 * .models/a-ivanovitch-bge-m3-onnx/. node fetch HTTPS (leçon du poste : node fetch fonctionne,
 * curl.exe/Invoke-WebRequest échouent). Vérifie taille ET SHA-256 contre les oids LFS
 * annoncés par l'API Hugging Face (consultée 2026-12-19). Aucune écriture hors .models/.
 * Usage : node download-fp32.mjs
 */
'use strict';
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';

const outDir = 'C:\\Users\\thoma\\Projets\\DeepSeekHarness\\AppliDeFolie\\.models\\a-ivanovitch-bge-m3-onnx';
const revision = '4a0a20c57a639a00cc7e548bfac9e72ecb71db35';
const files = [
  {
    name: 'model_fp32.onnx',
    sha256: '89b13c33b566603572de3a04cfe41bcbb7cc40cf4c14580793468a6f93ecbcfa',
    size: 3223763,
  },
  {
    name: 'model_fp32.onnx.data',
    sha256: 'a762ad876b8ce48e77e087a0de34ed0da964dc90a3880b74bd2c86169192e28d',
    size: 2271158272,
  },
];

async function download(file) {
  const url = `https://huggingface.co/a-ivanovitch/bge-m3-onnx/resolve/${revision}/${file.name}`;
  const dest = path.join(outDir, file.name);
  const tmp = dest + '.part';
  const t0 = Date.now();
  let res;
  try {
    res = await fetch(url, { redirect: 'follow' });
  } catch (e) {
    throw new Error(`fetch KO pour ${url} : ${e.message}`);
  }
  if (!res.ok || !res.body) {
    throw new Error(`HTTP ${res.status} pour ${url}`);
  }
  const hash = crypto.createHash('sha256');
  const ws = fs.createWriteStream(tmp);
  let received = 0;
  let lastLog = 0;
  try {
    for await (const chunk of res.body) {
      hash.update(chunk);
      received += chunk.length;
      if (!ws.write(chunk)) await new Promise((r) => ws.once('drain', r));
      if (received - lastLog >= 100 * 1024 * 1024) {
        const mb = (n) => (n / 1048576).toFixed(0);
        console.log(`${file.name}: ${mb(received)}/${mb(file.size)} Mo (${((Date.now() - t0) / 1000).toFixed(0)} s)`);
        lastLog = received;
      }
    }
  } catch (e) {
    ws.destroy();
    fs.rmSync(tmp, { force: true });
    throw e;
  }
  await new Promise((r) => ws.end(r));
  const digest = hash.digest('hex');
  if (received !== file.size) {
    fs.rmSync(tmp, { force: true });
    throw new Error(`${file.name}: taille reçue ${received} != attendue ${file.size}`);
  }
  if (digest !== file.sha256) {
    fs.rmSync(tmp, { force: true });
    throw new Error(`${file.name}: SHA-256 ${digest} != oid LFS attendu ${file.sha256}`);
  }
  fs.renameSync(tmp, dest);
  console.log(`${file.name}: OK — ${received} octets, sha256 ${digest}, ${((Date.now() - t0) / 1000).toFixed(0)} s`);
}

fs.mkdirSync(outDir, { recursive: true });
for (const f of files) {
  const dest = path.join(outDir, f.name);
  if (fs.existsSync(dest) && fs.statSync(dest).size === f.size) {
    const got = crypto.createHash('sha256').update(fs.readFileSync(dest)).digest('hex');
    if (got === f.sha256) {
      console.log(`${f.name}: déjà présent et SHA-256 vérifié — saut`);
      continue;
    }
    console.log(`${f.name}: présent mais SHA-256 divergent — re-téléchargement`);
  }
  await download(f);
}
console.log('DOWNLOAD-FP32-OK');
