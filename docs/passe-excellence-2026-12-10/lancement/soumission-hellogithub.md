# Soumission HelloGitHub — brouillon PRÊT À COLLER + mode d'emploi

*Rédigé le 2026-12-10. Canaux et critères HelloGitHub re-vérifiés via web le
2026-12-10 (URLs ci-dessous). Le brouillon est en chinois, prêt à coller ;
les instructions de dépôt sont en français. À soumettre le jour J
(2026-12-14), pas avant (gate : release complète + lien qui répond).*

---

## 1. Canaux de soumission — état vérifié le 2026-12-10

| # | Canal | État vérifié |
|---|---|---|
| 1 | **Issue GitHub** sur le repo `521xueweihan/HelloGitHub` (template officiel `submit-cn.yaml`) | Template lu en intégralité le 2026-12-10 : https://github.com/521xueweihan/HelloGitHub/blob/master/.github/ISSUE_TEMPLATE/submit-cn.yaml — titre d'issue imposé `[开源推荐] `, champs : 项目地址 (obligatoire, **GitHub uniquement**), 类别 (dropdown), 项目标题 (≤ 50 caractères), 项目描述 (**32-256 caractères**, obligatoire), 亮点 (obligatoire), 示例代码 (optionnel), 截图/演示视频 (optionnel) |
| 2 | **Formulaire web** sur hellogithub.com (bouton « 提交项目 » → formulaire Tally) | Formulaire observé le 2026-12-10 : https://tally.so/r/nG2OMO — champs : nom du projet, e-mail, « 1-2 phrases sur le projet », logo (optionnel, PNG/JPEG ≤ 10 Mo), lien du projet, « Has your project been audited? », champ libre |

**Critères d'inclusion** (source : https://github.com/521xueweihan/HelloGitHub/issues/271
« 推荐项目的审核标准 », consulté le 2026-12-10, + template) : projet **intéressant,
adapté aux débutants, réellement open source, actif et documenté** ; pas de
description copiée ailleurs (« 请勿使用复制的内容 ») ; vérifier sur
hellogithub.com qu'il n'a pas déjà été présenté ; seul le canal **GitHub** est
accepté comme adresse de projet (notre repo est bien sur GitHub).

## 2. Le pitch (une phrase), enrichi des chiffres datés

Phrase de la checklist (base) :
> 鲸维 Jing-Embed：面向 DeepSeek 技术栈的本地 Embedding 服务器，单个可执行文件，
> 零 Python、零 Docker、数据不出本机，MCP + OpenAI 兼容接口。

**Pitch final (enrichi, chiffres datés, aucune promesse non livrée)** :
> 鲸维 Jing-Embed：面向 DeepSeek 技术栈的本地 Embedding 服务器——单个可执行文件
> （约 217 MB，内置 JRE）、零 Python、零 Docker、数据不出本机；内置 bge-m3
> （1024 维），提供 OpenAI 兼容 REST 接口与原生 MCP 服务（embed、similarity）；
> 国内可走 ModelScope 镜像加载官方模型，下载后完全离线；全部性能实测数据带日期、
> 带机器配置、随仓库公开（2026-12-09 同机对比：短文本 p50 174-179 ms）。

*Version EN (pour le formulaire web) :* « Jing-Embed (鲸维): a local embedding
server for the DeepSeek stack in a single executable (~217 MB, bundled JRE) —
no Python, no Docker, data never leaves the machine. Serves bge-m3 (1024 dims)
over OpenAI-compatible REST and a native MCP server (embed, similarity);
mainland China uses the ModelScope mirror, then runs fully offline. All
performance figures are dated, machine-documented and published with the repo
(same-machine comparison 2026-12-09: 174-179 ms p50 short text). »

**Cadrage interne (ne pas dévier dans les réponses publiques)** : le pitch mène
avec les deltas prouvés — « un seul fichier qui a les 3 sorties de bge-m3 dans
le moteur ET parle MCP nativement » ; formulation publique autorisée :
**dense servi aujourd'hui, sparse/ColBERT déjà produits par le moteur mais pas
encore exposés en API (roadmap hybride RRF)**. Jamais « 3 sorties servies »,
jamais « le plus rapide » (TEI non mesuré).

## 3. Brouillon PRÊT À COLLER — canal issue GitHub (recommandé)

**URL de création** :
`https://github.com/521xueweihan/HelloGitHub/issues/new?template=submit-cn.yaml`

**Titre de l'issue** (préfixe imposé par le template) :
```text
[开源推荐] 单文件本地 Embedding 服务器：原生 MCP、零 Python 零 Docker
```

**项目地址** :
```text
https://github.com/thomas-jing-embed/jing-embed
```

**类别** (dropdown) : `Java`

**项目标题** (≤ 50 caractères) :
```text
鲸维 Jing-Embed：单文件本地 Embedding 服务器（bge-m3 + 原生 MCP，数据不出本机）
```

**项目描述** (32-256 caractères — ci-dessous ≈ 190) :
```text
鲸维 Jing-Embed 是面向 DeepSeek 技术栈的本地 Embedding 服务器：单个可执行文件
（约 217 MB、内置 JRE），零 Python、零 Docker，数据不出本机。内置 bge-m3
（1024 维），提供 OpenAI 兼容 /v1/embeddings 接口与原生 MCP 服务（embed、
similarity），可直接接入支持 MCP 的 AI 客户端。中国大陆可配置 ModelScope 镜像
加载官方 fp32 模型（约 2.3 GB），下载后完全离线。仓库公开全部实测数据
（带日期与机器配置，可复现）。适合本地 RAG、语义检索、内网向量化场景。
```

