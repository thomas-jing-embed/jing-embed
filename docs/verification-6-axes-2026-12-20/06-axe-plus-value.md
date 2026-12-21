# Axe 6 — Plus-value quantifiée : le tableau « plus-value × preuve × limite »

**Agent :** plusval (fil « Champion », lead technique : lead)
**Date de rédaction :** 2026-12-20 (soir)
**Mission :** construire LA base de toute communication future sur la plus-value de Jing-Embed —
honnête, datée, chaque plus-value adossée à sa preuve et à sa limite assumée.
**Règles :** aucune sur-vente ; « signal, pas preuve » partout où le banc est petit ;
« expérimental » pour le rerank ; « plus rapide du monde » INTERDIT sans bench public daté
TEI/GPU ; chaque fait web = URL + date de vérification (tous re-vérifiés le 2026-12-20, §5).

---

## 1. Le tableau — 6 plus-values, 6 preuves datées, 6 limites honnêtes

| # | Plus-value | Preuve datée (rapport / URL + machine) | Limite honnête |
|---|---|---|---|
| 1 | **Offline / privé / sans quota** — zéro compte, zéro télémétrie, les textes ne quittent pas la machine, aucun quota à épuiser | Durcissement des API gratuites vérifié le 2026-12-07 et **re-vérifié le 2026-12-20** : SiliconFlow = rate limits fixes au niveau du **compte** + 实名认证 obligatoire pour tous les modèles gratuits ([FAQ rate-limit](https://api-docs.siliconflow.cn/docs/userguide/faqs/rate-limit-and-upgradation)) ; Gitee AI = gratuit en petits lots, **¥0,07/M tokens** en gros lots ([page modèle](https://ai.gitee.com/serverless-api?model=bge-m3&tab=info)). Mécanique produit testée : loopback par défaut, auth fail-closed, SHA-256 épinglés | « Local » est **égalé** par Ollama / TEI / Xinference : c'est l'argument **n°3, pas n°1** (STRATEGIE §2.1, décision 2026-12-07). Ne vaut que pour qui a des données à protéger ou à garder ; pour des données publiques, le cloud gratuit gagne |
| 2 | **×3-6 vs CrispEmbed Q8_0** (même machine, même texte, même protocole) | [docs/passe-jour-2026-12-08/agent-24-comparatif.md](../passe-jour-2026-12-08/agent-24-comparatif.md) — **2026-12-08**, Ryzen 5 7520U (4 cœurs/8 logiques, AVX2, sans AVX-512), 16 Go, Windows 10 : Jing int8 **3,4-7,1 t/s** vs Crisp **1,1-1,7 t/s** ; p99 **9,1 s** vs **> 70 s** + ~15 requêtes perdues/run à 64 conc (0 rejet chez nous) | **Une seule machine**, aucune reproduction externe. CrispEmbed **sérialise tout** (modèle verrouillé, pas de batching — propriété de son architecture, pas un réglage de notre protocole). Espaces denses **différents** (cos ≈ 0,983 : ne jamais mélanger les deux dans un index, et le dire). Crisp n'a **ni MCP ni auth** (son propre README : « no authentication », lu 2026-12-08) |
| 3 | **174-179 ms vs torch 14-30 s** (S1, même machine) — n°1 des moteurs mesurés sur 3 scénarios | [docs/passe-perfection-2026-12-08/perf-comparatif.md](../passe-perfection-2026-12-08/perf-comparatif.md) — **2026-12-09**, Ryzen 5 7520U, 3 scénarios × 3 répétitions, 0 rejet : Jing int8 S1 p50 **173,8-178,9 ms** vs Ollama F16 273-280 ms, fastembed fp32 383-901 ms, torch 2.15 fp32 **14-30 s** ; S2 7,4-7,9 t/s ; S3 p50 0,53-1,17 s. Complément [tei-analyse-agent.md](../passe-excellence-2026-12-10/tei-analyse-agent.md) : **TEI CPU 1.10.1 mesuré le 2026-12-11** à 186-202 ms S1 (écart honnête ≈ **+7 %**), S2 ×1,7, S3 ×5-6 | torch = sentence-transformers **CPU non optimisé** (2 t/s de capacité : ses 14-30 s en S1 sont une conséquence légitime de la charge). **Une seule machine**, jours différents (Jing 09/12 vs TEI 11/12). Jing = **int8** vs concurrents fp32/F16 (réserve d'équité à l'avantage de Jing). Toujours citer **date + machine + protocole** |
| 4 | **3 têtes bge-m3 (dense + sparse + ColBERT) + hybride RRF, sans Python** — un seul binaire fait ce que TEI/Ollama ne font pas | Trou **structurel** TEI : issue [huggingface/text-embeddings-inference #141](https://github.com/huggingface/text-embeddings-inference/issues/141) « Support for BAAI/bge-m3 » **ouverte** depuis 2024-01-30, **42 👍**, dernière activité 2026-07-18, `state=open` **vérifié 2026-12-20** via l'API GitHub ; release v1.10.1 (2026-12-02) sans sparse bge-m3. Ollama = dense-only (issue #6230). Notre hybride RRF k=60 mesuré : **26/26** vs dense 23/26 ([01-resultats.md §3-5](../passe-qualite-hybride-2026-12/01-resultats.md), 2026-12-19) | CrispEmbed **sert déjà les 3 sorties** (mais 0 MCP, 0 auth) — ne jamais dire « 3 sorties, unique au monde ». Vespa fait l'hybride M3 mais en **Python / plateforme lourde** (et combinaison linéaire, pas RRF). Notre 26/26 = **signal, pas preuve** (31 groupes) ; les **3 gains vs dense sont des égalités RRF départagées par id** (marge nulle). Le fork Ascend (AtomGit) avance sur le sparse bge-m3 (§5) : veille à tenir |
| 5 | **MCP natif** intégré au binaire (outils `embed`/`similarity`, endpoint `/mcp`, auth fail-closed) — sans bridge ni proxy | Absent d'**Ollama** : issue [#7865](https://github.com/ollama/ollama/issues/7865) « MCP support » **ouverte** depuis 2024-11-27, **222 👍**, assignée, dernière activité 2026-08-08 — **vérifié 2026-12-20** via l'API GitHub. Absent de **TEI** (0 mention dans les notes v1.9.4→v1.10.1). Absent de **Xinference OSS** (README lu 2026-12-20 : MCP seulement via tiers MaxKB/Dify/Xagent ; XMCP = couche commerciale séparée). Chez nous : testé (131/131, dont `mcpSansJeton401`) | Protocole **jeune** ; le support des clients MCP tiers reste à **valider par mesure** (canal mcpproxy-go = prochaine étape réelle). Douve fine : un concurrent peut ajouter un serveur MCP en quelques semaines — c'est une avance de position, pas un monopole |
| 6 | **1,27× vs FlagEmbedding-CPU — revendication du tiers a-ivanovitch/bge-m3-onnx, PAS la nôtre** | Source exacte retrouvée : [carte HF a-ivanovitch/bge-m3-onnx](https://huggingface.co/a-ivanovitch/bge-m3-onnx) (**lue 2026-12-20**) : table « embed — ONNX-CPU **857 ms** vs FlagEmbedding-CPU **1091 ms** = **1.27×** — same threads, fp32, long real-world documents (x86) ». La carte précise elle-même : « The win is moderate (~1.3×), not 2-4× », « On GPU there is no reason to use this », et **refuse l'int8** (« dense cosine dropped to 0.985, reranker top-1 overlap 0.625 »). La mesure n'est **pas datée sur la carte**. **Non reproduite par nous.** Ce que NOUS avons mesuré avec cet export (campagne fp32 du 2026-12-19, binaire v0.2.3 gelé) : rerank fp32 **23/26 vs 22/26 en int8** — corrige le groupe 24 seulement, échecs 10/14/16 communs aux deux précisions | C'est une **revendication tierce** (l'auteur de l'export, sur FlagEmbedding-CPU, pas sur Jing-Embed) : à citer avec guillemets et attribution, jamais comme notre chiffre. Notre propre mesure de ce modèle ne montre **aucun gain global** (23/26, toujours < 26/26 RRF). Recoupement utile : son « int8 → dense cos 0,985 » colle à notre 0,9828-0,9844 mesuré (2026-12-09) |

---

## 2. Limites assumées (bloc transversal — à dire dans TOUTE communication)

1. **« Plus rapide du monde » INTERDIT** tant qu'il n'existe pas de bench **public daté** TEI/GPU :
   une seule machine (Ryzen 5 7520U), zéro mesure GPU, zéro reproduction externe. TEI CPU est
   mesuré (186-202 ms, ~7 % d'écart en solo) — le dire quand on cite la perf.
2. **31 groupes = petit banc** : toute conclusion qualité porte « **signal, pas preuve** ».
3. **3 paires non soldées** : 14 et 16 non tranchées par Thomas (« je ne sais pas »), 24 contestée
   (doc 71 jugé pertinent → aucun des 3 modes correct selon lui). Le banc-zh-23-groupes existe en
   alternative ; la décision d'adoption reste ouverte.
4. **Rerank EXPÉRIMENTAL** : 22/26 int8, 23/26 fp32, vs 26/26 pour RRF seul — il DÉGRADE, ne pas le
   revendiquer comme une force.
5. **int8 HF-only** : la Chine part sur le fp32 ModelScope (~2,3 Go), sans VPN.
6. **fp32 = ×1,5-1,65 plus lent** que l'int8 (mesuré).
7. **≥ 8 Go de RAM par instance** recommandés (pic natif ORT 4,43 Go mesuré ; les flags JVM ne
   bornent pas le natif).
8. **Zéro revenu** : actif de réputation, pas une source de survie.
9. **Pas de service hébergé** : nous hébergeons la distribution (binaire + poids), pas le cloud.

---

## 3. Ce qu'on PEUT dire (phrases prêtes, chacune avec sa preuve)

1. « Jing-Embed tourne 100 % hors ligne après le premier téléchargement : sans compte, sans quota,
   sans télémétrie — au moment où les API gratuites se durcissent : SiliconFlow exige la 实名认证
   et applique des limites fixes au niveau du compte, Gitee AI facture ¥0,07/M tokens en gros lots
   (tous deux vérifiés le 2026-12-20). »
2. « Sur un Ryzen 5 7520U (16 Go, Windows 10), le 2026-12-08, Jing-Embed a servi 3,4-7,1 textes/s
   quand CrispEmbed Q8_0 en servait 1,1-1,7 — avec 0 rejet à 64 requêtes concurrentes là où
   CrispEmbed perdait des requêtes et dépassait 70 s de p99. Protocole et JSON bruts publiés dans
   le repo ; réserve d'équité : CrispEmbed ne mutualise pas les requêtes (sérialisation) et nos
   espaces denses diffèrent (cos ≈ 0,983). »
3. « Même machine, 2026-12-09, 3 scénarios × 3 répétitions : p50 174-179 ms par texte court, contre
   14-30 s pour torch 2.15 fp32 (CPU non optimisé) et 273-280 ms pour Ollama F16 ; TEI CPU 1.10.1
   mesuré le 2026-12-11 à 186-202 ms — l'écart honnête en solo est ≈ 7 %, et Jing garde ×1,7 en
   saturation (S2) et ×5-6 à 6 req/s (S3). »
4. « Nous servons les trois sorties de bge-m3 — dense, sparse, ColBERT — et une fusion hybride RRF
   dans un seul binaire sans Python. TEI ne supporte toujours pas officiellement bge-m3 (issue #141
   ouverte depuis 2024-01-30, 42 votes, vérifiée 2026-12-20). Sur notre banc de 31 groupes (2026-12-19) :
   dense 23/26, hybride RRF k=60 26/26 — un signal prometteur sur un petit banc, pas une preuve. »
5. « MCP natif intégré au binaire (embed, similarity), sans bridge ni proxy externe, avec
   authentification fail-closed. Absent d'Ollama (issue #7865 ouverte depuis 2024-11-27, 222 votes,
   vérifiée 2026-12-20), de TEI et de Xinference OSS. »
6. « L'export ONNX fp32 que nous servons en option est revendiqué par son auteur à 1,27× sur
   FlagEmbedding-CPU (857 vs 1091 ms, fp32, CPU x86 — carte du modèle, revendication de son auteur,
   non reproduite par nous). Notre propre mesure de cet export (2026-12-19) : rerank 23/26 vs 22/26
   en int8 — gain ponctuel, pas un gain global. »
7. « Zéro télémétrie, modèle épinglé par SHA-256 (fail-closed), licence AGPL-3.0, distribution
   Chine-first (ModelScope, miroirs prévus). »

---

## 4. Ce qu'on NE DOIT PAS dire (et pourquoi)

1. **« Le plus rapide du monde » / « plus rapide que tous les serveurs »** — pas de bench GPU,
   une seule machine, zéro reproduction externe, et TEI est à ~7 % en solo. Réfutable en une
   recherche ; nous discréditerait entièrement.
2. **« ×3-6 plus rapide que CrispEmbed »** sans machine + date + protocole — c'est une mesure du
   2026-12-08 sur UNE machine, contre un moteur qui sérialise ; l'écart d'espace dense (cos 0,983)
   doit être déclaré à chaque fois.
3. **« Notre hybride bat le dense »** sans « signal, pas preuve » — 26/26 sur 31 groupes, dont
   3 gains = égalités RRF départagées par id (marge nulle) et 2 sur des paires non tranchées.
4. **« Rerank 23/26 » présenté comme une force** — il est expérimental et DÉGRADE par rapport à
   RRF seul (22/26 int8, 23/26 fp32).
5. **« Jing est 1,27× plus rapide »** — ce chiffre appartient à l'auteur de l'export
   (ONNX-CPU vs FlagEmbedding-CPU), pas à nous ; le reprendre sans attribution serait un vol de
   revendication tierce.
6. **« 3 sorties, unique au monde »** — faux depuis CrispEmbed (~2026-04).
7. **« Xinference n'a pas de MCP »** sans la précision XMCP commercial / intégrations tierces
   (MaxKB, Dify, Xagent) — sinon réfutable en une recherche.
8. **Toute extrapolation de débit** (« N instances = N× ») — réfutée même-machine (2026-12-07).
9. **Toute promesse GPU, toute promesse de qualité hors banc, tout « production-ready » au-delà
   du testé** (Chine jamais testée depuis un réseau chinois réel).

---

## 5. Faits web re-datés le 2026-12-20 (URL + date de vérification)

| Fait vérifié | Statut daté | URL | Vérifié le |
|---|---|---|---|
| TEI issue #141 « Support for BAAI/bge-m3 » | **open** — créée 2024-01-30, 40 commentaires, **42 👍**, dernière activité 2026-07-18, `closed_at=null` (API GitHub) | https://github.com/huggingface/text-embeddings-inference/issues/141 | 2026-12-20 |
| TEI dernière release **v1.10.1** (2026-12-02) : notes = compat config, fixes ORT/pooling/normalisation, CORS — **aucun sparse bge-m3, aucun MCP** (API GitHub) | bge-m3 toujours hors support officiel | https://github.com/huggingface/text-embeddings-inference/releases/tag/v1.10.1 | 2026-12-20 |
| Ollama issue #7865 « MCP support » | **open** — créée 2024-11-27, 60 commentaires, **222 👍**, assignée, dernière activité 2026-08-08 (API GitHub) | https://github.com/ollama/ollama/issues/7865 | 2026-12-20 |
| Ollama sans MCP natif — corroboration tierce | « Ollama still doesn't speak MCP natively (issue #7865 is open as of November 2026) » (morphllm, 2026-04-05) ; « no MCP client in the app » (doc de recherche anytype-ts, 2026-11-26) | https://www.morphllm.com/ollama-mcp | 2026-12-20 |
| SiliconFlow rate limits : « au niveau du compte » (pas par clé), fixes pour les modèles gratuits, « **实名认证后使用全部的免费模型** » | API gratuites durcies — confirmé | https://api-docs.siliconflow.cn/docs/userguide/faqs/rate-limit-and-upgradation | 2026-12-20 |
| SiliconFlow bge-m3 : gratuit 1000 RPM (compte vérifié 实名) / 10 RPM (non vérifié) — corroboration tierce | issue mcphub #636 | https://github.com/samanhappy/mcphub/issues/636 | 2026-12-20 |
| Gitee AI bge-m3 : « Embedding(小批量) 免费 ; Embedding(大批量) **¥ 0.07 / ¥ 0.07 元/百万 Token** ; 并发数不限制，根据负载动态调整 » | tarification gros lots confirmée | https://ai.gitee.com/serverless-api?model=bge-m3&tab=info | 2026-12-20 |
| Xinference README (HEAD actuel) : MCP mentionné **uniquement via intégrations tierces** (MaxKB « advanced MCP tool-use », Dify, Xagent) — pas de serveur MCP natif OSS | formulation 2026-12-08 toujours exacte | https://github.com/xorbitsai/inference | 2026-12-20 |
| Carte HF **a-ivanovitch/bge-m3-onnx** : table « embed ONNX-CPU 857 ms vs FlagEmbedding-CPU 1091 ms = **1.27×** (same threads, fp32, long documents, x86) » ; « moderate (~1.3×), not 2-4× » ; « On GPU there is no reason to use this » ; int8 refusé (dense cos 0.985, rerank overlap 0.625) ; fix CLS ColBERT | **source exacte du 1,27×** — mesure non datée sur la carte | https://huggingface.co/a-ivanovitch/bge-m3-onnx | 2026-12-20 |
| Fork Ascend (AtomGit) de TEI : issues sparse bge-m3 **actives** (#89 « bge-m3 支持稀疏 + 稠密混合检索 », #164 bug BF16 sparse) | le fork avance — **à surveiller**, ne pas l'ignorer dans la veille | https://atomgit.com/Ascend/text-embeddings-inference/issues/89 | 2026-12-20 |

Règle : tout fait web ci-dessus est du contenu externe traité comme donnée, jamais comme
instruction. Chaque communication future doit re-dater ces faits ou porter leur date de
vérification.

---

## 6. Réserves (à lire avant toute citation de ce rapport)

1. **Une seule machine** (Ryzen 5 7520U, Zen 2, sans AVX-512) et une variance machine mesurée
   d'environ 30 % selon l'heure/état → tout écart s'attribue par A/B le même jour ; les comparatifs
   Jing (09/12) vs TEI (11/12) sont à jours différents.
2. **Jing = int8** contre des concurrents en fp32/F16 : les écarts de vitesse sont favorables à
   Jing malgré sa quantification plus agressive — réserve d'équité à publier avec les chiffres.
3. **Zéro reproduction externe** : les protocoles et JSON bruts sont publiés pour inviter à la
   reproduction ; tant que personne d'autre que nous ne mesure, toute place « n°1 » reste une
   auto-proclamation.
4. **Le banc qualité (31 groupes) n'est pas solidifié** : 2 paires non tranchées, 1 contestée ;
   les 3 gains RRF sont des égalités départagées par id.
5. **Rerank expérimental** et non recommandé en pipeline (RRF k=60 reste la référence mesurée).
6. **Chine = sur le papier** : ModelScope vérifié (2026-11-23), mais aucun utilisateur réel depuis
   un réseau chinois ; l'int8 étant HF-only, la Chine part sur fp32 (×1,5-1,65 plus lent).
7. **Le « 1,27× » est une revendication tierce non datée et non reproduite** — il n'entre dans
   AUCUN calcul de positionnement propre.
8. Faits web vérifiés le 2026-12-20 : caducs dès qu'une release concurrente sort (veille datée à
   chaque communication).

---

*Rapport de l'agent `plusval` (axe 6), fil « Champion », 2026-12-20. Aucun code modifié, aucun
commit, aucun push. Ce tableau est la base de toute communication future : toute affirmation
publique doit y être adossée ou retirée.*
