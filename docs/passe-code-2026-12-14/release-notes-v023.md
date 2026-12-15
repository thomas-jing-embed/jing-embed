<!-- Release body v0.2.3 — EN then ZH (details). Facts dated 2026-12-14/15. -->

# Jing-Embed v0.2.3 — 鲸维

One binary, native MCP, OpenAI-compatible endpoints, three bge-m3 outputs — now with a
fast start, an honestly attributed memory footprint, a clean shutdown drain, and the
contract fixes from the 2026-12-14 code pass (125/125 tests).

## What changed since v0.2.2

- **Startup ~15× faster, idle memory ~3.6× smaller.** The startup warm-up is now a single
  short text instead of a 64-text batch (measured 2026-12-14, 2 runs × 2 variants):
  cold start **8.0-11.7 s** instead of **152-157 s**; idle private memory **1.24 GB**
  instead of **4.45 GB** (WorkingSet ~1.14 GB). The first real request after a reduced-
  warmup start pays a one-off **~0.3-0.5 s** kernel-init cost, then normal (measured
  520-785 ms then 169-394 ms; an independent 2026-12-15 control measured 242 ms then
  166 ms). A worst-case 64 × 512-token dense batch peaks at **4.45 GB** private (was
  **8.69-9.11 GB** with the full warm-up); the batch itself is not slower (148-150 s vs
  151-155 s inference).
- **Memory attribution corrected.** The 8.69-9.11 GB private figure previously reported
  for v0.2.2 is reached **after** a 64 × 512-token dense batch, not at idle; v0.2.2 idle
  was 4.45 GB. The earlier "1.1-1.3 GB" figures describe the reduced-warmup state. The
  v0.2.2 release notes' "1.24 GB not reproduced" statement was wrong: 1.24 GB is exactly
  the reduced-warmup idle, now the default.
- **Clean shutdown (drain).** On shutdown, Jing-Embed stops accepting work, waits for the
  in-flight batch to finish, and only then closes the ONNX session
  (`DynamicBatchingEngine.close()` joins its worker without a timeout; worst-case batch
  measured at 60.09 s, `quarkus.shutdown.timeout=90s`). **Reserve:** the E6 failover
  protocol (graceful restart under nginx, 0×5xx) has not been executed as of 2026-12-15;
  the 90 s value is computed from the measured worst case, not yet validated by a live
  drain measurement.
- **Breaking change — input entries must be strings.** `input` containing numbers,
  booleans or flat token arrays (`[1,2,3]`) now returns **HTTP 400** with an explicit
  message, instead of silently stringifying them into fake embeddings (OpenAI token
  arrays are not supported — no more silent false results).
- **`usage.truncated` is honest in every case.** The pre-tokenization cut
  (max-tokens × 8 characters) now also sets `truncated: true` — a 16 384-character
  repetitive input is served cut **and** flagged (proven on the real model: 512 tokens,
  `truncated: true`). v0.2.2 could cut such inputs silently.
- **MCP.** The 5 tools are now covered by **10 CI tests** over real HTTP JSON-RPC
  (`/mcp`) — before this pass there were no automated MCP tests. `quarkus-mcp-server-http`
  bumped 2.1.0 → 2.1.1. Tool failures now log the full exception (stacktraces no longer
  lost). The measured `rerank` limit is documented below.
- **Batching engine hardening.** Exact queue accounting: timed-out texts still count
  against the char budget until the worker removes them (the memory bound is real under
  saturation); atomic admission (no transient overshoot); the close/submit race now ends
  in `shutting_down` instead of a 60 s hang; `Retry-After` is computed with the rejected
  head's batch cap; an engine returning a short result fails the whole batch instead of
  misaligning slices.
- **API polish.** The 400 batch-size message says `encoding_format float` (never `null`);
  an invalid `encoding_format` echoed in a 400 is capped at 64 characters; `/v1/models`
  `created` is stable across calls (OpenAI alignment).
- **Model cache.** An integrity failure now names the cached file (absolute path) and the
  exact purge command (`del` / `rm`) — a corrupted download no longer means "refuses to
  start forever" with no remedy documented.
- **Deploy / CI.** The reference `nginx.conf` exempts `/v1/ready`, `/q/health/live`,
  `/q/health/ready` from rate limiting (failover probes stay 200 under flood — tested in
  CI); every CI job is bounded by `timeout-minutes`; the systemd `Documentation=` URL is
  fixed; `hf-mirror.com` is **not** accepted by the download allowlist (documented: int8
  in mainland China requires HuggingFace/VPN, otherwise fp32 via ModelScope);
  the obsolete `push-public.ps1` is archived with a "DO NOT RUN" banner.

## Measured (this release, same machine, port 8858)

Reference machine: AMD Ryzen 5 7520U (4C/8T, AVX2), 16 GB RAM, Windows, JDK 25, production
JVM flags; raw JSONs in `docs/passe-code-2026-12-14/flash/data/` (T18/T19/T20/T21/Q2).

