# 01 — Passe ciblée, chantier n°1 « vitrine Chine » (Z1-Z16 + LC3-LC6)

- **Auteur** : agent `vitrine-chine` (équipe « passe ciblée », sous le lead racine)
- **Date** : 2026-12-21
- **Objet** : appliquer les corrections Z1-Z16 à `README_ZH.md` et LC3-LC6 à
  `docs/LANCEMENT-CHINE.md` sur le working tree principal (aucun commit, aucun push —
  le lead committe ; push uniquement sur GO explicite de Thomas).
- **Méthode** : textes exacts du rapport 04-axe-design §2.2/§2.5 ; traductions fidèles
  du README EN (working tree à `d095d9c`, vérifié `main == origin/main == d095d9c`) ;
  garde-fou : `03-inspection-vitrine-2026-12-21.md` §4-5. Vérifications par grep,
  `git ls-files`, Test-Path (pwsh). Aucun autre fichier modifié, aucun commit/push.

---

## 1. État d'appropriation

- Sessions ZH (README_ZH) et stratégie (LANCEMENT-CHINE) **dormantes** : leurs
  fichiers étaient modifiés mais non poussés depuis 2026-12-10/11 (constaté : working
  tree `M` sur les 3 fichiers, `origin/main == d095d9c` sans leur travail).
- **Décision d'appropriation (lead, ÉTAPE 0)** : mandat de Thomas du 2026-12-21 ~12:15
  → édition directe de `README_ZH.md` et `docs/LANCEMENT-CHINE.md` du working tree.
- `docs/STRATEGIE.md` (modifié par la session stratégie) : **HORS périmètre, non touché**
  (diff pré-existant inchangé : 1 insertion / 2 suppressions).

## 2. Conservé du working tree ZH (travail de la session ZH)

Conservé tel quel, cohérent avec Z1-Z16 :

- Section « 中国大陆快速配置 » : SHA 40 hex complet `e44369c5623cc146f016da906583db4ee0e3488d`
  + 4 empreintes `JINGEMBED_MODEL_EXPECTED_SHA256` (2 blocs PowerShell + 1 bash) ;
- Note « 此配置**不需要** `JINGEMBED_MODEL_ALLOW_UNPINNED` » ;
- Avertissement « fp32 与 int8 是两个不同的向量空间… cos ≈ 0.98 (2026-12-08 实测) » ;
- Exemples de configuration (Windows/Linux/macOS), note int8 HF-only,
  note `ALLOW_UNPINNED=true 只留给实验` (honnête, hors exemples).

## 3. Verdicts Z1-Z16 (README_ZH.md)

