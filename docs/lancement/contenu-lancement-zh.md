# Contenu de lancement Chine — textes audités et corrigés (2026-11-30)

*Versions corrigées des textes produits avec Gemini. Deux corrections factuelles
ont été appliquées partout : (1) le défaut de téléchargement est HuggingFace
(int8 gpahal), ModelScope est une OPTION de configuration (fp32 officiel BAAI,
2,3 Go — l'int8 n'existe pas sur ModelScope) ; (2) 217 Mo = programme seul
(JRE embarqué), le modèle int8 fait ~570 Mo de plus, téléchargé une fois.
Aucun chiffre n'est inventé : 134 ms p50 solo, 0 rejet sous charge, 217 Mo —
tous mesurés (scripts/bench.js, scripts/eval/).*

## 1. Pitch HelloGitHub (une phrase)

Jing-Embed（鲸维）：单文件开箱即用的本地向量化（Embedding）服务，内置 bge-m3 模型，
兼容 OpenAI 与 MCP 协议，支持配置 ModelScope 国内镜像与完全离线运行，数据不出本机。

## 2. Post V2EX「分享创造」

**标题**：我写了个本地 Embedding 服务 Jing-Embed（鲸维）：内置 bge-m3，单文件开箱即用，
兼容 OpenAI 接口和 MCP

**正文**：
平时搭本地 RAG 经常遇到一个尴尬事：用 DeepSeek 等大模型 API，但它们不提供
Embedding 接口；为了跑个向量化专门装一套 Python 环境、PyTorch 或 Docker 又太重了，
内网拉 HuggingFace 模型也经常卡住。

于是自己写了一个开源工具 Jing-Embed（鲸维），核心思路就是省事：

1. 单个安装包（约 217 Mo，内嵌 JRE），不依赖 Python、Conda 或 Docker；
2. 内置 bge-m3 模型（int8 约 570 Mo，首次启动下载一次；也可配置 ModelScope
   国内镜像加载官方 fp32 模型），之后完全本地离线运行，数据不出本机；
3. 原生兼容 OpenAI /v1/embeddings 格式，同时支持 MCP 协议，可直接接入
   Claude Desktop、Cursor 等客户端；
4. 实测：短文本单次推理 p50 134 ms（纯 CPU），并发压测 0 拒绝（内置动态批处理
   与背压机制）。

适合想在本地或内网快速补齐向量检索能力的朋友，欢迎试用提 Issue。

## 3. Plan d'article OSCHINA / 掘金（5 sections）

1. 痛点：接入了 DeepSeek，本地 RAG 为什么还是跑不起来（无 Embedding 接口；
   传统方案 = Python + FastAPI + Sentence-Transformers + Docker 的工程负担；
   内网与境外模型源下载超时）。
2. 方案：接口兼容与生态接入（OpenAI /v1/embeddings 可直接替换进 LangChain、
   LlamaIndex、Dify、RagFlow；原生 MCP 供桌面 AI 助手调用）。
3. 工程实现：单文件、内嵌 JRE、内置 bge-m3 推理；支持配置 ModelScope（魔搭社区）
   国内镜像源加载官方模型，断网可离线运行。
4. 实测数据（无水分）：程序本体 217 Mo；int8 模型约 570 Mo（或官方 fp32 2,3 Go）；
   单条短文本 p50 134 ms（纯 CPU）；并发压测 0 拒绝（动态批处理 + 背压）。
5. 快速上手 3 条命令（Windows 运行 jing-embed.exe；Linux/macOS：./jing-embed）：
   - ./jing-embed  → 监听 http://127.0.0.1:8848
   - curl -s http://127.0.0.1:8848/v1/health
   - curl -s http://127.0.0.1:8848/v1/embeddings -H "Content-Type: application/json" -d '{"input":"你好，世界"}'

## 4. FAQ (réponses types, mandarin)

1. **为什么不用 Ollama？** Ollama 很优秀，但它是通用大模型运行时，定位更重。
   只需要纯 Embedding 服务时，Jing-Embed 是单个安装包（约 217 Mo，模型另计），
   不需要守护进程、不需要 Modelfile，原生支持 MCP，更适合嵌入现有工具链或轻量内网。
2. **免费吗？** 完全免费开源（Apache-2.0），无商业授权限制、无隐性收费，
   可用于个人学习或企业内部部署。
3. **我的数据上传到哪里？** 不上传任何外部服务器。分词、推理、向量计算全部在
   本机完成。除首次启动需下载一次公开模型权重（默认 HuggingFace，可配置
   ModelScope 镜像）外，此后全程无外部网络请求，支持断网运行。
4. **没有 VPN 能用吗？** 可以：配置 ModelScope（魔搭社区）国内镜像后无需任何
   代理即可下载模型，下载完成后纯离线使用。
5. **必须 GPU 吗？** 不需要，纯 CPU 即可。短文本实测 p50 134 ms，日常办公电脑
   或轻量云主机都能跑。

## À demander ensuite (commande B2)

- README_zh.md complet pour Gitee/GitHub (sur la base du README_ZH existant) ;
- annonce courte (100 caractères) pour groupes WeChat/QQ.