| Metric | v0.2.2 (full warm-up) | v0.2.3 (reduced warm-up) |
|---|---|---|
| Cold start (cached model) | 152-157 s | **8.0-11.7 s** |
| Idle private memory | 4.45 GB | **1.24 GB** |
| Private peak, 64 × 512-token dense batch | 8.69-9.11 GB | **4.45 GB** |
| First short dense request | — | 520-785 ms once, then 169-394 ms |
| S1 open-loop 3 req/s ×120, p50 | 133.7-153.9 ms (2026-12-13) | 148.8-210.5 ms (2026-12-14) |

S1 on 2026-12-14: 184.9-216.9 ms on the post-pass build vs a **same-day** re-measure of
the pre-pass build (`29d8079`) at 193.0-200.8 ms — the machine was ~30 % slower that
afternoon than on 2026-12-13; the code pass introduces no measurable regression (A/B same
day). Tests: **125/125** (98 + 27 new), CI green on this tag.

## Honest limits

- **MCP `rerank` worst case (measured 2026-12-14): 55.8-59.6 s** end-to-end (inference
  46.6-50.0 s for 21 ColBERT texts). One such call occupies the shared batching worker for
  ~50 s: the `embed` witness goes from p50 249.8 ms idle to **49.1 s** (×196) with one
  rerank in flight, and witnesses time out with 5/10/20 concurrent reranks. Keep `rerank`
  payloads small until a dedicated rerank worker/queue ships (planned, post-launch).
- **Graceful-shutdown drain not yet validated live** (see above, E6 pending).
- **Logs are still French** on the console (translation planned, post-launch).
- **README_ZH** may lag behind this release (the Chinese README is maintained in a
  separate pass): it still describes `hf-mirror.com` as "planned for v0.2.2" (the decision
  is now: not accepted) and carries pre-v0.2.3 memory figures. Will be reconciled before
  the 2026-12-22 launch.
- Hybrid retrieval quality remains unmeasured (26-group ZH benchmark protocol ready,
  human verdicts pending) — "the hybrid beats dense" is still not claimed.
- No GPU numbers (CUDA build exists, not benchmarked).

## Artifacts

3 app-images (Windows x64, macOS arm64, Linux x64) + 3 fat-jars, each with a sibling
`.sha256` — **12 files**, built by GitHub Actions on the `v0.2.3` tag.

<details>
<summary>中文发布说明</summary>

# Jing-Embed v0.2.3 — 鲸维

一个二进制、原生 MCP、OpenAI 兼容接口、bge-m3 三种输出——本次发布带来快速启动、
诚实归因的内存占用、优雅停机，以及 2026-12-14 代码审查通过的契约修复（125/125 测试）。

## 相比 v0.2.2 的变化

- **启动快约 15 倍，空闲内存小约 3.6 倍。** 启动预热从 64 条文本批改为单条短文本
  （2026-12-14 实测，2 次运行 × 2 种变体）：冷启动 **8.0-11.7 秒**（原 152-157 秒）；
  空闲私有内存 **1.24 GB**（原 4.45 GB，工作集约 1.14 GB）。预热缩减后首个请求一次性
  多付 **约 0.3-0.5 秒**内核初始化成本，之后恢复正常（实测 520-785 ms，随后 169-394 ms；
  2026-12-15 独立复核 242 ms，随后 166 ms）。最坏情况 64 × 512 token 稠密批峰值私有内存
  **4.45 GB**（原 8.69-9.11 GB）；批本身并未变慢（推理 148-150 秒 vs 151-155 秒）。
- **内存归因已纠正。** 之前报告的 8.69-9.11 GB 私有内存出现在 64 × 512 token 稠密批
  **之后**，而非空闲状态；v0.2.2 空闲为 4.45 GB。早前的「1.1-1.3 GB」描述的是预热缩减
  状态。v0.2.2 发布说明中「1.24 GB 未能复现」的说法有误：1.24 GB 正是预热缩减后的空闲值，
  现已成为默认。
- **优雅停机（排空）。** 停机时停止接收新任务，等待在途批次完成后再关闭 ONNX 会话
  （`DynamicBatchingEngine.close()` 无超时等待 worker；最坏批次实测 60.09 秒，
  `quarkus.shutdown.timeout=90s`）。**保留声明：** E6 故障切换协议（nginx 下优雅重启、
  0×5xx）截至 2026-12-15 尚未执行；90 秒值由实测最坏情况推算，尚未经真实排空测量验证。
- **破坏性变更——input 必须为字符串。** `input` 含数字、布尔或扁平 token 数组
  （`[1,2,3]`）现返回 **HTTP 400** 并附明确信息，不再静默转成字符串生成虚假向量
  （不支持 OpenAI token 数组——不再有静默的错误结果）。
