#!/usr/bin/env node
/**
 * banc23.mjs — mission Champion C6 (2026-12-19) : génère le banc « solidifié » à 23 groupes
 * depuis le banc-zh d'origine, en RETIRANT les paires non soldées par le protocole §6 :
 *   14 et 16 (non tranchées par Thomas, 2 tours) ; 24 (verdict 71 ≠ label 70).
 * Le fichier d'origine n'est PAS modifié (gel) — la sortie va dans data/ de la mission.
 * Usage : node banc23.mjs <banc-zh.json> <out.json>
 */
import fs from 'node:fs';

const src = process.argv[2];
const dst = process.argv[3];
if (!src || !dst) { console.error('usage: node banc23.mjs <banc-zh.json> <out.json>'); process.exit(2); }

const rows = JSON.parse(fs.readFileSync(src, 'utf8'));
const retires = new Set([14, 16, 24]);
const kept = rows.filter((r) => !retires.has(r.groupe));
const groupes = new Set(kept.map((r) => r.groupe));
const positifs = kept.filter((r) => r.label === 1).length;

fs.writeFileSync(dst, JSON.stringify(kept, null, 2), 'utf8');
console.log(`BANC23-OK : ${groupes.size} groupes, ${kept.length} lignes, ${positifs} positifs -> ${dst}`);
console.log('PAIRES RETIREES (protocole banc-zh §6.6) :');
console.log('  14 : non tranchée par Thomas (2 tours, « je ne sais pas »)');
console.log('  16 : non tranchée par Thomas (2 tours, « je ne sais pas »)');
console.log('  24 : verdict de Thomas = doc 71 (label 70 contesté)');
console.log(`SOURCE : ${src} (${rows.length} lignes, ${new Set(rows.map((r) => r.groupe)).size} groupes) — fichier d'origine NON modifié`);
