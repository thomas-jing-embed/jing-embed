# 04 — Textes d'annonce prêts (pitch, FAQ, réserves, garde-fous) — EN + ZH

**Auteur :** lead (fil Champion, lead technique).
**Date de rédaction :** 2026-12-21.
**Règle de rattachement :** chaque phrase est adossée au tableau 10
(`docs/verification-6-axes-2026-12-20/10-tableau-plus-value.md`) ou retirée ; les faits
concurrentiels portent leurs dates de vérification (2026-12-20 / 2026-12-21, rapport
`02-re-veille-2026-12-21.md`).
**Statut :** textes PRÊTS mais NON publiables — la porte de communication reste fermée
jusqu'au GO explicite de Thomas. Aucune publication, aucun post, aucune issue, aucun mail
avant ce GO. **Contre-revue V4 Pro (05, 2026-12-21) : verdict technique GO AVEC RÉSERVES
(0 bloquant, 1 majeur, 8 mineurs) — corrections m-5..m-8 appliquées le 2026-12-21
(fourchette TEI 13/12 re-dérivée 22-41 %, annotations ZH, checklist §6).**

---

## 0. Préconditions d'usage (rapport 03 — inspection vitrine, 2026-12-21)

- **EN : utilisable tel quel.** État public sain : README EN conforme (roadmap v0.2.3, FAQ
  VPN honnête, section Download, SHA 40 hex + empreintes épinglées, jpackage 0.2.3),
  14/14 liens relatifs résolvent, aucun 404-sur-clone ; release v0.2.3 = latest, non-draft,
  non-prerelease, publiée le 2026-12-15, 12/12 assets avec `.sha256`, binaire INTACT.
- **CHINE : BLOQUÉE.** Les textes ZH ci-dessous sont prêts mais leur usage est suspendu
  tant que (dans l'état PUBLIC, pas seulement en working tree) :
  1. `README_ZH.md` n'a pas reçu les corrections Z1-Z16 (0/16 appliquées au 21/12 ; l'état
     public porte encore SHA court `e44369c5` + `ALLOW_UNPINNED='true'`, statut « MVP 开发中 »,
     TEI « 未实测 », mémoire « 1,1/1,3 GB ») — propriétaire : session ZH ;
  2. `docs/LANCEMENT-CHINE.md` n'a pas reçu LC3-LC6 (LC1/LC2 soldés) — propriétaire :
     session stratégie ;
  3. le working tree de la session ZH contient encore « hf-mirror … 计划在 v0.2.2 加入 »
     (décision inverse : refusé) — ne JAMAIS pousser en l'état.
- **Avant TOUTE publication, quelle que soit la langue :** GO explicite de Thomas ; re-veille
  concurrentielle datée ≤ 48 h (protocole `02-re-veille-2026-12-21.md`) ; re-run de
  l'inspection vitrine (`03-inspection-vitrine-2026-12-21.md`) ; identité « Thomas Jing »
  uniquement (règle pitch-honnete §7).

---

## 1. Pitch — 3 phrases (EN)

