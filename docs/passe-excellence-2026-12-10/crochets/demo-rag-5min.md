# Démo vidéo 5 minutes — RAG chinois (高铁改签/退票) : script complet

*Rédigé le 2026-12-12 (passe Excellence, marche 4 — crochets d'écosystème).
Identité publique : « Thomas Jing ». Cette démo est la sœur de
[docs/passe-excellence-2026-12-10/lancement/demo-5min.md](../lancement/demo-5min.md)
(installation + REST + MCP) : mêmes règles (timeline seconde par seconde, sous-titres ZH,
chiffres réels jamais truqués, répétition sèche obligatoire). Elle commence **serveur déjà
lancé** — l'installation et le premier démarrage sont couverts par demo-5min.md, référencée
dans l'outro.*

**La chaîne montrée** : Jing-Embed (vectorisation locale) → recherche cosinus
(`rag-demo.mjs`, le script node fourni dans ce dossier) → réponse DeepSeek
(clé API en placeholder, jamais à l'écran). Tout le calcul de recherche est fait à la main
dans le script — aucune bibliothèque cachée, on VOIT le cosinus.

---

## 0. Préparation hors caméra (la veille, ~45 min)

### 0.1 Serveur déjà lancé et échauffé

- Binaire v0.2.1 installé et modèle int8 pré-téléchargé (voir demo-5min.md §0.2 — ne pas
  refaire l'installation, elle est filmée dans L'AUTRE vidéo).
- Lancer `.\jing-embed\jing-embed.exe` → attendre « Jing-Embed ready ».
- **Échauffement** (le p99 baisse de −38 % après 50 requêtes, mesuré 2026-12-07) :
  50 curl de chauffe avant le tournage. Garder le serveur OUVERT pendant toute la démo
  (la démo commence serveur déjà lancé).

### 0.2 Le script et le corpus

- `rag-demo.mjs` (ce dossier) : ESM pur, fetch natif, cosinus à la main. Le corpus des
  10 règles 高铁 est **intégré par défaut** (`DEFAULT_CORPUS`) ; on peut aussi le passer
  en fichier via `--corpus corpus.json` (même format : `[{"id","title","text"},…]`).
- Vérifier une fois : `node rag-demo.mjs --selftest` → `SELFTEST PASS` (zéro réseau).
- **Répétition des 4 requêtes** (les scores varient d'un run à l'autre de quelques
  millièmes — c'est normal et jamais corrigé) :

  | # | Requête | Documents attendus en tête |
  |---|---|---|
  | Q1 | 开车前三个小时改签要收多少钱？ | doc-01 (改签时间规则), doc-02 (改签费用), doc-06 (改签次数) |
  | Q2 | 已经开车了还能改签或者退票吗？ | doc-04 (开车后改签与退票), doc-01 |
  | Q3 | 退票手续费怎么计算？ | doc-03 (退票手续费), doc-05 (退票渠道) |
  | Q4 | 学生票退票之后优惠次数会返还吗？ | doc-07 (学生票), doc-03 |

### 0.3 Clé DeepSeek (jamais à l'écran)

```powershell
# Dans la session PowerShell de tournage uniquement ; ne jamais l'afficher ni la committer.
$env:DEEPSEEK_API_KEY = 'A-REMPLACER-CLE-API-DEEPSEEK'
```

La clé se crée sur https://platform.deepseek.com/api_keys (vérifier le jour J ; base URL
`https://api.deepseek.com`, modèle `deepseek-flash` — vérifié 2026-12-12 sur
https://api-docs.deepseek.com/). L'écran ne montre JAMAIS la commande qui pose la variable :
elle est tapée hors caméra.

### 0.4 Outillage + répétition sèche

Identique à demo-5min.md §0.3-0.4 : OBS 1080p, terminal ≥ 16 pt, chrono visible, un run
complet chronométré SANS enregistrement. Viser 4 min 45 s filmées.

---

## 1. Timeline seconde par seconde (300 s)

### SEGMENT 1 — 0:00 → 0:15 (15 s) : titre + rappel

| Temps | Écran | Voix / action |
|---|---|---|
| 0:00 | Titre : « Jing-Embed（鲸维）· 本地 RAG 演示：高铁改签/退票问答 » | « 大家好，这是鲸维的本地 RAG 演示。服务器已经启动——安装过程请看上一支 5 分钟视频。 » |
| 0:08 | Terminal : `curl -s http://127.0.0.1:8848/v1/health` → JSON `status: ok` | exécuter ; « 健康检查正常，1024 维模型在线。 » |

**Sous-titres ZH segment 1** :
```
本地 RAG 演示：高铁改签/退票问答。服务器已启动，健康检查正常。
```

### SEGMENT 2 — 0:15 → 0:50 (35 s) : le corpus

| Temps | Écran | Voix / action |
|---|---|---|
| 0:15 | Éditeur ouvert sur `rag-demo.mjs`, curseur sur `DEFAULT_CORPUS` (les 10 documents) | « 这就是语料库：10 条关于高铁改签和退票的规则，每一条 2-4 句话，全部在本机。 » |
| 0:30 | Zoom sur 2-3 documents (doc-01 改签时间规则, doc-03 退票手续费) | « 注意：这是为演示编写的简化规则，不是 12306 的官方原文。真要查规则，请上 12306.cn。 » |
| 0:42 | Zoom sur la ligne `function cosine(a, b)` | « 检索不用魔法：余弦相似度，就是量两条向量的夹角，代码里手写、看得见。 » |

*RAG, c'est quoi ? « Retrieval-Augmented Generation » — génération augmentée par recherche :
on cherche d'abord les bons documents (ici par cosinus), puis on les donne au modèle pour
qu'il réponde AVEC les documents, au lieu d'inventer.*

**Sous-titres ZH segment 2** :
```
语料库：10 条高铁改签/退票简化规则，全部在本机（演示用，非官方原文）。
检索用余弦相似度：量两个向量的夹角，代码手写可见。
```

### SEGMENT 3 — 0:50 → 1:20 (30 s) : auto-test du script (zéro réseau)

| Temps | Écran | Voix / action |
|---|---|---|
| 0:50 | `node rag-demo.mjs --selftest` | exécuter |
| 0:55 | Sortie : 10 lignes `PASS …` puis `SELFTEST PASS` | « 自测先验证数学：cos 45°、垂直向量、排序顺序，全部 PASS——这一关不碰网络，保证脚本本身是对的。 » |
| 1:10 | Zoom sur `SELFTEST PASS` | « 好，现在用真服务器、真模型跑真的查询。 » |

**Sous-titres ZH segment 3** :
```
--selftest：零网络自测，验证余弦计算与排序，全部 PASS。
```

### SEGMENT 4 — 1:20 → 2:10 (50 s) : requête 1 en direct (le cœur)

| Temps | Écran | Voix / action |
|---|---|---|
| 1:20 | `node rag-demo.mjs 开车前三个小时改签要收多少钱？` | exécuter |
| 1:30 | Sortie : « 10 documents + 1 requête vectorisés en un batch », durée ms réelle, Top 3 | « 10 个文档加 1 个问题，一次请求、一个批次全部向量化。耗时和分数都是这次运行的真实值。 » |
| 1:45 | Zoom Top 1 : `doc-01 改签时间规则` + score réel | « 第一名是“改签时间规则”——开车前 48 小时以内只能改签到当天 24 点前的车次。分数是多少就显示多少。 » |
| 2:00 | Zoom Top 2-3 (doc-02 改签费用, doc-06 改签次数) | « 第二名是费用规则，第三名是改签次数。问题问的是“收多少钱”，费用规则排第二——密集向量的正常表现，混合检索（v0.3）会更准。 » |

**Sous-titres ZH segment 4** :
```
1 次请求 = 1 个批次：10 文档 + 1 问题全部向量化。
Top 1：改签时间规则。分数为本次运行真实值。
```

### SEGMENT 5 — 2:10 → 2:45 (35 s) : requête 2 + lecture du cosinus

| Temps | Écran | Voix / action |
|---|---|---|
| 2:10 | `node rag-demo.mjs 已经开车了还能改签或者退票吗？` | exécuter |
| 2:20 | Top 1 : `doc-04 开车后改签与退票` + score réel | « 开车后：可以改签当天 24 点前的车次，但不能退票。 » |
| 2:35 | Commentaire sur les scores | « 分数越接近 1，方向越接近。0.8 以上就算高度相关——这里的阈值用法见 README 和演示文档。分数差几分之一很正常，别盯着小数点。 » |

**Sous-titres ZH segment 5** :
```
开车后仍可改签当日车次，但不能退票。
分数越接近 1 越相关；0.8 以上为高度相关。
```

### SEGMENT 6 — 2:45 → 3:40 (55 s) : la réponse DeepSeek

| Temps | Écran | Voix / action |
|---|---|---|
| 2:45 | Éditeur : le curl DeepSeek préparé (clé = `$env:DEEPSEEK_API_KEY`, jamais affichée) ; coller le texte du Top 1 dans le corps | « 最后一步：把 Top 1 的原文交给 DeepSeek，让它只根据这条规则回答。密钥在环境变量里，屏幕上永远看不到。 » |
| 3:00 | Exécuter le curl → réponse JSON (choice content en chinois) | exécuter |
| 3:15 | Zoom sur la réponse | « 它回答：开车前 48 小时以内，只能改签至票面日期当日 24 时前的车次——就是从我们检索到的文档里答出来的，不是凭空编的。 » |
| 3:30 | Schéma 3 boîtes à l'écran : Jing-Embed → cosinus top-3 → DeepSeek | « 整条链：鲸维向量化 → 余弦检索 → DeepSeek 回答。向量在本机算，只有最后一步的上下文片段发给 DeepSeek。 » |

*Honest note : la réponse affichée est celle réellement renvoyée au tournage ; si le modèle
répond à côté, le montrer quand même et le dire — jamais monter une prise « propre » retouchée.*

**Sous-titres ZH segment 6** :
```
Top 1 原文交给 DeepSeek，密钥在环境变量，屏幕不显示。
回答来自检索到的规则，不是凭空编造。向量在本机计算。
```

### SEGMENT 7 — 3:40 → 4:20 (40 s) : limites honnêtes

| Temps | Écran | Voix / action |
|---|---|---|
| 3:40 | Carton « 诚实的现状 » : ① 今天 API 只出 dense（v0.2.1）② 稀疏 + ColBERT + 混合 RRF = v0.3 公开路线图（目标 2027 年 1 月底，不是承诺）③ 检索 = 纯 cosinus，无重排 ④ 语料是演示用简化规则 | « 诚实说：v0.2.1 只服务稠密向量；稀疏、ColBERT 和混合检索在公开路线图上，目标 2027 年 1 月底——没交付就不承诺。今天的检索是纯余弦、没有重排。 » |
| 4:05 | Éditeur : ligne `SELFTEST PASS` + sortie réelle d'une requête | « 所有数字都带日期、可复现；脚本在仓库里，任何人都能跑。 » |

**Sous-titres ZH segment 7** :
```
诚实现状：v0.2.1 仅稠密向量；稀疏 + ColBERT + RRF 为 v0.3 路线图（非承诺）。
检索为纯余弦，无重排；语料为演示用简化规则。
```

### SEGMENT 8 — 4:20 → 4:50 (30 s) : outro

| Temps | Écran | Voix / action |
|---|---|---|
| 4:20 | Carton : repo `github.com/thomas-jing-embed/jing-embed` + « 安装演示 → 上一支视频 · Dify / FastGPT / LangChain 接入指南 → 仓库 docs/passe-excellence-2026-12-10/crochets/ » | « 仓库地址在这里；安装和 MCP 请看上一支视频；Dify、FastGPT、LangChain 的接入指南也在仓库里。欢迎提 issue，欢迎中国大陆网络环境下的实测反馈。 » |
| 4:42 | Fondu | *(AUCUNE demande d'étoiles, jamais — règle star-farming)* |

**Sous-titres ZH segment 8** :
```
仓库：github.com/thomas-jing-embed/jing-embed
接入指南：Dify / FastGPT / LangChain（见仓库 docs）。欢迎 issue 与实测反馈。
```

### SEGMENT 9 — 4:50 → 5:00 (10 s) : marge de sécurité

Fondu noir. Réserve pour les dépassements de segments (les 5 min sont tendues).

---

## 2. Commandes exactes (récapitulatif de tournage)

```powershell
# SEGMENT 1 — santé (serveur déjà lancé, échauffé hors caméra)
curl -s http://127.0.0.1:8848/v1/health

# SEGMENT 3 — auto-test (zéro réseau)
node rag-demo.mjs --selftest

# SEGMENT 4 — requête 1
node rag-demo.mjs 开车前三个小时改签要收多少钱？

# SEGMENT 5 — requête 2
node rag-demo.mjs 已经开车了还能改签或者退票吗？

# SEGMENT 6 — réponse DeepSeek (clé POSÉE HORS CAMÉRA, jamais affichée)
$corps = @{
  model = 'deepseek-flash'
  messages = @(
    @{ role = 'system'; content = '你是铁路客服助手。只根据提供的规则回答；规则没有的内容，就回答：规则里没有说明。' },
    @{ role = 'user'; content = "规则：<TEXTE-DU-TOP-1-COLLÉ-DU-RUN>。问题：开车前三个小时改签要收多少钱？" }
  )
} | ConvertTo-Json -Depth 5 -Compress
curl.exe -s https://api.deepseek.com/chat/completions `
  -H "Content-Type: application/json" `
  -H "Authorization: Bearer $env:DEEPSEEK_API_KEY" `
  -d $corps
```

Le script : [rag-demo.mjs](rag-demo.mjs) — usage complet en tête de fichier
(`--corpus`, `--url`, `--token`, `--top`, `--json`). Variante corpus en fichier :

```powershell
node rag-demo.mjs --corpus .\corpus-gaotie.json 开车前三个小时改签要收多少钱？
```

Format attendu du corpus JSON : `[{"id":"doc-01","title":"改签时间规则","text":"…"}, …]`
(le corpus intégré par défaut est déjà dans ce format).

---

## 3. Liste de contrôle finale avant publication

1. Aucun secret à l'écran : clé DeepSeek uniquement en variable d'environnement, aucune
   commande la posant filmée ; identité « Thomas Jing », jamais le nom réel.
2. Tous les scores et durées montrés = valeurs réelles du tournage, jamais retouchées.
3. Le top-1 collé dans le curl DeepSeek vient du run réel montré (pas d'un run préparé).
4. Mention dense-only (v0.2.1) + v0.3 en route : carton §7 obligatoire.
5. Le corpus est présenté comme « règles simplifiées de démonstration », jamais comme
   le texte officiel 12306.
6. Version du binaire = release Latest du jour (vérifiée le matin du tournage) ;
   modèle DeepSeek et base URL revérifiés sur https://api-docs.deepseek.com/ le jour J.
7. Aucune demande d'étoiles (cartons, voix, description).
8. Description vidéo : repo + README_ZH + lien vers la démo d'installation + « 数字全部可复现
   （scripts/bench.js · rag-demo.mjs --selftest）」+ pas de lien d'affiliation.
9. Déposer le lien final au lead pour les posts, comme pour demo-5min.md.
