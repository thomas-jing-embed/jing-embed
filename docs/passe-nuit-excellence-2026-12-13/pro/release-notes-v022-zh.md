# Jing-Embed v0.2.2 — 鲸维

一个二进制、原生 MCP、OpenAI 兼容接口——本次发布补上 bge-m3 的三种输出（稠密 / 稀疏 /
ColBERT）与诚实的截断标记。

## 相比 v0.2.1 的变化

- **截断不再静默**（`usage.truncated`）。超长输入按 `jingembed.max-tokens`（默认 512）截断，
  响应现在携带 `"usage": {"prompt_tokens": …, "total_tokens": …, "truncated": true}`——
  绝不再静默截断。同时修复了一个潜在缺陷：关闭了 DJL 分词器默认的 `maxLength=512` 截断，
  以便在截断前测得真实长度（已验证：短输入 → `truncated: false`；60× 超长输入 → `true`）。
- **按需提供稀疏与 ColBERT 输出——`encoding_format`**（`float` | `sparse` | `multivector`），
  沿用同一个 OpenAI 兼容的 `POST /v1/embeddings`。`float`（默认）与 v0.2.x 逐字节一致。
  `sparse` 返回 bge-m3 词法权重（词表索引升序 → 非负权重，每条文本 ≤
  `jingembed.sparse.max-entries`——默认 `max-tokens` 下实际 ≤ 512）。`multivector` 为每个真实
  token 返回一个 L2 归一化的 1024 维向量（`tokens` = token 数），批量上限为
  `jingembed.colbert.max-batch`（默认 16，每个分块约 32 MiB 输出缓冲——已在文档中说明，暂不
  分页）。
- **三个新的 MCP 工具**（Streamable HTTP `/mcp`）：`embed_sparse`、`similarity_sparse`
  （稀疏点积——**得分无上界**，不是余弦）、`rerank`（对 ≤ 20 篇文档做 ColBERT MaxSim 重排，
  可选 `top_k`）。三者遵循相同的防护：长度限制、模型不含对应输出头时给出明确错误（绝不静默
  回退到稠密）、过载时返回 `overloaded` + `retryAfterSeconds`。
- **随仓库提供混合检索配方**：`scripts/hybrid.mjs` ——零依赖 Node 脚本，RRF k=60（稠密 +
  稀疏）后可叠加 ColBERT 重排；`--selftest` 用手算示例离线校验算法。
- **中国路径已在本地验证**（2026-12-12，报告带日期，见仓库）：ModelScope 镜像上的 fp32
  `BAAI/bge-m3`——固定 revision + 4 个固定 SHA-256、校验失败即拒绝启动——下载约 2.3 GB、
  加载并返回 1024 维向量。诚实说明：本次测量**来自法国，尚未在中国大陆网络实测**（欢迎
  反馈）；官方 fp32 导出**仅含稠密输出**（稀疏/ColBERT 需要 int8 三头导出）；参考机器上
  fp32 约 1.9 秒/条嵌入、预热约 191 秒——已如实记录，并非缺陷。
- **测试：98/98 通过**（v0.2.1 时为 85/85）。

## 实测数据（与 v0.2.1 一致——保留原日期，绝不无日期引用）

同机对比，3 个场景 × 3 次重复，日期分别为 2026-12-09（Jing 及其他）与 2026-12-11
（TEI 1.10.1）：Jing-Embed int8 在全部三个场景上仍是实测 5 个服务中最快的——S1 174-179 ms
对比 TEI 186-202 ms（约 +7%，如实说明差距很小），S2 7.4-7.9 条/秒 对比 TEI 4.1-4.9，S3
1.17 s 对比 TEI 6.8 s。公平性保留项随表格一并公开（TEI = fp32 运行于 Docker/WSL2，RSS 约
9.8 GiB，ORT 硬件批量上限 8 对比我们的 64；测量日期不同）。单机无法证明「世界最快」——
欢迎按协议外部复现。

## 本次发布的诚实限制

- **稀疏/ColBERT 输出已提供服务，但其延迟从未实测**（p50/p99）——v0.3 冒烟测试只验证了
  输出形状，未测速度。数字将在实测后第一时间公开；此前不做任何性能声明。
- **混合检索质量未实测**：26 组中文基准的测试协议已就绪，其人工判定尚待确认——不宣称
  「混合检索优于稠密」。
- **ColBERT 重排是单次成本最高的调用**（最坏情况 ≈ 20 × 512-token 文档，单线程 MaxSim，
  秒级）：按设计上限 20 篇文档；更大候选集请自行分页。
- **ModelScope fp32 仅稠密**：中国大陆的稀疏/ColBERT 需等待三头导出上架 ModelScope（见
  路线图）。
- 无 GPU 数据（CUDA 构建存在，但未实测）。

## 产物

3 个应用镜像（Windows x64、macOS arm64、Linux x64）+ 3 个 fat-jar，各附 `.sha256` ——共 12
个文件，由 GitHub Actions 在 `v0.2.2` 标签上构建。
