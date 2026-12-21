# Soumission HelloGitHub — contenu du formulaire + fork/PR (prêt pour le 14/12)

> Interne. **Soumettre samedi 2026-12-12 matin (checklist Thomas, §4) OU le 14/12 au
> matin — c'est le choix explicite de Thomas** : la soumission (issue/PR publique sur le
> repo 521xueweihan/HelloGitHub) est la seule action potentiellement publique avant le
> 14/12 ; s'il préfère la règle stricte « rien avant le 14/12 », il la décale au lundi
> matin (5 min), le reste du calendrier tient.
> Canaux vérifiés le 2026-12-08 (agent-30, sources datées) : (a) formulaire web
> hellogithub.com « 提交项目 », (b) issue template du repo `521xueweihan/HelloGitHub`
> (templates CN + EN). **Re-confirmer le canal actif au moment de soumettre** — les
> canaux changent. Ne rien soumettre tant que : miroirs Gitee/GitCode créés (samedi
> 12/12) + About du repo rempli + release 12/12 (✅ vérifié 2026-12-10).

## 1. Pitch une phrase (la version honnête — remplace le brouillon du 08/12)

**EN** :
> Jing-Embed (鲸维): a local embedding server for the DeepSeek / MCP stack in one binary —
> zero Python, zero Docker, native MCP + authenticated REST, bge-m3 weights on the
> ModelScope mirror, every performance figure dated and reproducible.

**ZH** :
> 鲸维 Jing-Embed：面向 DeepSeek / MCP 技术栈的本地 Embedding 服务器——一个二进制、
> 零 Python、零 Docker、数据不出本机；原生 MCP + 带认证的 REST；bge-m3 权重走
> ModelScope 镜像；所有性能数字带日期、可复现。

**Interdit dans la soumission** : « 3 路输出 / 混合检索已上线 » (faux — dense only
aujourd'hui ; l'hybride = roadmap datée 2027-01/02), « 世界最快 » (une machine, TEI
non mesuré), « 免 VPN » sans la réserve « 尚未在境内网络实测 ».

## 2. Formulaire web (hellogithub.com) — champs remplis

| Champ | Valeur |
|---|---|
| 项目名称（≤ 50 字符） | `鲸维 Jing-Embed — 本地 Embedding 服务器` |
| 项目地址 | `https://github.com/thomas-jing-embed/jing-embed` |
| 分类 | 开源项目 |
| 主语言 | Java |
| 许可证 | AGPL-3.0-only（模型权重 bge-m3：MIT） |
| 一句话介绍 | 见 §1 ZH |
| 项目标签 | embedding、MCP、DeepSeek、RAG、ONNX、本地优先、model-scope |
| Logo / screenshot | 可选，不阻塞提交 — 建议：首次启动日志 + `curl /v1/embeddings` 截图 |

## 3. Issue template du repo 521xueweihan/HelloGitHub (si ce canal est actif)

| Champ | Valeur |
|---|---|
| Title | `项目提交：鲸维 Jing-Embed — 本地 Embedding 服务器（Java / MCP）` |
| 项目主页 | `https://github.com/thomas-jing-embed/jing-embed` |
| 项目简介（正文） | §1 ZH + un paragraphe : 「一个二进制、零 Python 零 Docker 的本地 Embedding 服务器：OpenAI 兼容 REST + 原生 MCP（embed / similarity），带认证、零遥测、模型 SHA-256 固定；bge-m3 权重走 ModelScope 镜像；性能数字全部带日期并可用 scripts/bench.js 复现。稠密+稀疏+ColBERT 混合检索为公开路线图（目标 2027 年 1-2 月），当前版本只服务稠密向量。」 |

## 4. Fork + PR — description prête (si la soumission passe par PR)

**Titre de la PR** :
`Add Jing-Embed (鲸维) — single-binary local embedding server, native MCP, China mirrors`

**Corps de la PR** :

```markdown
## 项目简介（中文）

鲸维 Jing-Embed：面向 DeepSeek / MCP 技术栈的本地 Embedding 服务器。
一个二进制（内置 JRE，约 217 MB）、零 Python、零 Docker；OpenAI 兼容
`/v1/embeddings` + 原生 MCP（`embed`、`similarity`）；对外必须带 token
（REST 与 MCP 同时校验）；模型文件 SHA-256 + commit SHA 双重固定；零遥测。
bge-m3 权重走 ModelScope 镜像（免 VPN）；性能数字全部带日期、带机器、
可用 scripts/bench.js 复现（同日同机对比：Jing int8 174–179 ms vs Ollama
273–280 ms，2026-12-09）。诚实说明：当前只服务稠密向量，稀疏 + ColBERT +
混合检索是公开路线图（目标 2027 年 1-2 月）。

- 仓库：https://github.com/thomas-jing-embed/jing-embed
- 中文文档：README_ZH.md（含中国大陆 ModelScope 快速配置）
- 许可证：AGPL-3.0-only（权重 MIT）
- 测试：85/85（v0.2.1，2026-12-09）

## English one-liner

Jing-Embed (鲸维): a local embedding server for the DeepSeek / MCP stack in
one binary — zero Python, zero Docker, native MCP + authenticated REST,
bge-m3 weights on the ModelScope mirror, every performance figure dated and
reproducible.
```

> Layout exact du repo cible (fichier de contenu du mois, format d'entrée) : **à
> re-vérifier au moment du fork** (factuel 2026-12-08 : templates CN/EN présents ;
> ne pas inventer le chemin du fichier). Si le canal PR est requis, suivre le guide
> de contribution du repo, puis coller le bloc ci-dessus.

## 5. Checklist avant soumission (tout vérifiable)

- [ ] Release v0.2.1 complète 12/12 assets (✅ API GitHub 2026-12-10) ; CI verte.
- [ ] Miroirs Gitee / GitCode en ligne (création samedi 12/12) — sinon retirer la
      mention miroir de la soumission.
- [ ] About GitHub rempli : description + topics + lien site (samedi 12/12).
- [ ] README_ZH : config ModelScope épinglée en tête + avertissement espaces
      vectoriels (✅ fait 2026-12-11).
- [ ] 0 étoile, 0 fake star — on soumet sur le produit, pas sur la vitrine.
