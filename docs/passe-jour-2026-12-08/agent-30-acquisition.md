# Agent-30 — Axe fonctionnel-métier : 5 textes FINAUX prêts à poster (acquisition)

- **Agent** : agent-30 « acquisition » (rédacteur fonctionnel-métier)
- **Rédigé le** : 2026-12-08, ~12:45-13:15+01:00 (Paris)
- **Workspace** : `C:\Users\thoma\Projets\DeepSeekHarness\AppliDeFolie`
- **Périmètre** : textes finaux, zéro modification de code, zéro écriture hors `docs/passe-jour-2026-12-08/`.
- **Fichiers écrits** : ce rapport + `data/agent-30-acquisition-mcpproxy.json` (données brutes GitHub mcpproxy-go) + `data/agent-30-acquisition-plateformes.json` (données brutes HelloGitHub/V2EX).
- **Base** : `docs/audit-nuit-2026-12-07/strategie-veille.md` §3-§5 (brouillons) + `docs/LANCEMENT-CHINE.md` + `docs/STRATEGIE.md` + README.md (état vérifié à HEAD du 2026-12-08, tests 48/48).
- **Méthode** : chaque fait externe re-vérifié ce jour (API GitHub + docs officielles mcpproxy + recherche web datée) ; chaque chiffre produit provient des mesures datées déjà publiées dans le README (machine AMD Ryzen 5 7520U, 16 Go RAM, JDK 25, Windows) ; rien n'est affirmé sans date + source.

---

## 0. Synthèse (à lire en premier)

