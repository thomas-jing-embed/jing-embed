# 01 — Synthèse de communication « ce que Jing-Embed apporte de nouveau, de neuf, de qualité » (EN + ZH)

**Auteur :** agent synthese (fil Champion, lead technique : lead).
**Date de rédaction :** 2026-12-21.
**Règle de rattachement :** toute affirmation publique est adossée au tableau 10 — `docs/verification-6-axes-2026-12-20/10-tableau-plus-value.md` — ou retirée.
**Statut :** livrable interne de préparation — rien n'est publié ; la porte de communication reste fermée jusqu'à un nouveau GO explicite de Thomas (décision 2026-12-21 : « pas encore »).
**Note veille (résolue 2026-12-21) :** la re-veille datée 2026-12-21 (rapport `02-re-veille-2026-12-21.md`, même dossier) CONFIRME tous les faits concurrentiels (aucun signal de pivot allumé au 21/12) et apporte UNE correction de notre propre veille du 20/12 : embeddings.cpp publie un GGUF bge-m3 + un serveur binaire zéro-Python dense-only depuis 2026-10-27 — correction INTÉGRÉE ci-dessous (bullet NEW « embeddings.cpp », réserve 8, garde-fou 10). Les faits concurrentiels portent leurs deux dates de vérification (2026-12-20 et 2026-12-21).
**Sources de rédaction (lues dans l'ordre) :** `10-tableau-plus-value.md` (la base), `09-rapport-final.md` (avec addendum daté 2026-12-21 ~10:45), `06-axe-plus-value.md`, `07-veille-2026-12-20.md`, `README.md`, `docs/STRATEGIE.md`, `docs/passe-lancement/pitch-honnete.md`.
**Objet :** synthèse globale « nouveau / neuf / qualité » — le document de communication principal ; il est la base de rédaction des futurs textes d'annonce, pas un texte d'annonce lui-même.
**Contexte acquis (rappel daté) :** la vérification 6 axes est terminée (2026-12-20/21), la contre-revue V4 Pro est soldée, les corrections sont fusionnées et poussées (main = 7580c94, CI verte runs 51-52 — toutes deux success, vérifiées via l'API GitHub 2026-12-21, 149/149 tests) ; le binaire v0.2.3 publié reste INTACT — les correctifs vivent dans la prochaine release.
**Usage de ce document :** toute communication future s'appuie sur les sections « réserves » et « ce qu'on ne doit pas dire » recopiées intégralement, jamais résumées ni édulcorées.
**Intégrations du lead (2026-12-21) :** faits de la re-veille 02 appliqués (embeddings.cpp, nuance Xinference `/v1/assistant/mcp`, retrait OpenRouter persistant). L'inspection vitrine 03 conclut : état public EN sain ; communication Chine BLOQUÉE (README_ZH public non corrigé, Z1-Z16 0/16) — conditions reportées dans `04-textes-annonce.md`. Contre-revue V4 Pro (05) soldée le 2026-12-21 : verdict technique GO AVEC RÉSERVES (0 bloquant, 1 majeur, 8 mineurs) ; corrections M-1 et m-1..m-8 appliquées dans ce document et dans 04 ; le GO final de communication appartient à Thomas.

---

## VERSION EN

### 1. NEW — what exists nowhere else (all competitor facts verified 2026-12-20, re-verified 2026-12-21 — report 02)

**The structural delta (verified 2026-12-20, shipped since v0.2.2 / v0.2.3): one single binary, zero Python, that serves the THREE bge-m3 heads — dense + sparse + ColBERT — plus native MCP (5 tools: `embed`, `similarity`, `embed_sparse`, `similarity_sparse`, `rerank`) plus an authenticated REST API (`POST /v1/embeddings`, OpenAI-compatible; beyond loopback, one bearer token is required on both REST and MCP — startup refuses otherwise).**

Verified 2026-12-20 and re-verified 2026-12-21 (report 02): no competitor ships this combination.

Honest qualifier, part of the claim and never omitted: the three heads are served by the default int8 export, while the official fp32 path (BAAI/bge-m3, the ModelScope / China route) serves dense only — a missing head is an explicit HTTP 400, never a silent fallback.

- **TEI (Hugging Face) — dense-only.** v1.10.1 (2026-12-02) is fixes only; the bge-m3 support issue #141 has been open since 2024-01-30 (42 👍); even complete dense on its ORT backend is still an unmerged PR (#1027, opened 2026-12-11). (verified 2026-12-20, re-verified 2026-12-21)
- **Ollama — dense-only, no native MCP.** v0.40.25 (2026-12-19) has neither sparse nor MCP; sparse issue #6230 open since 2024-08-07; MCP issue #7865 open since 2024-11-27 (222 👍), with both community MCP PRs closed without merge. (verified 2026-12-20, re-verified 2026-12-21)
- **Xinference — no embedding MCP server.** v5.1.0 (2026-12-20); historical MCP requests closed `not_planned` since 2025-04; MCP reachable only via third-party integrations (MaxKB, Dify, Xagent) or its commercial XMCP layer; its single MCP route (`/v1/assistant/mcp`) drives the console assistant (Xagent administration tools), not embeddings — qualified 2026-12-21. (verified 2026-12-20, re-verified 2026-12-21)
- **CrispEmbed v0.17.21 (2026-11-24, closest rival) — has the 3 heads, but 0 MCP / 0 auth.** One C++/ggml binary serves the 3 outputs — which is exactly why "3 outputs, unique in the world" is forbidden to us — but its own README says "no authentication". (verified 2026-12-20, re-verified 2026-12-21)
- **Vespa — heavy platform, native ONNX embedders documented (dense + ColBERT), but its canonical bge-m3 example encodes in Python**; "bge-m3 three heads without Python" is not observed there. Watch it at every release. (verified 2026-12-20, re-verified 2026-12-21)

- **embeddings.cpp — the closest structural neighbor: a zero-Python native server already exists in public reference.** A bge-m3 GGUF (384 MB, HF `chux0519/bge-m3-gguf-embeddings-cpp`) and prebuilt `embeddings_server` binaries are published since 2026-10-27/28 — dense only, REST OpenAI/TEI-compatible, optional API key, no MCP, no rerank. « One binary, zero Python » alone is therefore not the moat — the moat is the combination (3 heads + native MCP + authenticated REST + measured proof + China distribution). (verified 2026-12-21, report 02 — corrects our 2026-12-20 watch, which had missed it)

Sources of the dated competitor facts (with URLs): table 10 rows 4-5, `06-axe-plus-value.md` §5, `07-veille-2026-12-20.md` §1-2, `02-re-veille-2026-12-21.md` §2 — all re-verified 2026-12-21.

**Positioning (STRATEGIE, decision 2026-12-07): the lead arguments are, in order — native MCP + 3 heads + authenticated REST + measured proof + China distribution.**
"Offline / private / no quota" is argument #3, never #1: it is equalled by Ollama/TEI/Xinference and only matters to users with data to protect.
It is nonetheless re-strengthened by dated facts (verified 2026-12-20, re-verified 2026-12-21): SiliconFlow free models require real-name verification (实名认证) plus fixed account-level limits; Gitee AI bills ¥0.07/M tokens on large batches; OpenRouter withdrew its free embeddings model on 2026-11-13 (still withdrawn on 2026-12-21).

### 2. FRESH — the dated measurements (each figure: date + machine + protocol + reserve)

Machine for all figures below: AMD Ryzen 5 7520U (4 cores / 8 threads), 16 GB RAM, Windows, CPU only.

- **Latency, 2026-12-09** (3 scenarios × 3 reps, 0 rejection): p50 **174-179 ms** per short text (S1) vs Ollama F16 273-280 ms, fastembed fp32 383-901 ms, torch 2.15 fp32 **14-30 s**; S2 7.4-7.9 texts/s; S3 worst 1.17 s.
  Fairness reserve, stated not hidden: Jing runs int8 while the rivals run fp32/F16 (Ollama F16, fastembed/torch fp32 on 2026-12-09; TEI fp32 on 2026-12-11).
- **TEI, measured 2026-12-11** (same machine, same protocol; different days — stated): 186-202 ms in S1 — the honest solo gap is **≈ +7 %**, and Jing keeps ×1.7 in saturation (S2) and ×5-6 at 6 req/s (S3).
  TEI's reserves: Docker/WSL2 (its only Windows path), fp32, and its ORT backend caps batches at 8 sequences vs our 64.
- **Same-day pair, 2026-12-13** (both re-measured): Jing v0.2.2 at **133.7-153.9 ms** / 8.80-8.83 texts/s vs TEI at 197.9-225.3 ms / 4.08-4.42 texts/s — TEI is **22-41 % slower** (rep-by-rep (TEI−Jing)/TEI, derived from the published raw JSONs, 2026-12-21).
  Reserve: same calendar day, but ~14 h apart.
- **Throughput vs CrispEmbed Q8_0, 2026-12-08** (same machine, same texts, same protocol): Jing **3.4-7.1 texts/s** vs Crisp 1.1-1.7 texts/s (**×3-6**); p99 9.1 s vs > 70 s with ~15 requests lost per run at 64 concurrency — 0 rejected for Jing.
  Reserves: Crisp serializes requests (no batching — its architecture, not our protocol); the dense spaces differ (cos ≈ 0.98 — never mix both in one index).
- **Hybrid quality, 2026-12-19, bench settled by Thomas on 2026-12-21** (29 judged groups: 24 ZH + 5 FR): dense 22/24, RRF k=60 **24/24**.
  This is a **signal, not a proof** (small bench): pairs 14 (left unjudged) and 24 (Thomas maintains that doc 71 answers) were withdrawn on 2026-12-21; the 2 RRF gains are perfect ties broken by id (zero margin).
- **Rerank is EXPERIMENTAL, 2026-12-19** (frozen v0.2.3, bench settled 2026-12-21): 22/24 int8, 22/24 fp32, vs 24/24 for RRF alone — the MaxSim rerank **degrades** on this bench; it is never presented as a strength.

Raw JSONs of these campaigns live in the repo (`perf-comparatif` 2026-12-09, `tei-analyse-agent` 2026-12-11, `agent-24-comparatif` 2026-12-08, `passe-nuit-excellence-2026-12-13`, `passe-qualite-hybride-2026-12`); each figure traces back to table 10 rows 2-4.

### 3. QUALITY — the proof discipline

- **Every published figure carries date + named machine + protocol**, and the raw campaign JSONs live in the repo; negative results are published as-is.
- **Tests: 149/149 green** (2026-12-21, `mvn test`, 3 runs) on main (7580c94); **CI green (runs 51-52 — both success, verified via the GitHub API 2026-12-21)**.
  The published v0.2.3 binary remains **INTACT** — the merged fixes ship with the next release.
- **Security, fail-closed:** model files are SHA-256-pinned and a file without a pinned fingerprint refuses startup (active in the published v0.2.3 binary); MCP DNS-rebinding is blocked (hostile Origin → 403 — active in v0.2.3); restrictive CORS allow-list (v0.2.3); zero telemetry; AGPL-3.0. **Main-only, shipping with the next release** (the v0.2.3 binary does NOT enforce them): the token minimum of 16 characters when exposed (v0.2.3 only requires a non-blank token) and the automated DNS-rebinding/CORS/headers tests.
- **Memory, honestly reconciled (2026-12-14):** idle 1.24 GB (reduced warmup) / 4.45 GB (full warmup) / 8.69-9.11 GB after a 64 × 512-token dense batch — the last figure is not an idle number; plan ≥ 8 GB RAM per instance.
- **China-first distribution:** weights on ModelScope (API-verified 2026-11-23; full pinned path proven locally 2026-12-12; mirrors planned), license AGPL-3.0-only, zero telemetry.

Sources: `09-rapport-final.md` axes 1-5 + addendum, README (Security, Performance measured, JVM flags), `10-tableau-plus-value.md`.

### RESERVES — mandatory, they qualify every claim above

1. **One machine only** (Ryzen 5 7520U, 4 cores, 16 GB, Windows, CPU only), zero external reproduction → **"fastest in the world" is FORBIDDEN**: zero GPU measured, and TEI sits ≈ 7 % away in solo.
2. **29 groups = a small bench** → "signal, not proof"; pairs 14 and 24 withdrawn on 2026-12-21 (14 left unjudged; 24: Thomas maintains doc 71 answers); the 2 RRF gains are ties broken by id (zero margin).
3. **int8 is HuggingFace-only**: mainland China without a VPN uses fp32 via ModelScope (~2.3 GB, ×1.5-1.65 slower); the path was proven locally on 2026-12-12 but has never been tested from a Chinese network.
4. **The E6 real drain has not been executed**; multi-machine scaling is not proven.
5. **TEI was measured with one arm tied** (Docker/WSL2, fp32, batch cap 8); the solo gap is **≈ +7 % (2026-12-11)** and **22-41 % (2026-12-13, rep-by-rep from the raw JSONs — the +19-29 % range of report 09 §4.5 was not reproducible and was corrected at the base on 2026-12-21, GO Thomas; cf. 05-contre-revue m-8)**.
6. **Jing runs int8 vs rivals in fp32/F16** — a fairness reserve in our favour.
7. **Zero revenue** (reputation asset); **no hosted service** (we host the distribution, not a cloud); **plan ≥ 8 GB RAM per instance** (the 8.69-9.11 GB figure is after a dense batch, not idle).
8. **embeddings.cpp already publishes a zero-Python native embedding server** (bge-m3 GGUF since 2026-10-27, dense-only, no MCP, optional auth) — « one binary without Python » is not unique on its own; our claim is the combination (verified 2026-12-21, report 02).

### DO NOT SAY — guardrails (faithful to table 10)

1. "Fastest in the world" — no public dated GPU benchmark; refutable in one search.
2. "×3-6 vs CrispEmbed" without machine + date + protocol + reserves.
3. "Our hybrid beats dense" without "signal, not proof" and the tie-breaking reserve.
4. The rerank presented as a strength — it is experimental and it degrades.
5. "Jing is 1.27× faster" — a THIRD-PARTY claim (a-ivanovitch/bge-m3-onnx model card), undated and not reproduced by us; attribution is mandatory if ever mentioned.
6. "3 outputs, unique in the world" — false since CrispEmbed.
7. "Xinference has no MCP" without the commercial-XMCP / third-party integrations (MaxKB, Dify, Xagent) precision.
8. Any throughput extrapolation ("N instances = N×") — refuted same-machine on 2026-12-07.
9. Any GPU promise, any quality promise beyond the bench, any "production-ready" claim beyond what was tested.
10. "The only one-binary zero-Python embedding server" — false since embeddings.cpp (dense-only, published 2026-10-27); our uniqueness is the combination, never a single feature (added 2026-12-21, report 02).

---

## 中文版 (ZH) — 忠实翻译：同一事实、同一数字、同一保留意见

### 1. 独有 — 别处不存在的东西（所有竞品事实均于 2026-12-20 核查、2026-12-21 复核 — 报告 02）

**结构性差距（2026-12-20 核查；自 v0.2.2 / v0.2.3 起已交付）：一个二进制文件、零 Python，同时服务 bge-m3 的三种输出——稠密 + 稀疏 + ColBERT——外加原生 MCP（5 个工具：`embed`、`similarity`、`embed_sparse`、`similarity_sparse`、`rerank`）和带认证的 REST API（`POST /v1/embeddings`，兼容 OpenAI；暴露到 loopback 之外时，REST 与 MCP 必须携带同一个 Bearer 令牌，否则启动即拒绝）。**

经 2026-12-20 核查、2026-12-21 复核（报告 02）：没有任何竞品交付这一组合。

诚实限定（属于主张本身，永不省略）：三种输出由默认的 int8 导出模型提供；官方 fp32 路径（BAAI/bge-m3，即 ModelScope / 中国路线）只提供稠密输出——缺少的输出返回显式 HTTP 400，绝不静默降级。

- **TEI（Hugging Face）——仅稠密。** v1.10.1（2026-12-02）只有修复；bge-m3 支持需求 #141 自 2024-01-30 起一直未关闭（42 👍）；连 ORT 后端的完整稠密支持也仍是未合并的 PR（#1027，2026-12-11 提出）。（2026-12-20 核查，2026-12-21 复核）
- **Ollama——仅稠密、无原生 MCP。** v0.40.25（2026-12-19）两者皆无；稀疏需求 #6230 自 2024-08-07 未关闭；MCP 需求 #7865 自 2024-11-27 未关闭（222 👍），两个社区 MCP PR 均被关闭且未合并。（2026-12-20 核查，2026-12-21 复核）
- **Xinference——无 embedding MCP 服务器。** v5.1.0（2026-12-20）；历史 MCP 请求自 2025-04 起以 `not_planned` 关闭；MCP 只能经由第三方集成（MaxKB、Dify、Xagent）或其商业 XMCP 层获得；其唯一一条 MCP 路由（`/v1/assistant/mcp`）驱动的是控制台助手（Xagent 管理工具），并非 embeddings——2026-12-21 已定性。（2026-12-20 核查，2026-12-21 复核）
- **CrispEmbed v0.17.21（2026-11-24，最接近的对手）——有 3 种输出，但 0 MCP / 0 认证。** 一个 C++/ggml 二进制即可服务 3 种输出——正因如此「3 种输出，世界唯一」对我们禁用——但其 README 自述「no authentication」。（2026-12-20 核查，2026-12-21 复核）
- **Vespa——重型平台，文档化原生 ONNX embedder（稠密 + ColBERT），但其典型 bge-m3 示例用 Python 编码**；「零 Python 的三输出 bge-m3」未在彼处观察到。每次发布都需复查。（2026-12-20 核查，2026-12-21 复核）

- **embeddings.cpp——最接近的结构邻居：公开参考中已存在零 Python 的原生服务器。** bge-m3 的 GGUF（384 MB，HF `chux0519/bge-m3-gguf-embeddings-cpp`）与预编译的 `embeddings_server` 二进制自 2026-10-27/28 起发布——仅稠密、REST 兼容 OpenAI/TEI、API 密钥可选、无 MCP、无 rerank。「一个二进制、零 Python」本身并非护城河——护城河是组合（3 种输出 + 原生 MCP + 带认证 REST + 实测证据 + 中国分发）。（2026-12-21 核查，报告 02——修正我们 2026-12-20 的疏漏）

以上竞品事实的来源（含 URL）：表 10 第 4-5 行、`06-axe-plus-value.md` §5、`07-veille-2026-12-20.md` §1-2、`02-re-veille-2026-12-21.md` §2——均于 2026-12-20 查阅、2026-12-21 复核。

**定位（STRATEGIE，2026-12-07 决定）：主打的论据依次是——原生 MCP + 3 种输出 + 带认证的 REST + 有实测证据 + 中国分发。**
「离线 / 私有 / 无配额」是第 3 号论据，绝不第 1：它已被 Ollama/TEI/Xinference 追平，只对有数据需要保护的用户有意义。
但它正被带日期的事实重新加强（2026-12-20 核查，2026-12-21 复核）：SiliconFlow 免费模型要求实名认证 + 账号级固定限额；Gitee AI 大批量按 ¥0.07/百万 token 计费；OpenRouter 于 2026-11-13 下架了免费 embedding 模型（2026-12-21 仍未回归）。

### 2. 实测 — 最新带日期的数据（每个数字：日期 + 机器 + 协议 + 保留意见）

以下所有数据的机器：AMD Ryzen 5 7520U（4 核 / 8 线程），16 GB 内存，Windows，仅 CPU。

- **延迟，2026-12-09**（3 个场景 × 3 次重复，0 拒绝）：短文本 p50 **174-179 ms**（S1），对比 Ollama F16 273-280 ms、fastembed fp32 383-901 ms、torch 2.15 fp32 **14-30 s**；S2 7.4-7.9 文本/秒；S3 最差 1.17 s。
  公平性保留意见（如实声明，不隐瞒）：Jing 用 int8，对手用 fp32/F16（Ollama F16，fastembed/torch fp32 为 2026-12-09 所测；TEI fp32 为 2026-12-11 所测）。
- **TEI，2026-12-11 实测**（同机、同协议；日期不同——如实声明）：S1 186-202 ms——诚实的单发差距约为 **+7 %**，Jing 在饱和场景（S2）保持 ×1.7，在 6 请求/秒（S3）保持 ×5-6。
  TEI 的保留意见：Docker/WSL2（其 Windows 唯一路径）、fp32、其 ORT 后端批处理上限 8 条（我们为 64）。
- **同日对比，2026-12-13**（双方同日重测）：Jing v0.2.2 **133.7-153.9 ms** / 8.80-8.83 文本/秒，对比 TEI 197.9-225.3 ms / 4.08-4.42 文本/秒——TEI 慢 **22-41 %**（逐次对比 (TEI−Jing)/TEI，2026-12-21 自公开原始 JSON 推导；报告 09 §4.5 的 +19-29 % 无法从 JSON 复现，已于 2026-12-21 依 Thomas 的 GO 在源头修正，见 05 号报告 m-8）。
  保留意见：同一自然日，但相隔约 14 小时。
- **吞吐对比 CrispEmbed Q8_0，2026-12-08**（同机、同文本、同协议）：Jing **3.4-7.1 文本/秒**，对比 Crisp 1.1-1.7 文本/秒（**×3-6**）；p99 9.1 s 对比 > 70 s，64 并发下 Crisp 每轮丢失约 15 个请求——Jing 0 拒绝。
  保留意见：Crisp 串行处理请求（无批处理——其架构如此，非我们的协议所致）；双方稠密向量空间不同（cos ≈ 0.98——绝不可混用同一索引）。
- **混合检索质量，2026-12-19，测试集经 Thomas 于 2026-12-21 定案**（29 组人工判定：24 中文 + 5 法文）：稠密 22/24，RRF k=60 **24/24**。
  这是**信号，不是证明**（小规模测试集）：第 14 组（未判定）与第 24 组（Thomas 坚持第 71 号文档回答该问题）于 2026-12-21 撤回；RRF 的 2 个增益是满分平局按 id 裁定（零优势）。
- **Rerank 为实验性功能，2026-12-19**（冻结的 v0.2.3，测试集 2026-12-21 定案）：int8 22/24，fp32 22/24，对比 RRF 单独 24/24——MaxSim rerank 在此测试集上**降低**质量；绝不作为卖点呈现。

这些实测的原始 JSON 存于仓库（`perf-comparatif` 2026-12-09、`tei-analyse-agent` 2026-12-11、`agent-24-comparatif` 2026-12-08、`passe-nuit-excellence-2026-12-13`、`passe-qualite-hybride-2026-12`）；每个数字都对应表 10 第 2-4 行。

### 3. 严谨 — 证据纪律

- **每个公开数字都带日期 + 明确机器 + 协议**，实测原始 JSON 存于仓库；负面结果照实发布。
- **测试：149/149 通过**（2026-12-21，`mvn test`，3 次运行），main = 7580c94；**CI 通过（第 51-52 次运行——均 success，2026-12-21 经 GitHub API 复核）**。
  已发布的 v0.2.3 二进制保持**原样**——合并的修复将在下一个版本发布。
- **安全，fail-closed：** 模型文件以 SHA-256 固定指纹校验（无指纹的文件拒绝启动，已发布的 v0.2.3 二进制中生效）；MCP DNS-rebinding 已拦截（恶意 Origin → 403，v0.2.3 中生效）；CORS 受限白名单（v0.2.3）；零遥测；AGPL-3.0。**仅存在于 main、随下一个版本发布**（v0.2.3 二进制并不强制）：对外暴露时令牌 ≥ 16 字符（v0.2.3 仅要求非空令牌）与 DNS-rebinding/CORS/headers 自动化测试。
- **内存，如实对账（2026-12-14）：** 空闲 1.24 GB（缩减预热）/ 4.45 GB（完整预热）/ 8.69-9.11 GB（64×512 稠密批次之后）——最后一个数字不是空闲值；按每实例 ≥ 8 GB 内存规划。
- **中国优先的分发：** 权重在 ModelScope（2026-11-23 经 API 验证；完整固定指纹路径 2026-12-12 本地验证；镜像站计划中），许可证 AGPL-3.0-only，零遥测。

来源：`09-rapport-final.md` 轴 1-5 + 附记、README（Security、Performance measured、JVM flags）、`10-tableau-plus-value.md`。

### 保留意见（必读——约束上面每一条主张）

1. **仅一台机器**（Ryzen 5 7520U，4 核，16 GB，Windows，仅 CPU），零外部复现 → **禁止「世界最快」**：零 GPU 实测，且 TEI 单发只差约 7 %。
2. **29 组 = 小规模测试集** → 「信号，不是证明」；第 14 组与第 24 组于 2026-12-21 撤回（14 未判定；24：Thomas 坚持第 71 号文档回答）；RRF 的 2 个增益是平局按 id 裁定（零优势）。
3. **int8 仅 HuggingFace 提供**：中国大陆无 VPN 时走 ModelScope fp32（约 2.3 GB，慢 ×1.5-1.65）；该路径已于 2026-12-12 本地验证，但从未在中国网络实测。
4. **E6 真实优雅停机尚未执行**；多机扩展未获证明。
5. **TEI 是「绑着一只手」测的**（Docker/WSL2、fp32、批处理上限 8）；单发差距为 **约 +7 %（2026-12-11）** 与 **22-41 %（2026-12-13，逐次对比自原始 JSON——报告 09 §4.5 的 +19-29 % 不可复现，已于 2026-12-21 依 Thomas 的 GO 在源头修正，见 05 号报告 m-8）**。
6. **Jing 用 int8，对手用 fp32/F16**——此保留意见对我们有利。
7. **零收入**（声誉资产）；**无托管服务**（我们托管分发，不托管云）；**按每实例 ≥ 8 GB 内存规划**（8.69-9.11 GB 为稠密批次后的数值，非空闲值）。
8. **embeddings.cpp 已发布零 Python 的原生 embedding 服务器**（bge-m3 GGUF 自 2026-10-27，仅稠密、无 MCP、认证可选）——「一个二进制、无 Python」本身并非独有；我们的主张是组合（2026-12-21 核查，报告 02）。

### 禁止说法（红线——忠实转述表 10）

1. 「世界最快」——没有公开的带日期 GPU 基准；一次搜索即可反驳。
2. 「比 CrispEmbed 快 ×3-6」却不带机器 + 日期 + 协议 + 保留意见。
3. 「我们的混合检索胜过稠密」却不带「信号，不是证明」和平局裁定保留。
4. 把 rerank 当卖点——它是实验性的，且降低质量。
5. 「Jing 快 1.27×」——这是**第三方**声明（a-ivanovitch/bge-m3-onnx 模型卡），无日期、我们未复现；如提及必须标注归属。
6. 「3 种输出，世界唯一」——自 CrispEmbed 起即为错误。
7. 「Xinference 没有 MCP」却不提商业 XMCP / 第三方集成（MaxKB、Dify、Xagent）。
8. 任何吞吐外推（「N 实例 = N×」）——2026-12-07 同机实测已反驳。
9. 任何 GPU 承诺、任何超出测试集的质量承诺、任何超出实测范围的「production-ready」。
10. 「唯一的一个二进制零 Python embedding 服务器」——自 embeddings.cpp（仅稠密，2026-10-27 发布）起即为错误；我们的独有性是组合，绝不是单一特性（2026-12-21 补充，报告 02）。

---

## Traçabilité « tableau 10 → document » (aide interne de contre-revue, FR)

Chaque affirmation ci-dessus renvoie au tableau 10 (`docs/verification-6-axes-2026-12-20/10-tableau-plus-value.md`) :

| Rang du tableau 10 | Où couvert |
|---|---|
| 1 — Offline / privé / sans quota (argument n°3, jamais n°1) | EN §1 « Positioning », ZH §1 「定位」 |
| 2 — ×3-6 vs CrispEmbed Q8_0 | EN §2 « Throughput vs CrispEmbed », ZH §2 「吞吐对比」 |
| 3 — 174-179 ms vs torch 14-30 s (+ TEI 186-202 ms, écart solo ≈ +7 %) | EN §2 « Latency » + « TEI », ZH §2 「延迟」 + 「TEI」 |
| 4 — 3 têtes + hybride RRF sans Python | EN §1 « Structural delta » + §2 « Hybrid quality » (chiffres banc soldé 2026-12-21 — décision Thomas, voir `09-rejugement-paires-2026-12-21.md` : 22/24 · 24/24 · 22/24 par défaut ; 22/25 · 25/25 · 22/25 si la paire 14 est réintégrée), ZH §1 「结构性差距」 + §2 「混合检索质量」 |
| 5 — MCP natif + auth fail-closed | EN §1 « Structural delta », ZH §1 「结构性差距」 |
| 6 — 1,27× = revendication TIERCE (a-ivanovitch, non datée, non reproduite) | EN §DO NOT SAY n°5, ZH §禁止说法 n°5 |
| Limites transversales 1-5 | EN §RESERVES 1-7, ZH §保留意见 1-7 |
| « Ce qu'on ne doit pas dire » 1-9 | EN §DO NOT SAY 1-9, ZH §禁止说法 1-9 |
| Faits de la re-veille 02 (embeddings.cpp, nuance Xinference `/v1/assistant/mcp`, retrait OpenRouter persistant) | EN §1 bullet embeddings.cpp + RESERVES 8 + DO NOT SAY 10 ; ZH §1 对应条目 + 保留意见 8 + 禁止说法 10 |
| Corrections contre-revue V4 Pro (05, 2026-12-21) | appliquées : §QUALITY distinction main/binaire publié (M-1) ; fourchette TEI 13/12 re-dérivée 22-41 % — le « +19-29 % » de 09 §4.5 était NON reproductible depuis les JSON ; base corrigée le 2026-12-21 sur GO Thomas (m-8) ; CI runs 51-52 (m-2) ; CrispEmbed v0.17.21 (m-3) ; ≥ 8 Go en réserve 7 (m-4) |

---

**Récapitulatif (livrable 1) :** le document compte 108 phrases de contenu (en-tête 9, EN 49, ZH 49, traçabilité 1) et chacune est adossée au tableau 10 (`docs/verification-6-axes-2026-12-20/10-tableau-plus-value.md`) ou à ses sections « limites transversales » et « ce qu'on ne doit pas dire » — toute affirmation non adossée a été retirée.
