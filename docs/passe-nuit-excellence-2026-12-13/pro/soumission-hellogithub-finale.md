# Soumission HelloGitHub — VERSION FIGÉE (à envoyer lundi 2026-12-14, après la vérification release)

> **Figée par le lead (session Pro) le 2026-12-13** à partir des deux brouillons
> (`docs/passe-excellence-2026-12-10/lancement/soumission-hellogithub.md` du 12-10, retenu
> comme base, et `docs/passe-lancement/hellogithub.md` du 12-08). **Différences assumées vs
> les brouillons :** (1) TEI est désormais MESURÉ (2026-12-11) — le « TEI 未实测 » des
> brouillons est faux et remplacé ; (2) la release v0.2.2 (tag de cette nuit) sert les 3
> sorties + 5 outils MCP — les 亮点 en tiennent compte avec les réserves « latence non
> mesurée » ; (3) les mentions Gitee/GitCode sont RETIRÉES (miroirs non créés, le lancement
> n'en dépend pas — plan du 13/12) ; (4) tests 98/98.
> **Canaux re-vérifiés le 2026-12-10** (URLs en fin de fichier) : issue GitHub
> `521xueweihan/HelloGitHub` (template `submit-cn.yaml`, canal recommandé) ou formulaire web
> Tally (secours). **Un seul canal. Jamais les deux.**

---

## 1. Pré-vérifications avant d'envoyer (5 min, tout doit être OUI)

- [ ] Release **v0.2.2** publiée : 12/12 assets + badge « Latest » (API ou page Releases).
- [ ] https://github.com/thomas-jing-embed/jing-embed répond 200 ; About rempli
      (description + topics — checklist Thomas du matin).
- [ ] Recherche `jing-embed` sur https://hellogithub.com → aucun doublon (condition du
      template).
- [ ] Le brouillon ci-dessous est relu tel quel (ne pas improviser de chiffres sans date).

## 2. Canal 1 (recommandé) — issue GitHub, template officiel

**URL** :
`https://github.com/521xueweihan/HelloGitHub/issues/new?template=submit-cn.yaml`

**Titre de l'issue** (préfixe imposé) :
```text
[开源推荐] 单文件本地 Embedding 服务器：原生 MCP、零 Python 零 Docker
```

**项目地址** :
```text
https://github.com/thomas-jing-embed/jing-embed
```

**类别** (dropdown) : `Java`

**项目标题** (≤ 50 字符) :
```text
鲸维 Jing-Embed：单文件本地 Embedding 服务器（bge-m3 + 原生 MCP，数据不出本机）
```

**项目描述** (32-256 字符 — ci-dessous ≈ 235) :
```text
鲸维 Jing-Embed 是面向 DeepSeek 技术栈的本地 Embedding 服务器：单个可执行文件
（约 217 MB、内置 JRE），零 Python、零 Docker，数据不出本机。内置 bge-m3
（1024 维），提供 OpenAI 兼容 /v1/embeddings（encoding_format：稠密/稀疏/ColBERT，
v0.2.2）与原生 MCP 服务（embed、similarity、embed_sparse、similarity_sparse、
rerank）。中国大陆可配置 ModelScope 镜像加载官方 fp32 模型。仓库公开全部实测数据
（带日期与机器配置）。适合本地 RAG、语义检索、内网向量化场景。
```

**亮点** (champ obligatoire) :
```text
1. 真·单文件：zip 解压即用（内置 JRE），不装 Python/Conda/Docker，无守护进程。
2. 原生 MCP：为 AI 客户端直接补本地向量能力——5 个工具（embed、similarity、
   embed_sparse、similarity_sparse、rerank）；同类本地服务（Ollama、TEI、
   Xinference、CrispEmbed）均无原生 MCP 端点（核实于 2026-12-07/08）。
3. 安全默认：只监听 127.0.0.1；对外暴露必须显式设置令牌（REST 与 MCP 均校验）；
   模型文件 SHA-256 指纹 + commit SHA 双重固定，不匹配拒绝启动；零遥测。
4. 数字透明：性能数据带日期、带机器、可复现（scripts/bench.js）。同机对比
   （2026-12-09 与 2026-12-11，3 场景 × 3 次重复）：Jing int8 S1 174-179 ms，快于
   实测过的 TEI 1.10.1（186-202 ms）、Ollama 0.40.21（273-280 ms）、fastembed 0.9.1
   （383-901 ms）、torch 2.15 fp32（14-30 s）——5 个实测服务中三个场景全部最快
   （单机、日期不同已如实标注、公平性保留项随表格公开）；不宣称「世界最快」。
   稀疏/ColBERT 输出自 v0.2.2 起提供服务，其延迟尚未实测——如实标注。
5. 中国优先：README_ZH、ModelScope 镜像（revision + SHA-256 双固定，全链路已于
   2026-12-12 本地走通——尚未在境内网络实测，欢迎反馈）、98/98 测试通过。
```