| # | Verdict | Détail |
|---|---|---|
| Z1 | ✔ appliqué (texte exact §2.2) | Statut « v0.2.3 已发布（2026-12-15）… 5 个工具… dense + sparse + ColBERT 均已上线（v0.2.2 起） » |
| Z2 | ✔ appliqué (texte exact §2.2) | « int8 在中国大陆需要 HuggingFace（VPN）… hf-mirror.com 不被接受… 2026-12-14 明确决定 » ; « 计划在 v0.2.2 加入 » disparu (grep) |
| Z3 | ✔ appliqué (texte exact §2.2 + continuation 25 %) | § JVM 参数 réécrit : 1,24 / 4,45 / 8,69-9,11 GB, T18-*, ≥ 8 GB ; phrase « 负载下 RSS 稳定在约 1.27 GB » SUPPRIMÉE (grep) |
| Z4 | ✔ appliqué (texte exact §2.2, section entière) | Roadmap réécrite : v0.2.3/v0.2.2 livrés datés, rerank expérimental (signal, pas preuve), aucune date future promise |
| Z5 | ✔ appliqué (texte exact §2.2) | 5 outils MCP listés |
| Z6 | ✔ appliqué (texte exact §2.2) | Paragraphe `encoding_format` + troncature explicite ajouté après 批量推理 (hors roadmap) |
| Z7 | ✔ appliqué (traduction fidèle EN) | Rangée TEI 186-202 ms ; note TEI 2026-12-11 + réserves ; « TEI 待测 »/« 未实测 » disparus ; paragraphe 精度说明 EN traduit (+ cos ≈ 0.98 harmonisé sur EN/D16) ; paragraphe + tableau same-day 2026-12-13 traduits |
| Z8 | ✔ appliqué (traduction fidèle EN + détail 2×2 de §2.2) | Bullet startup 8.0-11.7 s / 127-147 s ajouté dans 首次启动 |
| Z9 | ✔ appliqué (traduction fidèle EN) | Section « 优雅停机（排空） » : SIGTERM, 60.09 s, `quarkus.shutdown.timeout=90s`, `TimeoutStopSec ≥ 100 s`, E6 non exécuté au 2026-12-20 |
| Z10 | ✔ appliqué (traduction fidèle EN) | Section coût MCP `rerank` : 55.8-59.6 s, ×196, 10/10 timeouts, sémaphore (2) ne fixe pas le head-of-line |
| Z11 | ✔ appliqué (texte exact §2.2, 2 sites + FAQ) | Preuve locale 2026-12-12 (RESULTAT-2026-12-12.md) en tête (L17-22) + cellule table moteurs (L64) ; réserve « 尚未在境内网络实测 » conservée partout ; fp32 ≈ 1.9 s/条 + warmup ≈ 191 s ajoutés |
| Z12 | ✔ appliqué (texte exact §2.2 + réserve conservée) | FAQ VPN : int8 → VPN requis ; fp32 ModelScope → sans VPN ; « 尚未在境内网络实测 » conservé |
| Z13 | ✔ appliqué ×2 | `--java-options "--enable-native-access=ALL-UNNAMED"` (jpackage, miroir EN L164) + `--enable-native-access=ALL-UNNAMED` (java from-source, miroir EN L244) |
| Z14 | ✔ appliqué | `--app-version 0.2.3` |
| Z15 | ✔ appliqué | Commentaire backtick sorti du bloc bash ; note « `--win-console` 仅 Windows… » + note CI `v*` tag ajoutées après le bloc (comme EN) |
| Z16 | ✔ appliqué (traduction fidèle EN) | Bullet mémoire réconcilié : 4.43 GB (2026-12-07) + réconciliation 2026-12-14, 8.69-9.11 GB = après long batch, ≥ 8 GB |

## 4. Verdicts LC1-LC6 (docs/LANCEMENT-CHINE.md)

| # | Verdict | Détail |
|---|---|---|
| LC1 | ✔ déjà soldé (vérifié) | `docs/deploy/nginx-expose.conf` committé (git ls-files) + Test-Path OK — non régressé |
| LC2 | ✔ déjà soldé (vérifié) | `docs/passe-lancement/dossier-int8-modelscope/`, `hellogithub.md`, `issue-recrutement-testeurs-chinois.md` committés + Test-Path OK — non régressé |
| LC3 | ✔ appliqué | Bloc ⚠ réécrit : « n'est PAS supportée par le binaire — décision 2026-12-14 : refusé, allowlist `huggingface.co` / `modelscope.cn` uniquement — donc int8 en Chine continentale exige un VPN » ; « prévue en v0.2.2 » absent (grep) |
| LC4 | ✔ appliqué | En-tête re-daté : « *État au 2026-12-20 : lancement reporté — porte « vérification 6 axes » (décision Thomas) ; cette checklist sera réexécutée après GO.* » ; « Jour J … lundi 2026-12-14 » disparu ; titre re-daté « révisée 2026-12-20 » |
| LC5 | ✔ appliqué (DÉVIATION AUTORISÉE) | « Tests \| 125/125 (v0.2.3, 2026-12-15) — 149/149 sur main (2026-12-21) » |
| LC6 | ✔ appliqué (textes exacts §2.5) | 2 lignes ajoutées : « Démarrage à froid (modèle en cache) \| 8,0-11,7 s (v0.2.3, 2026-12-14) » et « Mémoire au repos (warmup réduit) \| 1,24 GB privé (v0.2.3, 2026-12-14) » |

