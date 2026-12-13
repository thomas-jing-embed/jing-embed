<!-- Release body v0.2.2 — EN then ZH (details). Facts dated 2026-12-13. -->

# Jing-Embed v0.2.2 — 鲸维

One binary, native MCP, OpenAI-compatible endpoints — now with the three bge-m3 outputs
(dense / sparse / ColBERT) and honest truncation signalling.

## What changed since v0.2.1

- **Truncation is no longer silent** (`usage.truncated`). Long inputs are truncated to
  `jingembed.max-tokens` (default 512) and the response now carries
  `"usage": {"prompt_tokens": …, "total_tokens": …, "truncated": true}` — never again a
  silent truncation. This also fixed a latent bug: the DJL tokenizer's default
  `maxLength=512` truncation was disabled so the real length can be measured before the
  cut (proven on the shipped artifact, 2026-12-13: short input → `truncated: false`,
  4 000-character input → `true`).
- **Sparse and ColBERT served on demand — `encoding_format`** (`float` | `sparse` |
  `multivector`), on the same OpenAI-compatible `POST /v1/embeddings`. `float` (default) is
  byte-identical to v0.2.x. `sparse` returns the bge-m3 lexical weights (ascending
  vocabulary-index → non-negative weight pairs; 42 entries measured on a 512-token text —
  the 2 048-entry cap never binds at the default `max-tokens`). `multivector` returns one
  L2-normalized 1024-dim vector per real token (`tokens` = token count), batch capped at
  `jingembed.colbert.max-batch` (default 16 — accepted at 16, rejected with HTTP 400 at 17,
  both measured on the shipped artifact).
- **Three new MCP tools** (Streamable HTTP `/mcp`): `embed_sparse`, `similarity_sparse`
  (sparse dot product — **unbounded score**, not a cosine), `rerank` (ColBERT MaxSim of a
  query against ≤ 20 documents, optional `top_k`). All three follow the same guards:
  length limits, explicit errors when the loaded model has no such head (never a silent
  dense fallback), `overloaded` + `retryAfterSeconds` under saturation. **All five MCP
  tools were smoke-tested on the shipped artifact on 2026-12-13 — 14/14 checks**
  (`embed`, `similarity`, `embed_sparse`, `similarity_sparse`, `rerank`).
- **Hybrid retrieval recipe shipped**: `scripts/hybrid.mjs` — zero-dependency Node script,
  RRF k=60 (dense + sparse) then optional ColBERT rerank; `--selftest` verifies the math
  offline with a hand-computed example.
- **China path proven locally** (2026-12-12, dated report in the repo): the fp32
  `BAAI/bge-m3` on the **ModelScope** mirror — pinned revision + 4 pinned SHA-256,
  fail-closed — downloads ~2.3 GB, loads and serves 1024-dim embeddings. Honest limits:
  measured **from France, not yet from a mainland network**; the official fp32 export
  serves **dense only** (sparse/ColBERT need the int8 3-head export); on the reference
  machine fp32 ≈ 1.9 s per embedding and warmup ≈ 191 s — documented, not a bug.
- **Tests: 98/98 green** (was 85/85 in v0.2.1). Verified again on the tagged commit
  (`2febb54`) by CI run 49038366576 (build-test) and locally before/after tagging.

## Measured on 2026-12-13 (this release, same machine, port 8858)

Reference machine: AMD Ryzen 5 7520U (4C/8T, AVX2), 16 GB RAM, Windows, JDK 25; the
shipped `quarkus-app` artifact with the shipped JVM flags; instrument `scripts/bench.js` v2
(unchanged), warmup 50, 3 repetitions, open-loop emission drift ≤ 50 ms enforced.

| Scenario (v0.2.2) | p50 | p99 | Result |
|---|---|---|---|
| S1 open-loop 3 req/s ×120 | **133.7 / 135.8 / 153.9 ms** | 206.5 / 232.4 / 367.6 ms | 120/120 OK ×3 |
| S2 closed-loop 16c ×512 | **1751.6 / 1795.5 / 1828.6 ms** | 2279.0 / 2541.0 / 2841.2 ms | 512/512 OK ×3 — **8.80-8.83 texts/s** |
| S3 open-loop 6 req/s ×180 | **157.9 / 174.8 / 186.3 ms** | 454.5 / 555.1 / 825.4 ms | 180/180 OK ×3 |

- **New heads, first latency/payload measurement** (p50/p99, 3 reps × 120 requests,
  warmup 50, for 29-token texts; 30 requests sequential for 512-token texts because a
  64×512 batch is rejected by the 60 s wait budget — see limits):

