# Jing-Embed（鲸维）

[![License: AGPL-3.0-only](https://img.shields.io/badge/license-AGPL--3.0--only-blue.svg)](LICENSE)

面向 DeepSeek / 中国技术栈的本地 Embedding 服务器：**一个二进制，零 Python、零 Docker，
数据不出本机**；原生 MCP + 带认证的 REST；bge-m3 权重走 ModelScope 镜像；所有性能数字
带日期、可复现。

> **状态：v0.2.3 已发布（2026-12-15）。** ONNX bge-m3 引擎（默认 int8，约 570 MB，
> 首次启动时一次性下载）+ OpenAI 兼容接口 + 原生 MCP（5 个工具）。dense + sparse +
> ColBERT 均已上线（v0.2.2 起）。完整定位见 [docs/POSITIONNEMENT.md](docs/POSITIONNEMENT.md)。

## 为什么

DeepSeek 官方未提供 Embeddings API。中文技术栈中需要语义检索、RAG 或 MCP 工具智能
路由的场景，都必须求助于 DeepSeek 生态之外的方案。Jing-Embed 的目标就是补上这块
本地缺失的积木：本地运行、数据不出本机。中国大陆用户请先看下方「中国大陆快速配置」
（ModelScope 镜像，免 VPN——权重经 API 验证（2026-11-23 / 2026-12-10）且路径已本地
实测打通（2026-12-12：下载 2.3 GB + SHA-256 校验 + 1024 维服务，见
[docs/passe-excellence-2026-12-10/data/china-test/RESULTAT-2026-12-12.md](docs/passe-excellence-2026-12-10/data/china-test/RESULTAT-2026-12-12.md)）；
尚未在**境内网络**实测，欢迎反馈。参考机上 fp32 约 1.9 秒/条、预热约 191 秒（已记录，
非缺陷）。

## 中国大陆快速配置（推荐：官方 fp32 · ModelScope 镜像 · 指纹固定）

```powershell
# Windows（PowerShell，当前会话）
$env:JINGEMBED_MODEL_BASE_URL='https://modelscope.cn'
$env:JINGEMBED_MODEL_REPO='BAAI/bge-m3'
$env:JINGEMBED_MODEL_REVISION='e44369c5623cc146f016da906583db4ee0e3488d'   # 完整 40 位 commit SHA（2026-12-10 经 ModelScope API 验证）
$env:JINGEMBED_MODEL_FILE='onnx/model.onnx'
$env:JINGEMBED_MODEL_EXTRA_FILES='onnx/model.onnx_data,tokenizer.json,sentencepiece.bpe.model'
$env:JINGEMBED_MODEL_EXPECTED_SHA256='onnx/model.onnx=f84251230831afb359ab26d9fd37d5936d4d9bb5d1d5410e66442f630f24435b,onnx/model.onnx_data=1eebfb28493f67bba03ce0ef64bfdc7fc5a3bd9d7493f818bb1d78cd798416b4,tokenizer.json=21106b6d7dab2952c1d496fb21d5dc9db75c28ed361a05f5020bbba27810dd08,sentencepiece.bpe.model=cfc8146abe2a0488e9e2a0c56de7952f7c11ab059eca145a0a727afce0db2865'
.\jing-embed.exe
```

Linux / macOS 的等价写法见「配置」的示例。此配置**不需要**
`JINGEMBED_MODEL_ALLOW_UNPINNED`：4 个文件全部固定了 SHA-256，任一不匹配都会拒绝启动。

> **⚠ fp32 与 int8 是两个不同的向量空间，绝不可混用。** 官方 fp32 走 CLS 池化
> （`token_embeddings` + CLS），int8 走导出专用的 `dense_vecs` 头，二者 cos ≈ 0.98
> （2026-12-08 实测，60 条 FR/EN/ZH 语料）。**用 fp32 建的索引绝不要混入 int8 向量，
> 反之亦然；换模型 = 重建索引。**

> **int8 在中国大陆需要 HuggingFace（VPN）。** 默认 int8 模型
> （`gpahal/bge-m3-onnx-int8`）仅托管在 HuggingFace（2026-12-07 核实：ModelScope 上
> 不存在）；社区镜像（如 `hf-mirror.com`）**不被本二进制接受**（下载源白名单仅
> `huggingface.co` / `modelscope.cn`，2026-12-14 明确决定）。无 VPN 时请使用上方
> fp32 + ModelScope 配置（4 个文件均已固定 SHA-256）。

## 技术栈

- Java 21+（开发环境 JDK 25）、Quarkus 3.40、`quarkus-mcp-server-http` 2.1.1 扩展
- 交付方式：fat-jar + jpackage（内嵌 JRE，约 217 MB 含 ONNX 原生库）——v2 再提供
  GraalVM 原生镜像（目标 30-40 MB）
- 目标用户：个人开发者（本地二进制）；后续可扩展团队版 Web UI

## 引擎

| `jingembed.engine` | 模型 | 下载量 | 用途 |
|---|---|---|---|
| `onnx`（默认） | bge-m3 int8（`gpahal/bge-m3-onnx-int8`，1024 维，MIT） | 首次启动约 570 MB | 生产 / 真实使用 |
| `onnx` + BAAI 仓库 | bge-m3 官方 fp32（`BAAI/bge-m3`，1024 维） | 约 2.3 GB | 参考质量 |
| `onnx` + ModelScope 镜像 | bge-m3 官方 fp32，经 `https://modelscope.cn` | 约 2.3 GB | 中国大陆用户（免 VPN；路径已本地实测打通 2026-12-12，尚未在境内网络实测）——配置见顶部「中国大陆快速配置」 |
| `hash` | 无（无语义的确定性向量） | 0 | 仅冒烟测试 |

配置见 `src/main/resources/application.properties`，模型缓存在 `~/.jing-embed/models`。
`onnx` 引擎无法加载模型时启动会直接失败（不会静默降级为无语义引擎）。

## 配置

每个配置项都有两种等价写法：`jingembed.*` 属性（从源码构建时写在
`src/main/resources/application.properties` 中）或 `JINGEMBED_*` 环境变量
（使用打包二进制、Docker 或 systemd 时的通道——启动器不接收 `-D` 参数）。
映射规则：所有非字母数字字符替换为 `_`，全部大写
（`jingembed.batching.window-ms` → `JINGEMBED_BATCHING_WINDOW_MS`）。
环境变量优先于打包内置的配置文件。所有配置在启动时校验（快速失败并给出说明）。

| 属性 | 环境变量 | 默认值 | 说明 |
|---|---|---|---|
| `jingembed.engine` | `JINGEMBED_ENGINE` | `onnx` | 引擎：`onnx`（bge-m3）或 `hash`（确定性测试占位，无模型） |
| `jingembed.dim` | `JINGEMBED_DIM` | `512` | 仅 `hash` 引擎的向量维度（ONNX 维度由模型推导） |
| `jingembed.model.repo` | `JINGEMBED_MODEL_REPO` | `gpahal/bge-m3-onnx-int8` | 模型仓库（官方 fp32 导出用 `BAAI/bge-m3`） |
| `jingembed.model.revision` | `JINGEMBED_MODEL_REVISION` | 固定的 commit SHA（int8 仓库，HF API 2026-12-08） | 仓库的固定提交（可复现、不受移动标签影响）；更换仓库时必须同步更新 |
| `jingembed.model.file` | `JINGEMBED_MODEL_FILE` | `model_quantized.onnx` | 模型文件（BAAI/bge-m3 用 `onnx/model.onnx`） |
| `jingembed.model.extra-files` | `JINGEMBED_MODEL_EXTRA_FILES` | `tokenizer.json,sentencepiece.bpe.model` | 额外下载的文件（fp32：`onnx/model.onnx_data,tokenizer.json,sentencepiece.bpe.model`） |
| `jingembed.model.base-url` | `JINGEMBED_MODEL_BASE_URL` | `https://huggingface.co` | 下载源（必须 https；仅允许 `huggingface.co` / `modelscope.cn` / 开发用 localhost） |
| `jingembed.model.dir` | `JINGEMBED_MODEL_DIR` | `~/.jing-embed/models` | 模型缓存目录（Windows：`C:\Users\<你>\.jing-embed\models`） |
| `jingembed.model.expected-sha256` | `JINGEMBED_MODEL_EXPECTED_SHA256` | 内置固定的 int8 指纹 | 固定的 SHA-256，格式 `文件=64位十六进制,文件=64位十六进制`；无固定指纹的模型文件拒绝启动 |
| `jingembed.model.allow-unpinned` | `JINGEMBED_MODEL_ALLOW_UNPINNED` | `false` | 逃生开关（不推荐）：允许加载无固定指纹的模型 |
| `jingembed.max-tokens` | `JINGEMBED_MAX_TOKENS` | `512` | 超长文本截断（注意力代价随长度平方增长） |
| `jingembed.max-batch` | `JINGEMBED_MAX_BATCH` | `64` | 单请求最大文本数（超出：HTTP 400，绝不拆分） |
| `jingembed.max-chars` | `JINGEMBED_MAX_CHARS` | `16384` | 单条文本最大字符数（超出：HTTP 400；对 MCP 工具同样生效） |
| `jingembed.inference-slots` | `JINGEMBED_INFERENCE_SLOTS` | `1` | 关闭动态批处理时的并发推理数（超出：503） |
| `jingembed.execution-provider` | `JINGEMBED_EXECUTION_PROVIDER` | `cpu` | ONNX 后端：`cpu` 或 `cuda`（cuda 需 Maven `gpu` 构建 + CUDA 13/cuDNN 9；快速失败） |
| `jingembed.cuda.device-id` | `JINGEMBED_CUDA_DEVICE_ID` | `0` | CUDA 设备编号（仅 GPU 构建） |
| `jingembed.batching.enabled` | `JINGEMBED_BATCHING_ENABLED` | `true` | 动态批处理：把并发请求合并为一次推理 |
| `jingembed.batching.window-ms` | `JINGEMBED_BATCHING_WINDOW_MS` | `2` | 近似同时到达请求的聚合窗口（0 = 关闭） |
| `jingembed.batching.queue-size` | `JINGEMBED_BATCHING_QUEUE_SIZE` | `256` | 背压：队列满 → HTTP 503 |
| `jingembed.batching.queue-char-limit` | `JINGEMBED_BATCHING_QUEUE_CHAR_LIMIT` | `33554432` | 队列内存上限（字符数，约 64 MiB 排队文本；超出：503——实测最坏情况 4.4 GB，2026-12-07） |
| `jingembed.batching.wait-ms` | `JINGEMBED_BATCHING_WAIT_MS` | `60000` | 队列最大等待（超出：503）；按实测最坏情况设定（64 条一批约 7 s） |
| `jingembed.allow-remote` | `JINGEMBED_ALLOW_REMOTE` | `false` | 允许监听回环之外；必须同时设置 `jingembed.api-token`，否则启动被拒绝 |
| `jingembed.api-token` | `JINGEMBED_API_TOKEN` | （无——`allow-remote=true` 时必填） | 共享令牌；此后 REST 与 MCP 接口都要求 `Authorization: Bearer <token>`（健康/就绪探针与 `/q/health*` 豁免；`/q/metrics` 同样受令牌保护） |
| `jingembed.health.queue-fraction` | `JINGEMBED_HEALTH_QUEUE_FRACTION` | `0.9` | 就绪阈值：队列 ≥ 容量的 90 % → `healthz`/`ready` 返回 503 `degraded` |
| `jingembed.health.stall-seconds` | `JINGEMBED_HEALTH_STALL_SECONDS` | `30` | worker 停顿检测：队列非空但 30 秒无批次 → `degraded`（心跳） |
| `jingembed.metrics.rss-refresh-seconds` | `JINGEMBED_METRICS_RSS_REFRESH_SECONDS` | `60` | 仅 Windows：后台 RSS 采样间隔（Linux 每次抓取读 `/proc`） |

常用的 Quarkus 配置（映射规则相同）：`quarkus.http.host`/`QUARKUS_HTTP_HOST`
（默认 `127.0.0.1`）、`quarkus.http.port`/`QUARKUS_HTTP_PORT`（默认 `8848`，
第二实例用 `8849`）、`quarkus.http.cors.origins`/`QUARKUS_HTTP_CORS_ORIGINS`
（封闭白名单，绝不使用 `*`）、`quarkus.mcp.server.http.root-path`/`QUARKUS_MCP_SERVER_HTTP_ROOT_PATH`
（默认 `mcp`——令牌过滤器跟随它）、`quarkus.micrometer.export.prometheus.path`/
`QUARKUS_MICROMETER_EXPORT_PROMETHEUS_PATH`（默认 `/q/metrics`；令牌过滤器跟随它——
切勿启用 `quarkus.management.enabled`，那会把抓取端点移出受过滤器保护的接口）。

### 示例

Windows（PowerShell，当前会话）：

```powershell
$env:JINGEMBED_MODEL_DIR='D:\models\jing-embed'
.\jing-embed.exe
```

Linux / macOS：

```bash
export JINGEMBED_MODEL_DIR=/data/models/jing-embed
./jing-embed
```

中国大陆、免 VPN（官方 fp32，走 ModelScope 镜像——完整固定指纹配置见顶部
「中国大陆快速配置」）：

```powershell
# Windows
$env:JINGEMBED_MODEL_BASE_URL='https://modelscope.cn'
$env:JINGEMBED_MODEL_REPO='BAAI/bge-m3'
$env:JINGEMBED_MODEL_REVISION='e44369c5623cc146f016da906583db4ee0e3488d'  # 完整 40 位 commit SHA（短 SHA 会被拒绝）
$env:JINGEMBED_MODEL_FILE='onnx/model.onnx'
$env:JINGEMBED_MODEL_EXTRA_FILES='onnx/model.onnx_data,tokenizer.json,sentencepiece.bpe.model'
$env:JINGEMBED_MODEL_EXPECTED_SHA256='onnx/model.onnx=f84251230831afb359ab26d9fd37d5936d4d9bb5d1d5410e66442f630f24435b,onnx/model.onnx_data=1eebfb28493f67bba03ce0ef64bfdc7fc5a3bd9d7493f818bb1d78cd798416b4,tokenizer.json=21106b6d7dab2952c1d496fb21d5dc9db75c28ed361a05f5020bbba27810dd08,sentencepiece.bpe.model=cfc8146abe2a0488e9e2a0c56de7952f7c11ab059eca145a0a727afce0db2865'
.\jing-embed.exe
```

```bash
# Linux / macOS
export JINGEMBED_MODEL_BASE_URL=https://modelscope.cn
export JINGEMBED_MODEL_REPO=BAAI/bge-m3
export JINGEMBED_MODEL_REVISION=e44369c5623cc146f016da906583db4ee0e3488d
export JINGEMBED_MODEL_FILE=onnx/model.onnx
export JINGEMBED_MODEL_EXTRA_FILES=onnx/model.onnx_data,tokenizer.json,sentencepiece.bpe.model
export JINGEMBED_MODEL_EXPECTED_SHA256=onnx/model.onnx=f84251230831afb359ab26d9fd37d5936d4d9bb5d1d5410e66442f630f24435b,onnx/model.onnx_data=1eebfb28493f67bba03ce0ef64bfdc7fc5a3bd9d7493f818bb1d78cd798416b4,tokenizer.json=21106b6d7dab2952c1d496fb21d5dc9db75c28ed361a05f5020bbba27810dd08,sentencepiece.bpe.model=cfc8146abe2a0488e9e2a0c56de7952f7c11ab059eca145a0a727afce0db2865
./jing-embed
```

> 默认的 int8 模型（`gpahal/bge-m3-onnx-int8`）仅在 HuggingFace 托管
> （2026-12-07 核实：ModelScope 上不存在）。在中国大陆请使用上面的
> `BAAI/bge-m3` fp32 + ModelScope 配置（指纹已在上面的命令中固定）。
> `JINGEMBED_MODEL_ALLOW_UNPINNED=true` 只留给实验（会跳过完整性校验，
> 不推荐）。

置于认证反向代理之后对外暴露：

```bash
export QUARKUS_HTTP_HOST=0.0.0.0
export JINGEMBED_ALLOW_REMOTE=true
export JINGEMBED_API_TOKEN=<你的令牌>   # REST 与 MCP 此后都要求该令牌
./jing-embed
```

## 打包

```bash
mvn package -DskipTests
jpackage --type app-image --name jing-embed --app-version 0.2.3 \
  --input target/quarkus-app --main-jar quarkus-run.jar --dest target/dist \
  --win-console \
  --java-options "-Xms256m" --java-options "-Xmx1g" \
  --java-options "-XX:MaxDirectMemorySize=512m" --java-options "-XX:MaxMetaspaceSize=256m" \
  --java-options "-XX:+ExitOnOutOfMemoryError" --java-options "-Djava.awt.headless=true" \
  --java-options "--enable-native-access=ALL-UNNAMED"
```

`--win-console` 仅 Windows：它让服务日志可见。本地打包时把 `--app-version` 设为
当前 tag——官方发布由 CI 从 `v*` tag 构建
（[.github/workflows/release.yml](.github/workflows/release.yml)，CI 执行
`versions:set` 并把 tag 的版本传给 `jpackage`）。

产物 `target/dist/jing-embed/`：`jing-embed.exe` + 内嵌运行时，**无需安装 Java**。
模型（约 570 MB）首次启动时一次性下载。

## 首次启动——要下载什么、需要多久

按顺序发生两次下载，各自只需一次：

| # | 内容 | 大小 | 时机 |
|---|---|---|---|
| 1 | 发布包（内置 JRE + ONNX 原生库） | 解压后约 217 MB（zip 压缩包更小） | 由你下载，来自 GitHub Releases / Gitee / GitCode |
| 2 | 模型（bge-m3） | 默认 int8 约 570 MB，或 fp32 约 2.3 GB | 首次启动自动下载，缓存到 `~/.jing-embed/models` |

大小均为 2026-12-07 实测：应用镜像 217.5 MiB（228 MB），int8 缓存 592 MB
（model_quantized.onnx + tokenizer.json + sentencepiece.bpe.model），fp32 2.29 GB
（ModelScope API，BAAI/bge-m3）。下表按这些大小、以持续带宽计算（不含
TLS/握手开销，四舍五入到秒）：

| 下载项 | 10 Mb/s | 50 Mb/s | 100 Mb/s |
|---|---|---|---|
| 二进制（217 MB） | 约 3 分 02 秒 | 约 37 秒 | 约 18 秒 |
| 模型 int8（592 MB） | 约 7 分 54 秒 | 约 1 分 35 秒 | 约 47 秒 |
| **默认合计（int8）** | **约 10 分 56 秒** | **约 2 分 11 秒** | **约 1 分 06 秒** |
| 模型 fp32（2.29 GB，中国路径） | 约 30 分 32 秒 | 约 6 分 06 秒 | 约 3 分 03 秒 |
| **中国合计（fp32）** | **约 33 分 34 秒** | **约 6 分 43 秒** | **约 3 分 21 秒** |

说明：
- 下载进度每 64 MB 打印一行：10 Mb/s 链路上控制台会安静约 1 分钟才出现下一行——
  这是正常现象，不是卡死。首次模型下载期间 HTTP 接口尚未就绪：请等到
  「Jing-Embed ready」一行出现后再执行 curl。
- 网络不稳时：下载器最多重试 3 次，每次从头开始（不支持断点续传）；每次失败的
  尝试会在磁盘上留下一个 `.part` 文件。
- 中国大陆：HuggingFace 无 VPN 不可达，而默认 int8 模型仅托管在 HuggingFace。
  请配置 ModelScope 镜像 + fp32（见[配置](#配置)）；权重已在 ModelScope
  （2026-11-23 核实）。二进制镜像：Gitee / GitCode。
- 缓存完成后完全离线运行：之后任何一次启动都不再联网。
- 模型缓存后的启动时间：**8.0-11.7 秒**（v0.2.3 起的缩减预热；2026-12-14 实测，
  2 次运行 × 2 变体——2026-12-15 独立复核 8.64 秒）。v0.2.2 二进制为 **127-147 秒**
  （2026-12-13；2026-12-14 重测 152-157 秒）——完整预热并未让后续长请求更快（首个
  64 × 512 token 稠密批：148-150 秒 vs 151-155 秒）。缩减预热启动后首个真实请求
  一次性多付 **约 0.3-0.5 秒**内核初始化成本，之后不受影响（2026-12-14 实测）。

## 快速开始

### 直接运行打包二进制（默认监听 127.0.0.1:8848）

```bash
# Windows
jing-embed.exe

# Linux / macOS
./jing-embed
```

验证服务状态与向量接口：

```bash
curl -s http://127.0.0.1:8848/v1/health
curl -s http://127.0.0.1:8848/v1/embeddings -H "Content-Type: application/json" -d '{"input":"你好，世界"}'
```

### 从源码运行（开发模式或手动指定 JVM 参数）

```bash
mvn quarkus:dev
# 或（推荐 JVM 参数，见下文）
java -Xms256m -Xmx1g -XX:MaxDirectMemorySize=512m -XX:MaxMetaspaceSize=256m \
  -XX:+ExitOnOutOfMemoryError -Djava.awt.headless=true \
  --enable-native-access=ALL-UNNAMED \
  -jar target/quarkus-app/quarkus-run.jar
```

### JVM 参数（实测依据）

以上默认参数封顶 **JVM** 占用（堆、直接缓冲、元空间）——**不**封顶 ONNX Runtime
原生内存。内存归因实测（2026-12-14，Windows，模型已加载，2 次运行 × 2 变体，
`docs/passe-code-2026-12-14/flash/data/T18-*`）：v0.2.2 完整预热后空闲私有内存
**4.45 GB**，64 × 512 token 稠密批升至 **8.69-9.11 GB**；预热缩减（单条短文本，
v0.2.3 起默认）后空闲 **1.24 GB**，同样的长批峰值 **4.45 GB**。旧口径「1,1-1,3 GB」
= 预热缩减后的空闲。规划 **每实例 ≥ 8 GB 内存**。不加参数时，JVM 默认会为堆预留
物理内存的 25 %（16 GB 机器上约 3.8 GB，纯属浪费）。jpackage 打包的应用镜像内置
同一组参数；如需更大内存可自行覆盖。

### 优雅停机（排空）

收到 SIGTERM 时，Jing-Embed 停止接受新工作，并等待进行中的批次完成后再关闭
ONNX 会话（`DynamicBatchingEngine.close()` 会**无超时**地等待其 worker 结束）。
最坏情况的批次实测为 **60.09 秒**（64 × 512 tokens，sparse，2026-12-13），因此
`application.properties` 中设置了 `quarkus.shutdown.timeout=90s`：若用 Quarkus
默认的 30 秒，优雅停机将无视 `close()` 提前截断排空。停机上界因此等于当前批次
的时长（最坏约 60-90 秒）——在 systemd 下，保持 `TimeoutStopSec` ≥ 100 s 与
`KillMode=control-group`（见 [docs/deploy/jing-embed.service](docs/deploy/jing-embed.service)）。
E6 故障转移协议（优雅重启、0×5xx）正是验证此值的测量；截至 2026-12-20 尚未执行。

## 接口

- `POST /v1/embeddings` — 兼容 OpenAI 接口（`input` 支持字符串或列表）
- `GET /v1/models`
- `GET /v1/health` — JSON 健康检查（status、model、dimension）
- `GET /v1/healthz` — JSON 探针（worker 状态、队列深度/字符数、心跳年龄、运行时长；200 `ok` / 503 `degraded`）
- `GET /v1/ready` — 与 `healthz` 相同的 JSON 主体和判定条件；nginx 故障转移探针（200/503）
- `GET /q/health/live`、`GET /q/health/ready` — SmallRye Health（liveness = worker 存活；readiness = worker + 队列 + 停顿心跳）
- `GET /q/metrics` — Prometheus 抓取端点（自定义 `jingembed_*` 指标 + JVM/进程/HTTP/MCP 绑定指标）；`allow-remote=true` 时同样要求共享令牌
- MCP Streamable HTTP：`/mcp`（工具：`embed`、`similarity`、`embed_sparse`、`similarity_sparse`、`rerank`）

批量推理：一次请求的所有输入在**单次推理**中完成（上限 `jingembed.max-batch`，默认 64），
`usage` 返回**真实的 token 数**。输入经过校验：拒绝空文本和超过
`jingembed.max-chars`（默认 16K 字符）的超长文本。

`encoding_format`（v0.2.2 起）：`float`（默认）、`sparse`（词法权重，升序词表索引→
非负权重，每文本上限 2 048 项）、`multivector`（ColBERT：每个真实 token 一个 L2
归一化的 1024 维向量，批上限 `jingembed.colbert.max-batch`，默认 16）。默认 int8
导出服务全部三种输出；官方 fp32（BAAI/bge-m3，即 ModelScope 路径）只服务 dense——
缺失的输出显式 HTTP 400，绝不静默降级。截断是显式的：超过 `jingembed.max-tokens`
（默认 512）的输入会被截断且 `usage.truncated` 为 `true`（否则为 `false`——绝不静默）。

示例：

```bash
curl -s http://127.0.0.1:8848/v1/embeddings \
  -H "Content-Type: application/json" \
  -d '{"input": "DeepSeek 鲸"}'
```

## 实测性能

2026-11-30 于 AMD Ryzen 5 7520U（4 物理核 / 8 逻辑核，核显）、16 GB 内存、JDK 25、
Windows、纯 CPU、bge-m3 int8、短文本（约 29 tokens）实测：

| 场景 | p50 延迟 | 吞吐 |
|---|---|---|
| 单请求 1 条文本 | 约 134 ms | 约 6.8 条/秒 |
| 单请求 16 条批量 | 约 1.7 s | 约 9.4 条/秒 |
| 16 并发 × 1 条 | 约 1.9 s | 8.7 条/秒，**零拒绝** |
| 32 并发 × 1 条 | 约 3.5 s | 8.9 条/秒，**零拒绝** |
| 64 并发 × 1 条 | 约 6.8 s | 9.3 条/秒，**零拒绝** |

并发请求会被合并为**动态批次**（N 个排队请求共用一次网络推理，配置项
`jingembed.batching.*`，默认开启）。没有动态批次时，同样的负载会以 HTTP 503 被拒绝
（16 并发时 89%，32 并发时 95%）。持续高负载下 CPU 是瓶颈：吞吐饱和在显式批次的水平，
单请求延迟随队列增长——公平性优先于单条延迟。可用 `scripts/bench.js` 复现。

**MCP `rerank` 成本（2026-12-14 实测）：**最坏情况（query 512 tokens + 20 篇文档 ×
512 tokens）端到端耗时 **55.8-59.6 秒**（其中 21 条 ColBERT 文本推理 46.6-50.0 秒）。
一次这样的调用会独占共享批处理 worker 约 50 秒：`embed` 见证请求的 p50 从空闲时的
**249.8 ms 恶化到 49.1 秒**（×196），且 5/10/20 个并发 rerank 时见证请求全部超时
（10/10）。专用信号量（2）只能提前拒绝超额的 rerank——**不能**解决队头阻塞（已实测、
未提交）。在专用 rerank worker/队列交付之前，请保持 `rerank` 负载较小（少量长文档）。
原始 JSON：`docs/passe-code-2026-12-14/flash/data/T20-*`。

尾延迟（p95/p99），2026-12-06 用 `scripts/bench.js` 实测，每轮 512 条请求
（64 条样本的 p99 是噪声）：

| 并发 | p50 延迟 | p95 延迟 | p99 延迟 | 最大延迟 | 吞吐 | 拒绝 |
|---|---|---|---|---|---|---|
| 16 并发 × 1 条 | 约 1.74 s | 约 2.29 s | 约 2.49 s | 约 2.50 s | 9.1 条/秒 | 0 |
| 64 并发 × 1 条 | 约 6.86 s | 约 8.59 s | 约 8.61 s | 约 8.68 s | 8.9 条/秒 | 0 |

尾延迟是刻意做平的（p99 ≈ max）：有界队列按先进先出服务，饱和时所有人的等待时间
接近——公平性优先，没有人被饿死。
诚实说明：上表为闭循环（并发有上限，队列容量 256 从未打满）——开环饱和行为用
`scripts/bench.js --open-loop --rate <请求数/秒>` 测量，503 背压路径由 CI 的
`nginx-e2e` 洪泛测试覆盖；~134 ms 单请求的内部分布已剖析（2026-12-08，同机）：
`session.run` 约占 HTTP 总时长的 87 %，分词约 0.2 %，其余（HTTP + JSON + 批处理窗口）
约 12 %——瓶颈是 ONNX 推理本身。

夜间实测（2026-12-07，同机、3 次重复、原始 JSON 在仓库审计目录）：
- **开环容量约 5.3 条/秒单流**（int8；fp32 为 4.4）——9.3-9.4 是闭循环上限；饱和拐点
  **9.5-10 请求/秒**（9.5 时 0 拒绝；10 时 3-102 次不等；≥12 时 281-315 次稳定拒绝，
  p50(OK) 34-38 秒）。
- **预热有效**：冷服务器 p99 差 −38 %（2.37 秒 vs 3.82 秒）——诚实的 p99 需要 50 条预热。
- **长度曲线（单请求）**：p50 ≈ 13 + 4.6·n 毫秒（27 token → 134 ms，512 → 2.4 秒）——
  此区间内「O(seq²) 惩罚」被实测证伪；但 **8 条文本的批次中混入 1 条 512 token 的长文本，
  整个批次慢 ×13.6**（56.5 秒 vs 4.2 秒）：长文本应切段。
- **fp32（BAAI）**：比 int8 慢 ×1.5-1.65；60 秒队列预算开始触发拒绝（p99 59.9-60.2 秒）。
  质量 int8-vs-fp32：111 对人工标注的 |Δcos| 均值 0.008-0.015——「量化透明」未被证实
  （5 对在阈值附近翻转判决）。
- **内存最坏情况**（64 请求 × 16 384 字符）：批量队列默认按字符数限制
  （`jingembed.batching.queue-char-limit` = 2^25 ≈ 64 MiB 排队文本）；2026-12-07
  的方法测得 4.43 GB 私有提交峰值（62/64 被 60 秒预算以 503 拒绝，服务器存活）。
  **2026-12-14 已对账**（`docs/passe-code-2026-12-14/flash/data/T18-*`）：8.69-9.11 GB
  私有值是在 **64 × 512 token 稠密批之后**达到的（推理约 150 秒——客户端在 60 秒
  收到 503 `wait_timeout`，而批次仍在完成），不是空闲值；v0.2.2 完整预热后的空闲为
  4.45 GB 私有（2026-12-07 的「4.43 GB」与 2026-12-13 的「8.69 GB」测的是不同状态）。
  预热缩减后，同样的长批峰值为 4.45 GB 私有。规划**每实例 ≥ 8 GB 内存**。
- **同机 2 实例 ≈ 1.0× 吞吐**（vs 单实例 0.80-0.95，实测）——8 核 CPU 单实例即饱和；
  多实例的价值是**隔离/高可用，不是提速**。

日间实测（2026-12-08，同机——Ryzen 5 7520U、4 物理核、16 GB——3 次重复、取最差一轮；
原始 JSON 在仓库审计目录）：
- **闭循环上限约 9.3 条/秒（2026-12-07）与交互 SLO 容量 C_SLO(p99 ≤ 1 秒) =
  2 请求/秒（2026-12-08）并排公布，各自带日期**——上限是满批次的吞吐（p99 7-12 秒），
  对交互 SLO 没有扩容价值；按 SLO 扩容时，100 万用户示例需要 **约 130 实例（×4.3，vs
  上限口径的 30）**。可移植口径：约 0.33-0.38 请求/秒/占用核心（每实例负载下占 8 核
  中的约 5.25-6 核）——脱离这台机器引用「2 请求/秒」没有意义。

同机对比（2026-12-09，同日、同文本、同协议、各 3 次重复——原始 JSON 可应要求提供；
机器：Ryzen 5 7520U、4 物理核、16 GB、Windows、纯 CPU；S1 = 开环 3 请求/秒，
S2 = 闭循环 16 并发 × 512，S3 = 开环 6 请求/秒取最差一轮）：

| 服务（版本，精度） | S1 单条 p50 | S2 吞吐 / p50 / p99 | S3 p50（最差一轮） | 拒绝 |
|---|---|---|---|---|
| **Jing-Embed int8**（bge-m3，int8） | **174-179 ms** | **7.4-7.9 条/秒** / 1.85-1.92 s / 2.2-2.8 s | **1.17 s** | **0** |
| Ollama 0.40.21（bge-m3 F16） | 273-280 ms | 2.7-4.2 条/秒 / 3.4-3.8 s / 4.3-63.7 s | 12.6 s | 0 |
| fastembed 0.9.1（bge-m3 fp32） | 383-901 ms | 4.7-5.2 条/秒 / 2.6-2.9 s / 3.9-4.3 s | 5.1 s | 0 |
| torch 2.15 fp32（sentence-transformers） | 14-30 s（已饱和） | 1.9-2.0 条/秒 / 6.8-7.4 s / 10.0-10.7 s | 52.0 s | 0 |
| TEI 1.10.1（bge-m3 fp32，CPU Docker） | 186-202 ms | 4.1-4.9 条/秒 / 2.9-3.4 s / 3.4-6.1 s | 6.8 s | 0 |

TEI 2026-12-11 实测（同机、同协议——Jing/Ollama/fastembed/torch 各格为 2026-12-09
战役的数据；日期不同，已注明）。TEI 镜像固定 `cpu-1.10.1`（2026-12-02），模型
BAAI/bge-m3 fp32，revision `5617a9f6…`，pooling cls。公平性保留：TEI 运行在
Docker Desktop/WSL2（其在 Windows 上的唯一路径），服务 fp32（约 2.3 GB 权重 vs
我们的 int8 约 570 MB），其 CPU ORT 后端将硬件批上限限制为 8 序列（TEI 自身日志）
vs 我们的 64——见 `docs/passe-excellence-2026-12-10/tei-analyse-agent.md`。

精度说明（60 文本语料 FR/EN/ZH，2026-12-09，+ TEI 2026-12-11）：fastembed-CLS ↔
torch-CLS = cos 1.000000（官方配方复现成功）；**TEI fp32 ↔ torch-CLS =
cos 0.999999999998**（链式验证）；Ollama F16 ↔ fp32 = 0.99999。**Jing int8 服务
固定导出的专用 `dense_vecs` 输出——与官方 fp32 CLS 空间 cos ≈ 0.98**（与 CrispEmbed
Q8_0 同一量级，2026-12-08 实测）：两个空间切勿混入同一个索引。诚实的排名：
**在这台机器上、在这些日期，Jing-Embed 是 5 个已实测服务器中三个场景下最快的**
（自 2026-12-11 起 TEI 包含在内；动态批处理 vs TEI 的 ORT 批上限 8、Ollama 的 FIFO
队列与完全没有进程内批处理的方案）——「世界最快」仍无法由单机证明：诚邀用本协议
外部复现。

**同日对比（2026-12-13，两者均重新实测）：**同机、同一 `scripts/bench.js` v2 协议
（3 次重复、预热 50、漂移 ≤ 33.6 ms）、0 拒绝。矩阵细节：Jing 每次重复测
120/512/180 个延迟（单独的 16c×64 预热），TEI 70/462/130（其 50 条预热在运行内）——
同一仪器、不同样本量，如实说明：

| 服务（2026-12-13） | S1 p50 | S2 吞吐 | S3 p50（最差一轮） |
|---|---|---|---|
| **Jing-Embed v0.2.2 int8** | **133.7-153.9 ms** | **8.80-8.83 条/秒** | **157.9-186.3 ms** |
| TEI 1.10.1 fp32（CPU Docker） | 197.9-225.3 ms | 4.08-4.42 条/秒 | 6,078-7,578 ms |

这消除了这一对的「日期不同」保留（上面的 5 服务器表格保持其 2026-12-09/11 的日期）。
剩余保留：两次战役在同一日历日相隔约 14 小时运行（Jing 00:31-01:13，TEI 15:08-15:18），
时段负载仍然不同；此处 TEI 加载用时 9 分 24 秒，其 CPU ORT 后端仍将硬件批上限限制为
8 序列。TEI 原始 JSON：`docs/passe-nuit-excellence-2026-12-13/flash/data/tei/`。

## 安全

- **模型完整性**：下载的文件会与**固定的 SHA-256 指纹**（`jingembed.model.expected-sha256`）
  比对，被篡改的模型会拒绝加载；**没有固定指纹的模型文件同样拒绝启动**（可显式放弃，
  不推荐：`jingembed.model.allow-unpinned=true`）。更换模型时请同步更新指纹。
- **不静默暴露网络**：监听非 `127.0.0.1` 地址时**启动即失败**，除非显式设置
  `jingembed.allow-remote=true` **且** `jingembed.api-token`（否则启动被拒绝）；REST 与
  MCP 接口此时都要求 `Authorization: Bearer <token>`（健康检查豁免；MCP SDK 支持自定义
  请求头）。Prometheus 端点 `/q/metrics` 同样受令牌保护（跟随配置的指标路径）；
  `/v1/health*`、`/v1/ready` 与 `/q/health*` 保持开放——它们是探针。
- **过载是显式的**：HTTP 503 携带因果性的 `Retry-After` 与附加字段 `error.cause`——
  `queue_full`（7 秒）、`wait_timeout`（15 秒）、`shutting_down`（120 秒）、
  `slots_full`（1 秒）。**带** `Retry-After` 的 503 = 服务器饱和（原因在响应体内）；
  **不带** = nginx 限流——这是客户端区分扩容触发信号的判别式（STRATEGIE §6）。
- **HTTP 加固**：请求体上限（4 MB）、输入校验（拒绝空文本 / token 数组 / 超限批次与长度）、
  gzip、`X-Content-Type-Options: nosniff`、`Cache-Control: no-store`、CORS 本地白名单、
  MCP DNS-rebinding 防护与 Origin 校验（MCP 端点）。
- **零遥测**：用户文本永不记录；错误返回 OpenAI 格式 `{"error": {...}}`，技术细节只留在服务端日志。

## 反向代理与限流

`jingembed.allow-remote=true` 会对外暴露服务——务必放在经过认证、限流的反向代理之后。
参考配置：[docs/deploy/nginx.conf](docs/deploy/nginx.conf)，其语法与端到端行为在每次
push 时由 CI 验证（`nginx-e2e` 任务：真实 nginx + 真实服务 + 真实洪泛压测）。

策略：**每 IP 10 请求/秒 + 30 的突发额度（nodelay）**。突发是正常现象——动态批处理
会把它们合并为一次网络推理；超出突发额度后，HTTP 503 即背压信号。健康检查接口
不参与限流；超时与实测最坏情况对齐（`proxy_read_timeout 65s` 对应
`jingembed.batching.wait-ms` 60s）。

## 路线图（诚实版——已交付带日期，未交付不带承诺日期）

- **v0.2.3——已发布（2026-12-15）。** 快速启动（预热缩减：冷启动 8.0-11.7 秒 vs
  152-157 秒），空闲内存 1.24 GB（vs 4.45 GB），优雅停机（90 秒排空；E6 实测待办），
  契约修复（input 必须为字符串；`usage.truncated` 全路径诚实），125/125 测试。
- **v0.2.2——已发布（2026-12-13）。** `encoding_format` 按需服务 sparse 与
  multivector（ColBERT），新增 3 个 MCP 工具（`embed_sparse`、`similarity_sparse`、
  `rerank`）与 RRF 混合检索配方 `scripts/hybrid.mjs`（k=60，文档 docs/recette-hybride.md）。
- **混合检索质量（2026-12-19 实测，v0.2.3 冻结二进制，测试集经 Thomas 于 2026-12-21
  定案：25 组中文 + 5 组法语）：**
  dense 22/25，RRF k=60 25/25，RRF+rerank 22/25（int8）/ 22/25（fp32）——ColBERT
  MaxSim rerank 在该基准上**降低**排序质量，标为**实验性**（信号，不是证明；第 24 组
  Thomas 坚持第 71 号文档回答，于 2026-12-21 撤回；第 14 组经重新判定，第 40 号文档
  回答该问题；见 docs/passe-qualite-hybride-2026-12/01-resultats.md 与
  09-rejugement-paires-2026-12-21.md）。
- **GPU（CUDA）。** 实验性构建存在（`-P gpu`），快速失败，**尚未基准测试**：
  实测之前不宣称任何速度或质量。
- **GraalVM 原生镜像。** v2 规划（目标 30–40 MB）。
- **团队版 Web UI。** 以后再说。当前产品就是本地二进制。
- **多实例舰队（OpenAPI 规范、指标、多实例配方）。** 中国区发布之后。

## 常见问题

**为什么不用 Ollama？**
Ollama 很优秀，但它是通用大模型运行时，定位更宽泛。只需要纯 Embedding 服务时，
Jing-Embed 是单个安装包（约 217 MB，模型另计），不需要守护进程、不需要
Modelfile，原生支持 MCP，更适合嵌入现有工具链或轻量内网。

**免费吗？**
免费且开源（GNU AGPL v3.0）：个人与公司均可免费使用、修改，也可基于它提供
付费服务。唯一条件：若修改后公开对外提供服务（SaaS），必须公开你的修改。
需要保密修改？可获取商业许可——见[许可证](#许可证)。

**我的数据上传到哪里？**
不上传任何外部服务器。分词、推理、向量计算全部在本机完成。除首次启动需下载
一次公开模型权重（默认 HuggingFace，可配置 ModelScope 镜像）外，此后全程无
外部网络请求，支持断网运行。

**没有 VPN 能用吗？**
取决于模型：默认 **int8** 仅托管在 HuggingFace（2026-12-07 核实），大陆需 VPN；
官方 **fp32** 走 ModelScope 镜像**无需 VPN**（顶部「中国大陆快速配置」已固定 4 个
SHA-256）。下载完成后纯离线使用。该路径已本地实测打通（2026-12-12），但**尚未在
境内网络实测**——欢迎开 issue 反馈（也见「招募中文测试用户」）。

**必须 GPU 吗？**
不需要，纯 CPU 即可。2026-11-30 实测：短文本（27 token）p50 134 ms，日常办公电脑
或轻量云主机都能跑。

**能用 GPU 吗？** 实验性：Maven `gpu` profile 构建 CUDA execution provider 变体
（`mvn clean package -P gpu` — 始终带 clean，不要在 CPU 构建之上叠加 —
`onnxruntime_gpu:1.32.0`，约 399 MB，仅 Windows/Linux x64）。除二进制外，宿主机还需：
NVIDIA 驱动 ≥ R580、**单独安装 CUDA 13 运行时（cudart/cublas/curand）与 cuDNN 9**
（Windows 下 DLL 需在 PATH 中）、图灵架构及以上 GPU（算力 ≥ 7.5）——以上要求经 GPU
jar 的 DT_NEEDED 验证（2026-12-06）。然后以 `jingembed.execution-provider=cuda` 启动
（快速失败：CUDA 缺失时启动被拒绝，绝不静默回退 CPU）。**尚未基准测试**：在实测之前
不宣称任何 GPU 性能——速度（CPU vs CUDA）与质量（评测基准）皆然。

## 许可证

**GNU AGPL v3.0**（AGPL-3.0-only）— 见 [LICENSE](LICENSE)。

简单说：所有人免费——可自由使用、修改、商用（个人或公司均可，包括基于它提供
付费服务）。唯一的条件：如果你把**修改过**的 Jing-Embed 作为网络服务（公开
SaaS）运营，必须以同一许可证公开你的修改。原样运行、或在公司内部使用，没有
任何额外义务。

需要把修改保持私有的公司，可联系我们获取商业许可（双许可模式）。咨询邮箱：
**thomas.jingembed@proton.me**（English / 中文 / 法语）。

### 贡献

提交贡献即表示你同意该贡献按 AGPL-3.0-only 许可，并使用 `git commit -s` 签署
提交（开发者原创证明 DCO）。详见 [CONTRIBUTING.md](CONTRIBUTING.md)。

### 商标

「Jing-Embed」「鲸维」不属于代码许可证范围；未经许可，不得将其用于你自己的
产品或服务的命名与销售。

### 第三方组件

Quarkus、Netty、DJL tokenizers（Apache-2.0）；ONNX Runtime 与 bge-m3 权重
（MIT）— 详见 [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md)。