Retouches de cohérence liées (documentées) : §4 « à poster le 14/12 » → « à poster
après GO » ; formule de réserve « 权重经 API 验证，尚未在境内网络实测 » → « 路径已本地
实测打通（2026-12-12），尚未在境内网络实测 » (alignée sur Z11).

## 5. Textes traduits reproduits (Z7-Z10, Z16 — traductions fidèles de l'EN à d095d9c)

### Z7 — note TEI (après le tableau 5 serveurs)

> TEI 2026-12-11 实测（同机、同协议——Jing/Ollama/fastembed/torch 各格为 2026-12-09
> 战役的数据；日期不同，已注明）。TEI 镜像固定 `cpu-1.10.1`（2026-12-02），模型
> BAAI/bge-m3 fp32，revision `5617a9f6…`，pooling cls。公平性保留：TEI 运行在
> Docker Desktop/WSL2（其在 Windows 上的唯一路径），服务 fp32（约 2.3 GB 权重 vs
> 我们的 int8 约 570 MB），其 CPU ORT 后端将硬件批上限限制为 8 序列（TEI 自身日志）
> vs 我们的 64——见 `docs/passe-excellence-2026-12-10/tei-analyse-agent.md`。

### Z7 — 精度说明 (remplace « TEI 待测 »)

> 精度说明（60 文本语料 FR/EN/ZH，2026-12-09，+ TEI 2026-12-11）：fastembed-CLS ↔
> torch-CLS = cos 1.000000（官方配方复现成功）；**TEI fp32 ↔ torch-CLS =
> cos 0.999999999998**（链式验证）；Ollama F16 ↔ fp32 = 0.99999。**Jing int8 服务
> 固定导出的专用 `dense_vecs` 输出——与官方 fp32 CLS 空间 cos ≈ 0.98**（与 CrispEmbed
> Q8_0 同一量级，2026-12-08 实测）：两个空间切勿混入同一个索引。诚实的排名：
> **在这台机器上、在这些日期，Jing-Embed 是 5 个已实测服务器中三个场景下最快的**
> （自 2026-12-11 起 TEI 包含在内；动态批处理 vs TEI 的 ORT 批上限 8、Ollama 的 FIFO
> 队列与完全没有进程内批处理的方案）——「世界最快」仍无法由单机证明：诚邀用本协议
> 外部复现。

### Z7 — same-day 2026-12-13 (paragraphe + tableau)

> **同日对比（2026-12-13，两者均重新实测）：**同机、同一 `scripts/bench.js` v2 协议
> （3 次重复、预热 50、漂移 ≤ 33.6 ms）、0 拒绝。矩阵细节：Jing 每次重复测
> 120/512/180 个延迟（单独的 16c×64 预热），TEI 70/462/130（其 50 条预热在运行内）——
> 同一仪器、不同样本量，如实说明：
>
> | 服务（2026-12-13） | S1 p50 | S2 吞吐 | S3 p50（最差一轮） |
> |---|---|---|---|
> | **Jing-Embed v0.2.2 int8** | **133.7-153.9 ms** | **8.80-8.83 条/秒** | **157.9-186.3 ms** |
> | TEI 1.10.1 fp32（CPU Docker） | 197.9-225.3 ms | 4.08-4.42 条/秒 | 6,078-7,578 ms |
>
> 这消除了这一对的「日期不同」保留（上面的 5 服务器表格保持其 2026-12-09/11 的日期）。
> 剩余保留：两次战役在同一日历日相隔约 14 小时运行（Jing 00:31-01:13，TEI 15:08-15:18），
> 时段负载仍然不同；此处 TEI 加载用时 9 分 24 秒，其 CPU ORT 后端仍将硬件批上限限制为
> 8 序列。TEI 原始 JSON：`docs/passe-nuit-excellence-2026-12-13/flash/data/tei/`。

