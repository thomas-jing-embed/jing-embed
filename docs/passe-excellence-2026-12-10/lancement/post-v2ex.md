# Post V2EX « 分享创造 » — brouillon PRÊT À COLLER + règles de conduite

*Rédigé le 2026-12-10. Règles V2EX re-vérifiées via web le 2026-12-10
(URLs en §3). Corps du post en chinois, prêt à coller ; instructions de dépôt
en français. Publication prévue le 2026-12-14 **sous réserve d'éligibilité du
compte** (voir §3.1 — sinon plan B §4.4, report ~mi-janvier).*

---

## 1. Titre (honnête, dans l'esprit de la checklist)

```text
给 DeepSeek 用户做了个本地 Embedding 服务：一个文件、免 VPN、数据不出本机（bge-m3 + 原生 MCP）
```

*Esprit de la checklist : « 给 DeepSeek 用户做了个本地 Embedding 服务：免 VPN，
一个文件，数据不出本机 » — conservé, complété par les deux deltas prouvés
(bge-m3 + MCP natif). Aucun superlatif, aucune promesse de vitesse.*

## 2. Corps du post (prêt à coller)

```text
大家好，第一次在 V2EX 分享自己的作品，欢迎直接拍砖。

问题背景：DeepSeek 官方没有 Embeddings API。想在本地做语义搜索 / RAG 的人，
现在要么装一套 Python + PyTorch + Sentence-Transformers + Docker 的工程全家桶，
要么把文本交给云 API（配额、价格、数据出境）。我就想要一个「只干这一件事」
的小工具，于是写了它。

鲸维 Jing-Embed：一个本地 Embedding 服务器（AGPL-3.0 开源）
https://github.com/thomas-jing-embed/jing-embed

五个特点：
1. 单文件交付：release 下载 zip 解压即用（约 217 MB，内置 JRE），
   不装 Python、不装 Conda、不装 Docker，没有守护进程；
2. 内置 bge-m3（1024 维）：默认 int8 约 570 MB，首次启动下载一次；
   国内可配置 ModelScope 镜像加载官方 fp32 模型（约 2.3 GB）[1]，
   下载完成后完全离线运行，数据不出本机；
3. 两个入口：OpenAI 兼容 /v1/embeddings（一行 curl 即用，可直接替换进
   LangChain/Dify 等现有代码），以及原生 MCP 端点 /mcp（工具 embed、
   similarity，Cline / Claude Code 等任何 MCP 客户端直接接）；
4. 安全默认：只监听 127.0.0.1；对外暴露必须显式设置 token（REST 和 MCP
   都校验）；模型文件 SHA-256 指纹 + commit SHA 双重固定，对不上拒绝启动；
   无任何遥测，文本不落日志；
5. 过载可控：动态批处理（2 ms 窗口、单批最多 64 条）、有界队列，过载返回
   503 + Retry-After（带原因），不会把机器拖死。

实测数据（AMD Ryzen 5 7520U、16 GB 内存、纯 CPU、bge-m3 int8、短文本，
仓库里 scripts/bench.js 全部可复现）：
- 单条 p50 约 134 ms（2026-11-30 测）；
- 闭循环上限约 9.3 条/秒；开环单流约 5.3 条/秒，饱和拐点 9.5-10 req/s
  （2026-12-07 测，3 次重复）；
- 同机对比 2026-12-09（3 个场景 × 3 次重复）：Jing-Embed 174-179 ms，
  Ollama 0.40.21 273-280 ms，fastembed 0.9.1 383-901 ms，torch 2.15 fp32
  14-30 s。TEI（HuggingFace 的 Rust 服务）因为本地沙箱挡住 Docker 还没能
  实测 [RESULTAT-TEI]——所以我不说「最快」，只说「在这台机器、这个日期、
  测过的里面最快」；
- 85/85 测试通过（v0.2.1）。

诚实的现状：
- 今天 API 只出 dense 向量；bge-m3 的 sparse / ColBERT 两路输出引擎里已经
  有了，但还没进 API，混合检索（RRF）在路线图上，不画饼、不给日期；
- GPU 版本有实验构建，但没有实测数字，不吹；
- int8 与官方 fp32 是两个向量空间（cos ≈ 0.983），不要混进同一个索引；
- 中文文档 README_ZH 有 ModelScope 配置说明；代码镜像 Gitee / GitCode。

欢迎批评，尤其是「这没用 / 不如 XXX」——请带上具体场景，我好改。
issues、PR 都欢迎（AGPL-3.0，git commit -s）。

[1] 说明：ModelScope 镜像的权重存在性是通过 API 核实的，我自己还没有在
境内网络实测过下载链路，欢迎有条件的朋友帮忙验证反馈。（注：若 12-13 前
完成境内实测，此句替换为「已在境内网络实测通过」。）
```

## 3. Règles de bonne conduite V2EX — vérifiées le 2026-12-10

### 3.1 Éligibilité du compte (mécanique, pas de négociation possible)

