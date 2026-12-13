# Honest pitch v2 (EN) — Jing-Embed (鲸维), launch 2026-12-14

> **Brouillon mis à jour par le lead (session Pro), 2026-12-13.** Remplace les §2/§3/§6 de
> `docs/passe-lancement/pitch-honnete.md` (qui dataient d'avant la mesure TEI du 2026-12-11
> et d'avant la v0.3 sur main). **Règle de publication inchangée** : rien avant le 14/12 ;
> les formulations « 3 sorties servies » ne deviennent vraies qu'à la publication de la
> release v0.2.2 — à utiliser telles quelles uniquement APRÈS cette publication (sinon,
> garder le cadrage « dense seul »).

## 0. The pitch, one sentence (updated)

> **Jing-Embed (鲸维): a local embedding server for the DeepSeek / MCP stack in one
> binary — zero Python, zero Docker, native MCP + authenticated REST, bge-m3 dense +
> sparse + ColBERT (v0.2.2), ModelScope mirror for mainland China, every performance figure
> dated and reproducible.**

(After the v0.2.2 release only; before that, drop « dense + sparse + ColBERT (v0.2.2) ».)

## 1. The five claims — updated evidence (each dated)

1. **One binary.** ~217 MB app-image with bundled JRE, Windows x64 / macOS arm64 / Linux
   x64 — release v0.2.2, 12/12 assets (verified via GitHub API).
2. **Zero Python, zero Docker.** Java 21+ binary, nothing else to install.
3. **Native MCP + authenticated REST.** OpenAI-compatible `POST /v1/embeddings` with
   `encoding_format` (`float` | `sparse` | `multivector` — v0.2.2); MCP Streamable HTTP
   `/mcp` with **5 tools**: `embed`, `similarity`, `embed_sparse`, `similarity_sparse`,
   `rerank`. Beyond loopback, a bearer token is **required on both REST and MCP** (startup
   refuses otherwise). 98/98 tests green (v0.2.2).
4. **ModelScope mirror.** BAAI/bge-m3 fp32, revision + 4 SHA-256 pinned, fail-closed;
   **path proven locally 2026-12-12** (~2.3 GB download, serves 1024-dim) — **not yet
   tested from a mainland network, feedback welcome**. fp32 serves dense only; the
   sparse/ColBERT heads ship with the int8 export (HuggingFace-only for now).
5. **Dated, reproducible measurements.** Every number carries date + machine (AMD Ryzen 5
   7520U, 16 GB, JDK 25, Windows, CPU-only) and `scripts/bench.js`; raw JSONs in the repo.

## 2. The measured table now includes TEI (dated 2026-12-09 / 2026-12-11)

| Server (version, precision) | S1 solo p50 | S2 16c throughput | S3 p50 (worst pass) | Date |
|---|---|---|---|---|
| **Jing-Embed int8** | **174-179 ms** | **7.4-7.9 texts/s** | **1.17 s** | 2026-12-09 |
| TEI 1.10.1 (fp32, Docker/WSL2) | 186-202 ms | 4.1-4.9 texts/s | 6.8 s | 2026-12-11 |
| Ollama 0.40.21 (F16) | 273-280 ms | 2.7-4.2 texts/s | 12.6 s | 2026-12-09 |
| fastembed 0.9.1 (fp32) | 383-901 ms | 4.7-5.2 texts/s | 5.1 s | 2026-12-09 |
| torch 2.15 (fp32) | 14-30 s | 1.9-2.0 texts/s | 52.0 s | 2026-12-09 |

**Allowed public wording (exact)** : « On one machine, at these dates, Jing-Embed is the
**fastest of the 5 measured servers on all three scenarios** — S1 within ≈ 7 % of TEI (the
serious competitor, and the gap is honestly small), S2 ≈ 1.7× TEI, S3 ≈ 5-6× TEI. Fairness
reserves published with the numbers: TEI runs fp32 (~2.3 GB weights) inside Docker/WSL2 on
Windows (its only Windows path), RSS ≈ 9.8 GiB, and its CPU ORT backend caps the hardware
batch at 8 sequences vs our 64; Jing and TEI were measured on different days (2026-12-09 vs
2026-12-11), same machine, same protocol. « Fastest in the world » is NOT claimed — one
machine cannot prove it; external reproduction with this protocol is invited. »

## 3. What we NEVER say (v2 — two rules CHANGED by v0.2.2)

- **NEVER « fastest in the world »** — « fastest of the 5 measured, one machine, dated »
  only. (Unchanged.)
- **v0.2.2 changes this rule — the 3 outputs ARE served once v0.2.2 ships.** Before that
  release: the old rule (« dense only ») applies verbatim. After it: allowed formulation is
  « serves dense, sparse and ColBERT on demand (`encoding_format`) » — and in the SAME
  breath, the two honest caveats: the new heads' **latency has not been measured** yet, and
  **hybrid retrieval quality has not been benchmarked** (protocol ready, verdicts pending).
  Never « 混合检索已上线且更强 », never a quality claim without the benchmark.
- **NEVER « 免 VPN » without the qualifier** : weights verified on ModelScope via API
  (2026-11-23 / 2026-12-10), local path proven 2026-12-12, **not yet tested from a mainland
  network**.
- **NEVER a number without date + machine + reproduction command.**
- **NEVER star-farming** ; adoption = downloads, issues, WeChat.

## 4. Roadmap v2 (targets, not promises)

| Version | Content | Status / target |
|---|---|---|
| v0.2.2 | truncation signalling + `encoding_format` (3 heads served) + 3 new MCP tools + RRF recipe + 98/98 tests | **ships at launch (2026-12-14)** |
| v0.3.1 | head-latency measurement published; rerank cost measured; sparse bound documented | January 2027 (target) |
| quality | 26-group ZH benchmark run (verdicts first), then FR block — result published even if negative | January-February 2027 (target) |
| China heads | 3-head int8 export hosted on ModelScope (sparse/ColBERT in mainland China) | depends on 实名认证 + upload |
| GPU | hourly-rental measurement campaign; no GPU number before it is measured | independent window |

## 5. Numbers allowed at launch (re-checked, each dated)

- Same-machine comparative (table §2, dates 2026-12-09 / 2026-12-11) — the headline table.
- 98/98 tests (v0.2.2) ; 85/85 (v0.2.1, archived).
- China path: local proof 2026-12-12 (report in repo) — fp32 ≈ 1.9 s/embedding, warmup
  ≈ 191 s on the reference machine (honest limits, published).
- License: AGPL-3.0-only + dual licensing contact thomas.jingembed@proton.me (weights MIT).
- Sparse/ColBERT: « served since v0.2.2, latency unmeasured » — never a number without a
  measurement.

*Brouillon pitch v2 EN — lead (session Pro), 2026-12-13. Les §0/§2/§3/§4 remplacent les
sections correspondantes de `docs/passe-lancement/pitch-honnete.md` (fichier d'une autre
session : je n'y touche pas ; le lead intègre au moment de la publication).*
