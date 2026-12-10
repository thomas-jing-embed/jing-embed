# Article OSCHINA / 开源中国 — plan détaillé + brouillon d'article (ZH)

*Rédigé le 2026-12-10. Le brouillon est en chinois, prêt à coller dans le
blog OSCHINA ; le plan et les instructions de dépôt sont en français.
Publication le jour J (2026-12-14).*

---

## 1. Précision sur le « programme 源计划 » — vérifié le 2026-12-10

OSCHINA distingue deux dispositifs (sources consultées le 2026-12-10) :

- **源创计划** (auteurs d'articles) — condition affichée « 2020 年发布 10 篇
  以上符合投稿要求的原创技术文章的作者 » :
  https://www.oschina.net/sharing-plan/apply → **NON accessible à un nouvel
  auteur**. Ne pas viser ce programme.
- **源计划 / 中国源计划** (vitrine de projets open source) — page de
  présentation ancienne : https://www.oschina.net/question/947559_131049
  (conditions listées : projet original, docs claires, mise à jour < 30 jours,
  « Star+Watch 数量不少于10 », conforme à la loi). **Avec 0 étoile aujourd'hui,
  la vitrine 源计划 n'est probablement pas ouverte tout de suite** → la
  re-tenter sur signaux réels (étoiles/issues). Critères à re-vérifier le jour
  J (page datée).
- **Le canal concret du 14/12** : publier l'article sur le blog OSCHINA
  (https://my.oschina.net — plateforme de blogging, tout compte peut publier),
  puis déposer le projet via « 投递资讯 / 软件 » (menu personnel, page d'accueil
  OSCHINA : « 我们接收来自 GitHub、Gitee 等托管平台的开源项目 », guide
  https://www.oschina.net/help-center/oschina-guides/how-to-play-in-osc.html).
  Inscription OSCHINA : numéro de téléphone ou OAuth GitHub.

## 2. Plan détaillé de l'article

| # | Section | Budget | Contenu imposé |
|---|---|---|---|
| 1 | 引子 — le vrai problème | ~200 字 | DeepSeek sans API embeddings ; la recherche d'outils MCP encore en BM25 (cas réel mcpproxy-go #31, fermée 2026-11-24) ; la question « une troisième voie ? » |
| 2 | 现状 daté | ~300 字 | Ollama bge-m3 dense-only (demande sparse ouverte 2024-08) ; TEI bge-m3 dense-only (sparse/ColBERT → Python) ; Xinference lourd, MCP not planned ; API cloud = données dehors + quotas durcis (re-vérifié 2026-12-07). → le trou : un fichier + MCP natif + auth + preuve mesurée |
| 3 | La solution en 5 points | ~500 字 | (1) un fichier ~217 MB JRE embarqué ; (2) MCP natif embed/similarity ; (3) sécurité : token REST+MCP, SHA-256 + commit SHA, zéro télémétrie ; (4) batching dynamique + 503 causaux ; (5) Chine : ModelScope, Gitee/GitCode, README_ZH |
| 4 | Les chiffres (tous datés + machine) | ~350 字 | 134 ms p50 ; 9,3 t/s plafond ; 5,3 t/s open-loop ; comparative 2026-12-09 (tableau) ; 85/85 tests ; pire cas mémoire 4,43 Go borné — « ne nous croyez pas, relancez le bench » |
| 5 | Les limites assumées | ~250 字 | dense seulement aujourd'hui (3 sorties dans le moteur, hybride RRF en route) ; GPU non mesuré ; TEI non mesuré ; int8 ≠ fp32 ; preuve mono-machine |
| 6 | 快速上手 | ~100 字 | 3 commandes (démarrer / health / embeddings) + MCP endpoint |
| 7 | Appel | ~100 字 | issues, bêta-testeurs chinois (ModelScope), critiques — aucune demande d'étoiles |

Total ≈ 1 800 字. Aucun chiffre hors de la liste blanche de
`audit-checklist.md` §Chiffres.

## 3. Brouillon d'article (ZH, prêt à coller)

```markdown
# 鲸维 Jing-Embed：给 DeepSeek/MCP 技术栈补一块本地 Embedding 拼图——
# 单文件、原生 MCP、数据不出机

## 一个真实的小缺口

DeepSeek 官方一直没有 Embeddings API。做本地 RAG 或语义检索的人，只能在
「装一套 Python + PyTorch + Docker 的工程全家桶」和「把文本交给云 API」之间
二选一。MCP 生态里这个缺口更具体：mcpproxy-go 维护者把工具搜索留在 BM25，
并明确写下理由——要打败 BM25「需要一个真正大小的本地模型，磁盘更大、首次
启动更慢」，而调用托管 Embedding API「会把工具描述送出机器」（issue #31，
2026-11-24 关闭）。有没有第三条路：本地跑、够轻、数据不出机器？

## 现状（截至 2026-12）

- Ollama 装机量最大，但 bge-m3 只出 dense 向量，sparse 的公开请求从
  2024 年 8 月挂到现在没有下文；
- TEI（HuggingFace 的 Rust 服务）同样只出 bge-m3 的 dense，sparse/ColBERT
  需要回到 Python 生态（vLLM / FlagEmbedding）；
- Xinference 功能全但重（PyTorch 运行时），MCP 不在官方计划内；
- 云 API 则是另一笔账：数据出境，且条件在收紧（2026-12-07 核实：
  SiliconFlow 限流 + 实名认证，Gitee AI 批量计费）。

缺口很清楚：**一个文件就能跑 + 原生 MCP + 带认证 + 有实测证据**。这就是
Jing-Embed（鲸维）做的事——AGPL-3.0 开源，
https://github.com/thomas-jing-embed/jing-embed。

## 五个设计决策

1. **真·单文件交付**：jpackage 应用镜像内置 JRE，解压后约 217 MB，
   Windows x64 / macOS arm64 / Linux x64 三个平台，不装 Python、不装 Conda、
   不装 Docker，没有守护进程。
2. **原生 MCP，而不是后装适配**：`/mcp` 是 Streamable HTTP 的一等端点，
   工具 `embed`（文本 → 1024 维向量）和 `similarity`（两条文本的余弦相似度）。
   任何 MCP 客户端（Cline、Claude Code…）直接接，向量在本地算，文本不出机器。
3. **安全默认，fail-closed**：默认只监听 127.0.0.1；对外暴露必须显式设置
   令牌，且 REST 与 MCP 同时校验；模型文件按 SHA-256 指纹 + commit SHA 双重
   固定，对不上直接拒绝启动；零遥测，用户文本永不落日志。
4. **过载是显式的**：动态批处理把并发请求合并为一次推理（2 ms 窗口、单批
   最多 64 条），有界队列（256 请求、按字符数限内存），过载返回 503 +
   因果性的 Retry-After（queue_full / wait_timeout / shutting_down /
   slots_full 各有各的等待时长）——客户端能区分「服务端饱和」和「代理限流」。
5. **中国优先**：README_ZH 完整中文文档；权重走 ModelScope（BAAI/bge-m3
   官方 fp32，约 2.3 GB）；代码镜像 Gitee / GitCode。

## 实测数据（每一条带日期、带机器，仓库里可复现）

基准机器：AMD Ryzen 5 7520U（4 物理核 / 8 逻辑核）、16 GB 内存、Windows、
纯 CPU、bge-m3 int8、短文本（约 29 token）。复现命令在仓库
`scripts/bench.js`——不靠相信，靠重跑。

- 单条 p50 约 134 ms（2026-11-30）；
- 闭循环上限约 9.3 条/秒，64 并发 0 拒绝（2026-11-30 / 12-06）；
- 开环单流约 5.3 条/秒，饱和拐点 9.5-10 请求/秒（2026-12-07，3 次重复）；
- 同机对比（2026-12-09，3 场景 × 3 次重复）：

| 服务（版本） | 单条 p50 | 16 并发吞吐 | 最差一轮 p50 |
|---|---|---|---|
| Jing-Embed int8 | 174-179 ms | 7.4-7.9 条/秒 | 1.17 s |
| Ollama 0.40.21（F16） | 273-280 ms | 2.7-4.2 条/秒 | 12.6 s |
| fastembed 0.9.1（fp32） | 383-901 ms | 4.7-5.2 条/秒 | 5.1 s |
| torch 2.15（fp32） | 14-30 s | 1.9-2.0 条/秒 | 52.0 s |

- 最坏内存 4.43 GB（64 × 16 384 字符、64 并发）实测后，队列默认改为按
  字符数限流（2026-12-07）；
- 85/85 测试通过（v0.2.1，2026-12-09）。

## 诚实的现状（也写进 README 的路线图）

- 今天 API 只提供 **dense** 向量；bge-m3 的 sparse / ColBERT 两路输出引擎
  已经产出（启动日志可见），但还没有进 API——混合检索（RRF）是明确的
  下一站，不给日期、不画饼。
- GPU 有实验构建，**没有实测数字，不宣称任何 GPU 性能**。
- TEI 还没有实测（本地环境挡 Docker）——所以上面的排名只说「在这台机器、
  这个日期、测过的服务里最快」，不碰「世界最快」四个字。
- int8 与官方 fp32 是两个向量空间（cos ≈ 0.983），混合使用会坑人，文档里
  明说。

## 快速上手（三条命令）

```bash
# 1. release 下载 zip，解压后直接运行（Windows: jing-embed.exe）
# 2. 健康检查
curl -s http://127.0.0.1:8848/v1/health
# 3. 第一条向量
curl -s http://127.0.0.1:8848/v1/embeddings \
  -H "Content-Type: application/json" -d '{"input":"你好，世界"}'
```

MCP 端点：`http://127.0.0.1:8848/mcp`。中国大陆下载模型走 ModelScope 配置
（README_ZH 有完整命令）。

欢迎提 issue、交 PR（AGPL-3.0，`git commit -s`），特别欢迎在中国大陆网络
环境下帮忙实测 ModelScope 下载链路的朋友。数据全部公开、全部可复现——
有错就改，有批评就听。
```

## 4. Instructions de dépôt (français)

1. **Où** : blog OSCHINA — compte créé (action `actions-thomas.md` §6),
   https://my.oschina.net → « 写博客 » → coller le brouillon en Markdown,
   marquer **原创** (original), visibilité publique.
2. **Titre affiché** : celui du brouillon (pas de superlatif).
3. **Quand** : le 2026-12-14, après la vérification « avant chaque post »
   (release 12/12, lien GitHub 200).
4. **Dépôt du projet** (second geste, le même jour ou plus tard) : menu
   personnel OSCHINA → « 投递资讯 / 软件 » → URL GitHub + description centrée
   développeurs (caractéristiques, architecture, principes — pas un pitch
   produit ; guide :
   https://www.oschina.net/help-center/oschina-guides/how-to-play-in-osc.html).
   Si la vitrine 源计划 refuse (critère « Star+Watch ≥ 10 » vu sur une page
   datée, à re-vérifier) : ne pas insister, re-tenter sur signaux réels.
5. **Réponses aux commentaires** : mandarin, < 24-48 h, chiffres datés,
   cadrage dense/sparse-ColBERT inchangé. Jamais de demande d'étoiles.
6. **Ne pas publier le même texte mot à mot sur 掘金** (l'article 掘金 a son
   propre angle technique Java/Quarkus — plan agent-30 §5.2) : OSCHINA =
   angle écosystème/produit, 掘金 = angle ingénierie.

**Sources** (consultées le 2026-12-10) :
- https://www.oschina.net/sharing-plan/apply (源创计划)
- https://www.oschina.net/question/947559_131049 (源计划, page datée)
- https://www.oschina.net/help-center/oschina-guides/how-to-play-in-osc.html
  (guide 源计划/投递)
- https://my.oschina.net (plateforme de blog)
