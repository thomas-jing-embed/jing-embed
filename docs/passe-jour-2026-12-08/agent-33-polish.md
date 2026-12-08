# Agent-33 — Axe perfection / polisseur : release notes v0.2.0, checklist polish README, proposition 503, cohérence de marque

**Date** : 2026-12-08 — **Machine de travail** : Windows, AMD Ryzen 5 7520U (16 Go RAM), JDK 25, Node 24.
**Méthode** : lecture intégrale des deux README, de `pom.xml`, `application.properties`, du code 503 (`ErrorMappers`, `DynamicBatchingEngine`, `OnnxEmbeddingEngine`, `EmbeddingMcpTools`), de la CI (`release.yml`), de `nginx.conf` et des docs stratégiques ; audit mécanique des liens/ancres par script Node (algorithme github-slugger) ; greps datés de marque/versions. **Aucune modification appliquée** (règle de l'axe : bug trouvé = documenté + correctif proposé, jamais appliqué). Aucun serveur lancé, aucun bench exécuté (je ne suis pas expérimentateur ; `.bench-lock` non touché).

**Fichiers livrés** :
- Ce rapport : `docs/passe-jour-2026-12-08/agent-33-polish.md`
- Données brutes : `data/agent-33-polish-links.json` (audit liens/ancres), `data/agent-33-polish-brand.json` (marque/versions/staleness S1-S12)
- Outil d'audit (rejouable) : `tools/agent-33-link-audit.mjs`

---

# 1. Release notes v0.2.0 — EN (prêtes à coller telles quelles dans GitHub Releases)

```markdown
# Jing-Embed v0.2.0 — 鲸维

First public release of Jing-Embed: a local embedding server for the DeepSeek /
Chinese stack — one binary, zero Python, zero Docker, data never leaves the machine.

> Released 2026-12-14. Every figure below is dated and reproducible (`scripts/bench.js`).

## What's in this release

- **bge-m3 ONNX engine** — int8 by default (`gpahal/bge-m3-onnx-int8`, 1024 dims,
  ~570 MB, downloaded once on first start); official fp32 (`BAAI/bge-m3`, ~2.3 GB)
  via HuggingFace or the ModelScope mirror (mainland China, no VPN). Model revisions
  pinned to commit SHA (2026-12-08); every model file verified against a pinned
  SHA-256 — a tampered or unpinned model refuses to start.
- **OpenAI-compatible REST** — `POST /v1/embeddings`, `GET /v1/models`,
  `GET /v1/health`, `GET /v1/healthz`.
- **Native MCP server** (Streamable HTTP, `/mcp`) — tools `embed` and `similarity`.
- **Shared token auth** — with `allow-remote=true`, REST **and** MCP require
  `Authorization: Bearer <token>`; binding beyond 127.0.0.1 without a token fails
  at startup.
- **Dynamic batching** (on by default) — concurrent requests merged into one
  inference pass: 2 ms window, max 64 texts, bounded queue (256 requests,
  char-bounded), 60 s max wait; overload → HTTP 503 with `Retry-After`.
- **Single binary** — jpackage app-images (bundled JRE, ~217 MB) for Windows x64,
  macOS arm64, Linux x64, plus Quarkus fat-jar archives; all six artifacts ship
  with a `.sha256` file. Built by GitHub Actions on every `v*` tag.
- **48/48 tests green** (2026-12-08).

## What changed since v0.1.0

v0.1.0 was frozen locally on 2026-11-30 (tag `v0.1.0`, commit `9005e28`) and never
published. Since then (43 commits): pinned SHA-256 model integrity with fail-closed
startup, mandatory token for remote exposure (REST + MCP), constant-time token
comparison, char-bounded batching queue (worst-case memory), `Retry-After` on 503,
English console logs, hardened CI (pinned runners, per-OS smoke tests, `versions:set`
on tag), and the dated measurement campaign of 2026-12-07.

## Measured performance

Reference machine for all measurements: AMD Ryzen 5 7520U (8 cores, iGPU), 16 GB RAM,
JDK 25, Windows, CPU-only, bge-m3 int8, short texts (~28 tokens).
Reproduce: `scripts/bench.js --open-loop --rate <N> --warmup 50 --requests <N> --json`.

- **2026-11-30** — solo p50 ≈ 134 ms (~6.8 texts/s); closed-loop ceiling
  ≈ 9.3–9.4 texts/s (64 concurrent, 0 rejected); RSS ≈ 1.27 GB under load.
- **2026-12-06** — tail latency, 512 requests/run: 16 concurrent → p50 1.74 s,
  p99 2.49 s; 64 concurrent → p50 6.86 s, p99 8.61 s; 0 rejected.
- **2026-12-07** (night campaign, 3 reps) — open-loop capacity ≈ 5.3 texts/s single
  stream (fp32: 4.4); saturation knee 9.5–10 req/s; ≥ 12 req/s → 281–315 stable
  rejections (p50 of admitted: 34–38 s); warm-up matters (p99 −38 % after 50
  requests); length curve p50 ≈ 13 + 4.6·n ms (512 tokens → 2.4 s); one 512-token
  text in a batch of 8 slows the batch ×13.6; fp32 ×1.5–1.65 slower; worst-case
  memory 4.43 GB private commit (64 × 16 384 chars, 64 concurrent, 62/64 rejected
  with 503, server alive) — the queue is now char-bounded by default; 2 instances
  on one machine ≈ 1.0× throughput (isolation/HA, not speed).

## Honest limits

- **Dense only.** The bge-m3 ONNX export produces `dense_vecs`, `sparse_vecs`,
  `colbert_vecs`, but v0.2.0 serves **only the dense output** — no sparse or
  ColBERT endpoint today (roadmap: sparse payload design → hybrid RRF recipe →
  ColBERT rerank).
- **No GPU numbers.** A CUDA build exists (`mvn clean package -P gpu`, fail-fast)
  but is not benchmarked; no speed or quality claim until measured.
- **No "fastest" claim.** No dated comparative benchmark against TEI / Ollama /
  CrispEmbed has been run yet; the figures above are single-machine.
- **No GraalVM native image** (planned for v2; ONNX+JNI documented as painful).
  The app-image bundles a JRE.
- **int8 vs fp32 quality is not "transparent"**: mean |Δcos| 0.008–0.015 over 111
  judged pairs, 5 verdict flips near the threshold (2026-12-07).
- **Default int8 model is HuggingFace-only**; mainland China uses fp32 via
  ModelScope (~2.3 GB download).
- **Rate limiting** (10 req/s + burst 30 per IP) ships as a reference nginx config
  (`docs/deploy/nginx.conf`), validated in CI — not built into the binary.
- No deb/rpm packages and no metrics endpoint yet (planned, no date promised).

## Artifacts

| File | Notes |
|---|---|
| `jing-embed-windows-x64.zip` | jpackage app-image, bundled JRE |
| `jing-embed-macos-arm64.zip` | jpackage app-image (macOS runner is arm64) |
| `jing-embed-linux-x64.zip` | jpackage app-image |
| `jing-embed-jar-*.zip` (3) | Quarkus fat-jar, JRE not included |

Each with a sibling `.sha256`. Project license: Apache-2.0. Model weights: MIT —
check each model card before redistribution.

## Quick start

Windows: unzip → run `jing-embed.exe` → first start downloads the int8 model
(~570 MB) → `curl http://127.0.0.1:8848/v1/health`. Mainland China: see
`README_ZH.md` for the ModelScope configuration (fp32).
```

---

# 2. Release notes v0.2.0 — ZH (prêtes à coller telles quelles)

```markdown
# Jing-Embed v0.2.0 —— 鲸维

Jing-Embed 首次公开发布：面向 DeepSeek / 中国技术栈的本地 Embedding 服务器——
单个二进制、零 Python、零 Docker、数据不出本机。

> 发布于 2026-12-14。文中所有数字均带日期、可复现（`scripts/bench.js`）。

## 本版本包含

- **bge-m3 ONNX 引擎**——默认 int8（`gpahal/bge-m3-onnx-int8`，1024 维，约 570 MB，
  首次启动一次性下载）；官方 fp32（`BAAI/bge-m3`，约 2.3 GB）可走 HuggingFace 或
  ModelScope 镜像（中国大陆免 VPN）。模型版本固定到 commit SHA（2026-12-08）；
  每个模型文件都校验固定的 SHA-256——被篡改或未固定的模型拒绝启动。
- **OpenAI 兼容 REST**——`POST /v1/embeddings`、`GET /v1/models`、
  `GET /v1/health`、`GET /v1/healthz`。
- **原生 MCP 服务器**（Streamable HTTP，`/mcp`）——工具 `embed` 与 `similarity`。
- **共享令牌鉴权**——`allow-remote=true` 时，REST 与 MCP 均要求
  `Authorization: Bearer <token>`；未配置令牌而监听 127.0.0.1 之外会在启动时直接失败。
- **动态批处理**（默认开启）——并发请求合并为一次推理：2 ms 窗口、最多 64 条、
  有界队列（256 请求，按字符数限流）、最长等待 60 s；过载 → HTTP 503 + `Retry-After`。
- **单个二进制**——jpackage 应用镜像（内置 JRE，约 217 MB），支持 Windows x64、
  macOS arm64、Linux x64；另有 Quarkus fat-jar 压缩包。6 个工件均附 `.sha256`
  校验文件，由 GitHub Actions 在每次 `v*` 标签时构建。
- **48/48 测试通过**（2026-12-08）。

## 相对 v0.1.0 的变化

v0.1.0 于 2026-11-30 在本地冻结（标签 `v0.1.0`，commit `9005e28`），从未公开发布。
此后 43 个提交：固定 SHA-256 模型完整性（未固定即拒绝启动）、远程暴露强制令牌
（REST + MCP）、常量时间令牌比较、按字符限流的批处理队列（最坏内存）、503 附
`Retry-After`、控制台日志英文、CI 加固（runner 固定版本、各 OS 冒烟测试、tag 时
versions:set），以及 2026-12-07 的带日期测量。

## 实测性能

基准机器（全部测量）：AMD Ryzen 5 7520U（8 核，核显）、16 GB 内存、JDK 25、
Windows、纯 CPU、bge-m3 int8、短文本（约 28 tokens）。
复现：`scripts/bench.js --open-loop --rate <N> --warmup 50 --requests <N> --json`。

- **2026-11-30**——单条 p50 ≈ 134 ms（约 6.8 条/秒）；闭循环上限 ≈ 9.3–9.4 条/秒
  （64 并发，0 拒绝）；负载下 RSS ≈ 1.27 GB。
- **2026-12-06**——尾延迟，每轮 512 请求：16 并发 → p50 1.74 s、p99 2.49 s；
  64 并发 → p50 6.86 s、p99 8.61 s；0 拒绝。
- **2026-12-07**（夜间实测，3 次重复）——开环容量 ≈ 5.3 条/秒单流（fp32：4.4）；
  饱和拐点 9.5–10 请求/秒；≥ 12 请求/秒 → 281–315 次稳定拒绝（被接纳请求
  p50 34–38 s）；预热有效（50 条后 p99 −38 %）；长度曲线 p50 ≈ 13 + 4.6·n 毫秒
  （512 tokens → 2.4 s）；8 条批次中混入 1 条 512 tokens 文本使整批慢 ×13.6；
  fp32 慢 ×1.5–1.65；最坏内存 4.43 GB 私有提交（64 × 16 384 字符、64 并发，
  62/64 被 503 拒绝，服务器存活）——队列现已默认按字符数限流；同机 2 实例
  ≈ 1.0× 吞吐（隔离/高可用，非提速）。

## 诚实的局限

- **仅稠密向量。** bge-m3 的 ONNX 导出产生 `dense_vecs`、`sparse_vecs`、
  `colbert_vecs`，但 v0.2.0 只提供**稠密输出**——今天没有任何 sparse 或 ColBERT
  接口（路线图：sparse 载荷设计 → 混合检索 RRF 方案 → ColBERT 重排）。
- **没有 GPU 数字。** CUDA 构建存在（`mvn clean package -P gpu`，快速失败）但未
  基准测试；实测之前不宣称任何速度或质量。
- **没有「最快」声明。** 尚未进行任何带日期的与 TEI / Ollama / CrispEmbed 的
  对比基准；以上均为单机数字。
- **没有 GraalVM 原生镜像**（v2 规划；ONNX+JNI 的难点已有公开记载）。
  应用镜像内置 JRE。
- **int8 与 fp32 质量并非「透明」**：111 对人工标注的 |Δcos| 均值 0.008–0.015，
  5 对在阈值附近翻转判决（2026-12-07）。
- **默认 int8 模型仅托管于 HuggingFace**；中国大陆使用 fp32 + ModelScope
  （下载约 2.3 GB）。
- **限流**（每 IP 10 请求/秒 + 突发 30）以参考配置 `docs/deploy/nginx.conf`
  提供，在 CI 中验证——未内置进二进制。
- 暂无 deb/rpm 包与指标接口（已规划，无承诺日期）。

## 工件

| 文件 | 说明 |
|---|---|
| `jing-embed-windows-x64.zip` | jpackage 应用镜像，内置 JRE |
| `jing-embed-macos-arm64.zip` | jpackage 应用镜像（macOS runner 为 arm64） |
| `jing-embed-linux-x64.zip` | jpackage 应用镜像 |
| `jing-embed-jar-*.zip`（3 个） | Quarkus fat-jar，不含 JRE |

每个均附 `.sha256`。项目许可证：Apache-2.0。模型权重：MIT——分发前请查看各模型卡。

## 快速开始

Windows：解压 → 运行 `jing-embed.exe` → 首次启动下载 int8 模型（约 570 MB）→
`curl http://127.0.0.1:8848/v1/health`。中国大陆：见 `README_ZH.md`
（ModelScope 配置，fp32）。
```

---

# 3. Checklist finale de polish — README EN/ZH + docs liées (corrections exactes)

**Résultat de l'audit mécanique** (script `tools/agent-33-link-audit.mjs`, exécuté 2026-12-08,
Node 24 ; données : `data/agent-33-polish-links.json`) : **README.md = 20 titres, 7 liens, 0 cassé ;
README_ZH.md = 19 titres, 3 liens, 0 cassé.** Les ancres `#configuration`, `#配置` et les 6 fichiers
référencés (POSITIONNEMENT, LANCEMENT-CHINE, README_ZH, nginx.conf, LICENSE) existent tous.
Les liens et ancres sont **sains** — la checklist porte donc sur les **chiffres et la parité EN/ZH**.

Priorités : **P1 = erreur factuelle ou chiffre public faux → corriger avant le push du 12-14.**
P2 = péremption/parité visible par l'utilisateur → corriger avant le jour J si le temps le permet,
au plus tard juste après. P3 = micro-polish optionnel.

## A. README.md (EN)

| # | P | Ligne | Texte actuel (extrait) | Correction exacte |
|---|---|---|---|---|
| A1 | P1 | 220 | `the JVM reserves 25 % of physical RAM for the heap (3.8 GB on a **128 GB machine** — pure waste)` | Remplacer `128 GB machine` par `16 GB machine`. 25 % de 128 Go = 32 Go, pas 3,8 Go ; la machine consignée fait 16 Go (README.md:246) et README_ZH.md:212 dit déjà « 16 GB 机器上约 3.8 GB ». **Erreur factuelle — l'EN contredit le ZH et la mesure.** |
| A2 | P2 | 177, 286 | `the « Jing-Embed ready » line` ; `« transparent quantization » is NOT confirmed` | Guillemets français dans un texte anglais → `the "Jing-Embed ready" line` ; `"transparent quantization" is NOT confirmed`. |
| A3 | P3 | 5 | `> **Status: MVP.**` | Au jour J, remplacer par `> **Status: v0.2.0** (dense embeddings in API; sparse/ColBERT = roadmap).` |
| A4 | P3 | 17 | `Quarkus 3.40` | `Quarkus 3.40.1.2` (version exacte du pom, déjà écrite dans POSITIONNEMENT.md:34). Idem ZH:17. |
| A5 | P3 | 158 | `~570 MB int8 (default)` (tableau First start) vs 592 MB mesuré l.160 | Ajouter la précision : `~570 MB int8 (model file; full cache 592 MB)` — évite l'apparente contradiction 570/592. Idem ZH:152. |
| A6 | P3 | 253 | 1re table perf : `16 concurrent requests × 1 text | ~1.9 s | 8.7 texts/s` face à la table p99 (l.262) `9.1 texts/s` | Les deux sont vraies (campagnes 2026-11-30 vs 2026-12-06) mais adjacentes. Ajouter après la 1re table : `(2026-11-30; the 2026-12-06 tail-latency run below re-measures 16-concurrent at 9.1 texts/s — run-to-run spread.)` Idem ZH:243. |
| A7 | P3 | 267 | `RSS stayed at ~1.27 GB under load.` | `RSS stayed at ~1.27 GB under load (2026-12-06).` — la phrase suit la table 2026-12-06 mais la date n'est pas répétée. Idem ZH:261. |

## B. README_ZH.md

| # | P | Ligne | Texte actuel | Correction exacte |
|---|---|---|---|---|
| B1 | P2 | 237 | `2026-11-30 于 Windows 开发机、纯 CPU、bge-m3 int8、短文本（约 28 tokens）实测：` | Aligner sur EN:246 (parité machine) : `2026-11-30 于 AMD Ryzen 5 7520U（8 核，核显）、16 GB 内存、JDK 25、Windows、纯 CPU、bge-m3 int8、短文本（约 28 tokens）实测：` |
| B2 | P3 | 6 | `完整定位见 [docs/POSITIONNEMENT.md](docs/POSITIONNEMENT.md)。` | L'EN précise « (FR) » ; le ZH doit dire `完整定位（法语）见 [docs/POSITIONNEMENT.md](docs/POSITIONNEMENT.md)。` |
| B3 | P3 | 142-143 | La section 打包 s'arrête à « 模型（约 570 MB）首次启动时一次性下载。 » | Ajouter la phrase CI (parité EN:147-149) : `每次 v* 标签都会由 GitHub Actions 构建 release（.github/workflows/release.yml）。` |

## C. Docs liées depuis les README (cohérence inter-docs — le lecteur du README y atterrit)

| # | P | Fichier:ligne | Constat | Correction exacte |
|---|---|---|---|---|
| C1 | P1 | docs/PLAN-PRODUCTION.md:76 | `Machine consignée : AMD Ryzen 5 7520U (8 cœurs), **128 Go RAM**, JDK 25` — reliquat de l'erreur 128 Go, alors que le même doc (l.169) dit « RAM réelle 16 Go (pas 128 — corrigé partout) » | `16 Go RAM` |
| C2 | P1 | docs/PLAN-PRODUCTION.md:15,81,202 et docs/LANCEMENT-CHINE.md:67 | `39/39 tests` (4 occurrences) alors que le build d'aujourd'hui est **48/48** | Remplacer par `48/48 (2026-12-08)` ; l.202 (historique « FAIT le 2026-12-06 22:41 ») : ajouter « ; 48/48 le 2026-12-08 » sans effacer l'historique |
| C3 | P2 | docs/PLAN-PRODUCTION.md:85 | `Jour J à fixer (proposition 2026-12-14)` | `Jour J confirmé le 2026-12-08 : lundi 2026-12-14 (STRATEGIE §4)` |
| C4 | P2 | docs/PLAN-PRODUCTION.md:87-88 et 93-94 | Items « Figer les révisions de modèles » et « bench.js open-loop exécuté et publié » encore listés comme à faire | FAITS : révisions épinglées (commit `4fd52eb`, app.properties:77) ; campagne open-loop publiée (docs/audit-nuit-2026-12-07/, README:275-292). Cocher/retirer ces 2 items de la liste des restes |
| C5 | P1 | docs/POSITIONNEMENT.md:48 et 56 | `## MVP (v0.1)` et `## Lancement Chine (à la v0.1 stable, pas avant)` | Renommer `## MVP (v0.2 — publié le 2026-12-14, dense en API)` et `## Lancement Chine (à la v0.2.0 stable)` — la première release publique est v0.2.0, jamais v0.1.0 |
| C6 | P1 | docs/POSITIONNEMENT.md:30 | `Notre delta vérifié (2026-11-30) : personne ne livre dans un seul exécutable sans Python les trois sorties de bge-m3 (dense + sparse + ColBERT) et un serveur MCP natif` — périmé (CrispEmbed copie les 3 sorties, 2026-12-08 ; et v0.2.0 ne sert QUE le dense en API) | Remplacer par : `Notre delta vérifié (2026-12-08) : personne ne livre aujourd'hui un seul exécutable sans Python qui sert les 3 sorties de bge-m3 ET parle MCP nativement ET s'authentifie. CrispEmbed (v0.17.21) copie les 3 sorties mais sans MCP ni authentification ; TEI/Ollama/Xinference = dense only ou MCP absent. Jing-Embed v0.2.0 sert le dense en API ; sparse/ColBERT/hybride = roadmap.` |
| C7 | P2 | docs/LANCEMENT-CHINE.md:58 | Titre `## Chiffres à communiquer (mesurés le 2026-11-23)` alors que les lignes portent des dates différentes (217 Mo = 2026-12-07 ; 39/39 = 2026-12-06) | Retitrer `## Chiffres à communiquer (chaque ligne porte sa date)` et dater chaque ligne ; tests → `48/48 (2026-12-08)` |
| C8 | P2 | docs/guide/partie-04a-jing-embed.md:181-182 ; partie-13-excellence-fonctionnelle.md:217-244 | Le guide raconte « v0.2 — le routeur Jing-Flow », « v0.2 — le mode équipe », « release v0.1 publiera un jar… », « à exécuter une fois la v0.1 gelée » | Ajouter une note datée dans chaque partie : `Note (2026-12-08) : la première release publique est v0.2.0 (2026-12-14) — dense en API + MCP natif (README Roadmap) ; le tag v0.1.0 (9005e28, 2026-11-30) est resté local ; Jing-Flow / mode équipe sont des versions ultérieures, pas « v0.2 ».` |

---

# 4. Cohérence de marque (jing-embed / 鲸维 / versions) — verdict

**Verdict global : marque cohérente, 0 anomalie de casse.** Preuves dans `data/agent-33-polish-brand.json` (grep daté du 2026-12-08) :

- **« Jing-Embed (鲸维) »** = forme canonique EN ; **« Jing-Embed（鲸维）」** (parenthèses pleine chasse) = forme ZH, cohérente dans les 21 occurrences du nom chinois (README EN/ZH, pom.xml:13, STRATEGIE, POSITIONNEMENT, EXIGENCES, LANCEMENT-CHINE, guide, textes d'acquisition).
- **`jing-embed`** (minuscules) réservé au binaire/artefact (`--name jing-embed`, nom MCP `serverInfo`) ; **`jingembed`** au préfixe de config et au package `io.jingembed.*` ; **`JINGEMBED_*`** aux variables d'environnement. **0 occurrence de « JingEmbed »** (casse chameau parasite) — rien à corriger.
- **Versions** : pom `0.2.0-SNAPSHOT` (pom.xml:9) ✓ ; `--app-version 0.2.0` dans les 2 README (EN:139, ZH:134) et le guide ✓ ; CI `versions:set` + `APP_VERSION` dérivés du tag (release.yml:146-153) ✓ ; `push-public.ps1` pose `v0.2.0` ✓ ; tag `v0.1.0` = objet annoté `7f6249910` → commit `9005e28` (2026-11-30 13:05), 43 commits jusqu'à HEAD — première release publique = v0.2.0, cohérent partout sauf les 2 sections du guide listées en C8.
- **Tests** : recompté 48 méthodes `@Test` réelles (8 fichiers) + 1 `@TestProfile` — « 48/48 » est exact ; la mention « 49 @Test » de roadmap-h1-2026.md:72 vient d'un comptage qui a capturé `@TestProfile` (S12, micro-correction).
- **12 corrections de staleness répertoriées** (S1-S12, toutes dans le JSON brand) : 2 erreurs « 128 Go » résiduelles (A1 + C1), 4 mentions « 39/39 » (C2), « jour J à fixer » (C3), 2 items plan déjà faits (C4), cadrage v0.1 de POSITIONNEMENT (C5-C6), dates mélangées LANCEMENT-CHINE (C7), guide v0.1/Jing-Flow (C8), pitch STRATEGIE §2.1 à ancrer « dense en API » pour les futurs rédacteurs publics (S11).

---

# 5. Proposition 503 : Retry-After cohérent + causes distinguées (queue_full / wait_timeout / shutting_down)

## 5.1 Constat daté (code lu le 2026-12-08)

`ErrorMappers.java:30-40` : tout `InferenceBusyException` → **503 + `Retry-After: 5` fixe** + corps
`{"error":{"message": <msg>,"type":"server_error","code":"overloaded"}}`. Or le message est **le même
(« server busy, retry shortly ») pour 4 chemins distincts**, et une 5e cause existe :

| Cause | Où (fichier:ligne) | Ce que le client voit aujourd'hui |
|---|---|---|
| **queue_full** (admission refusée : char-limit OU queue pleine OU `!running`) | `DynamicBatchingEngine.java:94-98` | 503, `Retry-After: 5`, message « server busy, retry shortly » |
| **wait_timeout** (attente > `wait-ms` 60 s) | `DynamicBatchingEngine.java:100-103` | idem (après 60 s d'attente réelle !) |
| **shutting_down** (`close()` pendant l'attente ; admission après close via `!running`) | `DynamicBatchingEngine.java:199-207` et `:94` | 503, `Retry-After: 5`, message « server shutting down » — un client invité à réessayer dans 5 s un serveur qui s'éteint |
| **slots_full** (batching désactivé, `inference-slots` saturé) | `OnnxEmbeddingEngine.java:274-281` | idem « server busy » |
| **worker_fault** (erreur interne du loop, catch-all) | `DynamicBatchingEngine.java:189-196` | déguisé en « busy » → le client retente une panne qui peut être persistante |

En plus, un **6e 503** existe côté proxy : le rate-limit nginx (`nginx.conf:67-68`, `limit_req_status 503`)
**sans Retry-After ni corps JSON** — pour le client, indifférenciable du 503 serveur. Or STRATEGIE §6
(palier 1) exige de les distinguer : le déclencheur de montée en charge = « 503 overloaded du SERVEUR,
jamais les 503 du rate limiting nginx ». Aujourd'hui rien ne permet cette distinction côté client.

Le `Retry-After: 5` actuel est **non mesuré** (ajouté en passe adverse 2026-12-07, PLAN-PRODUCTION §5.1
« Design : 503 sans Retry-After ») — il enfreint la règle « rien ne s'affirme sans mesure » à la première
occasion : à remplacer par des valeurs causales.

## 5.2 Proposition (pour v0.3, après le gel du jour J)

1. **`InferenceBusyException` enrichie** : `enum Reason { QUEUE_FULL, WAIT_TIMEOUT, SHUTTING_DOWN, SLOTS_FULL }` + champ `retryAfterSeconds`.
2. **Mapper** (`ErrorMappers.busy`) : `Retry-After` = valeur de la cause ; corps OpenAI inchangé sur
   `type: "server_error"` et `code: "overloaded"` (compat SDK), plus un champ **additif** `"cause"`
   (valeurs `queue_full | wait_timeout | shutting_down | slots_full`) et un message distinct par cause.
3. **Valeurs Retry-After proposées, chacune sur base mesurée** (recalibrables par E503) :
   - `queue_full` → **7 s** — un lot complet (64 textes) ≈ 6,8 s mesuré (2026-11-30/12-07) : attendre qu'un lot passe ;
   - `wait_timeout` → **15 s** — le client a déjà attendu 60 s ; 5 s = risque de tempête de retry ; 15 = hypothèse honnête, à mesurer ;
   - `shutting_down` → **120 s** — redémarrage humain/process (souvent la connexion meurt avant la réponse) ;
   - `slots_full` → **1 s** — inférence solo 27-28 tokens = 134 ms p50 mesuré (2026-11-30).
4. **worker_fault** → `IllegalStateException` → mapper 500 existant (jamais « busy » : un retry ne répare pas une panne interne).
5. **Admission après `close()`** → `Reason.SHUTTING_DOWN` (aujourd'hui noyée dans queue_full via `!running`).
6. **MCP cohérent** : `EmbeddingMcpTools.java:47-51,67-71` attrape tout en `{"error":"internal error"}` —
   la sémantique 503 est perdue côté MCP. Pour `InferenceBusyException` : renvoyer
   `{"error":"overloaded","cause":"<cause>","retryAfterSeconds":N}`.
7. **Proxy** : garder le 503 nginx **sans** `Retry-After` et le documenter : « 503 **avec** `Retry-After` = serveur saturé
   (cause dans le corps) ; 503 **sans** = rate-limit du proxy » — le discriminateur client exigé par STRATEGIE §6,
   à zéro risque. Ajouter une phrase dans README §Behind a reverse proxy (EN:332-335 / ZH:303-306).

## 5.3 Impact (franc)

- **Rétrocompat** : `code: "overloaded"` inchangé ; `cause` additif (les parseurs stricts ignorent un champ inconnu) ;
  seul le `message` change — aucun contrat n'existe aujourd'hui sur le texte du message.
- **SDK OpenAI** : honorent `Retry-After` au moins sur 429 ; le comportement sur 503 varie selon SDK/version —
  **ne rien affirmer sans test** (aucune mesure ici, à vérifier sur openai-python et openai-java).
- **CI `nginx-e2e`** : inchangée (compte les status codes, pas les en-têtes) — risque nul sur le pipeline.
- **Risque principal** : un `Retry-After` trop court sur `wait_timeout` créerait une avalanche de retries ;
  mitigé par 15 s et par le fait que le client a déjà subi 60 s d'attente.
- **Coût** : ~60 lignes (exception + mapper + 2 sites de jet) + tests ; aucune dépendance, aucun changement d'API de fond.

## 5.4 Tests proposés

| # | Niveau | Scénario (déterministe, moteur `RecordingEngine`/profil test) | Assertions |
|---|---|---|---|
| T503.1 | unitaire | char-limit dépassé (pattern existant `DynamicBatchingEngineTest:204-221`) | reason = `QUEUE_FULL`, retryAfter = 7 |
| T503.2 | unitaire | `wait-ms=50` + gate fermé | reason = `WAIT_TIMEOUT`, retryAfter = 15 |
| T503.3 | unitaire | `close()` avec requêtes en file (étend `closeUnblocksPendingAndRejectsNew:183-202`) | reason = `SHUTTING_DOWN`, retryAfter = 120 |
| T503.4 | unitaire | admission après `close()` | reason = `SHUTTING_DOWN` (pas `QUEUE_FULL`) |
| T503.5 | REST | mapper par cause (4 cas) | 503 + `Retry-After` attendu + corps `cause` exact + `code: overloaded` conservé |
| T503.6 | unitaire | `OnnxEmbeddingEngine` slots saturés (batching off) | reason = `SLOTS_FULL`, retryAfter = 1 |
| T503.7 | e2e | profil test `queue-char-limit=10` (pattern agent-27 T11) + flood | 503 certain, `cause` = `queue_full`, en-tête présent |
| E503 | **mesure** | après jour J, machine de référence : `node scripts/bench.js --open-loop --rate 12 --requests 400 --json` | tri des 503 par `cause` → recalibrer les valeurs (surtout `wait_timeout`) sur données réelles |

---

# 6. Limites de ma passe (honnêteté)

- Je n'ai **pas relancé le build ni les tests** (48/48 = état d'équipe vérifié ce matin ; j'ai recompté les `@Test` à 48 — cohérent). Je n'ai **pas lancé de serveur** et n'ai **pas touché `.bench-lock`** (axe polisseur, pas expérimentateur).
- L'audit d'ancres est une **implémentation locale de l'algorithme github-slugger** : fiable pour ces titres simples (ASCII + `配置`), mais la preuve finale est le clic post-push sur GitHub.
- Aucune vérification réseau : les README ne contiennent aucun lien http externe, et la page GitHub Releases n'existe pas encore (repo non créé au moment de ma passe).
- Toute correction listée ici est une **proposition textuelle exacte** ; je n'ai modifié aucun fichier hors `docs/passe-jour-2026-12-08/` — l'application revient au lead (règle de l'axe).

**Ordre recommandé au lead** : appliquer A1 + C1 + C2 + C5 + C6 (P1) avant le push du 12-14 ; coller les release notes (EN+ZH) dans la release ; décider C8 (guide) et la proposition 503 (v0.3) après le jour J.