### Z8 — bullet startup (ajouté dans 首次启动)

> - 模型缓存后的启动时间：**8.0-11.7 秒**（v0.2.3 起的缩减预热；2026-12-14 实测，
>   2 次运行 × 2 变体——2026-12-15 独立复核 8.64 秒）。v0.2.2 二进制为 **127-147 秒**
>   （2026-12-13；2026-12-14 重测 152-157 秒）——完整预热并未让后续长请求更快（首个
>   64 × 512 token 稠密批：148-150 秒 vs 151-155 秒）。缩减预热启动后首个真实请求
>   一次性多付 **约 0.3-0.5 秒**内核初始化成本，之后不受影响（2026-12-14 实测）。

### Z9 — section 优雅停机（排空）

> 收到 SIGTERM 时，Jing-Embed 停止接受新工作，并等待进行中的批次完成后再关闭
> ONNX 会话（`DynamicBatchingEngine.close()` 会**无超时**地等待其 worker 结束）。
> 最坏情况的批次实测为 **60.09 秒**（64 × 512 tokens，sparse，2026-12-13），因此
> `application.properties` 中设置了 `quarkus.shutdown.timeout=90s`：若用 Quarkus
> 默认的 30 秒，优雅停机将无视 `close()` 提前截断排空。停机上界因此等于当前批次
> 的时长（最坏约 60-90 秒）——在 systemd 下，保持 `TimeoutStopSec` ≥ 100 s 与
> `KillMode=control-group`（见 [docs/deploy/jing-embed.service](docs/deploy/jing-embed.service)）。
> E6 故障转移协议（优雅重启、0×5xx）正是验证此值的测量；截至 2026-12-20 尚未执行。

### Z10 — coût MCP `rerank`

> **MCP `rerank` 成本（2026-12-14 实测）：**最坏情况（query 512 tokens + 20 篇文档 ×
> 512 tokens）端到端耗时 **55.8-59.6 秒**（其中 21 条 ColBERT 文本推理 46.6-50.0 秒）。
> 一次这样的调用会独占共享批处理 worker 约 50 秒：`embed` 见证请求的 p50 从空闲时的
> **249.8 ms 恶化到 49.1 秒**（×196），且 5/10/20 个并发 rerank 时见证请求全部超时
> （10/10）。专用信号量（2）只能提前拒绝超额的 rerank——**不能**解决队头阻塞（已实测、
> 未提交）。在专用 rerank worker/队列交付之前，请保持 `rerank` 负载较小（少量长文档）。
> 原始 JSON：`docs/passe-code-2026-12-14/flash/data/T20-*`。

### Z16 — bullet mémoire réconcilié

> - **内存最坏情况**（64 请求 × 16 384 字符）：批量队列默认按字符数限制
>   （`jingembed.batching.queue-char-limit` = 2^25 ≈ 64 MiB 排队文本）；2026-12-07
>   的方法测得 4.43 GB 私有提交峰值（62/64 被 60 秒预算以 503 拒绝，服务器存活）。
>   **2026-12-14 已对账**（`docs/passe-code-2026-12-14/flash/data/T18-*`）：8.69-9.11 GB
>   私有值是在 **64 × 512 token 稠密批之后**达到的（推理约 150 秒——客户端在 60 秒
>   收到 503 `wait_timeout`，而批次仍在完成），不是空闲值；v0.2.2 完整预热后的空闲为
>   4.45 GB 私有（2026-12-07 的「4.43 GB」与 2026-12-13 的「8.69 GB」测的是不同状态）。
>   预热缩减后，同样的长批峰值为 4.45 GB 私有。规划**每实例 ≥ 8 GB 内存**。

