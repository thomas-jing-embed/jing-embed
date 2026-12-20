#!/usr/bin/env node
/**
 * sonde-multivector.mjs — mission Champion 2026-12-19 : sonde de la sortie colbert servie
 * par le binaire v0.2.3 GELÉ (tag 53b3d9c). Vérifie sur le serveur réel :
 *   - champs servis (colbert, tokens) et cohérence longueur ;
 *   - normalisation L2 des vecteurs par token (norme ≈ 1 attendue, recette-hybride.md §1/§3) ;
 *   - présence de vecteurs de padding (tous zéros) dans la sortie ;
 *   - troncature silencieuse au plafond de tokens (mesuré : 511 int8 / 512 fp32, spec v03 Q8).
 * Aucune écriture hors du dossier campagne/data. Usage :
 *   node sonde-multivector.mjs --url http://127.0.0.1:8858 --json out.json
 */
'use strict';
import fs from 'node:fs';

const args = process.argv.slice(2);
const opt = (name, def) => {
  const i = args.indexOf('--' + name);
  return i >= 0 && i + 1 < args.length ? args[i + 1] : def;
};
const url = opt('url', 'http://127.0.0.1:8858').replace(/\/+$/, '');
const outJson = opt('json');

const samples = {
  s_court: '测试',
  s_requete: '买错日期的高铁票能改签吗？',
  s_long_3600: '年休假应当按照日工资收入计算。'.repeat(300),
};

async function main() {
  const healthRes = await fetch(url + '/v1/health');
  const health = { status: healthRes.status, body: await healthRes.text() };

  const texts = Object.values(samples);
  const res = await fetch(url + '/v1/embeddings', {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ input: texts, encoding_format: 'multivector' }),
  });
  const raw = await res.text();
  let parsed = null;
  try { parsed = JSON.parse(raw); } catch { parsed = null; }

  const report = {
    generatedAt: new Date().toISOString(),
    url,
    httpStatus: res.status,
    health,
    usage: parsed && parsed.usage ? parsed.usage : null,
    truncatedFlag: parsed && parsed.usage ? (parsed.usage.truncated ?? null) : null,
    items: [],
    parseError: parsed ? null : raw.slice(0, 300),
  };

  if (parsed && Array.isArray(parsed.data)) {
    for (const item of parsed.data) {
      const c = item.colbert ?? null;
      let norms = null;
      let zeros = null;
      if (Array.isArray(c) && c.length) {
        norms = c.map((v) => Math.sqrt(v.reduce((s, x) => s + x * x, 0)));
        zeros = c.filter((v) => v.every((x) => Math.abs(x) < 1e-9)).length;
      }
      report.items.push({
        index: item.index,
        tokensField: item.tokens ?? null,
        colbertLen: Array.isArray(c) ? c.length : null,
        dim: Array.isArray(c) && c[0] ? c[0].length : null,
        normMin: norms ? Math.round(Math.min(...norms) * 1e6) / 1e6 : null,
        normMax: norms ? Math.round(Math.max(...norms) * 1e6) / 1e6 : null,
        normMean: norms ? Math.round((norms.reduce((s, x) => s + x, 0) / norms.length) * 1e6) / 1e6 : null,
        normFirst: norms ? Math.round(norms[0] * 1e6) / 1e6 : null,
        normLast: norms ? Math.round(norms[norms.length - 1] * 1e6) / 1e6 : null,
        zeroVectors: zeros,
        paddingLeak: (c !== null && item.tokens != null && c.length !== item.tokens),
        // Troncature silencieuse : sortie plafonnée au max de tokens — mesuré 511 en int8 et
        // 512 en fp32 (deux valeurs = une troncature, le test porte donc sur >= 511 ; l'ancien
        // test exact ==512 la masquait en int8).
        truncated: (c !== null && c.length >= 511),
      });
    }
  }

  const json = JSON.stringify(report, null, 2);
  if (outJson) fs.writeFileSync(outJson, json, 'utf8');
  console.log(json);
  console.log('SONDE-OK (voir items)');
}

main().catch((e) => {
  console.error('SONDE-FAILED', e.message);
  process.exit(1);
});
