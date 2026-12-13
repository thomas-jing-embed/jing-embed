# Jing-Embed v0.2.2 — 鲸维

One binary, native MCP, OpenAI-compatible endpoints — now with the three bge-m3 outputs
(dense / sparse / ColBERT) and honest truncation signalling.

## What changed since v0.2.1

- **Truncation is no longer silent** (`usage.truncated`). Long inputs are truncated to
  `jingembed.max-tokens` (default 512) and the response now carries
  `"usage": {"prompt_tokens": …, "total_tokens": …, "truncated": true}` — never again a
  silent truncation. This also fixed a latent bug: the DJL tokenizer's default
  `maxLength=512` truncation was disabled so the real length can be measured before the
  cut (proven: short input → `truncated: false`, 60× over-length input → `true`).
- **Sparse and ColBERT served on demand — `encoding_format`** (`float` | `sparse` |
  `multivector`), on the same OpenAI-compatible `POST /v1/embeddings`. `float` (default) is
  byte-identical to v0.2.x. `sparse` returns the bge-m3 lexical weights (ascending
  vocabulary-index → non-negative weight pairs, ≤ `jingembed.sparse.max-entries` per text —
  in practice ≤ 512 with the default `max-tokens`). `multivector` returns one L2-normalized
  1024-dim vector per real token (`tokens` = token count), batch capped at
  `jingembed.colbert.max-batch` (default 16, ≈ 32 MiB output arena per chunk — documented,
  not paginated).
- **Three new MCP tools** (Streamable HTTP `/mcp`): `embed_sparse`, `similarity_sparse`
  (sparse dot product — **unbounded score**, not a cosine), `rerank` (ColBERT MaxSim of a
  query against ≤ 20 documents, optional `top_k`). All three follow the same guards:
  length limits, explicit errors when the loaded model has no such head (never a silent
  dense fallback), `overloaded` + `retryAfterSeconds` under saturation.
- **Hybrid retrieval recipe shipped**: `scripts/hybrid.mjs` — zero-dependency Node script,
  RRF k=60 (dense + sparse) then optional ColBERT rerank; `--selftest` verifies the math
  offline with a hand-computed example.
- **China path proven locally** (2026-12-12, dated report in the repo): the fp32
  `BAAI/bge-m3` on the **ModelScope** mirror — pinned revision + 4 pinned SHA-256,
  fail-closed — downloads ~2.3 GB, loads and serves 1024-dim embeddings. Honest limits:
  measured **from France, not yet from a mainland network** (feedback welcome); the
  official fp32 export serves **dense only** (sparse/ColBERT need the int8 3-head export);
  on the reference machine fp32 ≈ 1.9 s per embedding and warmup ≈ 191 s — documented, not
  a bug.
- **Tests: 98/98 green** (was 85/85 in v0.2.1).

## Measured (unchanged from v0.2.1 — dates kept, nothing re-quoted without them)

Same-machine comparison, 3 scenarios × 3 reps, dated 2026-12-09 (Jing and others) and
2026-12-11 (TEI 1.10.1): Jing-Embed int8 remains the fastest of the 5 measured servers on
all three scenarios — S1 174-179 ms vs TEI 186-202 ms (≈ +7 %, the honest close gap), S2
7.4-7.9 texts/s vs TEI 4.1-4.9, S3 1.17 s vs TEI 6.8 s. Fairness reserves published with
the table (TEI = fp32 in Docker/WSL2, ~9.8 GiB RSS, ORT batch cap 8 vs our 64; days differ).
« Fastest in the world » is not claimed from one machine — external reproduction invited.

## Honest limits of this release

- **The sparse/ColBERT heads are served but their latency has never been measured**
  (p50/p99) — the v0.3 smoke run verified the output shapes, not the speed. Numbers will be
  published as soon as they are measured; no claim until then.
- **Hybrid quality is unmeasured**: the 26-group ZH benchmark protocol is ready, its verdicts
  still await human confirmation — « the hybrid beats dense » is not claimed.
- **ColBERT rerank is the most expensive single call** (worst case ≈ 20 × 512-token docs →
  seconds-scale, single-threaded MaxSim): capped at 20 documents by design; page larger
  candidate sets yourself.
- **ModelScope fp32 = dense only**: sparse/ColBERT in mainland China wait for a 3-head
  export hosted on ModelScope (see roadmap).
- No GPU numbers (CUDA build exists, not benchmarked).

## Artifacts

3 app-images (Windows x64, macOS arm64, Linux x64) + 3 fat-jars, each with a sibling
`.sha256` — 12 files, built by GitHub Actions on the `v0.2.2` tag.