Note fidélité : le README EN à `d095d9c` ne contient **aucune** fourchette en % d'écart
TEI (ni « +19-29 % » ni « 22-41 % ») — seuls les chiffres bruts traduits ci-dessus.
Ceux-ci sont les valeurs d'où la correction 22-41 % (rep à rep, (TEI−Jing)/TEI) a été
dérivée le 2026-12-21 ; aucune incohérence introduite. `cos` harmonisé sur « ≈ 0.98 »
(conforme EN/D16 ; le ZH disait 0.983 au même endroit).

## 6. Déviations

| # | Déviation | Justification / source |
|---|---|---|
| D1 | **LC5** : « 149/149 sur main (2026-12-21) » au lieu du « 131/131 (2026-12-20) » du texte §2.5 | **Déviation autorisée par le lead** : suite verte à 149/149 (2026-12-21 ~06:05, 3 runs `mvn test`) — sources datées du dépôt : `docs/verification-6-axes-2026-12-20/09-rapport-final.md` L62/L123 et `docs/preparation-communication-2026-12-21/01-synthese-communication.md` L61 ; `d095d9c` vérifié docs-only (4 fichiers docs) → 149/149 toujours valable sur main |
| D2 | **LC4** : titre re-daté « révisée 2026-12-07 » → « révisée 2026-12-20 » | Le constat LC4 cite L1 comme périmé ; le texte exact §2.5 ne couvre que le paragraphe italique — re-datage du titre pour ne pas laisser une date morte en tête |
| D3 | **LC4 (cohérence)** : §4 « à poster le 14/12 — la règle « aucune publication avant le 14/12 » » → « à poster après GO — la règle « aucune publication avant le GO » » | En-tête re-daté « réexécutée après GO » : toute date d'exécution « 14/12 » du plan devenait incohérente |
| D4 | **Z11/Z12 (placement)** : la phrase exacte §2.2 « 参考机上 fp32 约 1.9 秒/条、预热约 191 秒（已记录，非缺陷） » a été placée en tête (§为什么, après la preuve 12/12) au lieu de la FAQ | L'EN la porte dans la section China launch, absente du ZH ; la FAQ (site Z12) porte la réserve « 尚未在境内网络实测 » exigée par la règle d'or — contenu intégral du texte exact appliqué, réparti entre les 2 sites |
| D5 | **Z12 (append)** : après le texte exact §2.2 (« 下载完成后纯离线使用。 »), ajout de « 该路径已本地实测打通（2026-12-12），但**尚未在境内网络实测**——欢迎开 issue 反馈 » | Règle d'or « la Chine n'a jamais été testée depuis un réseau chinois — le dire tel quel » : la FAQ est le lieu le plus lu ; le texte §2.2 seul n'y portait plus la réserve (elle vit aussi en tête via Z11) |
| D6 | **LANCEMENT-CHINE §4 (cohérence Z11)** : formule de réserve « 权重经 API 验证，尚未在境内网络实测 » → « 路径已本地实测打通（2026-12-12），尚未在境内网络实测 » | La formule citait le texte ZH que Z11 venait de corriger ; laissée telle quelle elle aurait prescrit l'ancienne réserve |

Aucune autre déviation. Aucune source inventée.

## 7. Vérification finale (preuves)

Chaînes-clés README_ZH.md (grep) :

| Chaîne | Attendu | Constaté |
|---|---|---|
| `v0.2.3 已发布` | présent | ✔ L9, L461 |
| `计划在 v0.2.2` | ABSENT | ✔ 0 occurrence |
| `8.0-11.7 秒` | présent | ✔ L225, L461 |
| `5 个工具` | présent | ✔ L10 |
| `186-202` | présent | ✔ L395 |
| `encoding_format` hors roadmap | présent | ✔ L298 (接口) |
| `enable-native-access` | ×2 | ✔ L182 (jpackage), L257 (from-source) |
| `1.24 GB` / `4.45 GB` | présents | ✔ L266-267, L372-373, L462 |
| `RESULTAT-2026-12-12` | présent | ✔ L20 |
| `负载下 RSS 稳定在约 1.27 GB` | ABSENT | ✔ 0 occurrence |
| `未实测` / `TEI 待测` | ABSENT | ✔ 0 occurrence |
| `ALLOW_UNPINNED='true'` (exemples) | ABSENT | ✔ 0 occurrence (note non-exemple L160 honnête, inchangée) |

