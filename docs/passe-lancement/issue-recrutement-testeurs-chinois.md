# Issue GitHub « 招募中文测试用户 » — brouillon prêt à coller

> Interne (Thomas/lead). **À poster le 2026-12-14 au matin** (règle de session :
> « aucune publication avant le 14/12 » prime sur « recruter avant la sortie » —
> si Thomas veut l'inverse, il le décide explicitement). Poster depuis le compte
> `thomas-jing-embed`, jamais un autre compte. Objectif : obtenir ≥ 1 bêta-testeur
> sur un réseau chinois continental → valide la config ModelScope et débloque les
> canaux WeChat/QQ/V2EX/Zhihu (un contact local = un seed user + un canal).
> Après le post : répondre à chaque commentaire en mandarin < 24-48 h.

## À coller dans le formulaire GitHub (repo jing-embed → Issues → New issue)

**Title** :
```
招募：中国大陆网络环境的首批测试用户（ModelScope 配置 + 首次启动反馈）
```

**Labels** (si le repo en a) : `help wanted`, `good first issue`, `中国 / China`

**Body** :

```markdown
## 我们在找谁

一位**在中国大陆网络环境（无 VPN）**的开发者，帮 Jing-Embed 验证一次真实下载与启动。
整个过程约 15 分钟，只需要会开终端、会复制粘贴命令。

## Jing-Embed 是什么（一句话）

鲸维 Jing-Embed：面向 DeepSeek / MCP 技术栈的本地 Embedding 服务器——一个二进制、
零 Python、零 Docker、数据不出本机；原生 MCP + 带认证的 REST；bge-m3 权重走
ModelScope 镜像。（https://github.com/thomas-jing-embed/jing-embed ，AGPL-3.0-only）

## 为什么需要你

我们是境外维护者：bge-m3 权重在 ModelScope 上的存在性与 SHA-256 都经 API 验证过
（2026-11-23 / 2026-12-10），但**这条下载路径从来没有在中国大陆的网络上实测过**。
在把「免 VPN」写进对外宣传之前，我们想先让真实的中国网络告诉我们它到底行不行。

## 你要做的（4 步，约 15 分钟）

1. 从 GitHub Releases 下载 v0.2.1 的 Windows / Linux / macOS 包（或从 Gitee /
   GitCode 镜像下载）；
2. 按 README_ZH 顶部「中国大陆快速配置」设置环境变量（ModelScope 镜像 + 固定
   版本号 + 固定 SHA-256，全部照抄即可）；
3. 首次启动（会下载约 2.3 GB 的 fp32 模型）：请记录**是否成功、总耗时、任何报错**；
4. 跑一条冒烟测试并贴出结果：
   `curl -s http://127.0.0.1:8848/v1/health`

## 我们承诺

- **你的任何文本都不会离开你的机器**：Jing-Embed 零遥测，我们只需要你报告
  「成功/失败、耗时、报错文本」，**不需要、也不想要**你实际嵌入的任何内容；
- 你贴出的报错中请自行脱敏（IP、路径等）；
- 参与方式：直接在本 issue 下回复即可，无需注册任何其它平台。

## 你会得到

- 进入 README 的致谢名单（GitHub 用户名）；
- 后续版本的内测优先资格，以及一条直接联系维护者的反馈通道
  （thomas.jingembed@proton.me，中文可用）。

## 备注

- 默认 int8 模型（约 570 MB）目前只托管在 HuggingFace；社区镜像 hf-mirror.com 的
  支持还没上线（计划 v0.2.2）——所以测试路径就是 **fp32 + ModelScope**；
- 如果下载中途失败，请把报错贴出来（下载器会重试 3 次，每次从头开始）。

谢谢！任何批评都欢迎——尤其是「这东西没用 / 不如 XXX」，请带上具体场景。
```
