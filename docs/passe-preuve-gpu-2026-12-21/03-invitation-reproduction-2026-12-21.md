# 03 — Invitation à la reproduction externe — textes PRÊTS À PUBLIER (brouillons)

**Rédigé le 2026-12-21 (Europe/Paris).** **Statut : aucun résultat GPU à ce jour — campagne
préparée, exécution en attente de l'accord de dépense de Thomas.**

> ⛔ **NE RIEN PUBLIER sans GO explicite de Thomas.** Porte de communication fermée (décision du
> 2026-12-21). Ces quatre textes sont des **brouillons datés** : aucun post, aucune issue, aucun
> mail ne part sans son accord. Note de publication : les liens vers
> `docs/passe-preuve-gpu-2026-12-21/` ci-dessous ne fonctionneront sur GitHub qu'après
> commit + push de ce dossier (également soumis au GO) ; les textes (a) et (b) sont volontairement
> autonomes (aucun lien vers ce dossier) pour pouvoir être publiés seuls.

---

## (a) Issue GitHub EN — invitation à re-mesurer Jing-Embed avec scripts/bench.js

```markdown
Title: [Benchmark invitation] Reproduce Jing-Embed v0.2.3 measurements with scripts/bench.js

## What this is

Jing-Embed is a zero-Python bge-m3 embedding server (single Java binary, native MCP +
authenticated REST). As of 2026-12-21, **every latency figure in this repository was measured
on one machine owned by the author (Windows, x64)**, the GPU build has **never been executed
anywhere**, and the ModelScope configuration has **never been tested from a Chinese network**.

We are not asking you to trust our numbers. We are asking you to **reproduce them** — or
disprove them. This issue is an open invitation to run the exact same instrument we use
(`scripts/bench.js`, benchVersion 2, identical at tag v0.2.3) on your machine.

## Protocol (exact commands)

Prerequisites: JDK 21, Maven 3.9+ (Quarkus 3.40 declares supported Maven versions `[3.9.0,)`),
Node.js >= 20.19 (the script is an ES module without a package.json — Node 18 will not parse it).

```bash
git clone https://github.com/thomas-jing-embed/jing-embed.git
cd jing-embed && git checkout v0.2.3
mvn -B -ntp -DskipTests clean package
mkdir -p /tmp/models
java -Xms256m -Xmx1g -XX:MaxDirectMemorySize=512m -XX:MaxMetaspaceSize=256m \
  -XX:+ExitOnOutOfMemoryError -Djava.awt.headless=true --enable-native-access=ALL-UNNAMED \
  -Djingembed.execution-provider=cpu -Djingembed.model.dir=/tmp/models \
  -Dquarkus.http.port=8858 -jar target/quarkus-app/quarkus-run.jar &
# wait until  curl -s http://127.0.0.1:8858/v1/health  returns 200
# (first start downloads the ~570 MB int8 model from huggingface.co, pinned SHA-256)
```

Three scenarios, three repetitions each (S1/S2/S3 use one ~29-token text per request):

```bash
for rep in 1 2 3; do
  node scripts/bench.js --url http://127.0.0.1:8858/v1/embeddings --open-loop --rate 3  --requests 120 --warmup 50 --json > s1-rep$rep.json
  node scripts/bench.js --url http://127.0.0.1:8858/v1/embeddings --concurrency 16          --requests 512 --warmup 50 --json > s2-rep$rep.json
  node scripts/bench.js --url http://127.0.0.1:8858/v1/embeddings --open-loop --rate 6  --requests 180 --warmup 50 --json > s3-rep$rep.json
done
```

Report **with your results** (in a comment below, JSON attached or linked):

1. **Machine**: CPU model, OS and version, RAM, `java -version`, `node --version`, git tag
   (v0.2.3) — a number without its machine is not a number.
2. **All nine JSON files** (S1/S2/S3 x 3 reps): p50/p90/p95/p99, goodput (req/s), status
   counts, `maxDriftMs` (must be < 50 ms for S1/S3 to be valid — bench.js only
   reports it; if it is ≥ 50 ms, re-run that scenario).
3. Anything that failed. Rejections (503), timeouts, or a script that would not run are
   results too — report them.

## What we will do with your results

Publish them on a dated page in this repository — **positive or negative** — with your
machine details and the raw JSON, and credit you as the reproducer. A reproduction that
contradicts our numbers is more valuable than one that confirms them.

## What we will never claim

- No "fastest in the world", ever, without a public, dated, reproducible benchmark. One
  machine is not a world record; our own numbers come from one machine and are labeled as such.
- No cross-machine, cross-day comparisons presented as if they were controlled: we always
  state date + machine + protocol for every figure.

## GPU

The CUDA execution of Jing-Embed (profile `gpu`, onnxruntime_gpu 1.32.0, driver >= R580,
CUDA 13, cuDNN 9, compute capability >= 7.5) has **never been measured anywhere**. If you have
such a machine, we would love your measurements — and we will publish them with the same
rules above (a dated GPU campaign is prepared but not yet executed).

Thank you — your time is the most valuable thing we can receive.
```