Chaînes-clés LANCEMENT-CHINE.md (grep) :

| Chaîne | Attendu | Constaté |
|---|---|---|
| `prévue en v0.2.2` | ABSENT | ✔ 0 occurrence |
| En-tête : `14-12` / `2026-12-14` | re-daté | ✔ en-tête = « État au 2026-12-20 » ; occurrences restantes = faits datés (décision 2026-12-14 L35, mesure 2026-12-14 L84-85) |
| `85/85` | ABSENT | ✔ 0 occurrence |
| `149/149` | présent | ✔ L86 |

Liens markdown (2 fichiers) : 9 liens README_ZH (LICENSE, POSITIONNEMENT, RESULTAT,
release.yml, jing-embed.service, nginx.conf, CONTRIBUTING, THIRD-PARTY-NOTICES + ancres
#配置/#许可证) ; 0 lien markdown dans LANCEMENT-CHINE (chemins en texte nu). Chaque
cible : `Test-Path` = True **et** `git ls-files` = suivie (12/12). Ancres présentes.

Diff final (aucun commit) : README_ZH.md +197/−76, LANCEMENT-CHINE.md +56/−13
(valeurs diffstat incluant le travail pré-existant des sessions) ; STRATEGIE.md inchangé
par moi (diff pré-existant 1+/2− intact).

## 8. Auto-contrôle porte d'honnêteté

- [x] Chaque chiffre porte date + machine/protocole ; « signal, pas preuve » pour le
      banc hybride (roadmap Z4) ; rerank « 实验性 » (roadmap Z4, Z10) ;
      « 尚未在境内网络实测 » conservé en 3 endroits (tête, tableau moteurs, FAQ) —
      la Chine n'a jamais été testée depuis un réseau chinois, dit tel quel.
- [x] Aucun chiffre issu d'une source non datée ; 149/149 sourcé (09-rapport + synthèse),
      fourchette TEI brute reprise de l'EN à d095d9c (aucune % inventée).
- [x] Textes exacts §2.2 respectés pour Z1-Z6, Z11, Z12 ; traductions fidèles EN pour
      Z7-Z10, Z16 (nombres, dates, unités, réserves passés tels quels).
- [x] Sections Chine (SHA-40 + 4 empreintes) du working tree ZH conservées.
- [x] Aucun commit, aucun push ; périmètre respecté : seuls README_ZH.md,
      docs/LANCEMENT-CHINE.md et ce rapport ont été écrits.
- [x] Porte de communication FERMÉE : ce chantier ne constitue aucune publication.

## 9. Restes connus HORS périmètre

- `docs/POSITIONNEMENT.md` : P1-P4 non corrigés (contredit encore le README — backlog
  P1-2, propriétaire lead).
- `docs/STRATEGIE.md` : non touché (session stratégie) ; la note D11 (lien STRATEGIE §6
  absent du README ZH L442) reste.
- README ZH : « `quarkus-mcp-server-http` 2.1 扩展 » (L53) vs EN « 2.1.1 » (nit D15,
  backlog P2-7) ; table config sans les 2 lignes `colbert.max-batch`/`sparse.max-entries`
  (D7, P2-1) ; note EN « published v0.2.3 vs main » (511 vecteurs) non traduite (hors
  texte exact §2.2 de Z6) ; LANCEMENT-CHINE L21 « sans objet pour le 14/12 » laissé
  (constat historique, l'en-tête re-daté lève l'ambiguïté).
- Une fois cette passe fusionnée/poussée (par le lead, sur GO Thomas) : nouvelle
  inspection vitrine avant toute communication Chine.

*Fin du rapport — agent vitrine-chine, 2026-12-21. Aucun commit, aucun push.*
