# 04 — Axe Design / expérience premier contact (audit « œil neuf »)

**Auteur :** agent `design` (équipe Champion, axe 4). **Date :** 2026-12-20 (audit 22:17 → 23:08, heure de Paris).
**Méthode :** lecture intégrale de README.md (591 l.), README_ZH.md (475 l., working tree — session ZH propriétaire, lecture seule), docs/POSITIONNEMENT.md, docs/recette-hybride.md, docs/LANCEMENT-CHINE.md (working tree, lecture seule), src/main/resources/application.properties, code de contrôle (ModelConfig, EmbeddingMcpTools, ModelDownloader), pom.xml, .github/workflows/release.yml ; `git ls-files` pour chaque lien ; `git status`/`git tag` pour l'état de commit. **Aucun fichier modifié hors ce rapport.**

---

## 1. Verdict exécutif

**README EN : bon, très honnête, mais 4 accrocs P1 avant communication.** Le parcours « télécharger → lancer → curl → première requête » fonctionne techniquement (ports 8848 partout, commandes correctes, chiffres datés, réconciliation mémoire T18 impeccable). Mais : (1) **aucune URL de téléchargement** dans tout le README — « from GitHub Releases / Gitee / GitCode » sans lien ; (2) **la roadmap ignore v0.2.3** (dernière entrée = v0.2.2, alors que v0.2.3 est « Latest » depuis le 15/12) ; (3) **la FAQ VPN répond « Yes »** sans dire que l'int8 par défaut exige un VPN en Chine (seul le fp32 ModelScope en est exempt) ; (4) l'exemple Chine EN utilise une **révision SHA courte (`e44369c5`)** alors que le chemin prouvé (RESULTAT-2026-12-12) exige les 40 hex.

**README_ZH : bloquant pour un lecteur chinois — périmé sur ~15 points, dont 4 affirmations fausses.** Statut « v0.2.1 dense-only » (faux depuis v0.2.2), hf-mirror « prévu en v0.2.2 » (décision inverse : refusé), roadmap promettant v0.3 sparse+ColBERT et v0.4 hybride « à venir » (livrés le 2026-12-13), TEI « 未实测 » (mesuré les 11 et 13/12). La session ZH le modifie actuellement (working tree `M`) : ce rapport documente ce qui reste faux **au soir du 20/12**.

**Docs satellites : POSITIONNEMENT.md contredit le README** (« v0.2.0 ne sert QUE le dense… hybride = roadmap », L31) — un lecteur qui suit le lien depuis l'en-tête du README reçoit le contraire de la réalité livrée. recette-hybride.md est cohérente (C7 appliqué) mais titrée « (v0.3) » et **non liée depuis le README** (invisible).

**Liens : tous les liens directs du README (EN+ZH) existent et sont committés.** Le piège 404 est de **second degré** : README → LANCEMENT-CHINE.md → `docs/deploy/nginx-expose.conf` (untracked au 20/12) et → `docs/passe-lancement/` (dossier entier untracked) : 4 liens cassés sur un clone. La réserve historique « docs/passe-code-2026-12-14/ non committé » est **soldée** (committé en 3ee3168, vérifié `git ls-files`).

**Config table : 25 propriétés vérifiées exactes** (défauts concordent ligne à ligne avec application.properties, allowlist confirmée dans ModelConfig.requireValidBaseUrl) — **il en manque 2** : `jingembed.colbert.max-batch=16` et `jingembed.sparse.max-entries=2048` (présentes dans application.properties L73-74, mentionnées seulement en prose).

**« docs blank rerank » : clarifié.** Aucune section rerank vide dans les docs (vérifié par grep des titres). L'item du backlog = défaut de code C-D2 toujours ouvert : le MCP `rerank` accepte des **documents blank** (EmbeddingMcpTools.java L170 ne vérifie que `null`/longueur ; le query blank, lui, est rejeté L160-162). P3 code, hors de mon périmètre d'écriture.

---

## 2. Tableau des défauts (constat vérifié + proposition de texte EXACTE)

Légende impact : 🔴 bloquant premier contact · 🟠 confusion/contradiction · 🟡 cosmétique.

### 2.1 README.md (EN)

