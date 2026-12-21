# 10 — Tableau « plus-value × preuve × limite » (LA base de toute communication future)

> Consolidé par le lead le 2026-12-21 à partir de [06-axe-plus-value.md](06-axe-plus-value.md)
> (agent plusval) et contre-vérifié. Toute affirmation publique doit être adossée à ce
> tableau **ou retirée**. Chaque preuve porte date + machine + source ; les faits web portent
> leur date de vérification (2026-12-20) — leurs URLs vivent dans
> [06-axe-plus-value.md](06-axe-plus-value.md) §5 et [07-veille-2026-12-20.md](07-veille-2026-12-20.md).

| # | Plus-value | Preuve datée | Limite honnête |
|---|---|---|---|
| 1 | **Offline / privé / sans quota** — zéro compte, zéro télémétrie, les textes ne quittent pas la machine, aucun quota à épuiser | Durcissement des API gratuites vérifié 2026-12-07 et re-vérifié 2026-12-20 : SiliconFlow = 实名认证 + rate limits fixes au niveau du compte + 限流 dynamique ; Gitee AI = ¥0,07/M tokens en gros lots ; OpenRouter a retiré son modèle gratuit d'embeddings le 2026-11-13 | « Local » est **égalé** par Ollama/TEI/Xinference → argument n°3, pas n°1 (STRATEGIE). Ne vaut que pour des données à protéger |
| 2 | **×3-6 vs CrispEmbed Q8_0** (même machine, mêmes textes, même protocole) | 2026-12-08, Ryzen 5 7520U : Jing 3,4-7,1 t/s vs Crisp 1,1-1,7 t/s ; p99 9,1 s vs > 70 s + ~15 requêtes perdues à 64 conc (0 rejet chez nous). Rapport + JSON bruts publics | Une seule machine ; Crisp **sérialise** (pas de batching) ; espaces denses différents (cos ≈ 0,98 — le dire) ; Crisp n'a ni MCP ni auth |
| 3 | **174-179 ms vs torch 14-30 s** (S1) — n°1 des moteurs mesurés sur 3 scénarios | 2026-12-09, 3 scénarios × 3 reps, 0 rejet : S1 173,8-178,9 ms vs Ollama 273-280, fastembed 383-901, torch 14-30 s ; S2 7,4-7,9 t/s ; S3 pire 1 170 ms. TEI mesuré 2026-12-11 : 186-202 ms (~7 % d'écart solo, S2 ×1,7, S3 ×5-6) | torch CPU non optimisé ; une machine ; jours différents ; Jing = int8 vs concurrents fp32/F16. Toujours citer date + machine + protocole + l'écart TEI |
| 4 | **3 têtes bge-m3 + hybride RRF sans Python** — un binaire fait ce que TEI/Ollama ne font pas | Trou structurel TEI : issue #141 ouverte depuis 2024-01-30 (42 👍, état open vérifié 2026-12-20) ; notre RRF k=60 = 26/26 vs dense 23/26 (2026-12-19) | CrispEmbed sert déjà les 3 sorties (mais 0 MCP/0 auth) ; Vespa hybride en Python/lourd ; 26/26 = **signal, pas preuve** (31 groupes) ; les 3 gains = égalités RRF départagées par id ; fork Ascend à surveiller |
| 5 | **MCP natif** intégré au binaire (5 outils, auth fail-closed) | Absent d'Ollama (issue #7865 ouverte, 222 👍), de TEI et de Xinference OSS — vérifié 2026-12-20 ; chez nous : testé (dont DNS-rebinding 403, mcpSansJeton401) | Protocole jeune ; support client tiers à valider par mesure (mcpproxy-go — porte vectorielle refermée le 24/11, à re-démontrer) ; douve copiable en quelques semaines |
| 6 | **1,27× vs FlagEmbedding-CPU — revendication du TIERS a-ivanovitch/bge-m3-onnx, PAS la nôtre** | Carte HF lue 2026-12-20 : ONNX-CPU 857 ms vs FlagEmbedding-CPU 1091 ms (mêmes threads, fp32, docs longs, x86) — « moderate (~1.3×), not 2-4× » ; **non datée, non reproduite par nous**. Ce que NOUS avons mesuré avec cet export (2026-12-19) : rerank 23/26 vs 22/26 int8 | À citer uniquement avec attribution et réserves ; notre mesure ne montre **aucun gain global** (23/26 < 26/26 RRF). Son « int8 → dense cos 0,985 » recoupe notre 0,9828-0,9844 (2026-12-09) |

## Limites assumées transversales (à dire dans TOUTE communication)

1. **« Plus rapide du monde » INTERDIT** tant qu'aucun bench public daté TEI/GPU n'existe : une
   machine, zéro GPU mesuré, zéro reproduction externe, TEI à ~7 % en solo.
2. **31 groupes = petit banc** : « signal, pas preuve » ; 3 paires non soldées (14/16 non
   tranchées, 24 contestée) ; les 3 gains RRF sont des égalités départagées par id.
3. **Rerank EXPÉRIMENTAL** : 22/26 int8, 23/26 fp32, vs 26/26 RRF — il dégrade, jamais le
   présenter comme une force.
4. **int8 HF-only** : la Chine part sur le fp32 ModelScope (~2,3 Go, ×1,5-1,65 plus lent) ;
   chemin prouvé localement 2026-12-12, jamais depuis un réseau chinois.
5. **≥ 8 Go RAM par instance** ; **zéro revenu** (actif de réputation) ; **pas de service
   hébergé** (nous hébergeons la distribution, pas le cloud).

## Ce qu'on PEUT dire (phrases prêtes, chacune adossée au tableau)

1. « Jing-Embed tourne 100 % hors ligne après le premier téléchargement — sans compte, sans
   quota, sans télémétrie — au moment où les API gratuites se durcissent (SiliconFlow 实名认证
   + limites fixes, Gitee AI payant au volume, retrait d'un modèle gratuit chez OpenRouter le
   2026-11-13 — vérifiés 2026-12-20). »
2. « Sur un Ryzen 5 7520U (16 Go), le 2026-12-08, Jing-Embed a servi 3,4-7,1 textes/s quand
   CrispEmbed Q8_0 en servait 1,1-1,7 — 0 rejet à 64 concurrents là où CrispEmbed perdait des
   requêtes et dépassait 70 s de p99. Protocole et JSON bruts publiés ; réserves d'équité dites. »
3. « Même machine, 2026-12-09 : p50 174-179 ms par texte court, contre 14-30 s pour torch CPU
   et 273-280 ms pour Ollama ; TEI CPU mesuré à 186-202 ms — l'écart honnête en solo est ≈ 7 %,
   et Jing garde ×1,7 en saturation (S2) et ×5-6 à 6 req/s (S3). »
4. « Nous servons les trois sorties de bge-m3 et une fusion hybride RRF dans un seul binaire
   sans Python. TEI ne supporte toujours pas bge-m3 officiellement (issue #141 ouverte depuis
   2024-01-30). Sur notre banc de 31 groupes (2026-12-19) : dense 23/26, RRF k=60 26/26 — un
   signal prometteur sur un petit banc, pas une preuve. »
5. « MCP natif intégré au binaire, authentification fail-closed. Absent d'Ollama (#7865 ouverte),
   de TEI et de Xinference OSS (vérifié 2026-12-20). »
6. « Zéro télémétrie, modèle épinglé par SHA-256 (fail-closed), AGPL-3.0, distribution
   Chine-first (ModelScope prouvé 2026-12-12, miroirs prévus). »

## Ce qu'on NE DOIT PAS dire (et pourquoi)

1. « Le plus rapide du monde » — pas de bench GPU/public daté ; réfutable en une recherche.
2. « ×3-6 plus rapide que CrispEmbed » sans machine + date + protocole + réserves.
3. « Notre hybride bat le dense » sans « signal, pas preuve » et sans la réserve des égalités.
4. « Rerank 23/26 » présenté comme une force — il est expérimental et dégrade.
5. « Jing est 1,27× plus rapide » — chiffre TIERCE non daté, jamais comme le nôtre.
6. « 3 sorties, unique au monde » — faux depuis CrispEmbed.
7. « Xinference n'a pas de MCP » sans la précision XMCP commercial / intégrations tierces
   (MaxKB, Dify, Xagent) — sinon réfutable en une recherche.
8. Toute extrapolation de débit (« N instances = N× ») — réfutée même-machine (2026-12-07).
9. Toute promesse GPU, toute promesse de qualité hors banc, tout « production-ready » au-delà
   du testé (Chine jamais testée depuis un réseau chinois réel ; E6 drain non exécuté).

*Tableau consolidé le 2026-12-21 par le lead — base unique de toute communication future ;
toute affirmation publique doit y être adossée ou retirée.*