1. **The combination nobody else ships today** — « Jing-Embed (鲸维) ships one binary, zero
   Python, serving the three bge-m3 heads (dense + sparse + ColBERT), native MCP (5 tools)
   and an authenticated REST API — a combination verified absent from TEI (dense-only,
   issue #141 open since 2024-01-30), Ollama (no sparse, no native MCP), Xinference and
   CrispEmbed v0.17.21 (3 heads, but no MCP and no auth) on 2026-12-21. »
   *(tableau 10, lignes 4-5 ; réserve : le fp32 officiel ne sert que le dense — 400 explicite.)*
2. **The dated measurements** — « On one machine (AMD Ryzen 5 7520U, 16 GB, Windows,
   CPU-only), published with raw JSONs: 174-179 ms per short text (2026-12-09) where torch
   fp32 takes 14-30 s ; ×3-6 the throughput of CrispEmbed Q8_0 (2026-12-08, p99 9.1 s vs
   > 70 s, 0 rejected at 64 concurrent) ; against TEI, an honest solo gap of ≈ +7 %
   (2026-12-11), and 22-41 % on the 2026-12-13 same-day pair (rep-by-rep from raw JSONs). »
   *(tableau 10, lignes 2-3 ; réserve : une machine, int8 vs fp32/F16, TEI mesuré avec bras attaché.)*
3. **Proof as the discipline** — « Every figure is dated and reproducible, raw JSONs live in
   the repo, 149/149 tests green (2026-12-21), SHA-256-pinned models that refuse to start
   unpinned, zero telemetry, China-first distribution (ModelScope path proven locally
   2026-12-12). Hybrid RRF k=60 at 26/26 vs dense 23/26 is a signal on a 31-group bench —
   not a proof. »
   *(tableau 10, ligne 1 + limites transversales ; réserve : int8 HF-only (VPN), jamais testé depuis un réseau chinois.)*

## 2. Pitch — 3 句话（中文，忠实翻译）

> 注：以下三条中文 pitch 适用与英文版完全相同的保留意见（表 10 第 1-5 行 + 横向局限 1-5），逐条不赘述。

1. **今天没有任何人交付的组合** — 「鲸维 Jing-Embed 交付一个二进制、零 Python，同时服务
   bge-m3 的三种输出（稠密 + 稀疏 + ColBERT）、原生 MCP（5 个工具）和带认证的 REST API——
   2026-12-21 复核确认这一组合在 TEI（仅稠密，需求 #141 自 2024-01-30 未关闭）、Ollama
   （无稀疏、无原生 MCP）、Xinference、CrispEmbed v0.17.21（有 3 种输出，但无 MCP、无认证）中均不存在。」
2. **带日期的实测数据** — 「同一台机器（AMD Ryzen 5 7520U，16 GB，Windows，仅 CPU），原始
   JSON 公开：短文本 174-179 ms（2026-12-09），而 torch fp32 需 14-30 s；吞吐为 CrispEmbed
   Q8_0 的 ×3-6（2026-12-08，p99 9.1 s 对比 > 70 s，64 并发 0 拒绝）；对 TEI 的诚实单发差距
   约 +7 %（2026-12-11），2026-12-13 同日对比为 22-41 %（逐次对比自原始 JSON）。」
3. **证据是纪律** — 「每个数字带日期、可复现，原始 JSON 公开在仓库；149/149 测试通过
   （2026-12-21）；SHA-256 固定指纹，无指纹拒绝启动；零遥测；中国优先分发（ModelScope 路径
   2026-12-12 本地验证）。混合 RRF k=60 26/26 对比稠密 23/26——这是 31 组测试集上的信号，
   不是证明。」

---

## 3. Courte FAQ (8 questions — EN puis ZH)

**Q1 — Is it really private / offline ?** Yes. After the one-time weight download,
everything runs locally : no account, no quota, no telemetry, texts never leave the
machine. Context, dated (verified 2026-12-21) : SiliconFlow free models require real-name
verification (实名认证) with account-level fixed limits and per-model dynamic throttling ;
Gitee AI bills ¥0.07/M tokens on large bge-m3 batches ; OpenRouter withdrew its free
embeddings model on 2026-11-13 and it has not returned. Honest note : « local » is our
argument #3, never #1 — Ollama/TEI/Xinference are local too ; it matters most for data you
must protect.

**Q2 — Why not Ollama or TEI ?** They are excellent for what they do, but the combination
differs (verified 2026-12-21) : TEI v1.10.1 serves bge-m3 dense-only (issue #141 open since
2024-01-30) ; Ollama v0.40.25 has neither bge-m3 sparse (#6230) nor native MCP (#7865).
Jing-Embed serves the three heads plus native MCP plus authenticated REST in one binary —
and publishes its protocol and raw JSONs. We never say « the only one-binary server » :
embeddings.cpp already publishes a zero-Python binary — dense-only, no MCP.

**Q3 — Is it the fastest in the world ?** No — and we do not say it. All figures come from
one machine (Ryzen 5 7520U, CPU-only) ; no GPU has been benchmarked, nothing externally
reproduced. What we claim, dated : fastest of the 5 servers measured on this machine
(2026-12-09/11/13), with the honest TEI solo gap of ≈ +7 % (2026-12-11) and 22-41 % (2026-12-13, rep-by-rep from raw JSONs) stated each time.
« Fastest in the world » is forbidden until a public dated benchmark exists.

**Q4 — Does hybrid RRF beat dense ?** On our 31-group bench (26 ZH + 5 FR, 2026-12-19) :
dense 23/26, RRF k=60 26/26. Signal, not proof : small bench, the 3 gains are perfect ties
broken by id, 3 pairs unsettled.

**Q5 — Should I use the rerank ?** It is EXPERIMENTAL : 22/26 int8, 23/26 fp32, vs 26/26
for RRF alone on the same bench — it degrades there. Enable it knowingly ; the reference
recipe is RRF k=60.

**Q6 — Does it work in mainland China without a VPN ?** It depends on the model : the
official fp32 via ModelScope needs no VPN (path proven locally 2026-12-12 — not yet tested
from a mainland network, feedback welcome) ; the default int8 is HuggingFace-only (VPN
required ; community mirrors are not accepted by the download allowlist).

**Q7 — Is it free ?** AGPL-3.0-only : free to use, modify and build services on ; a
modified public SaaS must publish its changes ; a commercial license is available on
request. We earn zero revenue from it and host no service — we distribute the binary, you
run it.

**Q8 — Does it scale ?** Measured capacity on the reference machine at the interactive SLO
(p99 ≤ 1 s) : 2 requests/s per instance. « ~130 instances for 1 M users » is a dated
estimate under 7 stated hypotheses ; multi-machine scaling is not yet proven (E4) and the
E6 live-drain protocol has not been executed. Never « N instances = N× » (refuted
same-machine, 2026-12-07).

---

**Q1 — 真的私密/离线吗？** 是的。除了一次性下载权重，一切都在本地运行：无账户、无配额、
无遥测，文本不离开本机。带日期的背景（2026-12-21 核查）：SiliconFlow 免费模型要求实名认证
+ 账号级固定限额 + 逐模型动态限流；Gitee AI bge-m3 大批量 ¥0.07/百万 token；OpenRouter 于
2026-11-13 下架了免费 embedding 模型，至今未回归。诚实说明：「本地」是我们的第 3 号论据，
绝不是第 1 号——Ollama/TEI/Xinference 也是本地的；它主要对需要保护数据的人有意义。

**Q2 — 为什么不用 Ollama 或 TEI？** 它们在各自的领域很出色，但组合不同（2026-12-21 核查）：
TEI v1.10.1 对 bge-m3 仅提供稠密（需求 #141 自 2024-01-30 未关闭）；Ollama v0.40.25 既无
bge-m3 稀疏（#6230）也无原生 MCP（#7865）。鲸维在一个二进制里提供三种输出 + 原生 MCP +
带认证的 REST，并公开协议与原始 JSON。我们绝不说「唯一的单二进制服务器」：embeddings.cpp
已经发布了零 Python 的二进制——仅稠密、无 MCP。

**Q3 — 它是世界最快吗？** 不是——我们也不这么说。所有数字来自一台机器（Ryzen 5 7520U，仅
CPU）；尚无 GPU 基准，也无可信的外部复现。我们带日期的主张：在这台机器上测过的 5 个服务器
中最快（2026-12-09/11/13），每次如实声明对 TEI 的单发差距约 +7 %（2026-12-11）与 22-41 %（2026-12-13，逐次对比自原始 JSON）。在公开的
带日期基准出现之前，「世界最快」被禁止使用。

**Q4 — 混合 RRF 胜过稠密吗？** 在 31 组测试集上（26 中文 + 5 法文，2026-12-19）：稠密
23/26，RRF k=60 26/26。信号，不是证明：测试集很小，3 个增益是满分平局按 id 裁定，3 组
悬而未决。

**Q5 — 应该用 rerank 吗？** 它是实验性的：同一测试集上 int8 22/26、fp32 23/26，对比 RRF
单独 26/26——它在上面降低质量。请知情启用；参考配方是 RRF k=60。

**Q6 — 中国大陆没有 VPN 能用吗？** 取决于模型：官方 fp32 走 ModelScope 无需 VPN（路径已
2026-12-12 本地验证——尚未在中国网络实测，欢迎反馈）；默认 int8 仅托管在 HuggingFace
（需 VPN；下载源白名单不接受社区镜像）。

**Q7 — 免费吗？** AGPL-3.0-only：可自由使用、修改并在此基础上构建服务；修改后对外提供
公共 SaaS 必须公开修改；可按需提供商业许可证。我们不从中获得任何收入，也不托管服务——
我们分发二进制，由你运行。

**Q8 — 能扩展吗？** 参考机器上按交互 SLO（p99 ≤ 1 s）实测容量：每实例 2 请求/秒。
「100 万用户 ≈ 130 实例」是 7 条明确假设下的带日期估算；多机扩展尚未获证明（E4），E6
实测优雅停机尚未执行。绝不说「N 实例 = N×」（2026-12-07 同机实测已反驳）。

---

## 4. Phrase de réserves (à joindre à TOUTE annonce)

**EN :** « All figures are from a single machine (AMD Ryzen 5 7520U, 16 GB, Windows,
CPU-only), dated, and reproducible from the published raw JSONs. No GPU has been
benchmarked and nothing has been externally reproduced yet : Jing-Embed does not claim to
be "the fastest in the world" and will not until a public dated benchmark exists
(honest TEI solo gap : ≈ +7 % on 2026-12-11, 22-41 % on the 2026-12-13 same-day pair,
rep-by-rep from raw JSONs — TEI measured in Docker/WSL2, fp32, batch cap 8, while Jing
runs int8). Quality figures come from a 31-group bench : signal, not proof. The
rerank is experimental and degrades on that bench. In mainland China the default int8
model requires HuggingFace (VPN) ; the ModelScope fp32 path is proven locally (2026-12-12)
but not yet tested from a mainland network. Multi-machine scaling is unproven ; the E6
live drain has not been executed. Zero revenue ; no hosted service. »

**ZH :** 「所有数字来自同一台机器（AMD Ryzen 5 7520U，16 GB，Windows，仅 CPU），带日期，
可由公开的原始 JSON 复现。尚无 GPU 基准，也无外部复现：鲸维不宣称「世界最快」，在公开的
带日期基准出现之前也不会（对 TEI 的诚实单发差距：2026-12-11 约 +7 %，2026-12-13 同日对比 22-41 %，逐次对比自原始 JSON——TEI 于 Docker/WSL2、fp32、批处理上限 8 下测得，Jing 用 int8）。质量数字来自 31 组测试集：信号，不是证明。
Rerank 为实验性，且在该测试集上降低质量。中国大陆：默认 int8 模型需访问 HuggingFace
（VPN）；ModelScope fp32 路径已本地验证（2026-12-12），但尚未在中国网络实测。多机扩展
未获证明；E6 实测优雅停机尚未执行。零收入；无托管服务。」

---

## 5. Garde-fous « ce qu'on ne doit pas dire » (rappel — liste intégrale dans 01)

1. « Le plus rapide du monde » / « 世界最快 » — INTERDIT sans bench public daté GPU/TEI.
2. « ×3-6 vs CrispEmbed » sans machine + date + protocole + réserves (sérialisation, cos ≈ 0,98).
3. « L'hybride bat le dense » sans « signal, pas preuve » + égalités départagées par id.
4. Rerank présenté comme une force — il est EXPÉRIMENTAL et dégrade.
5. « Jing est 1,27× plus rapide » — revendication TIERCE (a-ivanovitch), non datée, non
   reproduite ; attribution obligatoire si jamais mentionnée.
6. « 3 sorties, unique au monde » — faux depuis CrispEmbed.
7. « Xinference n'a pas de MCP » sans la précision XMCP commercial / MaxKB / Dify / Xagent /
   route `/v1/assistant/mcp` (assistant console, pas embeddings — qualifiée 2026-12-21).
8. Toute extrapolation « N instances = N× » — réfutée même-machine (2026-12-07).
9. Toute promesse GPU, toute promesse de qualité hors banc, tout « production-ready » au-delà
   du testé (Chine jamais testée depuis un réseau chinois ; E6 non exécuté).
10. « Le seul serveur d'embeddings en un binaire sans Python » — faux depuis embeddings.cpp
    (dense-only, publié 2026-10-27) ; notre unicité = la COMBINAISON (ajouté 2026-12-21).

---

## 6. Vérifications obligatoires avant publication (checklist datée 2026-12-21)

1. **GO explicite de Thomas** — sans lui, aucun des textes ci-dessus ne quitte le workspace.
2. **Re-veille concurrentielle ≤ 48 h avant publication** (checklist de re-vérification de
   `02-re-veille-2026-12-21.md` §2 + §3.3, endpoints listés dans le tableau) ;
   tout fait évolué → mettre à jour 01/04 AVANT publication.
3. **Inspection vitrine re-run** (`03-inspection-vitrine-2026-12-21.md`) ; pour la Chine :
   Z1-Z16 présentes sur origin/main + LC3-LC6 corrigés — sinon pas de communication Chine.
4. **Chiffres inchangés depuis le 21/12** — sinon re-dater chaque chiffre (règle : aucun
   chiffre sans date + machine + protocole).
5. **Identité :** « Thomas Jing » uniquement, jamais de lien explicite avec l'identité réelle
   avant la fin du litige Evotec (pitch-honnete §7).
6. **Jamais de post sans la phrase de réserves §4** — EN et ZH.

*Textes rédigés par le lead le 2026-12-21 à partir de 01 (synthèse), 02 (re-veille),
03 (inspection) et du tableau 10 — soumis à Thomas pour GO explicite ; rien n'est publié.*