| # | Lignes | Constat vérifié | Impact | Proposition exacte |
|---|---|---|---|---|
| D1 | L500-525 | Roadmap : dernière entrée « v0.2.2 — shipped (2026-12-13) ». **v0.2.3 absent** alors que le tag `v0.2.3` est publié (2026-12-15 18:29, release Latest). Le seul « v0.2.3 » du README est une mention de mesure (L509). | 🟠 un lecteur croit que la dernière version livrée est v0.2.2 | Insérer en tête de roadmap : « **v0.2.3 — shipped (2026-12-15).** Fast start (reduced warm-up: cold start 8.0-11.7 s vs 152-157 s), idle private memory 1.24 GB (vs 4.45 GB), graceful-shutdown drain (`quarkus.shutdown.timeout=90s`, E6 live validation pending), contract fixes (string-only `input` — HTTP 400 instead of silent stringification; `usage.truncated` honest in every case), 125/125 tests. » |
| D2 | L546-547 | FAQ « Does it work without a VPN? » répond « **Yes**: configure the ModelScope mirror… » sans préciser que le modèle **par défaut (int8) est HF-only** et exige un VPN. Le nuancement existe en L128-135 et L447-459, mais la FAQ seule induit en erreur un lecteur chinois sur le chemin par défaut. | 🔴 fausse promesse « no VPN » sur le chemin par défaut | Remplacer par : « **Does it work without a VPN?** It depends on the model. The default **int8** model (`gpahal/bge-m3-onnx-int8`) is hosted on HuggingFace only (verified 2026-12-07) — in mainland China it requires a VPN (community mirrors such as `hf-mirror.com` are not accepted by the download allowlist). The official **fp32** model via the ModelScope (魔搭社区) mirror needs **no VPN** — full pinned configuration in [Configuration](#configuration); the path was proven locally on 2026-12-12 (not yet tested from a mainland network — feedback welcome). Once downloaded, everything runs fully offline. » |
| D3 | L169, L159-161 | « you download it, from GitHub Releases / Gitee / GitCode » — **aucune URL de téléchargement dans tout le README** (grep : aucun lien vers releases). Sur un miroir Gitee/GitCode, le lecteur n'a même pas la barre latérale « Releases » de GitHub. | 🔴 le parcours commence par un fichier introuvable | Ajouter une section « ## Download » après « Why » : « GitHub Releases (app-images Windows x64 / macOS arm64 / Linux x64 + fat-jars, 12 assets avec `.sha256`) : `https://github.com/<OWNER>/jing-embed/releases` — miroirs Gitee / GitCode : voir [docs/LANCEMENT-CHINE.md](docs/LANCEMENT-CHINE.md) §1 (URL à compléter par la session stratégie). » |
| D4 | L104-135 | L'exemple Chine EN utilise `JINGEMBED_MODEL_REVISION='e44369c5'` (SHA court) et `ALLOW_UNPINNED=true`. Le chemin **prouvé** (RESULTAT-2026-12-12 : « 40 hex, exigée ») et README_ZH (L27, L137 : « 短 SHA 会被拒绝 ») utilisent le SHA complet + empreintes épinglées. Le SHA court n'est **pas** la config testée. | 🔴 risque d'échec 404/refus sur le chemin Chine EN, et exemple moins sûr que ZH | Remplacer L110 par `$env:JINGEMBED_MODEL_REVISION='e44369c5623cc146f016da906583db4ee0e3488d'   # full 40-hex SHA (proven 2026-12-12)` et remplacer la ligne ALLOW_UNPINNED (L113) par la ligne `EXPECTED_SHA256` complète (les 4 empreintes du README_ZH L30, identiques à celles du RESULTAT-2026-12-12). |
| D5 | L150 | `jpackage --app-version 0.2.0` alors que la release courante est **v0.2.3**. pom.xml est à `0.2.0-SNAPSHOT` (L9) ; la CI, elle, fait `versions:set` sur le tag (release.yml L179-180) puis `--app-version "$APP_VERSION"` (L194). Un packaging local depuis les sources v0.2.3 produit un binaire étiqueté **0.2.0**. | 🟠 binaire auto-construit mal versionné | Remplacer par `--app-version 0.2.3` avec une note : « releases are built by CI from the tag (`v*`) — see [.github/workflows/release.yml](.github/workflows/release.yml) ; set `--app-version` to the current tag when packaging locally. » |
| D6 | L197-203 | Cold start « **~9-12 s** on `main` » vs release notes v0.2.3 « **8.0-11.7 s** » vs contrôle indépendant 8,64 s (15/12) ; et « 152-163 s re-measured » vs release notes « 152-157 s ». Surtout : « on main » est trompeur — le warmup réduit **est dans le binaire v0.2.3 livré**. | 🟠 trois fourchettes pour le même fait ; « on main » suggère non livré | Remplacer le paragraphe par : « Startup time once the model is cached: **8.0-11.7 s** since the reduced startup warmup (shipped in v0.2.3; measured 2026-12-14, 2 runs × 2 variants — an independent 2026-12-15 control measured 8.64 s). The v0.2.2 binary took **127-147 s** (2026-12-13; 152-157 s re-measured 2026-12-14)… » (suite inchangée). |
| D7 | L50-77 | Table de configuration **incomplète** : `jingembed.colbert.max-batch` (16) et `jingembed.sparse.max-entries` (2048) existent dans application.properties (L73-74) mais n'ont pas de ligne dans la table (seulement la prose L284, L480-481). Un utilisateur qui reçoit le 400 « beyond jingembed.colbert.max-batch » ne trouve pas la propriété dans la table. | 🟠 table promise exhaustive ne l'est pas | Ajouter 2 lignes : `| jingembed.colbert.max-batch | JINGEMBED_COLBERT_MAX_BATCH | 16 | Max documents per multivector batch (beyond: HTTP 400; ~32 MiB output arena per chunk) |` et `| jingembed.sparse.max-entries | JINGEMBED_SPARSE_MAX_ENTRIES | 2048 | Max lexical entries per text for sparse (ascending vocabulary index) |`. |
| D8 | L172, L179 | Table « First start » : ligne « Binary (217 MB) | ~3 min 02 s ». À 10 Mb/s, 217 MB = 2 min 54 s ; les 3 min 02 s correspondent à **228 MB** (= 217,5 MiB, cf. L172). Le lecteur qui refait le calcul trouve une incohérence. | 🟡 arithmétique non réconciliable | Ligne → « Binary (**228 MB / 217 MiB** uncompressed) ». |
| D9 | L152 | Commentaire inline `` \`# Windows only…\` `` dans un bloc bash : backticks = substitution de commande en bash (casse un copier-coller) ; syntaxe douteuse en PowerShell aussi. | 🟡 commande cassée si collée telle quelle | Sortir le commentaire du bloc : après le bloc, ajouter « `--win-console` is Windows-only: it keeps server logs visible. » et supprimer l'annotation inline. |
| D10 | L524-525 | « Fleet features (…) : **D2**, after the China launch. » — « D2 » est un code de jalon interne inexpliqué publiquement. | 🟡 jargon interne en page publique | Remplacer par : « **Fleet features** (OpenAPI spec, metrics, multi-instance recipe): after the China launch. » |
| D11 | L477 | « (STRATEGIE §6) » cité sans lien — docs/STRATEGIE.md n'est jamais lié depuis le README. | 🟡 référence morte de fait | « (see the 503 discrimination rule in [docs/STRATEGIE.md](docs/STRATEGIE.md) §6) ». |
| D12 | L504 | La recette hybride `scripts/hybrid.mjs` est citée (sans lien markdown) et **docs/recette-hybride.md n'est liée nulle part** dans le README. Le livrable phare de v0.2.2 est invisible du premier contact. | 🟠 découverte impossible | Dans la roadmap v0.2.2 : « …the RRF hybrid recipe [docs/recette-hybride.md](docs/recette-hybride.md) ([scripts/hybrid.mjs](scripts/hybrid.mjs)) ». |
| D13 | L7 vs L172 | « ~570 MB » (modèle seul) vs « int8 cache 592 MB » (modèle + tokenizer + sentencepiece) — même fait, deux nombres, expliqués seulement en L172. | 🟡 | L7 : « (int8 by default, ~570 MB model, 592 MB cached — downloaded once on first start) ». |
| D14 | L389 | « port 8858 » dans la note de re-mesure v0.2.2, sans explication — le défaut documenté est 8848. (8858 = port de campagne, 8848 occupé par un processus étranger — expliqué seulement dans les docs internes.) | 🟡 | Ajouter une parenthèse : « port 8858 (campaign port; the shipped default is 8848) ». |
| D15 | L19 | « `quarkus-mcp-server-http` 2.1 » — le binaire v0.2.3 embarque **2.1.1** (release notes v0.2.3, pom L37). | 🟡 | « `quarkus-mcp-server-http` 2.1.1 ». |
| D16 | L29 vs L423 | « cos ≈ 0.98 » vs « cos ≈ 0.983 » pour le même fait. | 🟡 | Harmoniser sur « ≈ 0.98 » partout. |
| — | L21, L522 | « GraalVM … planned for v2 », « Team mini-UI. Later. » : **vérifiés cohérents** EN/ZH/POSITIONNEMENT (POSITIONNEMENT L37 cite les issues GraalVM). Aucun défaut ; « v2 » = version majeure 2 (ambigu mais non contradictoire). | ✔ | Rien. |
| — | L288-289 | « Truncation is explicit… never silent » : **vrai pour v0.2.3** (le claim « never silent » du corps v0.2.2 a été corrigé par C-C3 dans v0.2.3 — release notes L36-39). | ✔ | Rien. |
| — | L191, L211 | « retries 3 times », « leaves a `.part` file » : **vérifié dans le code** (ModelDownloader.java L33 `MAX_ATTEMPTS = 3`, L112 `.part-<UUID>`). | ✔ | Rien. |

### 2.2 README_ZH.md (working tree au 20/12 — session ZH propriétaire, à appliquer par elle)

| # | Lignes | Constat | Impact | Proposition exacte |
|---|---|---|---|---|
| Z1 | L9-12 | « 状态：v0.2.1 已发布（2026-12-09）… v0.2.1 只服务稠密向量；稀疏 + ColBERT + 混合检索是…路线图，不是已交付功能 » — **faux** : sparse+ColBERT+rerank+recette hybride livrés en v0.2.2 (2026-12-13) ; version courante v0.2.3. | 🔴 le lecteur chinois croit un produit dense-only | Remplacer le bloc par : « **状态：v0.2.3 已发布（2026-12-15）。** ONNX bge-m3 引擎（默认 int8，约 570 MB，首次启动时一次性下载）+ OpenAI 兼容接口 + 原生 MCP（5 个工具）。dense + sparse + ColBERT 均已上线（v0.2.2 起）。完整定位见 docs/POSITIONNEMENT.md。 » |
| Z2 | L42-47 | « hf-mirror.com…计划在 v0.2.2 加入 » — **décision inverse depuis** (Q4, commit 8dd4cd4 : refusé, allowlist inchangée ; release notes v0.2.3 L59-60). Contredit README EN L128-135. | 🔴 promesse jamais tenue et abandonnée | Remplacer le bloc par : « **int8 在中国大陆需要 HuggingFace（VPN）。** 默认 int8 模型（`gpahal/bge-m3-onnx-int8`）仅托管在 HuggingFace（2026-12-07 核实：ModelScope 上不存在）；社区镜像（如 `hf-mirror.com`）**不被本二进制接受**（下载源白名单仅 `huggingface.co` / `modelscope.cn`，2026-12-14 明确决定）。无 VPN 时请使用上方 fp32 + ModelScope 配置（4 个文件均已固定 SHA-256）。 » |
| Z3 | L249-253 + L305 | « 冷启动约 1.1 GB，满载 64 条批量约 1.3 GB » (2026-11-30) et « 负载下 RSS 稳定在约 1.27 GB » — **réfutés par T18** : repos warmup réduit 1,24 GB / warmup plein 4,45 GB / long lot 64×512 4,45-9,11 GB. EN réconcilié (L235-249). | 🔴 chiffres mémoire faux | Remplacer le § JVM 参数 par (traduction du texte EN) : « 以上默认参数封顶 **JVM** 占用（堆、直接缓冲、元空间）——**不**封顶 ONNX Runtime 原生内存。内存归因实测（2026-12-14，Windows，模型已加载，2 次运行 × 2 变体，`docs/passe-code-2026-12-14/flash/data/T18-*`）：v0.2.2 完整预热后空闲私有内存 **4.45 GB**，64 × 512 token 稠密批升至 **8.69-9.11 GB**；预热缩减（单条短文本，v0.2.3 起默认）后空闲 **1.24 GB**，同样的长批峰值 **4.45 GB**。旧口径「1,1-1,3 GB」= 预热缩减后的空闲。规划 **每实例 ≥ 8 GB 内存**。… » et **supprimer** la phrase L305 « 负载下 RSS 稳定在约 1.27 GB ». |
| Z4 | L387-412 | Roadmap entièrement périmée : v0.3 sparse+ColBERT « 目标：2027 年 1 月底 », v0.4 hybride « 目标：2027 年 2 月 », « 今天（v0.2.1）REST 和 MCP 接口都不对外提供稀疏或 ColBERT 向量 » — **tout est livré depuis le 2026-12-13**. Dates futures non portées par la décision (EN n'en promet aucune). | 🔴 la page publique chinoise annonce comme futur ce qui est livré | Remplacer toute la section par : « ## 路线图（诚实版——已交付带日期，未交付不带承诺日期）\n\n- **v0.2.3——已发布（2026-12-15）。** 快速启动（预热缩减：冷启动 8.0-11.7 秒 vs 152-157 秒），空闲内存 1.24 GB（vs 4.45 GB），优雅停机（90 秒排空；E6 实测待办），契约修复（input 必须为字符串；`usage.truncated` 全路径诚实），125/125 测试。\n- **v0.2.2——已发布（2026-12-13）。** `encoding_format` 按需服务 sparse 与 multivector（ColBERT），新增 3 个 MCP 工具（`embed_sparse`、`similarity_sparse`、`rerank`）与 RRF 混合检索配方 `scripts/hybrid.mjs`（k=60，文档 docs/recette-hybride.md）。\n- **混合检索质量（2026-12-19 实测，v0.2.3 冻结二进制，26 组中文 + 5 组法语）：** dense 23/26，RRF k=60 26/26，RRF+rerank 22/26（int8）/ 23/26（fp32）——ColBERT MaxSim rerank 在该基准上**降低**排序质量，标为**实验性**（信号，不是证明；见 docs/passe-qualite-hybride-2026-12/01-resultats.md）。\n- **GPU（CUDA）。** 实验性构建存在（`-P gpu`），快速失败，**尚未基准测试**：实测之前不宣称任何速度或质量。\n- **GraalVM 原生镜像。** v2 规划（目标 30–40 MB）。\n- **团队版 Web UI。** 以后再说。当前产品就是本地二进制。\n- **多实例舰队（OpenAPI 规范、指标、多实例配方）。** 中国区发布之后。 » |
| Z5 | L264 | MCP : « 工具：`embed`、`similarity` » — il manque `embed_sparse`、`similarity_sparse`、`rerank` (5 outils vérifiés dans EmbeddingMcpTools.java). | 🟠 | « （工具：`embed`、`similarity`、`embed_sparse`、`similarity_sparse`、`rerank`） ». |
| Z6 | L255-276 | **Absent de ZH** : tout le paragraphe EN `encoding_format` (L280-286) + troncature explicite (L288-289). Le lecteur ZH ne sait pas que sparse/ColBERT existent dans l'API. | 🔴 fonctionnalité phare absente de la doc ZH | Ajouter après le paragraphe 批量推理 : « `encoding_format`（v0.2.2 起）：`float`（默认）、`sparse`（词法权重，升序词表索引→非负权重，每文本上限 2 048 项）、`multivector`（ColBERT：每个真实 token 一个 L2 归一化的 1024 维向量，批上限 `jingembed.colbert.max-batch`，默认 16）。默认 int8 导出服务全部三种输出；官方 fp32（BAAI/bge-m3，即 ModelScope 路径）只服务 dense——缺失的输出显式 HTTP 400，绝不静默降级。截断是显式的：超过 `jingembed.max-tokens`（默认 512）的输入会被截断且 `usage.truncated` 为 `true`（否则为 `false`——绝不静默）。 » |
| Z7 | L347, L355 | « TEI 1.10.x | 未实测（本地沙箱阻止 Docker/WSL2…） » et « TEI 待测 » — **faux** : TEI mesuré 2026-12-11 (186-202 ms S1) et re-mesuré le même jour que Jing le 2026-12-13 (197,9-225,3 ms). Contredit le claim EN « fastest of the 5 measured servers » (TEI inclus). | 🔴 les deux README se contredisent sur un claim phare | Remplacer la ligne du tableau par : `| TEI 1.10.1（bge-m3 fp32，CPU Docker） | 186-202 ms | 4.1-4.9 条/秒 / 2.9-3.4 s / 3.4-6.1 s | 6.8 s | 0 |` + note « TEI 2026-12-11 实测（同机同协议；TEI 走 Docker Desktop/WSL2，服务 fp32，ORT 硬件批上限 8 序列 vs 我们的 64）», et remplacer L355 « TEI 待测 » par le paragraphe EN L381-387 (traduit) + tableau same-day 2026-12-13. |
| Z8 | L207-216 | **Absent de ZH** : le paragraphe EN « Startup time once the model is cached » (L197-203). Le lecteur ZH n'a ni le 8-11,7 s ni le 127-147 s. | 🟠 | Ajouter le bullet : « 模型缓存后的启动时间：**8.0-11.7 秒**（v0.2.3 起的缩减预热；2026-12-14 实测；2026-12-15 独立复核 8.64 秒）。v0.2.2 二进制为 **127-147 秒**（2026-12-13；2026-12-14 重测 152-157 秒）——完整预热并未让后续长请求更快（首个 64 × 512 token 稠密批：148-150 秒 vs 151-155 秒）。缩减预热启动后首个真实请求一次性多付 **约 0.3-0.5 秒**内核初始化成本，之后不受影响（2026-12-14 实测）。 » |
| Z9 | — | **Absent de ZH** : toute la section « Graceful shutdown (drain) » (EN L251-262). | 🟠 | Traduire la section EN (SIGTERM, lot pire cas 60,09 s, `quarkus.shutdown.timeout=90s`, systemd `TimeoutStopSec ≥ 100 s`, E6 non exécuté au 2026-12-14). |
| Z10 | — | **Absent de ZH** : la section « MCP `rerank` cost » (EN L437-445 : 55,8-59,6 s pire cas, head-of-line ×196). | 🟠 | Traduire la section EN. |
| Z11 | L17-18, L62, L431-435 | ZH dit « 权重存在性经 API 验证，尚未在境内网络实测 » — **sous-état** : le chemin ModelScope a été **prouvé localement le 2026-12-12** (téléchargement 2,3 Go + SHA-256 + serveur 1024-dim, RESULTAT-2026-12-12.md). EN le dit (L453-459). Le « 尚未在境内网络实测 » reste vrai. | 🟠 sous-estime la preuve | Remplacer par : « 权重经 API 验证（2026-11-23 / 2026-12-10）且路径已本地实测打通（2026-12-12：下载 2.3 GB + SHA-256 校验 + 1024 维服务，见 docs/passe-excellence-2026-12-10/data/china-test/RESULTAT-2026-12-12.md）；尚未在**境内网络**实测，欢迎反馈。参考机上 fp32 约 1.9 秒/条、预热约 191 秒（已记录，非缺陷）。 » |
| Z12 | L431-435 | FAQ « 没有 VPN 能用吗？ » : même défaut que D2 — ne dit pas que l'int8 par défaut exige un VPN. | 🔴 | Réponse alignée sur D2 (traduite) : « 取决于模型：默认 **int8** 仅托管在 HuggingFace（2026-12-07 核实），大陆需 VPN；官方 **fp32** 走 ModelScope 镜像**无需 VPN**（顶部「中国大陆快速配置」已固定 4 个 SHA-256）。下载完成后纯离线使用。 » |
| Z13 | L174-180, L242-244 | jpackage ZH **sans** `--java-options "--enable-native-access=ALL-UNNAMED"` et commande java « from source » **sans** le flag — EN les a (L156, L231). Risque fonctionnel (accès FFM d'ONNX Runtime) si le flag est requis. | 🟠 commandes EN/ZH divergentes, risque d'échec | Ajouter `--java-options "--enable-native-access=ALL-UNNAMED"` aux deux blocs ZH. |
| Z14 | L174 | `--app-version 0.2.0` — idem D5. | 🟠 | « 0.2.3 » (voir D5). |
| Z15 | L176 | Même commentaire backtick dans le bloc bash — idem D9. | 🟡 | Sortir le commentaire du bloc (voir D9). |
| Z16 | L323-325 | « 内存最坏情况…私有提交峰值 4.43 GB（×3.8 空闲）」 — formulation « ×3.8 idle » que EN a réconciliée/supprimée (L345-354). | 🟡 | Reprendre le bullet EN réconcilié (traduit). |

### 2.3 docs/POSITIONNEMENT.md (lié depuis l'en-tête du README EN+ZH)

| # | Lignes | Constat | Impact | Proposition exacte |
|---|---|---|---|---|
| P1 | L31 | « Jing-Embed v0.2.0 ne sert QUE le dense en API — sparse/ColBERT/hybride = roadmap. » — **faux depuis v0.2.2 (2026-12-13)**. Contredit le README L280-286 et la roadmap. | 🔴 le doc de positionnement public contredit la réalité livrée | Remplacer par : « Depuis v0.2.2 (2026-12-13), Jing-Embed sert dense + sparse + ColBERT via `encoding_format` et fournit la recette RRF k=60 + rerank MaxSim ([docs/recette-hybride.md](docs/recette-hybride.md), [scripts/hybrid.mjs](scripts/hybrid.mjs)) — le rerank est documenté **expérimental** (22/26 vs 26/26, banc-zh 2026-12-19). Vespa (ajouté 2026-12-10) livre bien l'hybride M3 — en plateforme lourde (Docker + JVM, inférence en Python) : le delta reste donc « un seul binaire + MCP + auth » ; ne jamais reformuler en « premier à auto-héberger l'hybride M3 » (faux — Vespa le fait depuis 2024). » |
| P2 | L49 | « MVP (v0.2 — première release publique le 2026-12-14, dense en API) » — périmé (v0.2.3 publié le 2026-12-15, 3 têtes en API ; la release v0.2.2 est du 13/12). | 🟠 | Remplacer le titre par « ## État livré — v0.2.3 publiée le 2026-12-15 (dense + sparse + ColBERT en API) » et réécrire les 5 items (ou supprimer la section, devenue historique). |
| P3 | L53 | « miroir ModelScope par défaut, HF en secours » — **contredit** le défaut livré : HF par défaut, ModelScope opt-in. | 🟠 | « Téléchargement du modèle à la demande (HuggingFace par défaut ; miroir ModelScope configurable pour le fp32 en Chine) ». |
| P4 | L57 | « Lancement Chine (à la v0.2.0 stable, pas avant) » — cadre de dates dépassé. | 🟡 | « Lancement Chine : checklist dans [docs/LANCEMENT-CHINE.md](docs/LANCEMENT-CHINE.md) — en attente de la vérification 6 axes (décision 2026-12-20 : aucune communication avant GO). » |

### 2.4 docs/recette-hybride.md

| # | Lignes | Constat | Impact | Proposition exacte |
|---|---|---|---|---|
| R1 | L1, L80 | Titre « (v0.3) » et « Outils MCP ajoutés **(v0.3)** » — les fonctionnalités sont livrées **en v0.2.2** (2026-12-13). | 🟠 version trompeuse | « dense + sparse + ColBERT (v0.2.2) » et « Outils MCP ajoutés (v0.2.2) ». |
| R2 | L104 | Pied « Document écrit le 2026-12-10 » alors que le §7 porte des mesures des 2026-12-19/20. | 🟡 | « *Document écrit le 2026-12-10, mis à jour le 2026-12-20 (C7 : rerank expérimental, faits d'export int8).* » |
| R3 | — | **Non liée depuis le README** (cf. D12). | 🟠 | Voir D12. |
| R4 | L57-58 | « 32 × 512 tokens ≈ 1-5 ms mono-thread (ordre de grandeur à mesurer) » — resté « à mesurer » alors que le coût réel du rerank est désormais mesuré (T20 : pire cas 21 textes × 512 = 46,6-50,0 s d'inférence, README L437-445). | 🟡 | Ajouter en fin de §3 : « Ordre de grandeur mesuré depuis (2026-12-14, T20) : un appel rerank pire cas (requête 512 + 20 docs × 512) = 55,8-59,6 s de bout en bout — voir README, section Performance. » |
| — | L87-100 | §7 « Limites honnêtes » : **vérifié cohérent** avec le README (22/26 int8, 23/26 fp32, 26/26 RRF, seq=511/EOS nul filtré post-v0.2.3, fp32 = dense seul). C7 appliqué. | ✔ | Rien. |

### 2.5 docs/LANCEMENT-CHINE.md (working tree — session stratégie propriétaire ; lié depuis README L450)

| # | Lignes | Constat | Impact | Proposition (à faire appliquer par la session propriétaire) |
|---|---|---|---|---|
| LC1 | L19-21 | Renvoie à `docs/deploy/nginx-expose.conf` — fichier **untracked au 20/12** (`git status : ??`). → 404 sur clone. | 🔴 | Committer le fichier **ou** retirer la référence jusqu'au commit. (Le job CI `ci-nginx-expose-job.yml` dépend du même commit — déjà identifié le 13/12.) |
| LC2 | L36-37, L46, L69 | Renvoie à `docs/passe-lancement/dossier-int8-modelscope/`, `docs/passe-lancement/hellogithub.md`, `docs/passe-lancement/issue-recrutement-testeurs-chinois.md` — le dossier `docs/passe-lancement/` est **entièrement untracked** (aucune entrée dans `git ls-files`). → 3 × 404 sur clone. | 🔴 | Committer le dossier ou retirer les 3 liens. |
| LC3 | L35 | « l'option int8 via le miroir communautaire hf-mirror.com … **prévue en v0.2.2** » — décision inverse depuis (refusé). Contredit README EN L128-135 et release notes v0.2.3. | 🟠 | « … n'est PAS supportée par le binaire (décision 2026-12-14 : refusé, allowlist `huggingface.co` / `modelscope.cn` uniquement) ». |
| LC4 | L1, L4-6 | « checklist v0.2 (révisée 2026-12-07) », « Jour J fixé… lundi 2026-12-14 » — date passée, lancement reporté (décision 6 axes du 20/12). Le lecteur voit un plan mort. | 🟠 | En-tête : « *État au 2026-12-20 : lancement reporté — porte « vérification 6 axes » (décision Thomas) ; cette checklist sera réexécutée après GO.* » |
| LC5 | L83 | « Tests | 85/85 (v0.2.1, 2026-12-09) » — périmé : 125/125 en v0.2.3, 131/131 sur main (2026-12-20). | 🟠 | « Tests | 125/125 (v0.2.3, 2026-12-15) — 131/131 sur main (2026-12-20) ». |
| LC6 | L76-83 | Tableau « Chiffres à communiquer » : ne mentionne ni le warmup réduit (8,0-11,7 s) ni la mémoire réconciliée (1,24 GB repos) — les chiffres tête de communication datent de v0.2.1. | 🟠 | Ajouter 2 lignes : « Démarrage à froid (modèle en cache) | 8,0-11,7 s (v0.2.3, 2026-12-14) » et « Mémoire au repos (warmup réduit) | 1,24 GB privé (v0.2.3, 2026-12-14) ». |

---

## 3. Écarts EN/ZH détaillés (état du working tree, 2026-12-20)

Chaque ligne = un écart factuel EN↔ZH avec lignes des deux fichiers. (Détail et textes : §2.1-2.2.)

| # | Sujet | README EN | README_ZH | Verdict |
|---|---|---|---|---|
| 1 | Version / statut | MVP, pas de promesse de version | « v0.2.1 已发布… 只服务稠密 » (L9-12) | ZH faux (Z1) |
| 2 | hf-mirror | refusé, int8 = HF+VPN (L128-135) | « 计划在 v0.2.2 加入 » (L42-47) | ZH contredit EN (Z2) |
| 3 | Mémoire | 1,24 / 4,45 / 8,69-9,11 GB réconcilié (L235-249) | « 冷启动约 1.1 GB，满载约 1.3 GB » (L250-251) + « RSS 1.27 GB » (L305) | ZH réfuté (Z3) |
| 4 | Cold start | ~9-12 s main / 127-147 s v0.2.2 (L197-203) | absent | ZH incomplet (Z8) |
| 5 | Roadmap | v0.2.2 livré + mesures 2026-12-19 + rerank EXPERIMENTAL (L502-514) ; pas de dates futures | v0.3 (2027-01) / v0.4 (2027-02) « à venir », GPU « 目标 2027-02 » (L387-412) | ZH périmé (Z4) |
| 6 | MCP tools | 5 outils (L273) | 2 outils (L264) | ZH incomplet (Z5) |
| 7 | encoding_format / truncation | documenté (L280-289) | absent | ZH incomplet (Z6) |
| 8 | TEI | mesuré 2026-12-11 + 2026-12-13, dans les 5 serveurs (L373-387, L405-417) | « 未实测 », « TEI 待测 » (L347, L355) | ZH contredit EN (Z7) |
| 9 | Preuve chemin Chine | « proven locally, dated 2026-12-12 » (L453-455) | « 存在性经 API 验证 » seulement (L17-18, L431-435) | ZH sous-état (Z11) |
| 10 | FAQ VPN | « Yes » sans nuance int8 (L546-547) | « 可以 » sans nuance int8 (L431-433) | les deux incomplets (D2/Z12) |
| 11 | Drain (arrêt propre) | section complète (L251-262) | absente | ZH incomplet (Z9) |
| 12 | Coût rerank MCP | section complète (L437-445) | absente | ZH incomplet (Z10) |
| 13 | JVM flags — enable-native-access | présent jpackage + from-source (L156, L231) | absent des deux (L174-180, L242-244) | ZH diverge (Z13) |
| 14 | jpackage app-version | 0.2.0 (L150) | 0.2.0 (L174) | les deux faux vs 0.2.3 (D5/Z14) |
| 15 | Config Chine (exemple) | SHA court + ALLOW_UNPINNED (L110-113) | SHA complet 40 hex + 4 SHA-256 épinglés (L27-30) | EN moins sûr, non prouvé (D4) |
| 16 | Rerank expérimental (C7) | présent (L508-514) | absent | ZH incomplet (couvert par Z4) |
| 17 | Perf post-passe / same-day TEI | présent (L397-417) | absent | ZH incomplet |
| 18 | Table « First start » | identique ZH (L172-183 = L194-205) | — | ✔ cohérent (nit commun D8) |

## 4. Liens 404-sur-clone (vérifié par `git ls-files`, 2026-12-20, HEAD 3ee3168)

**Liens directs du README — TOUS OK et committés :**
LICENSE · docs/POSITIONNEMENT.md · docs/deploy/nginx.conf · docs/deploy/jing-embed.service · README_ZH.md · docs/LANCEMENT-CHINE.md · docs/passe-excellence-2026-12-10/data/china-test/RESULTAT-2026-12-12.md · docs/passe-excellence-2026-12-10/tei-analyse-agent.md · docs/passe-nuit-excellence-2026-12-13/flash/01-performance-flash.md · docs/passe-nuit-excellence-2026-12-13/flash/data/dense-quarkus-app/ · docs/passe-nuit-excellence-2026-12-13/flash/data/tei/ · docs/passe-qualite-hybride-2026-12/01-resultats.md · docs/passe-code-2026-12-14/flash/data/T18-*/T20-*/T21*/Q2-reduced-warmup* · CONTRIBUTING.md · THIRD-PARTY-NOTICES.md · scripts/bench.js · scripts/hybrid.mjs · scripts/eval/scoring.mjs · .github/workflows/release.yml. Les ancres (#configuration, #jvm-flags-measured, #license, #配置, #许可证) correspondent à des titres réels.

**404 sur clone (second degré, via des fichiers committés qui pointent vers de l'untracked) :**
1. `docs/deploy/nginx-expose.conf` — **untracked au 20/12** (pas dans `git ls-files`, pas ignoré). Lié depuis docs/STRATEGIE.md L131 et docs/LANCEMENT-CHINE.md L20 — ce dernier étant lui-même lié depuis README L450. Bloque aussi le job CI `nginx-expose-e2e` (scripts/ci-nginx-expose-job.yml L4).
2. `docs/passe-lancement/` — **dossier entier untracked**. 3 liens dans docs/LANCEMENT-CHINE.md : L36-37 (`dossier-int8-modelscope/`), L46 (`hellogithub.md`), L69 (`issue-recrutement-testeurs-chinois.md`).
3. Réserve historique **soldée** : docs/passe-code-2026-12-14/ est désormais **committé** (3ee3168, vérifié) — le README peut y renvoyer sans 404.
4. docs/passe-qualite-hybride-2026-12/ **committé** (3ee3168, 111 fichiers vérifiés) — 01-resultats.md et les données sont sur le clone.

## 5. FAQ — audit réponse par réponse

| Question | Verdict |
|---|---|
| Why not Ollama? | ✅ vrai, factuel, daté implicite (~217 MB cohérent). |
| Is it free? | ✅ vrai (AGPL + licence commerciale, lien #license valide). |
| Where does my text go? | ✅ vrai (hors téléchargement unique des poids, aucune requête réseau — cohérent avec le code : pas de télémétrie). |
| **Does it work without a VPN?** | ❌ **incomplète/trompeuse** : « Yes » sans dire que l'int8 par défaut est HF-only (VPN requis) ; le fp32 ModelScope seul est sans VPN. Nuance présente ailleurs (L128-135, L447-459) mais pas dans la FAQ. → D2/Z12. |
| Do I need a GPU? | ✅ vrai, daté (2026-11-30, 134 ms). |
| Can I use a GPU? | ✅ vrai, daté (DT_NEEDED 2026-12-06), « not benchmarked » honnête. |

## 6. Vérifications demandées par la mission (synthèse point par point)

1. **Parcours de bout en bout (EN)** : fonctionne sauf D3 (pas d'URL de téléchargement), D1 (version roadmap), D2 (FAQ VPN), D4 (SHA court Chine). Ports cohérents : 8848 partout dans les commandes ; 8858 n'apparaît qu'en note de mesure datée (L389, release notes L63) — pas une incohérence d'instruction (D14).
2. **README_ZH tel quel** : périmé sur 16 points (§2.2) dont 4 faux directs (Z1, Z2, Z4, Z7) ; en cours de modification par la session ZH (working tree `M`, +94 lignes déjà).
3. **Liens internes** : §4 — directs OK, 4 404 de second degré via LANCEMENT-CHINE.md.
4. **Table de configuration** : 25/25 propriétés listées = existantes, défauts et descriptions exacts (allowlist vérifiée dans ModelConfig.java L64-76, `MAX_ATTEMPTS=3` vérifié L33) ; **manquent** `jingembed.colbert.max-batch` et `jingembed.sparse.max-entries` (D7) ; `quarkus.shutdown.timeout=90s` n'est pas dans les « Useful Quarkus settings » (P3).
5. **Packaging** : `--app-version 0.2.0` périmé vs v0.2.3 (D5/Z14) ; CI correcte (versions:set + app-version du tag) ; « GraalVM v2 » cohérent EN/ZH/POSITIONNEMENT ✔ ; « mini-UI later » cohérent EN/ZH ✔ ; commentaire backtick invalide en bash (D9/Z15).
6. **First start** : 592 MB int8 / 2,29 GB fp32 / table de transfert cohérents ✔ (nit d'unité D8) ; retry ×3 et `.part` vérifiés dans le code ✔ ; cold start : EN dit « ~9-12 s on main » vs release notes 8,0-11,7 s vs contrôle 8,64 s → harmoniser (D6).
7. **Roadmap publique** : EN n'a **plus** de promesse v0.3/v0.4 future ✔ mais manque l'entrée v0.2.3 (D1) ; ZH promet v0.3 (2027-01) et v0.4 (2027-02) **déjà livrés** → réécriture complète proposée (Z4) ; aucun fichier `docs/roadmap*` public (seul l'interne `docs/passe-jour-2026-12-08/roadmap-h1-2026.md` existe, non lié publiquement) ✔.
8. **FAQ** : §5 — seul défaut = VPN.
9. **recette-hybride.md / POSITIONNEMENT.md** : recette cohérente (C7 ✔) mais titrée v0.3 et non liée (R1/R3/D12) ; POSITIONNEMENT contredit le README (P1-P4) ; **aucune section rerank vide dans les docs** — « docs blank rerank » = item de code C-D2 ouvert (rerank accepte des documents blank, EmbeddingMcpTools.java L170 ; vérifié non corrigé).

---

## 7. Backlog priorisé (daté 2026-12-20)

### P1 — avant toute communication (porte « 6 axes », décision Thomas du 20/12 : rien ne part avant GO)

| # | Action | Fichier | Propriétaire |
|---|---|---|---|
| P1-1 | Appliquer Z1-Z16 (textes exacts fournis §2.2) — priorité absolue : Z1, Z2, Z3, Z4, Z7 | README_ZH.md | session ZH |
| P1-2 | Appliquer P1-P4 (POSITIONNEMENT contredit le README sur le fait phare « dense-only ») | docs/POSITIONNEMENT.md | lead (ou session doc) |
| P1-3 | Ajouter l'entrée v0.2.3 à la roadmap EN + corriger FAQ VPN + ajouter les URL de téléchargement (D1, D2, D3) | README.md | lead |
| P1-4 | Exemple Chine EN : SHA 40 hex + empreintes épinglées au lieu de ALLOW_UNPINNED (D4) | README.md | lead |
| P1-5 | Résoudre les 4 liens 404-sur-clone : committer `docs/deploy/nginx-expose.conf` + `docs/passe-lancement/` **ou** retirer les références ; corriger LC3-LC6 (hf-mirror « prévu v0.2.2 », date 14/12 dépassée, 85/85) | docs/deploy/, docs/passe-lancement/, docs/LANCEMENT-CHINE.md | session stratégie |

### P2 — après communication (aucun ne bloque le premier contact, mais tous sont visibles)

| # | Action | Fichier |
|---|---|---|
| P2-1 | Table de config : ajouter `colbert.max-batch` + `sparse.max-entries` (D7) ; `quarkus.shutdown.timeout=90s` dans les « Useful Quarkus settings » | README.md, README_ZH.md |
| P2-2 | jpackage : app-version 0.2.3, commentaire backtick sorti du bloc, flag `enable-native-access` ajouté au ZH (D5/D9/Z13/Z14/Z15) | README.md, README_ZH.md |
| P2-3 | Harmoniser cold start (D6) : « 8,0-11,7 s depuis v0.2.3 » (plus de « on main ») | README.md + Z8 |
| P2-4 | Table transfert : « Binary (228 MB / 217 MiB) » (D8) | README.md, README_ZH.md |
| P2-5 | « D2 » → texte plein (D10) ; lien STRATEGIE §6 (D11) ; lien recette-hybride + hybrid.mjs (D12/R3) ; titre recette « v0.2.2 » (R1) ; pied de date (R2) ; §3 recette → renvoyer aux mesures T20 (R4) | README.md, docs/recette-hybride.md |
| P2-6 | LANCEMENT-CHINE : chiffres v0.2.3 (LC5, LC6) ; re-dater l'en-tête (LC4) | docs/LANCEMENT-CHINE.md |
| P2-7 | Cos 0.98/0.983 (D16) ; ~570/592 MB (D13) ; MCP 2.1.1 (D15) ; parenthèse port 8858 (D14) | README.md |
| P2-8 | Suggestion design (facultatif) : bloc « Quick start en 3 commandes » (download → run → curl) juste après « Why », pour que le premier contact n'attende pas la ligne 205 | README.md |
| P3 (rappel, hors axe) | C-D2 « rerank accepte des documents blank » — clarifié : défaut de code, pas une section de doc vide (EmbeddingMcpTools.java L170) | src/main/java/io/jingembed/mcp/EmbeddingMcpTools.java |

*Fin du rapport — agent design, axe 4. Aucun fichier modifié hors ce document.*
