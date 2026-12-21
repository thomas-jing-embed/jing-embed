# bge-m3-onnx-int8 — ModelScope 镜像（社区转传 · 非官方）

> 本仓库内容 = **待上传** ModelScope 的完整材料（上传被 ModelScope 实名认证阻塞，
> 2026-12-10 状态；一旦账户通过认证即可上传，无需再准备任何东西）。
> 上传目标仓库名建议：`thomas-jing-embed/bge-m3-onnx-int8`（保持上游名称便于检索）。
> 上传文件：`model_quantized.onnx` + `tokenizer.json` + `sentencepiece.bpe.model`
> （共约 570 MB）+ 本 LICENSE + 本 README + SHA256SUMS。

## 这是什么

[BAAI/bge-m3](https://huggingface.co/BAAI/bge-m3)（多语言 Embedding 模型，MIT）的
**int8 量化 ONNX 导出**，原作者 [gpahal](https://huggingface.co/gpahal/bge-m3-onnx-int8)
（MIT）。本仓库是它在 ModelScope（魔搭社区）上的**社区镜像**：内容与上游完全一致，
**无任何重新训练、微调或改动**——SHA-256 与原仓库逐一对应（见 SHA256SUMS）。

【社区镜像 · 非官方】：本仓库由 Jing-Embed 维护者转传，不是 BAAI 或 gpahal 的官方发布。

## 溯源链（全部可验证）

| 环节 | 作者 | 许可 | 固定点 |
|---|---|---|---|
| 模型权重 | BAAI（北京智源） | MIT | bge-m3 官方仓库，模型卡 `license: mit`（HF API 2026-12-10 核实） |
| int8 ONNX 导出 | gpahal | MIT | 上游仓库 `gpahal/bge-m3-onnx-int8`，`cardData.license: mit`（HF API 2026-12-10 核实），固定提交 `2b34e84df040034d4b9eabb62383a87c18955822`，导出脚本 `export_onnx_int8.py` 在上游仓库内 |

## 文件与 SHA-256（上传后请再次核对）

| 文件 | SHA-256 | 约大小 |
|---|---|---|
| model_quantized.onnx | `16de7ea1146ca427e14938ec3e9abfdcaff0e6ac76434cd693ac35d761250bcb` | 566 MB |
| tokenizer.json | `249df0778f236f6ece390de0de746838ef25b9d6954b68c2ee71249e0a9d8fd4` | 17 MB |
| sentencepiece.bpe.model | `cfc8146abe2a0488e9e2a0c56de7952f7c11ab059eca145a0a727afce0db2865` | 4.8 MB |

> 这三条指纹与 Jing-Embed v0.2.1 二进制内置的 int8 完整性校验值完全一致
> （`application.properties`，2026-12-08 固定）——上传后可在 ModelScope 网页上逐文件核对。

## 用途

1. **Jing-Embed 的 int8 中国路径**（待 v0.2.2 支持）：当前 v0.2.1 的下载源白名单
   只有 `huggingface.co` / `modelscope.cn`，且 int8 上游仅托管在 HuggingFace；
   本镜像落地后，配置 `JINGEMBED_MODEL_BASE_URL=https://modelscope.cn` +
   `JINGEMBED_MODEL_REPO=thomas-jing-embed/bge-m3-onnx-int8`（+ 上传后的固定提交 SHA）。
2. **v0.3 稀疏/ColBERT 的中国前置条件**：bge-m3 官方 fp32 导出（ModelScope 上唯一
   的版本）只有 `token_embeddings` + `sentence_embedding` 两个输出；**只有这个 int8
   导出带三头**（`dense_vecs` / `sparse_vecs` / `colbert_vecs`）。v0.3 要在中国服务
   稀疏/ColBERT，本镜像就是那个「3 头导出」。
3. 任何人在 ModelScope 上直接使用 bge-m3 int8（ONNX Runtime / optimum 均可加载）。

## 重要提醒（与 Jing-Embed 一致）

- **int8 与官方 fp32 是两个不同的向量空间**（cos ≈ 0.98，2026-12-08 实测）：
  二者绝不混入同一个索引；换模型 = 重建索引。
- 本仓库仅转传权重与元数据，不提供任何推理服务，不收集任何数据。

## 许可

MIT —— 见本仓库 [LICENSE](LICENSE)（权重版权 BAAI，导出版权 gpahal，均在 MIT 下发布）。

## 联系

Jing-Embed 维护者：thomas.jingembed@proton.me（中文 / English / français）
项目：https://github.com/thomas-jing-embed/jing-embed（AGPL-3.0-only；权重 MIT）
