# Jing-Embed (鲸维)

[![License: AGPL-3.0-only](https://img.shields.io/badge/license-AGPL--3.0--only-blue.svg)](LICENSE)

A **local** embedding server, one binary, for the DeepSeek / Chinese stack.

> **Status: MVP.** ONNX bge-m3 engine (int8 by default, ~570 MB model / 592 MB cached —
> downloaded once on first start) + OpenAI-compatible endpoints + MCP. Full positioning (FR):
> [docs/POSITIONNEMENT.md](docs/POSITIONNEMENT.md).

## Why

DeepSeek exposes no embeddings API. Any Chinese-stack workflow that needs semantic search,
RAG, or smart MCP tool routing has to reach outside the DeepSeek ecosystem. Jing-Embed fills
that gap **locally**: no data ever leaves the machine.

## Download

- **GitHub Releases** (app-images Windows x64 / macOS arm64 / Linux x64 + fat-jars — 12 assets,
  each with its `.sha256`): <https://github.com/thomas-jing-embed/jing-embed/releases>
- Mainland China mirrors (Gitee / GitCode): see [docs/LANCEMENT-CHINE.md](docs/LANCEMENT-CHINE.md).

## Stack

- Java 21+ (developed on JDK 25), Quarkus 3.40, `quarkus-mcp-server-http` 2.1.1
- Delivery: fat-jar + jpackage (bundled JRE, ~217 MB incl. ONNX natives) — GraalVM native
  image planned for v2 (30–40 MB target; ONNX+native is documented as painful)
- Audience: individual developers (local binary); small-team mini-UI later

## Engines

| `jingembed.engine` | Model | Download | Use |
|---|---|---|---|
| `onnx` (default) | bge-m3 int8 (`gpahal/bge-m3-onnx-int8`, 1024 dims, MIT) | ~570 MB on first start | production |
| `onnx` + BAAI repo | official bge-m3 fp32 (`BAAI/bge-m3`, 1024 dims) | ~2.3 GB | **different embedding space** (no `dense_vecs` → serves the export's pre-pooled `sentence_embedding` output, cos ≈ 0.98 vs int8, measured 2026-12-08) — never mix both spaces in one index |
| `onnx` + ModelScope mirror | official bge-m3 fp32 via `https://modelscope.cn` | ~2.3 GB | mainland China, no VPN |
| `hash` | none (deterministic, semantically meaningless) | 0 | smoke tests only |

All config lives in `src/main/resources/application.properties` — or as `JINGEMBED_*`
environment variables with the packaged binary (see [Configuration](#configuration)).
Models are cached under
`~/.jing-embed/models`. If the `onnx` engine cannot load its model, startup fails loudly —
no silent fallback to a meaningless engine.

## Configuration

Every setting has two equivalent spellings: a `jingembed.*` property (in
`src/main/resources/application.properties` when you build from source) or a
`JINGEMBED_*` environment variable (the channel to use with the packaged binary,
Docker or systemd — the launcher receives no `-D` flags). Mapping rule: every
non-alphanumeric character becomes `_`, all upper-case
(`jingembed.batching.window-ms` → `JINGEMBED_BATCHING_WINDOW_MS`). Environment
variables override the packaged file. All settings are validated at startup
(fail-fast with an explanatory message).

| Property | Env var | Default | Description |
|---|---|---|---|
| `jingembed.engine` | `JINGEMBED_ENGINE` | `onnx` | Engine: `onnx` (bge-m3) or `hash` (deterministic test placeholder, no model) |
| `jingembed.dim` | `JINGEMBED_DIM` | `512` | Vector dimension of the `hash` engine only (ONNX dimension is derived from the model) |
| `jingembed.model.repo` | `JINGEMBED_MODEL_REPO` | `gpahal/bge-m3-onnx-int8` | Model repository on the hub (`BAAI/bge-m3` for the official fp32 export) |
| `jingembed.model.revision` | `JINGEMBED_MODEL_REVISION` | pinned commit SHA (int8 repo, API HF 2026-12-08) | Pinned commit of the repository — reproducible, immune to moving tags; update it when you switch repo |
| `jingembed.model.file` | `JINGEMBED_MODEL_FILE` | `model_quantized.onnx` | Model file (`onnx/model.onnx` with BAAI/bge-m3) |
| `jingembed.model.extra-files` | `JINGEMBED_MODEL_EXTRA_FILES` | `tokenizer.json,sentencepiece.bpe.model` | Extra files to download (fp32: `onnx/model.onnx_data,tokenizer.json,sentencepiece.bpe.model`) |
| `jingembed.model.base-url` | `JINGEMBED_MODEL_BASE_URL` | `https://huggingface.co` | Download hub (https required; host limited to `huggingface.co` / `modelscope.cn` / localhost for dev) |
| `jingembed.model.dir` | `JINGEMBED_MODEL_DIR` | `~/.jing-embed/models` | Model cache directory (Windows: `C:\Users\<you>\.jing-embed\models`) |
| `jingembed.model.expected-sha256` | `JINGEMBED_MODEL_EXPECTED_SHA256` | pinned int8 fingerprints (packaged) | Pinned SHA-256, format `file=64hex,file=64hex`; a model file without a pinned fingerprint refuses to start |
| `jingembed.model.allow-unpinned` | `JINGEMBED_MODEL_ALLOW_UNPINNED` | `false` | Escape hatch (discouraged): load a model without a pinned fingerprint |
| `jingembed.max-tokens` | `JINGEMBED_MAX_TOKENS` | `512` | Truncation of longer texts (quadratic attention cost) |
| `jingembed.max-batch` | `JINGEMBED_MAX_BATCH` | `64` | Max texts per request (beyond: HTTP 400, never split) |
| `jingembed.max-chars` | `JINGEMBED_MAX_CHARS` | `16384` | Max characters per text (beyond: HTTP 400; also enforced on MCP tools) |
| `jingembed.colbert.max-batch` | `JINGEMBED_COLBERT_MAX_BATCH` | `16` | Max texts per `multivector` request (17 → HTTP 400; ≈ 32 MiB output arena per chunk) |
| `jingembed.sparse.max-entries` | `JINGEMBED_SPARSE_MAX_ENTRIES` | `2048` | Max vocabulary-index → weight pairs per sparse text |
| `jingembed.inference-slots` | `JINGEMBED_INFERENCE_SLOTS` | `1` | Simultaneous inferences when dynamic batching is off (beyond: HTTP 503) |
| `jingembed.execution-provider` | `JINGEMBED_EXECUTION_PROVIDER` | `cpu` | ONNX backend: `cpu` or `cuda` (cuda needs the Maven `gpu` build + CUDA 13/cuDNN 9; fail-fast) |
| `jingembed.cuda.device-id` | `JINGEMBED_CUDA_DEVICE_ID` | `0` | CUDA device number (GPU profile only) |
| `jingembed.batching.enabled` | `JINGEMBED_BATCHING_ENABLED` | `true` | Dynamic batching: merge concurrent requests into one inference pass |
| `jingembed.batching.window-ms` | `JINGEMBED_BATCHING_WINDOW_MS` | `2` | Aggregation window for near-simultaneous arrivals (0 = off) |
| `jingembed.batching.queue-size` | `JINGEMBED_BATCHING_QUEUE_SIZE` | `256` | Backpressure: queue full → HTTP 503 |
| `jingembed.batching.queue-char-limit` | `JINGEMBED_BATCHING_QUEUE_CHAR_LIMIT` | `33554432` | Memory bound of the queue in characters (~64 MiB of queued text; beyond: 503 — worst case measured at 4.4 GB, 2026-12-07) |
| `jingembed.batching.wait-ms` | `JINGEMBED_BATCHING_WAIT_MS` | `60000` | Max wait in queue (beyond: 503); sized on the measured worst case (~7 s per 64-text batch) |
| `jingembed.allow-remote` | `JINGEMBED_ALLOW_REMOTE` | `false` | Allow listening beyond loopback; requires `jingembed.api-token` (≥ 16 chars), otherwise startup refuses. On loopback this setting has no effect: with no token configured, requests flow unauthenticated (loopback only); with a token configured (even on loopback), REST/MCP/metrics require it |
| `jingembed.api-token` | `JINGEMBED_API_TOKEN` | (none — required if `allow-remote=true`) | Shared token; REST **and MCP** then require `Authorization: Bearer <token>` (health/ready probes and `/q/health*` exempt; `/q/metrics` is token-protected too) |
| `jingembed.health.queue-fraction` | `JINGEMBED_HEALTH_QUEUE_FRACTION` | `0.9` | Readiness threshold: queue ≥ 90 % of capacity → `healthz`/`ready` answer 503 `degraded` |
| `jingembed.health.stall-seconds` | `JINGEMBED_HEALTH_STALL_SECONDS` | `30` | Worker stall detector: no batch for 30 s with a non-empty queue → `degraded` (heartbeat) |
| `jingembed.metrics.rss-refresh-seconds` | `JINGEMBED_METRICS_RSS_REFRESH_SECONDS` | `60` | Windows only: background RSS sampler interval (Linux reads `/proc` per scrape) |

Useful Quarkus settings (same mapping): `quarkus.http.host`/`QUARKUS_HTTP_HOST`
(default `127.0.0.1`), `quarkus.http.port`/`QUARKUS_HTTP_PORT` (default `8848`,
use `8849` for a second instance), `quarkus.http.cors.origins`/`QUARKUS_HTTP_CORS_ORIGINS`
(closed allow-list, never `*`), `quarkus.mcp.server.http.root-path`/`QUARKUS_MCP_SERVER_HTTP_ROOT_PATH`
(default `mcp` — the token filter follows it), `quarkus.micrometer.export.prometheus.path`/
`QUARKUS_MICROMETER_EXPORT_PROMETHEUS_PATH` (default `/q/metrics`; the token filter follows
it — do NOT enable `quarkus.management.enabled`, it would move the scrape off the filtered
interface).

### Examples

Windows (PowerShell, current session):

```powershell
$env:JINGEMBED_MODEL_DIR='D:\models\jing-embed'
.\jing-embed.exe
```

Linux / macOS:

```bash
export JINGEMBED_MODEL_DIR=/data/models/jing-embed
./jing-embed
```

Mainland China, no VPN (official fp32 via the ModelScope mirror):

```powershell
# Windows
$env:JINGEMBED_MODEL_BASE_URL='https://modelscope.cn'
$env:JINGEMBED_MODEL_REPO='BAAI/bge-m3'
$env:JINGEMBED_MODEL_REVISION='e44369c5623cc146f016da906583db4ee0e3488d'   # full 40-hex SHA, proven 2026-12-12
$env:JINGEMBED_MODEL_FILE='onnx/model.onnx'
$env:JINGEMBED_MODEL_EXTRA_FILES='onnx/model.onnx_data,tokenizer.json,sentencepiece.bpe.model'
$env:JINGEMBED_MODEL_EXPECTED_SHA256='onnx/model.onnx=f84251230831afb359ab26d9fd37d5936d4d9bb5d1d5410e66442f630f24435b,onnx/model.onnx_data=1eebfb28493f67bba03ce0ef64bfdc7fc5a3bd9d7493f818bb1d78cd798416b4,tokenizer.json=21106b6d7dab2952c1d496fb21d5dc9db75c28ed361a05f5020bbba27810dd08,sentencepiece.bpe.model=cfc8146abe2a0488e9e2a0c56de7952f7c11ab059eca145a0a727afce0db2865'
.\jing-embed.exe
```

```bash
# Linux / macOS
export JINGEMBED_MODEL_BASE_URL=https://modelscope.cn
export JINGEMBED_MODEL_REPO=BAAI/bge-m3
export JINGEMBED_MODEL_REVISION=e44369c5623cc146f016da906583db4ee0e3488d
export JINGEMBED_MODEL_FILE=onnx/model.onnx
export JINGEMBED_MODEL_EXTRA_FILES=onnx/model.onnx_data,tokenizer.json,sentencepiece.bpe.model
export JINGEMBED_MODEL_EXPECTED_SHA256=onnx/model.onnx=f84251230831afb359ab26d9fd37d5936d4d9bb5d1d5410e66442f630f24435b,onnx/model.onnx_data=1eebfb28493f67bba03ce0ef64bfdc7fc5a3bd9d7493f818bb1d78cd798416b4,tokenizer.json=21106b6d7dab2952c1d496fb21d5dc9db75c28ed361a05f5020bbba27810dd08,sentencepiece.bpe.model=cfc8146abe2a0488e9e2a0c56de7952f7c11ab059eca145a0a727afce0db2865
./jing-embed
```

> The default int8 model (`gpahal/bge-m3-onnx-int8`) is hosted on HuggingFace only
> (verified 2026-12-07: absent from ModelScope). Community mirrors such as
> `hf-mirror.com` are **not accepted** by the download-host allowlist
> (`huggingface.co` / `modelscope.cn` only), so int8 in mainland China requires access
> to HuggingFace (VPN); without VPN, use the fp32 `BAAI/bge-m3` + ModelScope
> configuration above — the four pinned fingerprints are the official ModelScope pins,
> proven 2026-12-12
> ([docs/passe-excellence-2026-12-10/data/china-test/RESULTAT-2026-12-12.md](docs/passe-excellence-2026-12-10/data/china-test/RESULTAT-2026-12-12.md)).

Exposing behind an authenticated reverse proxy:

```bash
export QUARKUS_HTTP_HOST=0.0.0.0
export JINGEMBED_ALLOW_REMOTE=true
export JINGEMBED_API_TOKEN=<your-token>   # REST and MCP then require this token
./jing-embed
```

## Packaging

```bash
mvn package -DskipTests
jpackage --type app-image --name jing-embed --app-version 0.2.3 \
  --input target/quarkus-app --main-jar quarkus-run.jar --dest target/dist \
  --win-console \
  --java-options "-Xms256m" --java-options "-Xmx1g" \
  --java-options "-XX:MaxDirectMemorySize=512m" --java-options "-XX:MaxMetaspaceSize=256m" \
  --java-options "-XX:+ExitOnOutOfMemoryError" --java-options "-Djava.awt.headless=true" \
  --java-options "--enable-native-access=ALL-UNNAMED"
```

`--win-console` is Windows-only: it keeps server logs visible. Set `--app-version` to the
current tag when packaging locally — official releases are built by CI from the `v*` tag
([.github/workflows/release.yml](.github/workflows/release.yml), which runs
`versions:set` and passes the tag's version to `jpackage`).

Produces `target/dist/jing-embed/`: `jing-embed.exe` + bundled runtime — **no Java install
required**. The model (~570 MB) downloads once on first start. Releases are built by
GitHub Actions on every `v*` tag (`.github/workflows/release.yml`).

## First start — what downloads, and how long it takes

Two downloads happen exactly once, in this order:

| # | What | Size | When |
|---|---|---|---|
| 1 | The release archive (bundled JRE + ONNX natives) | ~228 MB (217 MiB) uncompressed (zip is smaller) | you download it, from GitHub Releases / Gitee / GitCode |
| 2 | The model (bge-m3) | ~570 MB int8 (default), or ~2.3 GB fp32 | automatic, on first start, into `~/.jing-embed/models` |

Sizes measured 2026-12-07: app-image 217.5 MiB (228 MB), int8 cache 592 MB
(model_quantized.onnx + tokenizer.json + sentencepiece.bpe.model), fp32 2.29 GB
(ModelScope API, BAAI/bge-m3). Transfer times below are computed from these sizes
at a sustained rate (no TLS/handshake overhead, rounded to the nearest second):

| Download | 10 Mb/s | 50 Mb/s | 100 Mb/s |
|---|---|---|---|
| Binary (228 MB) | ~3 min 02 s | ~37 s | ~18 s |
| Model int8 (592 MB) | ~7 min 54 s | ~1 min 35 s | ~47 s |
| **Total, default (int8)** | **~10 min 56 s** | **~2 min 11 s** | **~1 min 06 s** |
| Model fp32 (2.29 GB, China path) | ~30 min 32 s | ~6 min 06 s | ~3 min 03 s |
| **Total, China (fp32)** | **~33 min 34 s** | **~6 min 43 s** | **~3 min 21 s** |

Notes:
- Progress is logged every 64 MB: on a 10 Mb/s link the console stays quiet for
  ~1 minute between lines — this is normal, not a hang. While the first model
  download runs, the HTTP endpoint is not up yet: wait for the
  « Jing-Embed ready » line before curling.
- On a flaky link: the downloader retries 3 times, each attempt restarting from
  zero (no resume); every failed attempt leaves a `.part` file behind.
- Mainland China: HuggingFace is unreachable without a VPN, and the default int8
  model is HuggingFace-only. Configure the ModelScope mirror + fp32 (see
  [Configuration](#configuration)); the weights are on ModelScope (verified
  2026-11-23). Mirrors of the binary: Gitee / GitCode.
- Once cached, everything runs offline: no network call at any later start.
- Startup time once the model is cached: **8.0-11.7 s** since the reduced startup warmup
  (shipped in v0.2.3; measured 2026-12-14, 2 runs × 2 variants — an independent 2026-12-15
  control measured 8.64 s). The shipped v0.2.2 binary took **127-147 s** on 2026-12-13
  (152-157 s re-measured 2026-12-14); that full warm-up did not make a later long request
  faster in our measurements (first 64 × 512-token dense batch: 148-150 s vs 151-155 s).
  The first real request after a reduced-warmup start pays a one-off **~0.3-0.5 s**
  kernel-init cost; later requests are unaffected (measured 2026-12-14).

## Run

### Packaged binary (listens on 127.0.0.1:8848)

```bash
# Windows
jing-embed.exe

# Linux / macOS
./jing-embed
```

Verify:

```bash
curl -s http://127.0.0.1:8848/v1/health
curl -s http://127.0.0.1:8848/v1/embeddings -H "Content-Type: application/json" -d '{"input":"hello world"}'
```

### From source (dev mode or explicit JVM flags)

```bash
mvn quarkus:dev
# or (recommended flags — see below)
java -Xms256m -Xmx1g -XX:MaxDirectMemorySize=512m -XX:MaxMetaspaceSize=256m \
  -XX:+ExitOnOutOfMemoryError -Djava.awt.headless=true \
  --enable-native-access=ALL-UNNAMED \
  -jar target/quarkus-app/quarkus-run.jar
```

### JVM flags (measured)

These defaults cap the **JVM** footprint (heap, direct buffers, metaspace) — they do
**not** bound the native ONNX Runtime arena. Memory attribution measured 2026-12-14
(Windows, model loaded, 2 runs × 2 variants, `docs/passe-code-2026-12-14/flash/data/T18-*`):
after the **v0.2.2 full warmup** (64-text batch incl. long texts), idle private commit was
**4.45 GB** (WorkingSet 4.14-4.35 GB) and a **64 × 512-token dense batch** raised it to
**8.69-9.11 GB**; with the **reduced warmup** (one short text — on `main` since
2026-12-14, not in the v0.2.2 binary) idle was **1.24 GB** and the same long batch reached
**4.45 GB**. The 2026-12-13 figures (4.40 GB WS idle / 7.05 GB peak / 8.69-8.74 GB
private) therefore mixed "idle" and "after a long batch": do **not** read 8.69 GB as an
idle figure. Earlier internal figures (~1.1-1.3 GB) match the reduced-warmup idle
footprint. Plan **≥ 8 GB RAM per instance**. Without flags the
JVM reserves 25 % of physical RAM for the heap (3.8 GB on a 16 GB machine — pure waste);
the jpackage app-image ships these same flags; pass your own to override.

### Graceful shutdown (drain)

On SIGTERM, Jing-Embed stops accepting work and waits for the in-flight batch to finish
before it closes the ONNX session (`DynamicBatchingEngine.close()` joins its worker
**without** a timeout). A worst-case batch was measured at **60.09 s** (64 × 512 tokens,
sparse, 2026-12-13), so `quarkus.shutdown.timeout=90s` is set in
`application.properties`: with Quarkus' 30 s default the graceful shutdown would cut the
drain short regardless of `close()`. The stop bound is therefore the duration of the
current batch (up to ~60-90 s worst case) — under systemd, keep `TimeoutStopSec` ≥ 100 s
and `KillMode=control-group` (see [docs/deploy/jing-embed.service](docs/deploy/jing-embed.service)).
The E6 failover protocol (graceful restart, 0×5xx) is the measurement that will validate
this value; it had not been executed as of 2026-12-20.

## Endpoints

- `POST /v1/embeddings` — OpenAI-compatible (`input`: string or list of strings)
- `GET /v1/models`
- `GET /v1/health` — JSON health (status, model, dimension)
- `GET /v1/healthz` — JSON health probe (worker state, queue depth/characters, heartbeat age, uptime; 200 `ok` / 503 `degraded`)
- `GET /v1/ready` — same JSON body and conditions as `healthz`; the nginx failover probe (200/503)
- `GET /q/health/live`, `GET /q/health/ready` — SmallRye Health (liveness = worker alive; readiness = worker + queue + stall heartbeat)
- `GET /q/metrics` — Prometheus scrape (custom `jingembed_*` meters + JVM/process/HTTP/MCP binders); requires the shared token when `allow-remote=true`
- MCP Streamable HTTP: `/mcp` (tools: `embed`, `similarity`, `embed_sparse`, `similarity_sparse`, `rerank`)

Batches: all inputs of one request are processed in a **single inference pass**
(up to `jingembed.max-batch`, default 64 — larger batches are rejected with HTTP 400,
never split), and `usage` reports **real token counts**.
Inputs are validated: no blank entries, no texts over `jingembed.max-chars` (default 16K).

`encoding_format` (v0.2.2): `float` (default — v0.2-identical), `sparse` (lexical weights
as ascending vocabulary-index → non-negative weight pairs; 42 entries measured on a
512-token text, 2026-12-13; the documented cap is 2,048), `multivector` (ColBERT: one
L2-normalized 1024-dim vector per real token — the published v0.2.3 binary also serves
the terminal all-zero EOS vector on short texts, `main` drops zero vectors — `tokens`
field = token count; batch capped at
`jingembed.colbert.max-batch`, default 16). The heads present depend on the loaded model:
the default int8 export serves all three; the official fp32 (`BAAI/bge-m3`, the ModelScope
path) serves dense only — a missing head is an explicit HTTP 400, never a silent fallback.

Truncation is explicit: inputs longer than `jingembed.max-tokens` (default 512) are
truncated and `usage.truncated` is `true` (false otherwise — never silent).

> **Note (published v0.2.3 vs `main`):** in the int8 export, the colbert graph returns 511
> vectors for a 512-token input (the 512th token's vector does not exist in the export
> tensor) and the terminal EOS vector is all-zero. The published v0.2.3 binary serves them
> as-is — `usage.truncated` stays `false` at this export-level boundary (it is not the
> server's token truncation). `main` drops all-zero vectors when reading colbert rows
> (measured 2026-12-20, see [docs/recette-hybride.md](docs/recette-hybride.md) §7); the
> 511-row limit itself cannot be fixed server-side.

Example:

```bash
curl -s http://127.0.0.1:8848/v1/embeddings \
  -H "Content-Type: application/json" \
  -d '{"input": "DeepSeek 鲸"}'
```

## Performance (measured)

Measured 2026-11-30 on an AMD Ryzen 5 7520U (4 physical / 8 logical cores, integrated
Radeon), 16 GB RAM, JDK 25, Windows — CPU only, bge-m3 int8, short texts (~29 tokens;
this early table predates the raw-JSON rule — its raw files are not in the repo; the
values are corroborated by later campaigns: solo 134 ms reproduced 2026-12-07, S2
8.80-8.83 texts/s re-measured 2026-12-13):

| Scenario | Latency p50 | Throughput |
|---|---|---|
| Single request, 1 text | ~134 ms | ~6.8 texts/s |
| Single request, batch of 16 | ~1.7 s | ~9.4 texts/s |
| 16 concurrent requests × 1 text | ~1.9 s | 8.7 texts/s, **0 rejected** (2026-11-30; the 2026-12-06 tail-latency run below re-measures 16-concurrent at 9.1 texts/s — run-to-run spread.) |
| 32 concurrent requests × 1 text | ~3.5 s | 8.9 texts/s, **0 rejected** |
| 64 concurrent requests × 1 text | ~6.8 s | 9.3 texts/s, **0 rejected** |

Tail latency (p95/p99), measured 2026-12-06 with `scripts/bench.js`, 512 requests per run
(same machine; raw JSONs of this 2026-12-06 run were not kept in the repo — the figures
are documented in docs/EXIGENCES-PERFORMANCE.md §5 and were re-measured 2026-12-20 on the
frozen v0.2.3 binary, see docs/verification-6-axes-2026-12-20/08-rapport-mesures.md);
a p99 on 64 requests would be noise (~6 tail samples per run):

| Concurrency | Latency p50 | Latency p95 | Latency p99 | Latency max | Throughput | Rejected |
|---|---|---|---|---|---|---|
| 16 concurrent × 1 text | ~1.74 s | ~2.29 s | ~2.49 s | ~2.50 s | 9.1 texts/s | 0 |
| 64 concurrent × 1 text | ~6.86 s | ~8.59 s | ~8.61 s | ~8.68 s | 8.9 texts/s | 0 |

The tail is deliberately flat (p99 ≈ max): the bounded queue serves first-in-first-out,
so under saturation everyone waits roughly the same — fairness over raw latency, nobody
starved. Memory is attributed in [JVM flags (measured)](#jvm-flags-measured) (2026-12-14:
idle private 4.45 GB with the v0.2.2 full warmup, 1.24 GB with the reduced warmup; the
8.69-9.11 GB figure is **after** a 64 × 512-token dense batch, not at idle).

Honesty notes: the 0-rejected runs above are closed-loop (bounded concurrency, queue
capacity 256 never reached) — open-loop saturation is measured with
`scripts/bench.js --open-loop --rate <req/s>`, and the 503 backpressure path is exercised
by the CI `nginx-e2e` flood test. The ~134 ms solo latency is now profiled (2026-12-08,
same machine): `session.run` ≈ 87 % of the HTTP total, tokenization ≈ 0.2 %, the rest
(HTTP + JSON + batching window) ≈ 12 % — the ONNX run itself is the bottleneck.

Night campaign 2026-12-07 (same machine, 3-rep protocol, raw JSONs in the repo audit):
- **Open-loop capacity ≈ 5.3 texts/s mono-stream** (int8; 4.4 fp32) — the 9.3-9.4 figure
  is a closed-loop ceiling; the saturation knee is **9.5-10 req/s** (0 rejected at 9.5,
  3-102 at 10 depending on the pass; 281-315 stable rejections ≥ 12 req/s, p50(OK) 34-38 s).
- **Warmup matters**: p99 −38 % (2.37 s vs 3.82 s) on a fresh server — 50 warm-up requests
  are the honest-p99 standard.
- **Length curve (solo)**: p50 ≈ 13 + 4.6·n ms (27 tokens → 134 ms, 512 → 2.4 s) —
  the quadratic-padding fear is refuted on this range. But **one 512-token text in a batch
  of 8 slows the whole batch ×13.6** (56.5 s vs 4.2 s): segment long texts.
- **fp32 (BAAI)**: ×1.5-1.65 slower than int8; the 60 s queue budget starts rejecting
  (p99 59.9-60.2 s). Quality int8-vs-fp32: mean |Δcos| 0.008-0.015 over 111 judged pairs —
  « transparent quantization » is NOT confirmed (5 verdict flips near the threshold).
- **Memory worst case** (64 requests × 16,384 chars): the batching queue is char-bounded by
  default (`jingembed.batching.queue-char-limit` = 2^25 ≈ 64 MiB of queued text); the
  2026-12-07 method measured a 4.43 GB private commit peak (62/64 rejected 503 by the 60 s
  budget, server alive). **Reconciled 2026-12-14** (`docs/passe-code-2026-12-14/flash/data/T18-*`):
  the 8.69-9.11 GB private figure is reached **after a 64 × 512-token dense batch**
  (inference ≈ 150 s — the client receives 503 `wait_timeout` at 60 s while the batch
  finishes), not at idle; idle after the v0.2.2 full warmup is 4.45 GB private (the
  "4.43 GB" of 2026-12-07 and the "8.69 GB" of 2026-12-13 measured different states). With
  the reduced warmup, the same long batch peaks at 4.45 GB private. Size for **≥ 8 GB RAM
  per instance**.
- **2 instances on one machine ≈ 1.0× throughput** (0.80-0.95 vs solo, measured) — the
  8-core CPU saturates from one instance; multi-instance is for **isolation/HA, not speed**.

Day campaign 2026-12-08 (same machine — Ryzen 5 7520U, 4 physical cores, 16 GB — 3-rep
protocol, worst pass; raw JSONs in the repo audit):
- **Closed-loop ceiling ~9.3 texts/s (2026-11-30; re-measured 9.1 on the 2026-12-06 morning
  and 7.2-7.7 on the 2026-12-07 night — machine 10-25 % slower that night) vs capacity at
  the interactive SLO: C_SLO(p99 ≤ 1 s) = 2 req/s (2026-12-08)** — the two numbers side by side, each with
  its date. The ceiling is full-batch throughput (p99 7-12 s) and has no sizing value at
  an interactive SLO; sized at the SLO, the 1 M-user example needs **~130 instances
  (×4.3 vs the 30 at ceiling)**. Portable figure: ~0.33-0.38 req/s per used core
  (~5.25-6 of 8 cores per instance under load) — never quote « 2 req/s » without this
  machine.

Same-machine comparison (2026-12-09, dated, same texts, same protocol, 3 reps each —
raw JSONs available on request; machine: Ryzen 5 7520U, 4 physical cores, 16 GB,
Windows, CPU only; S1 = open-loop 3 req/s, S2 = closed-loop 16c × 512, S3 = open-loop
6 req/s worst pass):

| Server (version, precision) | S1 solo p50 | S2 throughput / p50 / p99 | S3 p50 (worst pass) | Rejected |
|---|---|---|---|---|
| **Jing-Embed int8** (bge-m3, int8) | **174-179 ms** | **7.4-7.9 texts/s** / 1.85-1.92 s / 2.2-2.8 s | **1.17 s** | **0** |
| TEI 1.10.1 (bge-m3 fp32, CPU Docker) | 186-202 ms | 4.1-4.9 texts/s / 2.9-3.4 s / 3.4-6.1 s | 6.8 s | 0 |
| Ollama 0.40.21 (bge-m3 F16) | 273-280 ms | 2.7-4.2 texts/s / 3.4-3.8 s / 4.3-63.7 s | 12.6 s | 0 |
| fastembed 0.9.1 (bge-m3 fp32) | 383-901 ms | 4.7-5.2 texts/s / 2.6-2.9 s / 3.9-4.3 s | 5.1 s | 0 |
| torch 2.15 fp32 (sentence-transformers) | 14-30 s (saturated) | 1.9-2.0 texts/s / 6.8-7.4 s / 10.0-10.7 s | 52.0 s | 0 |

TEI measured 2026-12-11 (same machine, same protocol — Jing/Ollama/fastembed/torch cells
are the 2026-12-09 campaign; days differ, documented). TEI image pinned
`cpu-1.10.1` (2026-12-02), model BAAI/bge-m3 fp32 revision `5617a9f6…`, pooling cls.
Fairness reserves: TEI runs in Docker Desktop/WSL2 (its only Windows path), serves fp32
(~2.3 GB weights vs our int8 ~570 MB), and its CPU ORT backend caps the hardware batch at
8 sequences (TEI's own logs) vs our 64 — see
`docs/passe-excellence-2026-12-10/tei-analyse-agent.md`.

v0.2.2 re-measure (2026-12-13, shipped `quarkus-app` + shipped JVM flags, port 8858
(campaign port; the shipped default is 8848), same
`scripts/bench.js` v2, 3 reps, warmup 50, drift ≤ 28.4 ms): **S1 133.7-153.9 ms p50,
S2 8.80-8.83 texts/s (512/512 OK ×3), S3 157.9-186.3 ms p50 (180/180 OK ×3), 0 rejected
over 2,436 measured requests.** The artifact and JVM-launch profile differ from the
2026-12-09 cells (uber-jar, flags not recorded then), so these numbers are **not
substituted** into the 5-engine table above; they are paired with a **same-day TEI cell**
below. Raw JSONs: `docs/passe-nuit-excellence-2026-12-13/flash/data/dense-quarkus-app/`.

**Post-pass re-measure (2026-12-14, after the 2026-12-14 code pass — `main`, unreleased,
125 tests):** same protocol/machine: S1 p50 **184.9-216.9 ms** (3 reps, 120/120 ×3, drift
13.5-20.7 ms). That afternoon the machine was ~30 % slower than on 2026-12-13: a same-day
A/B of the pre-pass build (`29d8079`) gave **193.0-200.8 ms**, so this is machine-state
variance, not a code regression. With the reduced startup warmup: S1 p50 **148.8-210.5 ms**
(2 campaigns), first short request **520-785 ms** (one-off kernel init) then 169-394 ms.
Raw JSONs: `docs/passe-code-2026-12-14/flash/data/T21*`, `.../Q2-reduced-warmup*`.

**Same-day comparison (2026-12-13, both re-measured):** same machine, same
`scripts/bench.js` v2 protocol (3 reps, warmup 50, drift ≤ 33.6 ms), 0 rejected.
Matrix detail: Jing measured 120/512/180 latencies per rep (separate 16c×64 pre-chauffe),
TEI 70/462/130 (its 50 warmups inside the run) — same instrument, different sample sizes,
stated for completeness:

| Server (2026-12-13) | S1 p50 | S2 throughput | S3 p50 (worst pass) |
|---|---|---|---|
| **Jing-Embed v0.2.2 int8** | **133.7-153.9 ms** | **8.80-8.83 texts/s** | **157.9-186.3 ms** |
| TEI 1.10.1 fp32 (CPU Docker) | 197.9-225.3 ms | 4.08-4.42 texts/s | 6,078-7,578 ms |

This removes the "different days" reserve for this pair (the 5-engine table above keeps its
2026-12-09/11 dates). Remaining reserve: the two campaigns ran ~14 h apart on the same
calendar day (Jing 00:31-01:13, TEI 15:08-15:18), so time-of-day load still differs; TEI
loads in 9 min 24 s here and its CPU ORT backend still caps the hardware batch at
8 sequences. Raw TEI JSONs: `docs/passe-nuit-excellence-2026-12-13/flash/data/tei/`.

Precision notes (60-text corpus FR/EN/ZH, 2026-12-09, + TEI 2026-12-11):
fastembed-CLS ↔ torch-CLS = cos 1.000000 (official recipe reproduced);
**TEI fp32 ↔ torch-CLS = cos 0.999999999998** (chain validated); Ollama F16 ↔ fp32 =
0.99999. **Jing int8 serves the pinned export's dedicated `dense_vecs` output — cos ≈ 0.98
vs the official fp32 CLS space** (same order as CrispEmbed Q8_0, measured
2026-12-08): never mix the two spaces in one index. Honest ranking: **on this machine,
at these dates, Jing-Embed is the fastest of the 5 measured servers on all three
scenarios** (TEI included since 2026-12-11; dynamic batching vs TEI's ORT batch cap of 8,
Ollama's FIFO queue and no in-process batching at all) — « fastest in the world » is
still not demonstrable from a single machine: external reproduction with this protocol
is invited.

Concurrent requests are merged into **dynamic batches** (one network pass for N waiting
requests, `jingembed.batching.*`, on by default). Without it, the same load was rejected
with HTTP 503 (89 % at 16 concurrent, 95 % at 32). Under sustained load the CPU is the
limit: throughput saturates at the explicit-batch rate while individual latency grows
with the queue — fairness over raw latency. Reproduce with `scripts/bench.js`.

**MCP `rerank` cost (measured 2026-12-14):** the worst case (query 512 tokens + 20 docs ×
512 tokens) takes **55.8-59.6 s** end-to-end (inference 46.6-50.0 s for the 21 ColBERT
texts). A single such call occupies the shared batching worker for ~50 s: the `embed`
witness p50 goes from **249.8 ms idle to 49.1 s** with one rerank in flight (×196), and
witnesses time out (10/10) with 5/10/20 concurrent reranks. A dedicated semaphore (2) only
rejects excess reranks early — it does **not** fix the head-of-line blocking (measured,
not committed). Keep `rerank` payloads small (a handful of long documents) until a
dedicated rerank worker/queue ships. Raw JSONs:
`docs/passe-code-2026-12-14/flash/data/T20-*`.

## China launch

- 中文 README: [README_ZH.md](README_ZH.md)
- Checklist (FR): [docs/LANCEMENT-CHINE.md](docs/LANCEMENT-CHINE.md) — Gitee/GitCode mirrors,
  HelloGitHub, OSCHINA, V2EX
- Model weights are already on ModelScope (`BAAI/bge-m3`, verified 2026-11-23)
- **ModelScope path proven locally, dated 2026-12-12**
  (`docs/passe-excellence-2026-12-10/data/china-test/RESULTAT-2026-12-12.md`): pinned
  revision + 4 pinned SHA-256, fail-closed, ~2.3 GB download, serves 1024-dim embeddings.
  **Not yet tested from a mainland network** — feedback welcome. On the reference machine
  fp32 ≈ 1.9 s per embedding and warmup ≈ 191 s (documented, not a bug); the official fp32
  export serves **dense only** (sparse/ColBERT = int8 3-head export, HuggingFace-only for
  now).

## Security

- **Model integrity**: downloaded files are verified against **pinned SHA-256** fingerprints
  (`jingembed.model.expected-sha256`) — a tampered model refuses to load, and a model file
  with **no pinned fingerprint refuses startup** too (opt-out, discouraged:
  `jingembed.model.allow-unpinned=true`). When you switch models, update the fingerprints.
- **No silent network exposure**: binding outside `127.0.0.1` **fails at startup** unless
  `jingembed.allow-remote=true` **and** `jingembed.api-token` is set (otherwise startup is
  refused). With a token, REST **and MCP** endpoints require `Authorization: Bearer <token>`
  (health endpoints exempt; MCP SDKs support custom headers). The Prometheus endpoint
  `/q/metrics` is **also** token-protected (it follows the configured metrics path);
  `/v1/health*`, `/v1/ready` and `/q/health*` stay open — they are probes.
- **Overload is explicit**: HTTP 503 carries a causal `Retry-After` and an additive
  `error.cause` field — `queue_full` (dynamic 7-60 s since 2026-12-09: drain estimate from
  queued+inflight texts ÷ batch cap × recent batch service time, floor 7 s),
  `wait_timeout` (15 s), `shutting_down` (120 s), `slots_full` (1 s). A 503 **with** `Retry-After` = the server is saturated (cause in the
  body); a 503 **without** it = the nginx rate-limiter — the client discriminator for
  scale-out decisions (see [docs/STRATEGIE.md](docs/STRATEGIE.md) §6).
- **Hardened HTTP**: body size limit (4 MB), input validation (no blank entries, no token
  arrays, batch and length limits), per-head batch caps (`jingembed.colbert.max-batch`
  default 16 → ≈ 32 MiB output arena per chunk; 17 entries → HTTP 400), sparse entries
  capped per text, MCP `rerank` capped at 20 documents, gzip,
  `X-Content-Type-Options: nosniff`, `Cache-Control: no-store`, CORS restricted to a local
  allow-list, and MCP DNS-rebinding protection with Origin validation (MCP endpoint).
- **No telemetry, ever**: user texts are never logged; errors return an OpenAI-shaped
  `{"error": {...}}` body with technical details kept server-side.

## Behind a reverse proxy (rate limiting)

`jingembed.allow-remote=true` exposes the server — always put it behind an
authenticated, rate-limited proxy. Reference config:
[docs/deploy/nginx.conf](docs/deploy/nginx.conf) — its syntax and end-to-end
behaviour are validated in CI on every push (job `nginx-e2e`: real nginx, real
server, real flood).

Policy: **10 requests/s per IP + burst of 30 (nodelay)**. Bursts are normal —
the dynamic batching merges them into one network pass; beyond the burst, HTTP 503
is the backpressure signal. Health endpoints are exempt, timeouts are aligned with
the measured worst case (`proxy_read_timeout 65s` vs `jingembed.batching.wait-ms` 60s).

## Roadmap (honest status)

- **v0.2.3 — shipped (2026-12-15).** Fast start (reduced warm-up: cold start 8.0-11.7 s vs
  152-157 s), idle private memory 1.24 GB (vs 4.45 GB), graceful-shutdown drain
  (`quarkus.shutdown.timeout=90s` — live E6 validation still pending), contract fixes
  (string-only `input` → HTTP 400 instead of silent stringification; `usage.truncated`
  honest in every case), 125/125 tests.

- **v0.2.2 — shipped (2026-12-13).** Dense (unchanged), plus `sparse` and `multivector`
  served on demand via `encoding_format`, three extra MCP tools (`embed_sparse`,
  `similarity_sparse`, `rerank`) and the RRF hybrid recipe
[docs/recette-hybride.md](docs/recette-hybride.md) ([scripts/hybrid.mjs](scripts/hybrid.mjs)).
  **Measured 2026-12-13** (same machine, 3 reps, warmup 50): sparse p50 135-138 ms on
  ~29-token texts / 2,250-2,265 ms on 512-token texts (payload 1,001 B / 1,590 B);
  ColBERT p50 141-147 ms / 2,477-2,868 ms (payload 356,027 B / 6,483,281 B) — details in
  `docs/passe-nuit-excellence-2026-12-13/flash/01-performance-flash.md`. **Measured 2026-12-19, bench settled by Thomas on 2026-12-21** (25 ZH groups + 5 FR, frozen v0.2.3 — `docs/passe-qualite-hybride-2026-12/01-resultats.md` and `09-rejugement-paires-2026-12-21.md`):
  success@1 dense 22/25, RRF k=60 25/25, RRF+rerank 22/25 — **the ColBERT MaxSim rerank
  degrades ranking on this bench** (int8; 22/25 with a third-party fp32 3-head export) and is
  therefore **EXPERIMENTAL**: enable it knowingly, it is not a guaranteed quality gain. Signal,
  not proof (30-group bench); pair 24 (Thomas maintains that doc 71 answers) was withdrawn on
  2026-12-21, pair 14 re-judged (doc 40 answers). Reference recipe: RRF k=60
  (dense+sparse) → top-K → optional MaxSim rerank.

- **GPU (CUDA).** Experimental build exists (`-P gpu`), fail-fast, but **not
  benchmarked**: no speed or quality claim until measured.

- **GraalVM native image.** Planned for v2 (30–40 MB target); ONNX+native is
  documented as painful.

- **Team mini-UI.** Later. The current product is the local binary.

- **Fleet features** (OpenAPI spec, metrics, multi-instance recipe): after
  the China launch.

## FAQ

**Why not Ollama?** Ollama is excellent, but it is a general-purpose model runtime.
When you only need an embedding service, Jing-Embed is a
single install package (~217 MB, model extra), needs no daemon, no Modelfile, and
natively speaks MCP — better suited to embedding into an existing toolchain or a
light intranet setup.

**Is it free?** Yes — free and open source under the GNU AGPL v3.0: free for
personal use and for companies, including selling services on top of it. The one
condition: if you modify Jing-Embed and offer it publicly as a service (SaaS),
you must publish your changes. Need to keep them private? A commercial license
is available — see [License](#license).

**Where does my text go?** Nowhere. Tokenization, inference and vector computation
all happen in your machine's memory. Apart from the one-time download of public
model weights (HuggingFace by default, ModelScope mirror configurable), there are
no external network requests afterwards — fully offline-capable.

**Does it work without a VPN?** It depends on the model. The default **int8** model
(`gpahal/bge-m3-onnx-int8`) is hosted on HuggingFace only (verified 2026-12-07): in
mainland China it requires a VPN (community mirrors such as `hf-mirror.com` are not
accepted by the download allowlist). The official **fp32** model via the ModelScope
(魔搭社区) mirror needs **no VPN** — pinned configuration in
[Configuration](#configuration); the path was proven locally on 2026-12-12 (not yet
tested from a mainland network — feedback welcome). Once downloaded, everything runs
fully offline.

**Do I need a GPU?** No — pure CPU is fine. Measured 2026-11-30: p50 134 ms per short
text (27 tokens) on the reference machine above.

**Can I use a GPU?** Experimental: a Maven `gpu` profile builds a variant with the CUDA
execution provider (`mvn clean package -P gpu` — always `clean`, never on top of a CPU
build — `onnxruntime_gpu:1.32.0`, ~399 MB, Windows/Linux x64 only). Beyond the binary,
the host must have: NVIDIA driver ≥ R580, **CUDA 13 runtime (cudart/cublas/curand) and
cuDNN 9 installed separately** (DLLs on the PATH under Windows), and a Turing-class GPU
(compute capability ≥ 7.5) — requirements verified against the GPU jar's DT_NEEDED entries
on 2026-12-06. Then start with `jingembed.execution-provider=cuda` (fail-fast: if CUDA is
missing, startup refuses rather than silently falling back to CPU).
**Not yet benchmarked**: no GPU performance is claimed until measured — speed (CPU vs CUDA)
and quality (evaluation bench) alike.

## License

**GNU AGPL v3.0** (AGPL-3.0-only) — [LICENSE](LICENSE).

In plain words: free for everyone — use it, modify it, sell services on top of
it, for personal projects or companies. The one condition: if you run a
**modified** Jing-Embed as a network service (a public SaaS), you must publish
your changes under the same license. Running it unmodified, or using it inside
your own company, requires nothing extra.

For companies that want to keep their modifications private, a commercial
license is available on request (dual licensing). Inquiries:
**thomas.jingembed@proton.me** (English / 中文 / français).

### Contributions

By submitting a contribution you agree to license it under AGPL-3.0-only, and
you sign off your commits with `git commit -s` (Developer Certificate of Origin).
See [CONTRIBUTING.md](CONTRIBUTING.md).

### Trademark

"Jing-Embed" and "鲸维" are not part of the code license. You may not use them
to brand or sell your own products or services without permission.

### Third-party components

Quarkus, Netty, DJL tokenizers (Apache-2.0); ONNX Runtime and bge-m3 weights
(MIT) — see [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).