| Head | short text p50 / p99 | 512-token text p50 / p99 | JSON payload |
|---|---|---|---|
| `sparse` | **134.9-137.9 / 222.3-270.0 ms** | **2249.7-2265.0 / 2889.5-3322.5 ms** | 1 001 B / 1 590 B |
| `multivector` (ColBERT) | **141.1-147.3 / 254.0-283.9 ms** | **2476.9-2867.7 / 2832.8-4036.3 ms** | 356 027 B / 6 483 281 B |

- **Cold start** (9 starts, shipped artifact): **126-147 s** from launch to `/v1/health`
  (model integrity verification + ONNX session init on this machine) — budget it.
- **Memory** (WorkingSet, after model load, prewarm done): 4.40-4.55 GB; private commit
  8.69-8.70 GB. The 1.24 GB figure quoted in earlier internal notes is **not reproduced**
  with this artifact on this machine; accounting is under investigation, do not quote
  either number as final.

## Cross-engine comparison (dated — no re-quotation without its date)

The 5-engine table remains **2026-12-09 for Jing and the CPU baselines, 2026-12-11 for
TEI 1.10.1**: Jing int8 S1 174-179 ms vs TEI 186-202 ms (≈ +7 %, honest close gap), S2
7.4-7.9 vs 4.1-4.9 texts/s, S3 1.17 s vs 6.8 s. Fairness reserves published with the
table (TEI = fp32 in Docker/WSL2, ~9.8 GiB RSS, ORT batch cap 8 vs our 64; dates differ).
The v0.2.2 re-measure above (S1 133.7-153.9 ms, S2 8.80-8.83 texts/s, S3 157.9-186.3 ms)
is a **different artifact and JVM-launch profile** than the 2026-12-09 cells, so it is not
substituted into that 5-engine table. It is now paired with a **same-day TEI 1.10.1 cell**
(both re-measured on 2026-12-13, same machine and `bench.js` v2 protocol, 3 reps, warmup 50,
0 rejected):

| 2026-12-13 | S1 p50 | S2 throughput | S3 p50 (worst pass) |
|---|---|---|---|
| **Jing-Embed v0.2.2 int8** | **133.7-153.9 ms** | **8.80-8.83 texts/s** | **157.9-186.3 ms** |
| TEI 1.10.1 fp32 (CPU Docker) | 197.9-225.3 ms | 4.08-4.42 texts/s | 6,078-7,578 ms |

Residual reserve: the two campaigns ran ~14 h apart on the same calendar day (Jing night,
TEI afternoon), so time-of-day load still differs; TEI's CPU ORT backend still caps the
hardware batch at 8 sequences. « Fastest in the world » is still not claimed from one
machine — raw JSONs are in the repo under
`docs/passe-nuit-excellence-2026-12-13/flash/data/{dense-quarkus-app,tei}/`.

## Honest limits of this release

- **Hybrid quality is unmeasured**: the 26-group ZH benchmark protocol is ready, its
  verdicts still await human confirmation — « the hybrid beats dense » is not claimed.
- **ColBERT rerank is the most expensive single call**: measured 2.5-2.9 s and 6.5 MB of
  JSON for one 512-token document; the MCP rerank is capped at 20 documents by design.
  Page larger candidate sets yourself.
- **Long-document batching hits the wait budget**: 64 × 512-token texts in one sparse
  request exceeds the 60 s `wait-ms` → HTTP 503 `wait_timeout` (measured 2026-12-13,
  60.1 s, Retry-After 15). Effective batch size for long documents is smaller than
  `max-batch`; this is a documented throughput/latency trade-off, not a silent drop.
- **ModelScope fp32 = dense only**: sparse/ColBERT in mainland China wait for a 3-head
  export hosted on ModelScope.
- No GPU numbers (CUDA build exists, not benchmarked).

## Artifacts

3 app-images (Windows x64, macOS arm64, Linux x64) + 3 fat-jars, each with a sibling
`.sha256` — **12 files**, built by GitHub Actions on the `v0.2.2` tag (run 49038366576;
the macOS leg was re-run once after a runner cancellation — the documented
`fail-fast:false` trap — and all 12 assets are present).

<details>
<summary>中文发布说明</summary>

# Jing-Embed v0.2.2 — 鲸维

一个二进制、原生 MCP、OpenAI 兼容接口——本次发布补上 bge-m3 的三种输出（稠密 / 稀疏 /
ColBERT）与诚实的截断标记。

## 相比 v0.2.1 的变化

- **截断不再静默**（`usage.truncated`）。超长输入按 `jingembed.max-tokens`（默认 512）截断，
  响应现在携带 `"usage": {"prompt_tokens": …, "total_tokens": …, "truncated": true}`——
  绝不再静默截断。同时修复了一个潜在缺陷：关闭了 DJL 分词器默认的 `maxLength=512` 截断。
  已在发布产物上验证（2026-12-13）：短输入 → `truncated: false`；4000 字符输入 → `true`。