1. **5 textes livrés, chacun daté et prêt à coller** : issue mcpproxy-go (§2, EN), soumission HelloGitHub (§3, EN+ZH), post V2EX 分享创造 (§4, ZH), plans d'articles OSCHINA + 掘金 (§5), guide Mom Test 10 questions (§6, FR+中文).
2. **3 corrections critiques appliquées au brouillon d'issue de la nuit** (stratégie-veille §3) : (a) Jing-Embed v0.2 ne sert QUE la sortie dense en API — toute mention « dense+sparse+ColBERT servis » est une fausse affirmation, supprimée partout (sparse/ColBERT/hybride = prochaines étapes de la roadmap honnête, vérifié dans README.md Roadmap et dans le code source) ; (b) la question « le backend openai accepte-t-il un base_url personnalisé » est obsolète — la doc complète de mcpproxy ne contient AUCUNE occurrence d'« embedding » (vérifié 2026-12-08, aucun backend d'embeddings livré) ; (c) l'issue est reformatée sur le template `feature_request.yml` EXACT du repo (titre `[Feature]: `, dropdown « Which edition? », checklist).
3. **1 risque bloquant découvert et non résoluble par du texte** : V2EX impose ~30 jours d'ancienneté de compte pour poster dans 分享创造, et la 实名认证 (téléphone) est nécessaire pour poster des LIENS — un compte créé le 12-09 ne pourra probablement PAS poster le 12-14. Détail + plan B en §4.3 et §8.
4. **Tous les chiffres publics cités sont datés + machine** ; aucun « plus rapide du monde », aucun « 3 sorties servies », aucun « 免 VPN testé depuis la Chine » (le miroir ModelScope est vérifié par API, pas depuis un réseau chinois — voir §4.3 note avant collage).
5. **Contrainte structurelle** : le compte GitHub de Thomas n'existe pas encore → les URLs portent le placeholder unique `<USERNAME>` (seule édition nécessaire avant collage, signalée à chaque texte).

---

## 1. Faits vérifiés le 2026-12-08 (sources datées, bruts dans les JSON compagnons)

| # | Fait | Valeur mesurée | Source | Vérifié le |
|---|---|---|---|---|
| 1 | mcpproxy-go : étoiles / forks / issues ouvertes / dernière poussée / licence | 445★ / 82 forks / 52 issues / poussé **2026-12-08T11:18:51Z** / MIT | `GET https://api.github.com/repos/smart-mcp-proxy/mcpproxy-go` | 2026-12-08 |
| 2 | Issue mcpproxy-go #31 « Hybrid Search and Reranker for better tool search » | **fermée `not_planned` le 2026-11-24T19:00:24Z par Dumbris**, 6 commentaires | `GET …/issues/31` | 2026-12-08 |
| 3 | Justification exacte de Dumbris (#31) | « mcpproxy keeps tool search on BM25 for now. Embeddings that are good enough to beat it need a local model of real size: more disk space, a slower first start and indexing time on every tool change […] The alternative, calling a hosted embedding API, sends tool descriptions off the machine […] » (texte intégral dans le JSON) | `GET …/issues/31/comments` | 2026-12-08 |
| 4 | mcpproxy : backend d'embeddings livré ? | **NON** — 0 occurrence de « embedding » (insensible à la casse) dans `https://docs.mcpproxy.app/llms-full.txt` (doc complète) ; la référence de config ne contient aucune clé d'embedding ; la découverte d'outils = BM25 | fetch doc complète | 2026-12-08 |
| 5 | Template d'issue mcpproxy-go | `feature_request.yml` : titre `[Feature]: `, champs « Problem / motivation » (obligatoire), « Proposed solution » (obligatoire), « Alternatives considered », dropdown « Which edition? » (Personal / Server / Both / not sure), checklist « I searched existing issues and discussions for a similar request » | `raw.githubusercontent.com/…/.github/ISSUE_TEMPLATE/feature_request.yml` | 2026-12-08 |
| 6 | Recherche d'issues « embedding » sur mcpproxy-go | 6 résultats ; #31 est la seule demande d'embedding-search ; aucune issue « backend jingembed » n'existe | `GET https://api.github.com/search/issues?q=repo:smart-mcp-proxy/mcpproxy-go+embedding` | 2026-12-08 |
| 7 | HelloGitHub : canaux de soumission | 2 canaux : formulaire web sur `hellogithub.com` (bouton 提交项目) OU issue template du repo `521xueweihan/HelloGitHub` (templates CN + EN) ; champs : titre ≤ 50 caractères, description, catégorie (开源项目), langage/sujet, URL, licence, screenshot/logo optionnel | recherche web (DeepWiki + site) | 2026-12-08 |
| 8 | V2EX : règle 分享创造 | plusieurs signalements récents : **poster dans 分享创造 exige ~30 jours d'ancienneté de compte** (threads t/1175853 ~2026-12-06, t/788544) ; **sans 实名认证 (téléphone), seuls des posts en texte pur sont possibles — AUCUN lien** (t/788544) ; le contenu promo posté au mauvais endroit est déplacé vers 推广 et peut impacter le compte | recherche web (miroirs de threads V2EX) | 2026-12-08 |
| 9 | Jing-Embed : surface API v0.2 | REST OpenAI-compatible (`/v1/embeddings`) + MCP natif (`/mcp`, tools `embed`, `similarity`) ; **dense uniquement** — sparse/ColBERT internes, non exposés (README Roadmap + grep du code : aucune route sparse/colbert) | workspace, HEAD 2026-12-08 | 2026-12-08 |
| 10 | Jing-Embed : jeton | `jingembed.api-token` couvre **REST ET MCP** (McpTokenFilter priorité 900 ; tests `mcpSansJeton401` + `mcpAvecJetonPasseLeFiltre`) ; 48/48 tests verts | workspace, journal 2026-12-08 | 2026-12-08 |
| 11 | Jing-Embed : chiffres publics autorisés | solo ~134 ms p50 (28 tokens, 2026-11-30) ; plafond boucle fermée ~9,3 t/s ; open-loop ≈5,3 t/s, genou 9,5-10 req/s ; p99 −38 % avec warmup 50 ; 4,6 ms/token ; lot mixte ×13,6 ; fp32 ×1,5-1,65 ; pire cas mémoire 4,43 Go borné par queue-char-limit | README.md (mesures datées) | 2026-12-08 |
| 12 | Jing-Embed : distribution | binaire ~217 Mo (JRE embarqué, 217,5 MiB mesurés), modèle int8 ~570 Mo (cache 592 Mo mesuré, HF only) / fp32 ~2,3 Go via ModelScope (présence vérifiée par API 2026-12-07) ; Apache-2.0 ; zéro télémétrie | README.md | 2026-12-08 |

---

## 2. TEXTE 1 — Issue GitHub mcpproxy-go (EN, canal n°1)

**Date de rédaction** : 2026-12-08. **À poster** : jeudi 2026-12-10, dès que le repo public est poussé (plan §5 de strategie-veille). **Placeholder unique** : remplacer `<USERNAME>`.

### 2.1 Champs du formulaire (template `feature_request.yml` exact)

| Champ | Valeur |
|---|---|
| Title | `[Feature]: Optional local embedding backend — Jing-Embed (upstream MCP server today, zero code)` |
| Which edition? (dropdown) | `Both / not sure` |
| Pre-submission checklist | ☑ `I searched existing issues and discussions for a similar request` |

### 2.2 Corps de l'issue (prêt à coller)

```text
### Problem / motivation

I read the hybrid-search roadmap post (2026-03-19) and the decision to keep
tool search on BM25 for now (issue #31, closed 2026-11-24). This request
respects that decision: it does not propose replacing BM25, embedding a model
into MCPProxy, or sending tool descriptions to a hosted API.

For MCPProxy users who do want local embeddings, Jing-Embed is a single-binary
local embedding server (Java 21+/Quarkus, no Python, no Docker, Apache-2.0,
no telemetry) that serves BAAI/bge-m3 (dense, 1024 dims) over OpenAI-compatible
REST (/v1/embeddings) and exposes a native MCP server (/mcp, tools: embed,
similarity). Today it serves the dense output; sparse/ColBERT outputs and a
hybrid RRF recipe are the next items on its public roadmap.
Repo: https://github.com/<USERNAME>/jing-embed
(mirrors: Gitee, GitCode; weights on ModelScope).

### Proposed solution

Two integration levels, in order of effort:

1. Works today, zero code on your side. Jing-Embed is a standard MCP server
   (Streamable HTTP), so a user can add it as an upstream server in MCPProxy
   and get embed + similarity in any connected client, computed locally —
   nothing sent off the machine. Maybe a line in the docs is all it takes.
   (Exposed beyond loopback, Jing-Embed requires a bearer token on REST and
   MCP; MCPProxy's upstream header support covers that.)
2. Optional jingembed backend, only if/when hybrid search ships. Add
   embedding_model: jingembed (with base_url) next to the planned
   local|openai|ollama options. The REST side is OpenAI-compatible, so it may
   already work through an OpenAI-shaped backend with a custom base URL —
   happy to verify end to end.

Measured on a modest CPU (AMD Ryzen 5 7520U, 16 GB RAM, bge-m3 int8, figures
published in the repo): ~134 ms p50 per short text (solo), ~9.3 texts/s
closed-loop ceiling, ≈5.3 texts/s open-loop single stream. 48/48 tests green.

### Alternatives considered

- Hosted embedding API — rejected in #31 (tool descriptions leave the
  machine); Jing-Embed keeps everything local.
- Embedding a model into MCPProxy — rejected in #31 (disk, slower first
  start, re-indexing); Jing-Embed is an opt-in external process, so the
  MCPProxy binary stays lean and first start is unchanged.
- Doing nothing — fully valid; level 1 above already works without any
  change.

Happy to adapt this to whatever direction you prefer, including preparing a
PR (backend + docs + tests) following your spec-driven workflow.
Thanks for MCPProxy!
```

### 2.3 Avant / après le collage

- **Avant** : repo public poussé + release `v0.2.0` visible (le lien doit répondre 200) ; remplacer `<USERNAME>`.
- **Après** : sans réponse ≥ 7 jours → UNE relance polie unique, puis bascule sur `docs/` + PR (garde-fou consigné strategie-veille §5).
- **Corrections assumées vs brouillon de la nuit** (détail §7) : dense-only, pas de « 3 sorties servies » ; question « base_url openai » retirée (aucun backend d'embeddings livré chez mcpproxy — fait n°4) ; titre aligné `[Feature]: ` ; édition « Both / not sure » (option réelle du dropdown).

---

## 3. TEXTE 2 — Soumission HelloGitHub (pitch EN+ZH, une phrase)

**Date de rédaction** : 2026-12-08. **À soumettre** : le jour J (2026-12-14) — conditions HelloGitHub (repo actif, README EN+ZH, licence, version utilisable) remplies par v0.2.0.

### 3.1 Pitch une phrase

**EN** :
> Jing-Embed (鲸维): a local embedding server in a single executable — no Python, no Docker, data never leaves the machine — serving bge-m3 over OpenAI-compatible REST and a native MCP server, with a ModelScope mirror for China and dated, reproducible benchmarks.

**ZH** :
> 鲸维 Jing-Embed：单文件本地 Embedding 服务器——无需 Python、无需 Docker、数据不出本机——提供 bge-m3 的 OpenAI 兼容 REST 接口与原生 MCP 服务，国内走 ModelScope 免 VPN，性能实测数据随仓库公开。

### 3.2 Champs du formulaire (web hellogithub.com ou issue du repo 521xueweihan/HelloGitHub)

| Champ | Valeur |
|---|---|
| 项目名称（≤ 50 字符） | `鲸维 Jing-Embed — 本地 Embedding 服务器` (32 caractères) |
| 项目地址 | `https://github.com/<USERNAME>/jing-embed` |
| 分类 | 开源项目 |
| 主语言 | Java |
| 许可证 | Apache-2.0 (modèle bge-m3 : MIT) |
| 一句话介绍 | la phrase ZH du §3.1 |
| Logo / screenshot | optionnel — suggérer une capture du premier démarrage + `curl /v1/embeddings` ; ne pas bloquer la soumission dessus |

### 3.3 Notes

- Les deux canaux (formulaire web + issue template GitHub) sont vérifiés au 2026-12-08 ; re-confirmer le canal actif au moment de soumettre.
- Ne pas écrire « 3 sorties » ni « le plus rapide » : le pitch ne revendique que ce qui est mesuré et livré (dense + MCP + un binaire + Chine).

---

## 4. TEXTE 3 — Post V2EX 分享创造 (titre honnête + corps, ZH)

**Date de rédaction** : 2026-12-08. **À poster** : le jour J (2026-12-14) — **sous réserve du risque §4.3** (compte ≥ 30 jours + 实名认证).

### 4.1 Titre

```
鲸维 Jing-Embed：单文件本地 Embedding 服务器（bge-m3 + 原生 MCP，无需 Python，数据不出本机）
```

### 4.2 Corps (prêt à coller)

```text
大家好，第一次在 V2EX 发自己的作品，欢迎直接拍砖。

鲸维 Jing-Embed：一个本地 Embedding 服务器（https://github.com/<USERNAME>/jing-embed）

它是什么：
- 单个可执行文件（内置 JRE，解压后约 217 MB）——不装 Python、不装 Docker；
- 首次启动自动下载 bge-m3 模型（默认 int8 约 570 MB；国内走 ModelScope 官方
  fp32 约 2.3 GB，免 VPN），下载完就完全离线；
- 两个入口：OpenAI 兼容的 /v1/embeddings（一行 curl 可用），以及原生 MCP 端点
  /mcp（工具 embed、similarity，任何 MCP 客户端都能接）。

为什么做：DeepSeek 自己没有 embeddings API；想要「本地跑、没配额、数据不出机器」
的人，现在要么用通用全家桶（Ollama 对 bge-m3 只出 dense，sparse 请求挂了两年多），
要么用云 API（数据要出去）。我就想要一个只干这件事的小工具。

实测数据（AMD Ryzen 5 7520U + 16 GB 内存，纯 CPU，bge-m3 int8，仓库里可复现）：
- 单条短文（约 28 token）p50 约 134 ms（2026-11-30 测）；
- 批量上限约 9.3 条/秒（闭循环）；开环单流约 5.3 条/秒，饱和拐点 9.5–10 req/s
  （2026-12-07 测）。

安全默认：只监听 127.0.0.1；要对外必须显式开启并设 token（REST 和 MCP 都查）；
模型文件 SHA-256 指纹 + commit SHA 双重固定，对不上直接拒绝启动；无任何遥测。

诚实的现状：目前 API 只出 dense 向量；bge-m3 的 sparse/ColBERT 两路在路线图上，
还没进 API；GPU 没实测，不吹。48/48 测试通过，Apache-2.0。中文文档 README_ZH
有 ModelScope 配置和 Gitee/GitCode 镜像说明。

欢迎批评，尤其是「这玩意儿没用 / 不如 XXX」——请带上具体场景，我好改。
```

### 4.3 Risque V2EX — VÉRIFIÉ le 2026-12-08 (et plan B)

- **30 jours** : plusieurs fils récents signalent que 分享创造 refuse les nouveaux comptes (~30 jours d'ancienneté requise ; t/1175853 ≈ 2026-12-06). Un compte créé le 12-09 ne pourra probablement **pas** poster le 12-14.
- **实名认证** : sans téléphone vérifié, V2EX n'autorise que du texte pur — **aucun lien, aucune image** (t/788544). Le lien GitHub du corps du post en dépend.
- **Actions immédiates** : créer le compte V2EX **aujourd'hui** (12-08), vérifier le téléphone, participer honnêtement à 2-3 discussions techniques entre-temps (la règle est anti-spam : un compte vide qui débarque pour promouvoir est mal vu).
- **Plan B si bloqué le 12-14** : (1) ne PAS poster en 推广 (déplacement + risque compte) ; (2) inverser l'ordre du jour J — HelloGitHub + OSCHINA + 掘金 d'abord, V2EX dès que le compte est éligible ; (3) version texte pur sans lien uniquement en dernier recours (crédibilité moindre, à éviter).
- **Avant collage** : vérifier que la config ModelScope a été testée depuis un réseau chinois (plan 12-13 : test ou bêta-testeur). Sinon, remplacer « 免 VPN » par « 国内可用（尚未在境内网络实测，欢迎反馈） ».

---

## 5. TEXTE 4 — Plans d'articles OSCHINA (源计划) + 掘金

**Date de rédaction** : 2026-12-08. **Rédaction complète** : 2026-12-13 (plan jour par jour), publication jour J. Ces plans fixent la structure, le ton honnête et les chiffres autorisés (tableau §1, fait n°11) ; aucun chiffre hors de cette liste.

### 5.1 OSCHINA / 开源中国 — programme « 源计划 »

**Titre proposé** : `鲸维 Jing-Embed：给 MCP 生态补一块「本地 Embedding」拼图——单文件、原生 MCP、数据不出机（Java/Quarkus）`

**Structure (1 500-2 000 字)** :

1. **引子 — le dilemme réel** : la recherche d'outils MCP en BM25 vs embeddings (cas réel : mcpproxy-go issue #31, fermée 2026-11-24 ; citation courte de la justification : modèle local trop lourd / API hébergée = données dehors). Poser la question : existe-t-il une troisième voie ?
2. **État des lieux daté (2026-12-07/08)** : Ollama bge-m3 dense-only (issue #6230 ouverte depuis 2024-08) ; TEI sans bge-m3 dans la liste officielle (issue #141 ouverte depuis 2024-01) ; Xinference MCP refusé not_planned (#3253/#3266, 2025) ; CrispEmbed copie « 3 têtes en un binaire » mais sans MCP ni authentification. → Le trou : « un fichier + MCP natif + authentification + preuve mesurée ».
3. **La solution en 5 points** : (1) livraison un fichier (jpackage + JRE embarqué, ~217 Mo, Windows/macOS/Linux) ; (2) MCP natif (`embed`, `similarity`, Streamable HTTP) ; (3) données locales + zéro télémétrie + token REST et MCP ; (4) chaîne d'approvisionnement : SHA-256 des poids + commit SHA du modèle épinglés, fail-closed ; (5) Chine : ModelScope, Gitee/GitCode, README_ZH complet.
4. **Les chiffres (tous datés + machine)** : solo p50 134 ms (28 tokens) ; plafond 9,3 t/s boucle fermée ; 5,3 t/s open-loop, genou 9,5-10 req/s ; pire cas mémoire 4,43 Go borné ; 48/48 tests. Méthode ouverte (`scripts/bench.js`) — « ne nous croyez pas, relancez le bench ».
5. **Les limites assumées** : dense seulement aujourd'hui ; sparse/ColBERT/hybride RRF = prochaine étape de la roadmap ; GPU non mesuré ; v0.2 = MVP.
6. **Coulisses techniques (courtes)** : ONNX Runtime + DJL, fenêtre de batching dynamique 2 ms, backpressure 503 + Retry-After, pourquoi pas GraalVM en v1 (ONNX native : douleur documentée).
7. **Appel** : issues, bêta-testeurs chinois (config ModelScope), critiques.

### 5.2 掘金 — article technique (ingénierie Java)

**Titre proposé** : `用 Quarkus + ONNX Runtime 写一个单文件 MCP Embedding 服务器（以及我们踩过的坑）`

**Structure (2 000-2 500 字)** :

1. **Objectifs et contraintes** : Java 21+/Quarkus, UN binaire, CPU utilisable, MCP natif — pourquoi ces choix.
2. **Architecture** : REST `/v1/*` + MCP `/mcp` → moteur de batching (fenêtre 2 ms) → session ORT (bge-m3 int8) ; schéma ASCII simple.
3. **Points d'implémentation (≤ 300 字 chacun)** :
   - téléchargement du modèle + double épinglage (SHA-256 + commit SHA), fail-closed ;
   - batching dynamique et backpressure (file 256 / wait-ms 60 s / 503 + Retry-After) ;
   - outils MCP via `quarkus-mcp-server-http` 2.1 (piège : `@Tool` ne renvoie pas de primitif `double` → JSON String) ;
   - authentification MCP : `@RouteFilter` Quarkus — priorité **positive** obligatoire et les valeurs hautes s'exécutent d'abord (900 pour couvrir les routes MCP de l'extension) ;
   - packaging : `jpackage --win-console` ; `--strip-native-commands` → l'absence de `runtime\bin\java.exe` est normale.
4. **Méthodologie de mesure (le vrai sujet)** : boucle fermée vs ouverte (le « 9,3 t/s » n'existe qu'en lots pleins) ; warmup 50 obligatoire pour un p99 honnête (−38 %) ; 3 répétitions (CV 70 % sous le genou) ; courbe de longueur 4,6 ms/token ; l'effet « un texte long empoisonne tout le lot » (×13,6) ; mémoire pire cas 4,43 Go → borne queue-char-limit.
5. **Ce qu'on n'a PAS fait, et pourquoi** : GraalVM v1 (ONNX native), GPU (pas de chiffre = pas de promesse), sparse/ColBERT (route map).
6. **Conclusion** : commandes reproductibles + lien repo + invitation à critiquer.

---

## 6. TEXTE 5 — Guide Mom Test : 10 questions (FR + 中文) pour le premier entretien

**Date de rédaction** : 2026-12-08. **Entretien cible** : samedi 2026-12-12, 30-45 min (plan §5). **Canal** : chat écrit WeChat/QQ — Thomas ne lit pas le chinois : envoyer la colonne 中文 telle quelle, conserver les réponses en verbatim original + traduction (DeepL/modèle), ne jamais paraphraser à la place de l'interviewé.

### 6.1 Conduite (principes Mom Test, appliqués strictement)

- **Que du comportement passé** : jamais « est-ce que tu aimerais… », « tu utiliserais… », « tu paierais… ».
- **Les 3 signaux forts** : l'argent dépensé (Q3), le décideur (Q5), les incidents passés (Q4, Q7, Q10).
- **Zéro pitch** de Jing-Embed avant la fin ; à la fin seulement, on peut décrire le projet en 3 phrases si l'interviewé demande.
- **Verbatim** : noter les phrases exactes (copier-coller du chat) + traduction ; un tableau réponse par réponse.
- **Ouverture proposée (中文, à envoyer telle quelle)** :
  「你好！我是 Jing-Embed 的作者，一个本地 embedding 服务。我不做推销，只想了解你实际的工作流程：10 个问题，30 分钟左右。你说什么我记什么，没有对错。可以吗？」
- **Clôture** : remercier, puis demander une mise en relation (signal d'adoption réel, toujours Mom Test) :
  「你还认识谁最近也在折腾 embedding 或 RAG？能不能帮我介绍一下？」

### 6.2 Les 10 questions (version finale)

| # | Français (pour Thomas) | 中文（访谈原文，直接发给对方） |
|---|---|---|
| 1 | Raconte la dernière fois où tu as intégré des embeddings dans un projet. Comment as-tu choisi la solution ? | 你上次在项目里用到向量嵌入（embedding）是什么时候？当时是怎么选方案的？ |
| 2 | Qu'est-ce qui tourne aujourd'hui en production chez toi pour les embeddings, et où (machine locale, serveur, API cloud) ? Depuis quand ? | 你现在正在用的 embedding 方案是什么？它跑在哪里（本地机器 / 服务器 / 云 API）？用了多久了？ |
| 3 | Le mois dernier, combien as-tu dépensé pour les embeddings (API, GPU loué, serveur) et à qui ? | 上个月，你在 embedding 上花了多少钱（API 费 / 租 GPU / 服务器）？付给谁的？ |
| 4 | Raconte la dernière fois où ton service d'embeddings a posé problème (lent, panne, quota, hausse de prix). Qu'as-tu fait concrètement ? | 最近一次 embedding 出问题（慢、挂掉、超额度、涨价）是什么时候？你当时实际怎么处理的？ |
| 5 | Qui a décidé de la solution d'embeddings actuelle dans ton équipe ? Cette personne vérifiait quoi (prix, vitesse, données, conformité) ? | 你们团队里，当时是谁拍板用现在这个 embedding 方案的？那个人最在意什么（价格、速度、数据安全、合规）？ |
| 6 | As-tu déjà essayé de faire tourner un modèle local toi-même (bge-m3, Ollama…) ? Qu'est-ce qui t'a fait abandonner — ou continuer ? | 你自己试过在本地跑 embedding 模型吗（比如 bge-m3、Ollama）？后来为什么放弃了 / 还在用？ |
| 7 | La dernière fois que tu as changé de solution d'embeddings, qu'est-ce qui a déclenché le changement ? Ça s'est passé comment ? | 你上一次换 embedding 方案是什么时候？什么原因触发的？换的过程顺利吗？ |
| 8 | Quand tu déploies un nouveau service sur un serveur, comment ça se passe (approbation, sécurité, Docker obligatoire, qui opère) ? | 你在服务器上部署一个新服务，实际流程是什么样的？（要审批吗？安全要求？必须 Docker 吗？谁来操作？） |
| 9 | Comment as-tu découvert les 3 derniers outils que tu utilises (V2EX, OSCHINA, 公众号, collègue, GitHub…) ? | 你现在日常用的工具里，最近三个是怎么发现的？（V2EX、开源中国、公众号、同事推荐、GitHub？） |
| 10 | La dernière fois qu'une API que tu utilises a changé ses conditions (hausse de prix, 实名认证, quota), qu'as-tu fait concrètement ? | 最近一次你用的 API 改条件（涨价、实名认证、限制额度）的时候，你实际做了什么？ |

- **Q10 — variante de secours** (si l'interviewé n'a jamais subi de changement de conditions) : « 如果明天你现在的 embedding API 涨价十倍，或者国内访问不了，你第一步会做什么？ » — question future assumée, acceptable en clôture (test de pression) mais moins forte qu'un fait passé.
- **Amélioration vs brouillon de la nuit** : Q2 gagne « 用了多久了 » (ancre le comportement dans le temps) ; Q10 passe d'une hypothèse future pure à un fait passé (Mom Test pur).

### 6.3 Interdits (pièges Mom Test — ne JAMAIS poser)

- « 你觉得这个产品怎么样？ » / « Tu en penses quoi ? »
- « 你会用它吗？ / 你会付费吗？ » / « Tu l'utiliserais ? Tu paierais ? »
- « 你喜欢哪个功能？ / 你希望它长什么样？ » / « Quelle fonctionnalité tu voudrais ? »
- Toute question contenant « 如果…你会… » hors Q10-secours.

### 6.4 Après l'entretien

- Relire les verbatims, classer chaque réponse en signal : **comportement / argent / décideur / douleur / canal**.
- ≤ 3 corrections factuelles au pitch (règle du plan 12-12), consignées avec date.
- Si l'interviewé refuse la mise en relation : signal faible, à noter tel quel — pas un échec, une donnée.

---

## 7. Écarts assumés vs brouillons de la nuit (strategie-veille §3-§4) — et pourquoi

| Brouillon de la nuit | Correction appliquée | Raison (preuve) |
|---|---|---|
| « serves BAAI/bge-m3 with dense, sparse and ColBERT outputs » | **Supprimé** — v0.2 ne sert que le dense en API | README Roadmap (ligne « Dense embeddings only ») + grep du code : sparse/colbert uniquement en commentaires, aucune route ne les expose. Affirmer le contraire à Dumbris = fausse déclaration détruite au premier test |
| Question 1 de l'issue : « le backend openai accepte-t-il un base_url personnalisé aujourd'hui ? » | **Supprimée** — aucun backend d'embeddings n'existe chez mcpproxy | 0 occurrence d'« embedding » dans la doc complète (llms-full.txt, insensible à la casse, 2026-12-08) ; la config livrée n'a aucune clé d'embedding. Poser cette question aurait trahi une méconnaissance du produit |
| « Edition: both Personal and Server » | dropdown réel : `Both / not sure` | template `feature_request.yml` lu ce jour |
| Titre sans préfixe | `[Feature]: ` | convention du template |
| Post V2EX « prêt pour le 12-14 » (plan) | **Signalé bloquant** : ~30 jours d'ancienneté + 实名认证 pour les liens | threads V2EX (t/1175853 ~2026-12-06, t/788544) |
| Pitch « 3 sorties » (STRATEGIE §2.1 / LANCEMENT-CHINE) | tous les textes publics mènent avec **MCP natif + un binaire + dense + mesure + Chine** | CrispEmbed copie déjà les 3 têtes (veille 2026-12-07) ; et nous ne les servons pas encore — double raison |

---

## 8. Risques & recommandations au lead

1. **V2EX : compte à créer AUJOURD'HUI** (12-08) + 实名认证 immédiate, sinon le post du 12-14 est mécaniquement refusé (§4.3). Plan B prêt (inverser l'ordre du jour J).
2. **Le placeholder `<USERNAME>`** : seule édition des 5 textes ; à faire au moment de chaque collage (le compte GitHub n'existe pas encore au 2026-12-08).
3. **« 免 VPN » en Chine** : vrai au sens du miroir (présence ModelScope vérifiée par API), PAS testé depuis un réseau chinois. Si le test du 12-13 n'a pas lieu : reformuler dans le post V2EX avant publication (formulation de repli fournie §4.3).
4. **Release v0.2.0** : les textes citent « v0.2.0 » et « 48/48 » — ne poster aucun texte tant que la release signée SHA-256 n'est pas publiée et le build CI vert (gate existante du plan).
5. **Ne pas céder au « 3 sorties »** dans les réponses aux commentaires après publication : toute réponse publique répète le cadrage dense-aujourd'hui / sparse-ColBERT-roadmap (cf. §7). C'est la faille n°1 qu'un commentateur V2EX/HN peut exploiter.
6. **Tonalité** : les 5 textes sont volontairement sobres (aucun superlatif, chiffres datés, limites assumées) — cohérent avec « mesuré, pas promis » et avec l'anti-pattern star-farming.

## 9. Sources

| # | Source | Date | Vérifié le |
|---|---|---|---|
| 1 | `https://api.github.com/repos/smart-mcp-proxy/mcpproxy-go` | poussé 2026-12-08T11:18:51Z | 2026-12-08 |
| 2 | `https://api.github.com/repos/smart-mcp-proxy/mcpproxy-go/issues/31` (+ `/comments`) | fermée 2026-11-24 | 2026-12-08 |
| 3 | `https://raw.githubusercontent.com/smart-mcp-proxy/mcpproxy-go/main/.github/ISSUE_TEMPLATE/feature_request.yml` | HEAD main | 2026-12-08 |
| 4 | `https://docs.mcpproxy.app/llms-full.txt` (doc complète mcpproxy) | lue | 2026-12-08 |
| 5 | `https://api.github.com/search/issues?q=repo:smart-mcp-proxy/mcpproxy-go+embedding` | requête | 2026-12-08 |
| 6 | HelloGitHub : DeepWiki 521xueweihan/HelloGitHub (processus de soumission) + hellogithub.com | pages | 2026-12-08 |
| 7 | V2EX : t/1175853 (≈2026-12-06), t/788544 (règles liens/实名), t/1144293, résumé des règles V2EX | threads (via miroirs indexés) | 2026-12-08 |
| 8 | `docs/audit-nuit-2026-12-07/strategie-veille.md` §2-§5 (brouillons de base) | 2026-12-07 | 2026-12-08 |
| 9 | README.md + `src/main/java` (HEAD 2026-12-08) : surface API, roadmap honnête, chiffres mesurés | workspace | 2026-12-08 |

**Données brutes** : `data/agent-30-acquisition-mcpproxy.json`, `data/agent-30-acquisition-plateformes.json`.
