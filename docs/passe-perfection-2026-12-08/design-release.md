# Design-release — passe perfection 2026-12-08 : notes finales v0.2.0 (EN/ZH), état de la release GitHub, plan d'application polish

**Agent** : design-release (enfant de lead). **Date de rédaction** : 2026-12-08 (~23:00–23:50, +01:00).
**Périmètre respecté** : écritures uniquement sous `docs/passe-perfection-2026-12-08/` ; aucun serveur lancé,
aucune mesure, `.bench-lock` non touché ; aucune modification du repo distant ni du code ; aucun secret en clair.
**Sources** : agent-33-polish.md (base), README.md/README_ZH.md (état réel), agent-24-comparatif.md,
audit-nuit-2026-12-07/agent-14.md, agent-28-fleet.md §3, agent-26-perf-plan.md (F20), API GitHub publique
(consultée sans token pendant la rédaction), `.github/workflows/release.yml` (HEAD local `da17fa5`).

---

# M1. État RÉEL de la release v0.2.0 (vérifié via l'API publique, ~2026-12-08T22:46Z, sans token)

| Point vérifié | État observé |
|---|---|
| Tag `v0.2.0` existe ? | **OUI** — pointe vers le commit `0d4393a6b697fc881186a3cdeabcb02e3699c5ce` (seul tag du repo). |
| Tag `v0.1.0` sur le remote ? | **NON** (l'API tags ne renvoie que `v0.2.0`) — cohérent avec « v0.1.0 jamais publié » des notes. |
| Nature du commit taggé | **Commit racine unique** (`parents: []`, +17 182/−0), auteur Thomas CAMPOS (thomas-jing-embed), 2026-12-08T22:20:28Z. **L'historique local des 43 commits a été squashé en un commit racine** — c'est ce que voit le public. |
| Commit `9005e28` (v0.1.0 local) sur le remote ? | **NON** (`GET /commits/9005e28` → 422 « No commit found »). Les notes disent bien « frozen locally… never published » — exact. |
| Release existe ? | **OUI** — id 474413518, nom « v0.2.0 », `draft:false`, `prerelease:false`, créée/publiée le **2026-12-08T22:24:58Z** par `github-actions[bot]`, **body: null** (aucune note posée à ce jour). |
| Nombre d'assets au moment de ma vérification | **4** (CI en cours de réparation, jambe Linux seule publiée) : `jing-embed-linux-x64.zip` (156 524 424 B), `jing-embed-linux-x64.zip.sha256` (143 B), `jing-embed-jar-linux-x64.zip` (96 412 290 B), `jing-embed-jar-linux-x64.zip.sha256` (147 B). **Manquants : windows-x64 et macos-arm64** (et leurs .sha256). |
| État cible (correctif CI) | **12 assets** : `jing-embed-{windows-x64,macos-arm64,linux-x64}.zip` + `jing-embed-jar-{windows-x64,macos-arm64,linux-x64}.zip` + 6 × `.sha256`. Noms confirmés dans `release.yml` (étapes « Archive jar », « Archive app-image », `files: target/dist/jing-embed-*.zip*`). |
| Cause du correctif (constatée, pas inventée) | HEAD local `da17fa5` « fix(ci): locate jpackage launcher per OS layout (Windows: app-image root, not bin/) + fail-fast:false on release matrix » ; le commentaire du workflow confirme : « le smoke windows rouge avait annulé la jambe macos → release incomplète (2026-12-08) ». Le fix n'était **pas encore poussé** au moment de ma vérification (le remote n'a que `0d4393a`). |

**Conséquence sur les notes finales** : elles décrivent l'**état cible** (12 fichiers, 6 archives nommées exactement),
avec une note « Publication » datée (annonce 2026-12-14, build GitHub Actions sur le tag, notes finalisées 2026-12-08).
La mention « 43 commits » a dû être **qualifiée** (cf. M2) car le public voit 1 commit racine squashé.