**示例代码** (optionnel — à coller tel quel) :
````text
```bash
# 下载 release 解压后直接运行（Windows: jing-embed.exe；Linux/macOS: ./jing-embed）
curl -s http://127.0.0.1:8848/v1/health
curl -s http://127.0.0.1:8848/v1/embeddings \
  -H "Content-Type: application/json" \
  -d '{"input":"你好，世界","encoding_format":"float"}'
# MCP 端点：http://127.0.0.1:8848/mcp（工具 embed / similarity / embed_sparse / similarity_sparse / rerank）
```
````

**截图或演示视频** (optionnel) :
```text
A-REMPLACER-LIEN-BILIBILI-OU-YOUTUBE
```
*(si la vidéo n'est pas prête : laisser vide — ne pas retarder la soumission pour elle.)*

## 3. Canal 2 (secours) — formulaire web hellogithub.com (Tally)

URL : https://tally.so/r/nG2OMO (via le bouton « 提交项目 »). N'utiliser QUE si la
création d'issue est impossible.

| Champ | Valeur à coller |
|---|---|
| What is the name of your project? | `Jing-Embed (鲸维) — local embedding server` |
| Email address | `thomas.jingembed@proton.me` |
| 1-2 sentences about your project | « Jing-Embed (鲸维): a local embedding server for the DeepSeek / MCP stack in one binary — zero Python, zero Docker, native MCP (5 tools incl. sparse + ColBERT rerank) + authenticated REST, ModelScope mirror for mainland China, every performance figure dated and reproducible. » |
| Project logo | *(laisser vide — pas de logo, ne pas bloquer)* |
| Add the link to your project | `https://github.com/thomas-jing-embed/jing-embed` |
| Has your project been audited? | `No third-party security audit yet. Model integrity is pinned (SHA-256 per file + commit SHA, fail-closed startup); shared-token auth on REST and MCP; security design documented in the README Security section.` |
| Anything else you'd like us to know | `98/98 tests green (v0.2.2); AGPL-3.0-only; full Chinese README (README_ZH); ModelScope mirror for mainland China (path proven locally 2026-12-12, not yet tested from a mainland network); all benchmarks dated and reproducible.` |

## 4. Instructions d'envoi (lundi 14/12)

1. **Quand** : après la pré-vérification §1 (release v0.2.2 12/12 + Latest + About rempli).
2. **Qui** : le compte GitHub `thomas-jing-embed`.
3. **Un seul canal** (issue recommandée — publique et traçable) ; jamais les deux.
4. **Après l'envoi** : ne pas relancer, ne pas solliciter d'étoiles ; la revue prend des
   semaines. En cas de question/refus : répondre en mandarin, sobrement, chiffres datés de ce
   fichier ; toute réponse publique répète le cadrage « 3 sorties servies depuis v0.2.2,
   latence non mesurée / qualité hybride non benchmarkée » — ne jamais laisser dire plus.
5. **Tags suggérés** (si champ proposé) : `本地部署` `Embedding` `RAG` `MCP` `DeepSeek`
   `bge-m3` `Java` — jamais « 最快/最强 ».

## Sources (URLs, consultées le 2026-12-10 — inchangées depuis)

- Template officiel : https://github.com/521xueweihan/HelloGitHub/blob/master/.github/ISSUE_TEMPLATE/submit-cn.yaml
- Critères : https://github.com/521xueweihan/HelloGitHub/issues/271
- Formulaire web : https://tally.so/r/nG2OMO ; site : https://hellogithub.com

*Figé par le lead (session Pro), 2026-12-13. Les deux brouillons sources restent inchangés
(fichiers d'autres sessions, lecture seule).*