---

## (b) Traduction ZH de l'issue (y compris l'invitation ModelScope depuis un réseau chinois)

```markdown
标题：[基准测试邀请] 使用 scripts/bench.js 复现 Jing-Embed v0.2.3 的测量结果

## 这是什么

Jing-Embed 是一个零 Python 的 bge-m3 嵌入服务器（单一 Java 二进制，原生 MCP + 带鉴权的
REST）。截至 2026-12-21，**本仓库中的每一个延迟数字都是在作者拥有的一台机器（Windows,
x64）上测量的**；GPU 版本**从未在任何地方实际运行过**；ModelScope 配置**从未在中国网络
环境下测试过**。

我们不要求你相信我们的数字。我们邀请你**复现**它们——或者推翻它们。本 issue 是一个公开
邀请：请用与我们完全相同的测量工具（`scripts/bench.js`，benchVersion 2，与 tag v0.2.3
完全一致）在你的机器上运行。

## 协议（具体命令）

前置条件：JDK 21、Maven 3.9+（Quarkus 3.40 声明支持的 Maven 版本为 `[3.9.0,)`）、
Node.js >= 20.19（该脚本是不带 package.json 的 ES 模块——Node 18 无法解析）。

```bash
git clone https://github.com/thomas-jing-embed/jing-embed.git
cd jing-embed && git checkout v0.2.3
mvn -B -ntp -DskipTests clean package
mkdir -p /tmp/models
java -Xms256m -Xmx1g -XX:MaxDirectMemorySize=512m -XX:MaxMetaspaceSize=256m \
  -XX:+ExitOnOutOfMemoryError -Djava.awt.headless=true --enable-native-access=ALL-UNNAMED \
  -Djingembed.execution-provider=cpu -Djingembed.model.dir=/tmp/models \
  -Dquarkus.http.port=8858 -jar target/quarkus-app/quarkus-run.jar &
# 等待  curl -s http://127.0.0.1:8858/v1/health  返回 200
# （首次启动会从 huggingface.co 下载约 570 MB 的 int8 模型，SHA-256 已固定）
```

三个场景，各重复三次（S1/S2/S3 每次请求一个约 29 token 的文本）：

```bash
for rep in 1 2 3; do
  node scripts/bench.js --url http://127.0.0.1:8858/v1/embeddings --open-loop --rate 3  --requests 120 --warmup 50 --json > s1-rep$rep.json
  node scripts/bench.js --url http://127.0.0.1:8858/v1/embeddings --concurrency 16          --requests 512 --warmup 50 --json > s2-rep$rep.json
  node scripts/bench.js --url http://127.0.0.1:8858/v1/embeddings --open-loop --rate 6  --requests 180 --warmup 50 --json > s3-rep$rep.json