---

# M2. Notes finales EN/ZH — corrections appliquées à la base agent-33

Fichiers livrés : `data/release-notes-v020-EN.md` et `data/release-notes-v020-ZH.md` (strictement parallèles, mêmes sections, mêmes chiffres). Contenu intégral :

```markdown
[=== release-notes-v020-EN.md ===]
# Jing-Embed v0.2.0 (鲸维)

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
  macOS arm64, Linux x64, plus Quarkus fat-jar archives; all six archives ship
  with a `.sha256` checksum (12 files). Built by GitHub Actions on every `v*` tag.
- **48/48 tests green** (48 test methods, 2026-12-08).

## What changed since v0.1.0

v0.1.0 was frozen locally on 2026-11-30 (tag `v0.1.0`, commit `9005e28`) and never
published. Since then (43 commits in local history, squashed into the first public
commit): pinned SHA-256 model integrity with fail-closed startup, mandatory token
for remote exposure (REST + MCP), constant-time token comparison, char-bounded
batching queue (worst-case memory), `Retry-After` on 503, English console logs,
hardened CI (pinned runners, per-OS smoke tests, `versions:set` on tag), and the
dated measurement campaign of 2026-12-07.

## Measured performance

Reference machine for all measurements: AMD Ryzen 5 7520U (8 cores, iGPU), 16 GB RAM,
JDK 25, Windows, CPU-only, bge-m3 int8, short texts (29 tokens — the pinned bench.js
payload, counted 2026-12-08).
Reproduce: `scripts/bench.js --open-loop --rate <N> --warmup 50 --requests <N> --json`.

- **2026-11-30** — solo p50 ≈ 134 ms (~6.8 texts/s); closed-loop ceiling
  ≈ 9.3–9.4 texts/s (64 concurrent, 0 rejected).
- **2026-12-06** — tail latency, 512 requests/run: 16 concurrent → p50 1.74 s,
  p99 2.49 s; 64 concurrent → p50 6.86 s, p99 8.61 s; 0 rejected; RSS ≈ 1.27 GB
  under load.
- **2026-12-07** (night campaign, 3 reps) — open-loop capacity ≈ 5.3 texts/s single
  stream (fp32: 4.4); saturation knee 9.5–10 req/s; ≥ 12 req/s → 281–315 stable
  rejections (p50 of admitted: 34–38 s); warm-up matters (p99 −38 % after 50
  requests); length curve p50 ≈ 13 + 4.6·n ms (512 tokens → 2.4 s); one 512-token
  text in a batch of 8 slows the batch ×13.6; fp32 ×1.5–1.65 slower; worst-case
  memory 4.43 GB private commit (64 × 16 384 chars, 64 concurrent, 62/64 rejected
  with 503, server alive) — the queue is now char-bounded by default; 2 instances
  on one machine ≈ 1.0× throughput (isolation/HA, not speed).
- **2026-12-08** (same-machine comparison, pinned revision) — Jing-Embed's dense
  output is **identical (cos 1.000000)** to the pinned ONNX export over 60 texts
  (20 FR / 20 EN / 20 ZH); closed-loop 64-concurrent ≈ 6.5–7.1 texts/s, 0 rejected,
  RSS peak ≈ 1.24 GB. Same protocol: CrispEmbed v0.17.21 (Q8_0) at 1.3–1.6 texts/s
  (requests lost at 64 concurrent); bare onnxruntime on the same weights: 240 ms
  solo. TEI / Ollama / fastembed: not yet measured (2nd pass).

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
| `jing-embed-jar-windows-x64.zip` | Quarkus fat-jar, JRE not included |
| `jing-embed-jar-macos-arm64.zip` | Quarkus fat-jar, JRE not included |
| `jing-embed-jar-linux-x64.zip` | Quarkus fat-jar, JRE not included |

Each with a sibling `.sha256` — 12 files in total. Project license: Apache-2.0.
Model weights: MIT — check each model card before redistribution.

## Quick start

Windows: unzip → run `jing-embed.exe` → first start downloads the int8 model
(~570 MB) → `curl http://127.0.0.1:8848/v1/health`. Mainland China: see
`README_ZH.md` for the ModelScope configuration (fp32).