- **按需提供稀疏与 ColBERT 输出——`encoding_format`**（`float` | `sparse` | `multivector`），
  沿用同一个 OpenAI 兼容的 `POST /v1/embeddings`。`float`（默认）与 v0.2.x 一致。
  `sparse` 返回 bge-m3 词法权重（词表索引升序 → 非负权重；512 token 文本实测 42 条，
  2048 上限在默认 `max-tokens` 下永不触发）。`multivector` 为每个真实 token 返回一个
  L2 归一化的 1024 维向量（`tokens` = token 数），批量上限为
  `jingembed.colbert.max-batch`（默认 16——实测 16 通过、17 返回 HTTP 400）。
- **三个新的 MCP 工具**（Streamable HTTP `/mcp`）：`embed_sparse`、`similarity_sparse`
  （稀疏点积——**得分无上界**，不是余弦）、`rerank`（对 ≤ 20 篇文档做 ColBERT MaxSim 重排）。
- **随仓库提供混合检索配方**：`scripts/hybrid.mjs`（RRF k=60 + 可选 ColBERT 重排）。
- **中国路径已在本地验证**（2026-12-12）：ModelScope 镜像上的 fp32 `BAAI/bge-m3`——
  固定 revision + 4 个固定 SHA-256、校验失败即拒绝启动——下载约 2.3 GB 并返回 1024 维向量。
  诚实说明：测量**来自法国，尚未在中国大陆网络实测**；官方 fp32 导出**仅含稠密输出**；
  参考机器上 fp32 约 1.9 秒/条嵌入、预热约 191 秒——已如实记录，并非缺陷。
- **测试：98/98 通过**（v0.2.1 时为 85/85）。

## 2026-12-13 实测（本发布，同一台机器，端口 8858）

| 场景（v0.2.2） | p50 | p99 | 结果 |
|---|---|---|---|
| S1 开环 3 req/s ×120 | **133.7 / 135.8 / 153.9 ms** | 206.5 / 232.4 / 367.6 ms | 120/120 通过 ×3 |
| S2 闭环 16 并发 ×512 | **1751.6 / 1795.5 / 1828.6 ms** | 2279.0 / 2541.0 / 2841.2 ms | 512/512 通过 ×3——**8.80-8.83 条/秒** |
| S3 开环 6 req/s ×180 | **157.9 / 174.8 / 186.3 ms** | 454.5 / 555.1 / 825.4 ms | 180/180 通过 ×3 |

新增输出头的首次延迟/负载实测（短文本 3 次重复 ×120 请求、预热 50；512 token 文本为
30 次顺序请求）：

| 输出头 | 短文本 p50 / p99 | 512 token 文本 p50 / p99 | JSON 负载 |
|---|---|---|---|
| `sparse` | **134.9-137.9 / 222.3-270.0 ms** | **2249.7-2265.0 / 2889.5-3322.5 ms** | 1 001 B / 1 590 B |
| `multivector`（ColBERT） | **141.1-147.3 / 254.0-283.9 ms** | **2476.9-2867.7 / 2832.8-4036.3 ms** | 356 027 B / 6 483 281 B |

- **冷启动**（9 次）：**126-147 秒**（模型完整性校验 + ONNX 会话初始化）——请预留预算。
- **内存**（工作集，模型加载后）：4.40-4.55 GB；私有提交 8.69-8.70 GB。早前内部记录的
  1.24 GB 未能复现；账目仍在核查，两个数字均不宜作为最终值引用。

## 本次发布的诚实限制

- **混合检索质量未实测**：26 组中文基准协议已就绪，人工判定尚待确认——不宣称
  「混合检索优于稠密」。
- **ColBERT 重排是单次成本最高的调用**：单篇 512 token 文档实测 2.5-2.9 秒、6.5 MB JSON；
  MCP rerank 按设计上限 20 篇文档；更大候选集请自行分页。
- **长文档批量会触及等待预算**：64 篇 × 512 token 的稀疏请求超过 60 秒 `wait-ms` →
  HTTP 503 `wait_timeout`（2026-12-13 实测 60.1 秒，Retry-After 15）。长文档的有效批量
  小于 `max-batch`——这是有据可查的吞吐/延迟取舍，不是静默丢弃。
- **ModelScope fp32 仅稠密**：中国大陆的稀疏/ColBERT 需等待三头导出上架 ModelScope（见路线图）。
- 无 GPU 数据（CUDA 构建存在，但未实测）。

## 产物

3 个应用镜像（Windows x64、macOS arm64、Linux x64）+ 3 个 fat-jar，各附 `.sha256` ——
共 **12 个文件**，由 GitHub Actions 在 `v0.2.2` 标签上构建（run 49038366576；macOS 腿因
runner 取消被重跑一次——即已知的 `fail-fast:false` 陷阱——12 个资产现已齐全）。

</details>
