# Honest pitch — Jing-Embed (鲸维), launch 2026-12-14

> Internal launch material, lead M3, drafted 2026-12-10 (CET). **Two hard rules**:
> nothing below is published before 2026-12-14; this file is applied to `README.md`
> ONLY after M1's last commit (M1 adds the « première expérience » section). Until
> then `README.md` stays untouched. The ZH version is already applied to
> `README_ZH.md` (same session).

## 0. The pitch, one sentence (EN)

> **Jing-Embed (鲸维): a local embedding server for the DeepSeek / MCP stack in one
> binary — zero Python, zero Docker, native MCP + authenticated REST, bge-m3 weights
> on the ModelScope mirror, every performance figure dated and reproducible.**

The same sentence, ZH (already in README_ZH):

> 鲸维 Jing-Embed：面向 DeepSeek / MCP 技术栈的本地 Embedding 服务器——一个二进制、
> 零 Python、零 Docker、数据不出本机；原生 MCP + 带认证的 REST；bge-m3 权重走
> ModelScope 镜像；所有性能数字带日期、可复现。

## 1. The five claims we lead with — and their evidence (each dated)

1. **One binary.** jpackage app-image with bundled JRE, ~217 MB (217.5 MiB measured
   2026-12-07), Windows x64 / macOS arm64 / Linux x64 — release v0.2.1, **12/12 assets
   verified via the GitHub API on 2026-12-10** (3 app-images + 3 fat-jars + 6 `.sha256`).
2. **Zero Python, zero Docker.** The server is a Java 21+ binary; no pip, no containers
   to run it. By construction — nothing to install beyond the binary.
3. **Native MCP + authenticated REST.** OpenAI-compatible `POST /v1/embeddings`;
   MCP Streamable HTTP `/mcp` (tools `embed`, `similarity`). Exposed beyond loopback,
   a bearer token is **required on both REST and MCP** (startup refuses otherwise).
   85/85 tests green (v0.2.1, 2026-12-09).
4. **ModelScope mirror.** BAAI/bge-m3 fp32, revision pinned
   `e44369c5623cc146f016da906583db4ee0e3488d`, all 4 files SHA-256-pinned
   (SHA values fetched from the ModelScope API 2026-12-10; weights presence verified
   2026-11-23 and 2026-12-10). Config at the top of README_ZH.
5. **Dated, reproducible measurements.** Every number in the README carries a date and
   the machine (AMD Ryzen 5 7520U, 16 GB, JDK 25, Windows, CPU-only) and is reproducible
   with `scripts/bench.js`; raw JSON campaign results live in the repo.

## 2. What we NEVER say (anti-标题党 — checked against every publication)

- **NEVER present dense+sparse+ColBERT or hybrid search as delivered.** v0.2.1 serves
  the dense output only — one `curl` proves it. The hybrid is a **public, dated roadmap**
  (v0.3 / v0.4, §3 below), never a shipped claim. Headlines like « 混合检索上线 » or
  « serves all three outputs » are forbidden until the release that ships them.
- **NEVER « fastest in the world ».** Measured: fastest of the 4 servers measured on one
  machine, one date (2026-12-09). TEI remains unmeasured (Docker blocked by the local
  sandbox — dated, documented).
- **NEVER « 3 outputs served »** — CrispEmbed already does that (2026-12-07); we don't
  yet, and copying their headline would be both false and un-differentiated.
- **NEVER « 免 VPN » without the qualifier**: weights are on ModelScope (API-verified),
  but the path has **not been tested from a mainland network** — say it.
- **NEVER a number without date + machine + reproduction command.**
- **NEVER star-farming**; adoption is measured in downloads, issues, WeChat (STRATEGIE §7).

## 3. Roadmap — public and dated (targets, not promises)

| Version | Content | Target (may slip on real signals) |
|---|---|---|
| v0.2.1 | shipped: dense only + MCP + auth + metrics + causal 503 | **2026-12-09 (released)** |
| v0.3 | sparse + ColBERT served on demand (`encoding_format`, REST + MCP) | **end of January 2027** |
| v0.4 | key-in-hand hybrid recipe: RRF k=60 (dense+sparse) + ColBERT rerank, zero-dependency script | **February 2027** |
| v0.5 | fleet D2 (multi-instance protocol; metrics already shipped in v0.2.1) | **March 2027** |
| GPU | hourly-rental measurement campaign (CUDA); no GPU number before it is measured | **February 2027** (independent window) |