## Publication

- Announced **2026-12-14** (China launch per `docs/LANCEMENT-CHINE.md`).
- Built by GitHub Actions on the `v0.2.0` tag: 6 archives + 6 `.sha256` checksums.
- Release notes finalized 2026-12-08.
```

```markdown
[=== release-notes-v020-ZH.md ===]
# Jing-Embed v0.2.0（鲸维）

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
  macOS arm64、Linux x64；另有 Quarkus fat-jar 压缩包。6 个压缩包均附 `.sha256`
  校验文件（共 12 个文件），由 GitHub Actions 在每次 `v*` 标签时构建。
- **48/48 测试通过**（48 个测试方法，2026-12-08）。

## 相对 v0.1.0 的变化

v0.1.0 于 2026-11-30 在本地冻结（标签 `v0.1.0`，commit `9005e28`），从未公开发布。
此后 43 个提交（本地历史，已 squash 为第一个公开提交）：固定 SHA-256 模型完整性
（未固定即拒绝启动）、远程暴露强制令牌（REST + MCP）、常量时间令牌比较、按字符限流
的批处理队列（最坏内存）、503 附 `Retry-After`、控制台日志英文、CI 加固（runner
固定版本、各 OS 冒烟测试、tag 时 versions:set），以及 2026-12-07 的带日期测量。

## 实测性能

基准机器（全部测量）：AMD Ryzen 5 7520U（8 核，核显）、16 GB 内存、JDK 25、
Windows、纯 CPU、bge-m3 int8、短文本（29 tokens——固定修订版的 bench.js 载荷，
2026-12-08 计数）。
复现：`scripts/bench.js --open-loop --rate <N> --warmup 50 --requests <N> --json`。

- **2026-11-30**——单条 p50 ≈ 134 ms（约 6.8 条/秒）；闭循环上限 ≈ 9.3–9.4 条/秒
  （64 并发，0 拒绝）。
- **2026-12-06**——尾延迟，每轮 512 请求：16 并发 → p50 1.74 s、p99 2.49 s；
  64 并发 → p50 6.86 s、p99 8.61 s；0 拒绝；负载下 RSS ≈ 1.27 GB。
- **2026-12-07**（夜间实测，3 次重复）——开环容量 ≈ 5.3 条/秒单流（fp32：4.4）；
  饱和拐点 9.5–10 请求/秒；≥ 12 请求/秒 → 281–315 次稳定拒绝（被接纳请求
  p50 34–38 s）；预热有效（50 条后 p99 −38 %）；长度曲线 p50 ≈ 13 + 4.6·n 毫秒
  （512 tokens → 2.4 s）；8 条批次中混入 1 条 512 tokens 文本使整批慢 ×13.6；
  fp32 慢 ×1.5–1.65；最坏内存 4.43 GB 私有提交（64 × 16 384 字符、64 并发，
  62/64 被 503 拒绝，服务器存活）——队列现已默认按字符数限流；同机 2 实例
  ≈ 1.0× 吞吐（隔离/高可用，非提速）。
- **2026-12-08**（同机对比，固定修订版）——Jing-Embed 的稠密输出与固定 ONNX 导出
  **完全一致（cos 1.000000）**（60 条文本：20 法 / 20 英 / 20 中）；闭循环 64 并发
  ≈ 6.5–7.1 条/秒，0 拒绝，RSS 峰值 ≈ 1.24 GB。同协议：CrispEmbed v0.17.21（Q8_0）
  为 1.3–1.6 条/秒（64 并发丢请求）；相同权重的裸 onnxruntime：单条 240 ms。
  TEI / Ollama / fastembed：尚未实测（第二轮）。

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
| `jing-embed-jar-windows-x64.zip` | Quarkus fat-jar，不含 JRE |
| `jing-embed-jar-macos-arm64.zip` | Quarkus fat-jar，不含 JRE |
| `jing-embed-jar-linux-x64.zip` | Quarkus fat-jar，不含 JRE |