- **~30 jours d'ancienneté** exigés pour poster dans 分享创造 (/go/create) :
  https://v2ex.com/t/1175853 (thread « 在「分享创造」节点发帖提示要 30 天以后
  才能发 », ~2026-12-06, 967 vues). Un compte créé mi-décembre ne pourra
  **pas** poster le 14/12 → d'où l'action « créer le compte AU PLUS TÔT »
  (actions-thomas.md §3) et le plan B §4.4.
- **实名认证 (téléphone)** nécessaire pour poster des **liens** ou images ;
  sans elle, texte pur uniquement : https://global.v2ex.co/t/788544.
- Un compte neuf qui ne fait que promouvoir est mal vu (« 如果你注册这个账号
  只是为了发推广贴… » — même thread) → participer honnêtement à 2-3
  discussions techniques entre-temps.

### 3.2 Règles officielles (page /about, révisée le 2025-07-27)

Source : https://www.v2ex.com/about (consultée le 2026-12-10). À respecter :
- **« 请不要把 AI 生成的内容发送到这里 »** — le brouillon ci-dessus doit être
  **relu et personnalisé par Thomas avant collage**, et toutes les RÉPONSES aux
  commentaires doivent être écrites par l'humain (jamais de réponses
  génériques collées). C'est aussi une question de crédibilité : c'est SON
  projet.
- Pas de piratage, pas de republication intégrale d'articles tiers, pas
  d'attaques personnelles, pas de réponses sans information (« 顶 », « 沙发 »).
- Le post est un lien vers SON propre repo (autorisé : l'auteur partage son
  travail ; la règle anti-repost vise les articles d'autrui).

### 3.3 Star-farming et promotion — les pièges documentés

- **Ne jamais demander d'étoiles**, dans le post ni en commentaire : le
  shilling vaut des pénalités de compte — https://global.v2ex.co/t/1179984
  (compte −8 降权 « 原因是刷屏 », Livid : « 如果你想继续发，请发到
  /go/promotions 节点 »).
- **Méfiance aux bots** : des « stars » arrivant en masse peuvent être des
  bots qui signaleront le repo ensuite — https://v2ex.pank.cc/t/1175212
  (« star 是留个坐标，过段时间集中举报你 »). Ne jamais acheter/échanger des
  étoiles ; l'adoption se mesure en téléchargements/issues (STRATEGIE §7).
- **Ne pas poster dans 推广 (/go/promotions)** : 分享创造 est le bon nœud pour
  un projet perso ; le contenu commercial va en 推广, et un post déplacé peut
  impacter le compte.

## 4. Instructions de dépôt (français)

1. **Quand** : 2026-12-14, après la vérification « avant chaque post »
   (release 12/12, lien GitHub 200). Nœud : **分享创造 (/go/create)**.
2. **Éligibilité le jour J** : compte ≥ 30 jours + téléphone vérifié.
   Si NON éligible → plan B §4.4, ne rien forcer.
3. **Deux remplacements avant collage** :
   - `[RESULTAT-TEI]` → selon la campagne du jour :
     - TEI mesuré et Jing tient sa place → « TEI 1.10.x 我们也测了：<chiffres
       datés>，结论不变：测过的里面最快，且不宣称世界第一 » ;
     - TEI non mesuré → « TEI 还没能实测，排名只在测过的服务之间 » ;
     - si une nouvelle campagne du 14/12 apporte d'autres chiffres → les
       citer, jamais de chiffres non mesurés.
   - La note [1] sur ModelScope → selon le test du 12-13 (bêta-testeur
     chinois, actions-thomas.md §9) : si test réussi, remplacer par
     « 已在境内网络实测通过（<date>, <machine du testeur>） ».
4. **Plan B si compte non éligible le 14/12** : (a) ne PAS poster en 推广 ;
   (b) l'ordre du jour J reste HelloGitHub → OSCHINA → 掘金, et le post V2EX
   part dès que le compte est éligible (~mi-janvier) ; (c) version « texte pur
   sans lien » uniquement en dernier recours (crédibilité moindre, déconseillé).
5. **Après publication** : répondre à TOUS les commentaires en mandarin sous
   24-48 h, personnellement, avec les chiffres datés ; ne jamais demander
   d'étoiles ; toute réponse publique répète le cadrage « dense servi
   aujourd'hui / sparse-ColBERT roadmap ».
6. **Si le post est déplacé ou modéré** : accepter sans réplique agressive,
   ne pas re-poster en double.
7. **Identité** : signer/afficher « Thomas Jing » (compte dédié) ; ne créer
   aucun lien nom réel ↔ projet.

**Sources V2EX** (consultées le 2026-12-10) : https://www.v2ex.com/about
(règles officielles, révisées 2025-07-27) ; https://v2ex.com/t/1175853
(~2026-12-06) ; https://global.v2ex.co/t/788544 ; https://global.v2ex.co/t/1179984 ;
https://v2ex.pank.cc/t/1175212.