Every date above is a **target**, not a commitment — the launch (2026-12-14) and two
weeks of Mandarin issue replies come first. Internal note: the source roadmap file
(`docs/passe-jour-2026-12-08/roadmap-h1-2026.md`) says « 2026 » where it means « 2027 »
(off-by-one-year typo, to fix in that internal doc).

## 4. The two vector spaces — mandatory warning (published everywhere)

fp32 (official BAAI recipe: `token_embeddings` + CLS pooling) and int8 (pinned gpahal
export's dedicated `dense_vecs` head) are **different vector spaces** — cos ≈ 0.98
between them (60-text FR/EN/ZH corpus, 2026-12-08). **Never mix both in one index;
switching model = rebuilding the index.** This warning is now at the top of README_ZH
and must stay in any public text about models.

## 5. Competitors (dated, verified) — the delta we actually own

- Ollama: bge-m3 dense-only, no native MCP (verified 2026-11-30; sparse request open
  since 2024-08 without movement).
- TEI: dense-only for bge-m3; sparse/ColBERT go through vLLM or FlagEmbedding (Python);
  no MCP (verified 2026-12-07).
- Xinference: PyTorch platform, no native MCP server (verified 2026-11-30).
- CrispEmbed: 3 outputs in one C binary, but **no MCP, no authentication** (2026-12-07).
- Vespa: stores and ranks the 3 M3 outputs, but inference in Python, Docker + JVM,
  no China offer (2026-12-10).

**Our delta = « one binary + native MCP + authenticated REST + measured + China
distribution ».** NEVER reformulated as « first to self-host the hybrid » (false: Vespa
has done it since 2024).

## 6. Numbers allowed at launch (each dated, machine named — never re-quoted without them)

- solo p50 134 ms (27-token text, 2026-11-30) ; ~6.8 texts/s single stream.
- closed-loop ceiling ~9.3 texts/s (2026-11-30/12-07) ; open-loop ≈5.3 texts/s, knee
  9.5–10 req/s (2026-12-07).
- same-machine comparative 2026-12-09, 3 scenarios × 3 reps: Jing int8 174–179 ms S1 vs
  Ollama 273–280 / fastembed 383–901 / torch 14–30 s; S2 7.4–7.9 texts/s; S3 p50 1.17 s.
- capacity at the interactive SLO (p99 ≤ 1 s) = 2 req/s (2026-12-08).
- 85/85 tests (v0.2.1). Zero telemetry, ever.
- License: **AGPL-3.0-only** + dual licensing contact thomas.jingembed@proton.me
  (bge-m3 weights: MIT).

## 7. Identity rules at publication

« Thomas Jing » identity only (GitHub account `thomas-jing-embed`); never create an
explicit link between the real name and the project before the end of the Evotec
dispute; never post from another account.

## 8. China-specific honesty rules

- ModelScope wording: « weights verified on ModelScope via API (2026-11-23, 2026-12-10);
  not yet tested from a mainland network — feedback welcome » until a real test lands.
- **int8 via hf-mirror.com is NOT yet supported by the binary** (v0.2.1 download-host
  allowlist = huggingface.co / modelscope.cn only). Documented in README_ZH as
  「暂不可用 (v0.2.1)」, planned for v0.2.2 — do not announce it as working.
- Gitee/GitCode mirrors: announce only once they exist (Thomas's Saturday checklist,
  2026-12-12). The mcpproxy-go issue already uses « China mirrors planned for the
  2026-12-14 launch » — correct.

## 9. How this applies to README.md (only after M1's last commit)

1. Replace the intro/「Why」 wording so the pitch leads with the five claims of §1
   (current README leads with « local » — keep local, but lead with binary/MCP/auth).
2. Add the §4 vector-space warning next to the ModelScope config.
3. Replace « Nothing below has a promised date » with the dated targets of §3
   (explicitly labelled targets, not promises).
4. Fix the fp32 quickstart revision from `e44369c5` to the full 40-hex SHA
   `e44369c5623cc146f016da906583db4ee0e3488d` (the short form is rejected at startup
   by `requireSafeRevision` — verified in code 2026-12-10) and pin
   `JINGEMBED_MODEL_EXPECTED_SHA256` instead of `ALLOW_UNPINNED=true`.
5. Do not push, do not tag — Thomas coordinates.

*Cross-references: `gates-14-12.md` (verification report), `hellogithub.md`,
`article-oschina.md`, `issue-recrutement-testeurs-chinois.md`,
`checklist-thomas-samedi-12-12.md` — all in this folder.*