每个均附 `.sha256`——共 12 个文件。项目许可证：Apache-2.0。模型权重：MIT——
分发前请查看各模型卡。

## 快速开始

Windows：解压 → 运行 `jing-embed.exe` → 首次启动下载 int8 模型（约 570 MB）→
`curl http://127.0.0.1:8848/v1/health`。中国大陆：见 `README_ZH.md`
（ModelScope 配置，fp32）。

## 发布

- 公告日期：**2026-12-14**（中国发布按 `docs/LANCEMENT-CHINE.md` 计划推进）。
- 由 GitHub Actions 在 `v0.2.0` 标签上构建：6 个压缩包 + 6 个 `.sha256` 校验文件。
- 发布说明定稿于 2026-12-08。
```

### Corrections apportées à la base agent-33 (chacune sourcée)

| # | Sujet | Décision | Source |
|---|---|---|---|
| a | Tokens « ~28 » | **« 29 tokens » avec mention de la révision épinglée** (EN et ZH), datée 2026-12-08. Le README dit encore « ~28 tokens » → correction README proposée en M4 (P1) pour convergence ; les deux mentions « 27 tokens/27 token » du README sont CORRECTES (texte calibré 140 chars d'agent-14, autre texte) et restent inchangées. | agent-26 F20 (« 29 tokens réels, PAS 28 ni 37 — le tokenizer a changé avec l'épinglage de révision ») ; agent-24 §2 « ~29 tokens, bench.js v2 » ; agent-14 §4 « la nuit mesurait 37 » ; README EN:249/ZH:237. |
| b | RSS 1,27 GB | **Déplacé du bullet 2026-11-30 vers le bullet 2026-12-06** (le README le place sous la table p99 2026-12-06 ; EXIGENCES-PERFORMANCE « p99 MESURÉ le 2026-12-06 … RSS stable 1,27 Go »). | EXIGENCES-PERFORMANCE.md (chantier p99), README:259-269, agent-33 A7. |
| c | « 43 commits » | **Qualifié** : « 43 commits in local history, squashed into the first public commit » / « 43 个提交（本地历史，已 squash 为第一个公开提交） ». L'API montre 1 commit racine public ; « 43 commits » sec serait faux pour le lecteur. | API commits (parents: []), agent-33 §4 (« 43 commits jusqu'à HEAD »). |
| d | Table Artifacts | **6 noms exacts** (app-images + fat-jars) + « 12 files », conformes à `release.yml`. | release.yml (HEAD da17fa5), API releases (noms linux déjà présents). |
| e | Bullet 2026-12-08 ajouté | Comparatif même machine : cos **1.000000**, c64 6.5–7.1 t/s 0 rejet, RSS pic 1,24 GB, CrispEmbed 1.3–1.6 t/s, ORT nu 240 ms, TEI/Ollama pas encore mesurés. Aucune revendication de classement. | agent-24 §3/§5/§6/§7 ; README:296-310. |
| f | « No metrics endpoint yet » | **Conservée** (vraie pour v0.2.0 : les métriques sont planifiées D2, après le lancement Chine ; README Roadmap « Fleet features … D2 »). | README:377-378, agent-27. |
| g | Titres marque | EN « # Jing-Embed v0.2.0 (鲸维) », ZH « # Jing-Embed v0.2.0（鲸维）」 (parenthèses pleine chasse) — formes canoniques. | agent-33 §4 ; M5. |
| h | Note « Publication » datée | Section finale EN/ZH : annonce 2026-12-14, build GitHub Actions sur le tag, 12 fichiers, notes finalisées 2026-12-08. | M1 (API), LANCEMENT-CHINE.md:4. |
| i | 48/48 | Conservé ; **recompté moi-même** : 48 `@Test` + 1 `@TestProfile` dans 8 fichiers de test. | grep src/test, 2026-12-08. |
| j | C_SLO 2 req/s | **NON ajouté** — le README actuel ne le mentionne nulle part (chiffre flotte/D2 d'agent-28 §3) ; la règle de cohérence avec le README prime. À intégrer au README en D2 (agent-28 §3.5), pas dans les notes v0.2.0. | agent-28 §3.2 ; README (aucune occurrence « 2 req/s »). |

---

# M3. Commande exacte pour le lead

```powershell
gh release edit v0.2.0 --repo thomas-jing-embed/jing-embed --notes-file "docs\passe-perfection-2026-12-08\data\release-notes-v020-EN.md"
```

Notes d'application :
- **`edit`, pas `create`** : la release existe déjà (id 474413518, body null) — `edit` pose les notes sans toucher aux assets.
- **Ordre** : appliquer APRÈS le re-tag CI (une fois les 12 assets présents). Le step CI utilise `softprops/action-gh-release` avec `files:` uniquement (pas de `body:`), donc le re-run CI ne devrait pas écraser les notes — mais par prudence, poser les notes en dernier.
- **gh sur ce poste exige le token du compte propriétaire** (thomas-jing-embed) : c'est le lead qui gère l'authentification. **Je n'ai écrit ni ne dois écrire aucun token** ; rien de tel ne figure dans mes fichiers.
- Vérification après application : `gh release view v0.2.0 --repo thomas-jing-embed/jing-embed --json name,body,assets`.
- Les notes EN restent le body officiel (GitHub Releases est unifié, pas de body par langue) ; `release-notes-v020-ZH.md` sert de texte parallèle (HelloGitHub/OSCHINA/V2EX, README_ZH).

---

# M4. Liste d'application de la checklist polish agent-33 (état vérifié fichier par fichier, 2026-12-08 soir)

## P1 — avant jour J (vérification : **tous les P1 d'agent-33 sont DÉJÀ APPLIQUÉS** ✅)

| Item | Statut vérifié | Preuve |
|---|---|---|
| A1 (README 128→16 GB) | ✅ APPLIQUÉ | README.md:222 « 3.8 GB on a 16 GB machine — pure waste ». |
| C1 (PLAN-PRODUCTION 128→16 Go) | ✅ APPLIQUÉ | PLAN-PRODUCTION.md:76 « AMD Ryzen 5 7520U (8 cœurs), 16 Go RAM, JDK 25 ». |
| C2 (39/39 → 48/48, 4 occurrences) | ✅ APPLIQUÉ (4/4) | PLAN-PRODUCTION.md:15 « 48/48 tests » ; :81 « LANCEMENT-CHINE v0.2 : 48/48… » ; :202 « Build CPU vert (48/48) — FAIT le 2026-12-08 (39/39 le 2026-12-06, 43/43 le 2026-12-07) » ; LANCEMENT-CHINE.md:67 « 48/48 (2026-12-08 — REST, batch, vecteurs, config, downloader, provider, jeton, MCP) ». |
| C5 (POSITIONNEMENT v0.1 → v0.2, 2 titres) | ✅ APPLIQUÉ | POSITIONNEMENT.md:48 « ## MVP (v0.2 — première release publique le 2026-12-14, dense en API) » ; :56 « ## Lancement Chine (à la v0.2.0 stable, pas avant) ». |
| C6 (delta vérifié périmé) | ✅ APPLIQUÉ | POSITIONNEMENT.md:30 « **Notre delta vérifié (2026-12-08)** … CrispEmbed (v0.17.21) copie les 3 sorties mais sans MCP ni authentification … Jing-Embed v0.2.0 ne sert QUE le dense en API — sparse/ColBERT/hybride = roadmap. » |

**NOUVEAU P1 proposé par moi (cohérence notes ↔ README)** — remplacer, avant de poser les notes :
- README.md:249 : `short texts (~28 tokens):` → `short texts (29 tokens):`
- README_ZH.md:237 : `短文本（约 28 tokens）实测：` → `短文本（29 tokens）实测：`
(Motif : agent-26 F20 — 29 tokens réels sur la révision épinglée ; mes notes finales disent « 29 tokens ». Ne pas toucher aux deux « 27 tokens/27 token » — texte calibré différent, correct.)

## P2 — juste après jour J (si le temps manque)

| Item | Statut | Remplacement exact restant |
|---|---|---|
| B1 (parité machine ZH:237) | ❌ NON APPLIQUÉ | Remplacer `2026-11-30 于 Windows 开发机、纯 CPU、bge-m3 int8、短文本（约 28 tokens）实测：` par `2026-11-30 于 AMD Ryzen 5 7520U（8 核，核显）、16 GB 内存、JDK 25、Windows、纯 CPU、bge-m3 int8、短文本（29 tokens）实测：` (fusion avec le P1 « 29 tokens »). |
| A2 (guillemets français EN) | ❌ NON APPLIQUÉ | README.md:178 `« Jing-Embed ready »` → `"Jing-Embed ready"` ; :288 `« transparent quantization »` → `"transparent quantization"`. |
| C3 (jour J à fixer) | ❌ NON APPLIQUÉ | PLAN-PRODUCTION.md:85-86 `Jour J à fixer (proposition 2026-12-14)` → `Jour J confirmé le 2026-12-08 : lundi 2026-12-14 (STRATEGIE §4)`. |
| C4 (2 items plan déjà faits) | ❌ NON APPLIQUÉ | PLAN-PRODUCTION.md:87-88 item « Figer les révisions de modèles sur commit SHA… » et :93-94 item « bench.js open-loop exécuté et publié… » : marquer FAITS — révision int8 épinglée `2b34e84d…` (application.properties:81) + SHA-256 `16de7ea1…250bcb` (application.properties:64) ; campagne open-loop publiée (docs/audit-nuit-2026-12-07/ + README:277-292). |
| C7 (titre chiffres datés) | ✅ APPLIQUÉ | LANCEMENT-CHINE.md:58 « ## Chiffres à communiquer (chaque ligne porte sa date) ». |
| C8 (guide v0.1/Jing-Flow) | ❌ NON APPLIQUÉ | partie-04a-jing-embed.md:181 « **v0.2 — Le routeur « Jing-Flow »** » ; partie-13:211 « la release v0.1 publiera un jar… », :217 « à exécuter une fois la v0.1 gelée », :221/223 « release v0.1… v0.1 utilisable », :230/244 « La v0.1 est gelée… tag v0.1.0 … 9005e28 ». Ajouter la note datée d'agent-33 : `Note (2026-12-08) : la première release publique est v0.2.0 (2026-12-14) — dense en API + MCP natif (README Roadmap) ; le tag v0.1.0 (9005e28, 2026-11-30) est resté local ; Jing-Flow / mode équipe sont des versions ultérieures, pas « v0.2 ».` |

## P3 — micro-polish (après jour J, optionnel)

| Item | Statut | Remplacement exact restant |
|---|---|---|
| A3 | ❌ | README.md:5 `> **Status: MVP.**` → `> **Status: v0.2.0** (dense embeddings in API; sparse/ColBERT = roadmap).` |
| A4 | ❌ | README.md:17 + README_ZH.md:17 `Quarkus 3.40` → `Quarkus 3.40.1.2`. |
| A5 | ❌ | README.md:159 `~570 MB int8 (default)` → `~570 MB int8 (model file; full cache 592 MB)` ; README_ZH.md:152 idem en ZH. |
| A6 | ❌ | README.md:253-257 : ajouter après la 1re table perf `(2026-11-30; the 2026-12-06 tail-latency run below re-measures 16-concurrent at 9.1 texts/s — run-to-run spread.)` ; ZH:243 équivalent. |
| A7 | ❌ | README.md:269 `RSS stayed at ~1.27 GB under load.` → `RSS stayed at ~1.27 GB under load (2026-12-06).` ; README_ZH.md:261 idem. |
| B2 | ❌ | README_ZH.md:6 `完整定位见 [docs/POSITIONNEMENT.md](docs/POSITIONNEMENT.md)。` → `完整定位（法语）见 [docs/POSITIONNEMENT.md](docs/POSITIONNEMENT.md)。` |
| B3 | ❌ | README_ZH.md:142-143 : après « 模型（约 570 MB）首次启动时一次性下载。 » ajouter `每次 v* 标签都会由 GitHub Actions 构建 release（.github/workflows/release.yml）。` |

---

# M5. Vérification croisée marque/versions sur les notes finales

| Règle | Verdict |
|---|---|
| « Jing-Embed (鲸维) » en EN | ✅ titre EN `# Jing-Embed v0.2.0 (鲸维)` — parenthèses demi-chasse, seule occurrence du nom. |
| « Jing-Embed（鲸维）」 en ZH | ✅ titre ZH `# Jing-Embed v0.2.0（鲸维）` — parenthèses pleine chasse. |
| `jing-embed` pour le binaire | ✅ `jing-embed.exe`, noms d'artefacts `jing-embed-*` — jamais de camelCase parasite. |
| Apache-2.0 | ✅ notes « Project license: Apache-2.0 » / « 项目许可证：Apache-2.0 » — LICENSE Apache-2.0 confirmé sur le remote (commit 0d4393a). |
| Aucune mention « 3 sorties servies » | ✅ « Dense only » / « 仅稠密向量 » + roadmap sparse/ColBERT — aucune revendication de 3 sorties en API. |
| Aucune revendication de vitesse non mesurée | ✅ « No "fastest" claim » / « 没有「最快」声明 » ; le comparatif 2026-12-08 ne cite que des chiffres mesurés datés (agent-24). |
| Aucun secret | ✅ aucun token ni valeur sensible ; seuls des placeholders `<token>`. |