- **`usage.truncated` 在所有情况下都诚实。** 分词前截断（max-tokens × 8 字符）现同样
  置位 `truncated: true`——16 384 字符的重复输入被截断**且**被标记（真实模型上验证：
  512 token、`truncated: true`）。v0.2.2 可能对此类输入静默截断。
- **MCP。** 5 个工具现由 **10 个 CI 测试**经真实 HTTP JSON-RPC（`/mcp`）覆盖——本次审查前
  MCP 无自动化测试。`quarkus-mcp-server-http` 升级 2.1.0 → 2.1.1。工具失败现记录完整异常
  （堆栈不再丢失）。实测 `rerank` 限制见下文。
- **批处理引擎加固。** 队列字符账目精确：超时文本在 worker 取出前仍计入字符预算
  （饱和时内存上限真实有效）；准入原子化（无瞬时超限）；close/submit 竞争现以
  `shutting_down` 结束而非挂起 60 秒；`Retry-After` 按被拒输出的批量上限计算；引擎返回
  短结果时整个批次失败，不再错位切片。
- **API 打磨。** 400 批量信息显示 `encoding_format float`（不再 `null`）；400 中回显的
  非法 `encoding_format` 截断为 64 字符；`/v1/models` 的 `created` 跨调用稳定（对齐 OpenAI）。
- **模型缓存。** 完整性校验失败现指出缓存文件（绝对路径）与确切清理命令（`del` / `rm`）
  ——下载损坏不再意味着「永远拒绝启动」且无补救文档。
- **部署 / CI。** 参考 `nginx.conf` 将 `/v1/ready`、`/q/health/live`、`/q/health/ready`
  排除在限流外（洪泛下故障切换探针保持 200——已在 CI 测试）；每个 CI job 均设
  `timeout-minutes`；修正 systemd `Documentation=` URL；`hf-mirror.com` **不被**下载源
  白名单接受（文档说明：中国大陆 int8 需 HuggingFace/VPN，否则经 ModelScope 用 fp32）；
  过时的 `push-public.ps1` 已归档并加「禁止执行」横幅。

## 实测（本发布，同一台机器，端口 8858）

参考机器：AMD Ryzen 5 7520U（4C/8T，AVX2），16 GB 内存，Windows，JDK 25，生产 JVM 参数；
原始 JSON 在 `docs/passe-code-2026-12-14/flash/data/`（T18/T19/T20/T21/Q2）。

| 指标 | v0.2.2（完整预热） | v0.2.3（缩减预热） |
|---|---|---|
| 冷启动（模型已缓存） | 152-157 秒 | **8.0-11.7 秒** |
| 空闲私有内存 | 4.45 GB | **1.24 GB** |
| 64 × 512 token 稠密批私有峰值 | 8.69-9.11 GB | **4.45 GB** |
| 首个短稠密请求 | — | 一次 520-785 ms，随后 169-394 ms |
| S1 开环 3 req/s ×120，p50 | 133.7-153.9 ms（2026-12-13） | 148.8-210.5 ms（2026-12-14） |

2026-12-14 的 S1：改后构建 184.9-216.9 ms，对比**同日**重测改前构建（`29d8079`）
193.0-200.8 ms——当天下午机器比 2026-12-13 慢约 30%；代码审查未引入可测回归（同日 A/B）。
测试：**125/125**（98 + 27 个新增），本标签 CI 通过。

## 诚实限制

- **MCP `rerank` 最坏情况（2026-12-14 实测）：55.8-59.6 秒**端到端（21 个 ColBERT 文本
  推理 46.6-50.0 秒）。单次此类调用占用共享批处理 worker 约 50 秒：`embed` 探针 p50 从空闲
  249.8 ms 恶化到 **49.1 秒**（×196），5/10/20 个并发 rerank 时探针全部超时。在专用
  rerank worker/队列上线前（规划中，上线后），请控制 `rerank` 负载规模。
- **优雅停机排空尚未经真实环境验证**（见上文，E6 待执行）。
- **控制台日志仍为法语**（翻译规划中，上线后）。
- **README_ZH 可能滞后于本发布**（中文 README 由另一审查维护）：仍写有 `hf-mirror.com`
  「计划在 v0.2.2 加入」（现决定：不接受）及 v0.2.3 之前的内存数字。将在 2026-12-22
  上线前核对更新。
- 混合检索质量仍未实测（26 组中文基准协议就绪，人工判定待确认）——仍不宣称
  「混合检索优于稠密」。
- 无 GPU 数据（CUDA 构建存在，但未实测）。

## 产物

3 个应用镜像（Windows x64、macOS arm64、Linux x64）+ 3 个 fat-jar，各附 `.sha256`——
共 **12 个文件**，由 GitHub Actions 在 `v0.2.3` 标签上构建。

</details>