done
```

请在下方评论中随结果一起报告：

1. **机器信息**：CPU 型号、操作系统及版本、内存、`java -version`、`node --version`、git tag
   （v0.2.3）——没有机器信息的数字不是数字。
2. **全部九个 JSON 文件**（S1/S2/S3 × 3 次）：p50/p90/p95/p99、吞吐量（req/s）、状态码
   统计、`maxDriftMs`（S1/S3 有效的前提是 < 50 ms；bench.js 只报告该值，若
   ≥ 50 ms 请自行重跑该场景）。
3. 任何失败。拒绝请求（503）、超时、脚本无法运行——这些同样是结果，请如实报告。

## 我们会如何处理你的结果

在本仓库中以带日期的页面发布——**无论正面还是负面**——附上你的机器信息和原始 JSON，并
注明你是复现者。与我们的数字相矛盾的复现，比确认它们的复现更有价值。

## 我们永远不会宣称什么

- 在没有公开、带日期、可复现的基准测试之前，永远不会宣称"世界最快"。一台机器不是世界
  纪录；我们自己的数字只来自一台机器，并且如实标注。
- 绝不把跨机器、跨日期的对比当作受控实验呈现：每个数字都会注明日期 + 机器 + 协议。

## GPU

Jing-Embed 的 CUDA 执行（`gpu` 构建配置，onnxruntime_gpu 1.32.0，驱动 >= R580，CUDA 13，
cuDNN 9，计算能力 >= 7.5）**从未在任何地方被测量过**。如果你的机器满足条件，我们非常
欢迎你的测量——我们会按上述同样的规则发布（带日期的 GPU 测量活动已准备好，但尚未执行）。

## 关于中国网络环境（如实说明）

ModelScope 配置（`jingembed.model.base-url=https://modelscope.cn`，BAAI/bge-m3 fp32，
revision `e44369c5623cc146f016da906583db4ee0e3488d`（完整 40 位 SHA））**从未在中国网络环境下实际测试过**。文档中的说明基于配置设计，而
不是实测。如果你在中国网络环境下运行本协议，请注明你使用的是 huggingface.co（int8）还是
ModelScope（fp32）路径——请注意两者的嵌入空间**不同**（fp32 与 int8 的余弦相似度约
0.98，2026-12-08 已记录），不可混用同一个索引。你的任何实测结果（成功或失败）我们都
会如实、带日期地发布。

谢谢——你的时间是我们能收到的最宝贵的东西。
```

---

## (c) Section README EN — « Independent reproduction — you are invited »

```markdown
## Independent reproduction — you are invited

Every performance figure in this repository is dated and machine-attributed. As of 2026-12-21,
all latency measurements come from a single Windows machine, and GPU execution has never been
measured anywhere. If you run `scripts/bench.js` (Node.js >= 20.19; S1/S2/S3 scenarios, exact
commands in the protocol below), we will publish your results — positive or negative — on a
dated page with your machine details and the raw JSON, and credit you.

- Instrument: [`scripts/bench.js`](scripts/bench.js) (benchVersion 2, identical at tag v0.2.3).
- Protocol: [`docs/passe-preuve-gpu-2026-12-21/01-protocole-gpu-revalide-2026-12-21.md`](docs/passe-preuve-gpu-2026-12-21/01-protocole-gpu-revalide-2026-12-21.md) (§6 — the full GPU pod sequence) and
  the open invitation in [`docs/passe-preuve-gpu-2026-12-21/03-invitation-reproduction-2026-12-21.md`](docs/passe-preuve-gpu-2026-12-21/03-invitation-reproduction-2026-12-21.md).

We will never claim "fastest in the world" without a public, dated, reproducible benchmark.
```

---

## (d) Section README ZH — 版本

```markdown
## 独立复现 — 诚邀您参与

本仓库中的每一个性能数字都带有日期和机器归属。截至 2026-12-21，所有延迟测量都来自一台
Windows 机器，GPU 执行从未在任何地方被测量过。如果您运行 `scripts/bench.js`（Node.js
>= 20.19；S1/S2/S3 场景，具体命令见下方协议），我们会把您的复现结果——无论正面还是
负面——连同您的机器信息和原始 JSON，发布在带日期的页面上，并注明您是复现者。

- 测量工具：[`scripts/bench.js`](scripts/bench.js)（benchVersion 2，与 tag v0.2.3 完全一致）。
- 协议：[`docs/passe-preuve-gpu-2026-12-21/01-protocole-gpu-revalide-2026-12-21.md`](docs/passe-preuve-gpu-2026-12-21/01-protocole-gpu-revalide-2026-12-21.md)（第 6 节，GPU pod 完整流程）与公开邀请
  [`docs/passe-preuve-gpu-2026-12-21/03-invitation-reproduction-2026-12-21.md`](docs/passe-preuve-gpu-2026-12-21/03-invitation-reproduction-2026-12-21.md)。

在没有公开、带日期、可复现的基准测试之前，我们永远不会宣称"世界最快"。
```

---

**Traçabilité** : ton honnête (aucune promesse, aucune revendication non datée) ; les faits
cités (machine unique Windows, GPU jamais exécuté, ModelScope jamais testé depuis un réseau
chinois, bench.js identique au tag) ont été vérifiés le 2026-12-21 dans le dépôt et les
dossiers de vérification. Publication uniquement sur GO explicite de Thomas.
