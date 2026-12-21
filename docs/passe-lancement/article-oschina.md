# Article OSChina 源计划 — brouillon COMPLET prêt à publier le 2026-12-14

> Interne (Thomas/lead). **Ne rien publier avant le 14/12.** Publication : compte
> 开源中国 créé samedi 12/12 via OAuth GitHub (checklist Thomas), programme « 源计划 » —
> re-vérifier sur le site le formulaire 源计划 au moment de poster (les canaux changent).
> Remplacer les liens miroirs Gitee/GitCode au moment de la publication (créés le 12/12).
> Chiffres : tous datés + machine ; aucun « 最快 » mondial ; l'hybride = roadmap datée,
> jamais présenté comme livré.

---

# 鲸维 Jing-Embed：给 MCP 生态补一块「本地 Embedding」积木——一个二进制、零 Python、原生 MCP、数据不出机

## 问题：DeepSeek 生态缺的那块积木，现有选项都差点意思

DeepSeek 官方至今没有提供 Embeddings API。做语义检索、RAG，或者给 MCP 工具路由做智能
匹配的人，都得在生态之外找方案，而今天的选项各有硬伤：

- **云 API**：数据要出机器，按量计费，硅谷系服务在国内还要实名、限流；
- **Ollama**：什么都好，但它对 bge-m3 只出 dense 一路，sparse 的请求挂了两年多没动静
  （issue 2024-08 至今）；
- **TEI**：bge-m3 同样是 dense-only，sparse/ColBERT 得走 vLLM 或 FlagEmbedding——
  也就是 Python 全家桶；
- **Xinference**：PyTorch 平台，功能全，但没有原生 MCP 服务（2026-11-30 核实）。

有个真实的例子把这个缺口说得很清楚：mcpproxy-go（430+ 星的开源 MCP 代理）至今只能用
BM25 做工具搜索，它的混合检索需求（issue #31）在 2026-11-24 被关闭，理由是「本地模型
太重、启动太慢；云 API 会把工具描述送出机器」。——**第三条路（一个轻量、本地、原生 MCP
的 embedding 服务）今天并不存在。**

## 现状：bge-m3 是全球最常用的开源 Embedding 模型，却没人交付「一个二进制 + 原生 MCP + 带认证」

bge-m3 在 HuggingFace 上的**累计下载量约 3 780 万次**（HF API 总下载量字段，
2026-12-11 核实），是事实上的多语言 embedding 标准。但盘点一圈（2026-12-07/10 核实）：CrispEmbed 单二进制出了三路
输出，却**没有 MCP、没有认证**；TEI / Ollama / Xinference 要么 dense-only、要么无 MCP；
Vespa 能存能排三路输出，但推理在 Python、必须 Docker。**「一个二进制、零 Python 零
Docker、原生 MCP、REST 带认证、国内能下载」——这个组合没人交付。**

## Jing-Embed v0.2.1 交付了什么（2026-12-09 发布，全部可验证）

1. **一个文件**：内置 JRE 的 jpackage 包，约 217 MB（2026-12-07 实测），Windows /
   macOS / Linux，不需要装 Java、不需要 pip、不需要 Docker；
2. **原生 MCP + OpenAI 兼容 REST**：`POST /v1/embeddings` 一行 curl 可用；`/mcp`
   提供 `embed`、`similarity` 两个工具，任何 MCP 客户端直接接入；
3. **安全默认值**：只监听 127.0.0.1；对外必须显式开启并设置 token（REST 和 MCP
   同时校验）；模型文件 SHA-256 指纹 + commit SHA 双重固定，对不上直接拒绝启动；
   **零遥测**——用户文本从不记录、从不上传；
4. **国内可用**：bge-m3 fp32 权重在 ModelScope（魔搭）镜像，免 VPN；README_ZH 给出
   固定版本号 + 固定 SHA-256 的完整配置；
5. **许可证**：AGPL-3.0-only，权重 MIT，双许可咨询 thomas.jingembed@proton.me。

## 实测数据（每一行都有日期和机器，方法开源）

机器：AMD Ryzen 5 7520U（4 物理核）、16 GB 内存、纯 CPU、bge-m3 int8。同一台机器、
同一天、同一协议（2026-12-09，3 个场景 × 3 次重复）：

| 服务 | 单条 p50（场景 S1） | 吞吐（S2） |
|---|---|---|
| **Jing-Embed int8** | **174–179 ms** | **7.4–7.9 条/秒** |
| Ollama 0.40.21（F16） | 273–280 ms | 2.7–4.2 条/秒 |
| fastembed 0.9.1（fp32） | 383–901 ms | 4.7–5.2 条/秒 |
| torch 2.15（fp32） | 14–30 s | 1.9–2.0 条/秒 |

诚实的边界：**这是「在这台机器上、这个日期、已测服务中最快」，不是「世界最快」**——
TEI 还没实测（本地沙箱挡住了 Docker，失败已带日期记录在案）。所有数字可用仓库里的
`scripts/bench.js` 复现：**别信我们，自己跑一遍。**

## 诚实的现状与路线图（日期是目标，不是承诺）

- **今天（v0.2.1）**：只服务稠密向量。bge-m3 的 sparse / ColBERT 两路输出**尚未进入
  API**——这点我们放在明面上，一个 curl 就能验证；
- **v0.3（目标 2027 年 1 月底）**：sparse + ColBERT 按需输出（`encoding_format`，
  REST + MCP）；
- **v0.4（目标 2027 年 2 月）**：键一式混合检索配方——RRF（稠密+稀疏）+ ColBERT 重排；
- **v0.5（目标 2027 年 3 月）**：多实例舰队协议（指标已在 v0.2.1 就位）；
- **GPU**：实验构建存在，**实测前不宣称任何 GPU 性能**（目标 2027 年 2 月租卡实测）。

另有一条我们主动提示：**int8 与官方 fp32 是两个不同的向量空间**（cos ≈ 0.98），
绝不可混入同一个索引。

## 邀请

- 中国大陆网络环境下的首批测试用户：请帮我们验证 ModelScope 配置（权重存在性经 API
  验证过，但**尚未在境内网络实测**）——见仓库 issue「招募中文测试用户」；
- 任何批评、任何「不如 XXX」：开 issue 直接说，我们会用中文在 24–48 小时内回复。

仓库：https://github.com/thomas-jing-embed/jing-embed （镜像：Gitee / GitCode）
中文文档：README_ZH。谢谢读完。