**亮点** (champ obligatoire) :
```text
1. 真·单文件：zip 解压即用（内置 JRE），不装 Python/Conda/Docker，无守护进程。
2. 原生 MCP：为 AI 客户端直接补本地向量能力（工具 embed、similarity）——
   目前同类本地服务（Ollama、TEI、Xinference）都没有原生 MCP 端点
   （核实于 2026-12-08）。
3. 安全默认：只监听 127.0.0.1；对外暴露必须显式设置令牌（REST 与 MCP 均校验）；
   模型文件 SHA-256 指纹 + commit SHA 双重固定，不匹配拒绝启动；零遥测。
4. 数字透明：性能数据带日期、带机器、可复现（scripts/bench.js）。2026-12-09
   同机对比（3 场景 × 3 次重复）：短文本 p50 174-179 ms，快于实测过的
   Ollama 0.40.21（273-280 ms）、fastembed 0.9.1（383-901 ms）、
   torch 2.15 fp32（14-30 s）；TEI 未实测，如实标注，不宣称「世界最快」。
5. 中国优先：README_ZH、ModelScope 镜像、Gitee/GitCode 代码镜像、85/85 测试通过。
```

**示例代码** (optionnel — à coller tel quel) :
````text
```bash
# 下载 release 解压后直接运行（Windows: jing-embed.exe；Linux/macOS: ./jing-embed）
curl -s http://127.0.0.1:8848/v1/health
curl -s http://127.0.0.1:8848/v1/embeddings \
  -H "Content-Type: application/json" \
  -d '{"input":"你好，世界"}'
# MCP 端点：http://127.0.0.1:8848/mcp（工具 embed、similarity）
```
````

**截图或演示视频** (optionnel) :
```text
5 分钟演示视频（安装 → 首次启动 → curl → MCP 接入）：
A-REMPLACER-LIEN-BILIBILI-OU-YOUTUBE
```
*(si la vidéo n'est pas prête le jour J : laisser ce champ vide, il n'est pas
obligatoire ; ne pas retarder la soumission pour la vidéo.)*

## 4. Variante PRÊTE À COLLER — formulaire web (Tally, canal de secours)

À utiliser seulement si la création d'issue est impossible (ou si le lead
préfère le canal web). URL : https://tally.so/r/nG2OMO (accessible depuis le
bouton « 提交项目 » de hellogithub.com, vérifié 2026-12-10).

| Champ du formulaire | Valeur à coller |
|---|---|
| What is the name of your project? | `Jing-Embed (鲸维) — local embedding server` |
| Email address | `thomas.jingembed@proton.me` |
| 1-2 sentences about your project | *coller la version EN du §2* |
| Project logo | *(laisser vide — pas de logo aujourd'hui ; ne pas bloquer la soumission)* |
| Add the link to your project | `https://github.com/thomas-jing-embed/jing-embed` |
| Has your project been audited? | `No third-party security audit yet. Model integrity is pinned (SHA-256 per file + commit SHA, fail-closed startup) and the security design is documented in the README Security section.` |
| Anything else you'd like us to know | `85/85 tests green (v0.2.1); AGPL-3.0-only; full Chinese README (README_ZH); Gitee/GitCode mirrors; model weights on ModelScope for mainland China; all benchmarks dated and reproducible.` |

## 5. Instructions de dépôt (français, à suivre le jour J)

1. **Quand** : le 2026-12-14, après la vérification « avant chaque post »
   (release v0.2.1 toujours 12/12 assets, badge Latest, et
   `https://github.com/thomas-jing-embed/jing-embed` répond 200).
2. **Un seul canal** : issue GitHub (recommandé — public, traçable, et l'issue
   notifie la décision d'inclusion) OU formulaire web. Ne jamais soumettre aux
   deux (double soumission = spam, contre-productif).
3. **Avant de coller** : chercher `jing-embed` sur https://hellogithub.com pour
   confirmer l'absence de doublon (condition du template).
4. **Compte à utiliser** : le compte GitHub `thomas-jing-embed` (déjà créé).
5. **Après la soumission** : ne pas relancer, ne pas solliciter d'étoiles ; la
   revue prend des semaines (publication mensuelle). Si inclusion : le compte
   est listé dans le fichier `contributors.md` du repo HelloGitHub et notifié
   dans l'issue.
6. **En cas de réponse** (question, refus motivé) : répondre en mandarin,
   sobrement, avec les chiffres datés de ce fichier ; toute réponse publique
   répète le cadrage « dense servi aujourd'hui / sparse-ColBERT roadmap »
   (faille n°1 consignée : ne jamais laisser dire « 3 sorties servies »).
7. **Tags suggérés** (si un champ tags est proposé sur le site) :
   `本地部署` `Embedding` `RAG` `MCP` `DeepSeek` `bge-m3` `Java` — sans
   jamais inclure « 最快/最强 ».

**Sources** (consultées le 2026-12-10) :
- Template officiel : https://github.com/521xueweihan/HelloGitHub/blob/master/.github/ISSUE_TEMPLATE/submit-cn.yaml
- Critères : https://github.com/521xueweihan/HelloGitHub/issues/271
- Formulaire web : https://tally.so/r/nG2OMO (via hellogithub.com)
- Site : https://hellogithub.com