---

# Blocages / questions pour le lead

1. **« 43 commits »** : le chiffre vient d'agent-33 §4 (recomptage avant le squash et avant le commit CI). Le public voit 1 commit racine (+ bientôt le fix CI). J'ai gardé « 43 commits » avec la qualification « squashed into the first public commit » ; si tu préfères la forme minimale, remplace par « Since then (local history squashed into the first public commit): » — dis-moi et je corrige les deux fichiers.
2. **« 29 tokens » vs README « ~28 tokens »** : divergence assumée et documentée (M2a, M4). Applique le P1 « 29 tokens » du README dans la même passe que la pose des notes, sinon le lecteur verra les deux nombres côte à côte.
3. **Ordre de pose** : notes APRÈS le re-tag CI (12 assets) ; la release actuelle a un body null et 4 assets (Linux seulement) au moment de ma vérification (~22:46Z) ; le fix `da17fa5` n'était pas encore poussé.
4. **48/48** : si le correctif CI ou le re-tag ajoute des tests, re-vérifier le compte avant publication (recompté ce soir : 48 `@Test`).
5. **Non fait ici (hors de mon périmètre d'écriture)** : les corrections de fichiers README/PLAN-PRODUCTION/POSITIONNEMENT/LANCEMENT-CHINE/guide (M4) restent à appliquer par le lead — je ne peux écrire que sous `docs/passe-perfection-2026-12-08/`.

# Fichiers livrés par cet agent

- `docs/passe-perfection-2026-12-08/design-release.md` (ce rapport)
- `docs/passe-perfection-2026-12-08/data/release-notes-v020-EN.md`
- `docs/passe-perfection-2026-12-08/data/release-notes-v020-ZH.md`
