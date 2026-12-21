#!/usr/bin/env node
/**
 * probe-trunc-tokens.mjs — mission Champion 2026-12-20 (agent mesure) : sondes F1 (usage.truncated
 * a travers l'API, float + multivector) et F2 (usage = vrais comptes de tokens ONNX, jamais un
 * comptage de mots). Les comptes attendus sont calcules par TokenCounts (meme lib DJL, meme
 * tokenizer.json que le serveur). Usage :
 *   node probe-trunc-tokens.mjs --url http://127.0.0.1:8858 --json out.json --label leg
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
const label = opt('label', 'leg');

// F1 : texte ~600 tokens (644 noSpecial / 646 withSpecial au tokenizer local, mesure TokenCounts)
const f1Text = '年休假应当按照日工资收入计算。'.repeat(300);
// F2 : longueurs connues au tokenizer (TokenCounts, tokenizer.json int8 local)
const t1 = 'a';                                        // 1 token (3 avec <s> </s>)
const t2 = Array(29).fill('a').join(' ');              // 29 tokens (31 avec specials)
const t3 = Array(512).fill('a').join(' ');             // 512 tokens (514 avec specials -> serveur: 512 + truncated)
const tW = 'pneumonoultramicroscopicsilicovolcanoconiosis'; // 1 MOT, 14 tokens (16 avec specials)

const expected = {
  f1: { noSpecial: 644, withSpecial: 646, serveurApresTroncature: 512 },
  t1: { noSpecial: 1, withSpecial: 3 },
  t2: { noSpecial: 29, withSpecial: 31 },
  t3: { noSpecial: 512, withSpecial: 514, serveurApresTroncature: 512 },
  tW: { noSpecial: 14, withSpecial: 16 },
};

async function postEmbeddings(body) {
  const res = await fetch(url + '/v1/embeddings', {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify(body),
  });
  const text = await res.text();
  let parsed = null;
  try { parsed = JSON.parse(text); } catch { /* non-JSON */ }
  return { status: res.status, parsed, raw: text.slice(0, 500) };
}

const report = { generatedAt: new Date().toISOString(), label, url, expected };

// --- F1 float ---
const rF1f = await postEmbeddings({ input: [f1Text], encoding_format: 'float' });
report.f1_float = {
  status: rF1f.status,
  usage: rF1f.parsed && rF1f.parsed.usage ? rF1f.parsed.usage : null,
  dim: rF1f.parsed && rF1f.parsed.data && rF1f.parsed.data[0] ? (rF1f.parsed.data[0].embedding || []).length : null,
  model: rF1f.parsed ? rF1f.parsed.model : null,
  raw: rF1f.raw,
};

// --- F1 multivector ---
const rF1mv = await postEmbeddings({ input: [f1Text], encoding_format: 'multivector' });
const mv0 = rF1mv.parsed && rF1mv.parsed.data ? rF1mv.parsed.data[0] : null;
const colbert = mv0 && Array.isArray(mv0.colbert) ? mv0.colbert : null;
report.f1_multivector = {
  status: rF1mv.status,
  usage: rF1mv.parsed && rF1mv.parsed.usage ? rF1mv.parsed.usage : null,
  colbertLen: colbert ? colbert.length : null,
  tokensField: mv0 ? mv0.tokens : null,
  zeroVectors: colbert ? colbert.filter((v) => v.every((x) => Math.abs(x) < 1e-9)).length : null,
  zeroVectorPositions: colbert ? colbert.map((v, i) => (v.every((x) => Math.abs(x) < 1e-9) ? i : null)).filter((i) => i !== null) : null,
  raw: rF1mv.raw,
};

// --- F2 : un texte par appel (usage par texte) ---
report.f2 = [];
for (const [key, text] of [['t1', t1], ['t2', t2], ['t3', t3], ['tW', tW]]) {
  const r = await postEmbeddings({ input: [text], encoding_format: 'float' });
  report.f2.push({
    key,
    status: r.status,
    usage: r.parsed && r.parsed.usage ? r.parsed.usage : null,
    wordCount: text.split(/\s+/).filter(Boolean).length,
    charCount: text.length,
    raw: r.raw,
  });
}

// --- Checks ---
const u = (r) => (r && r.usage ? r.usage : null);
const uf = u(report.f1_float);
const umv = u(report.f1_multivector);
const f2 = report.f2;
const f2by = Object.fromEntries(f2.map((x) => [x.key, x]));
report.checks = {
  f1_float_200: rF1f.status === 200,
  f1_truncated_true: uf && uf.truncated === true,
  f1_prompt_eq_total: uf && uf.prompt_tokens === uf.total_tokens,
  f1_prompt_le_512: uf && uf.prompt_tokens <= 512,
  f1_prompt_expected_512: uf && uf.prompt_tokens === 512,
  f1_mv_200: rF1mv.status === 200,
  f1_mv_truncated_true: umv && umv.truncated === true,
  f1_mv_usage_eq_float_usage: umv && uf && umv.prompt_tokens === uf.prompt_tokens,
  f2_t1_prompt: f2by.t1 && f2by.t1.usage ? f2by.t1.usage.prompt_tokens : null,
  f2_t1_expected: 3,
  f2_t2_prompt: f2by.t2 && f2by.t2.usage ? f2by.t2.usage.prompt_tokens : null,
  f2_t2_expected: 31,
  f2_t3_prompt: f2by.t3 && f2by.t3.usage ? f2by.t3.usage.prompt_tokens : null,
  f2_t3_expected: 512,
  f2_t3_truncated: f2by.t3 && f2by.t3.usage ? f2by.t3.usage.truncated : null,
  f2_tW_prompt: f2by.tW && f2by.tW.usage ? f2by.tW.usage.prompt_tokens : null,
  f2_tW_expected: 16,
  f2_tW_not_word_count: f2by.tW && f2by.tW.usage ? (f2by.tW.usage.prompt_tokens !== 1) : null,
};

const json = JSON.stringify(report, null, 2);
if (outJson) fs.writeFileSync(outJson, json, 'utf8');
console.log(json);
console.log('PROBE-TRUNC-TOKENS-OK');
