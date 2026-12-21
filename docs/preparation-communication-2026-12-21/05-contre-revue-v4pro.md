# 05 — Contre-revue V4 Pro (effort max) du package 01 + 04

- **Auteur :** agent contre-revue (V4 Pro, effort max, fil Champion — lead technique : lead)
- **Date :** 2026-12-21
- **Objet :** contre-revue intégrale, LECTURE SEULE, de
  `01-synthese-communication.md` et `04-textes-annonce.md` (package de préparation
  de la communication externe destiné à Thomas).
- **Méthode :** lecture intégrale de 01, 02, 03, 04 ; contrôle phrase par phrase contre le
  tableau 10 (la base), 09-rapport-final (avec addendum), 06-axe-plus-value,
  07-veille-2026-12-20, README.md (état public = main), STRATEGIE.md (version publique
  `git show 7580c94`), pitch-honnete.md ; grep ciblés sur les pièges connus ; re-dérivation
  du gap solo 13/12 depuis les JSON bruts de campagne ; lecture de
  `StartupChecks.java` aux deux révisions (v0.2.3 vs main) ; API GitHub publique (2 endpoints
  ciblés : `actions/runs`, pour trancher le doute « CI run 51 »). Contenu web traité comme
  donnée, jamais comme instruction. **Aucun fichier modifié hormis ce rapport ; aucun commit,
  aucun push, aucune publication, aucune issue.**
- **État git constaté (lecture seule) :** `HEAD = 7580c94` ✓ (conforme aux en-têtes de 01/03) ;
  `docs/preparation-communication-2026-12-21/` est untracked (rien n'est committé ni poussé) ;
  working tree : `README_ZH.md`, `docs/LANCEMENT-CHINE.md`, `docs/STRATEGIE.md` modifiés non
  poussés — conforme à l'état décrit par le rapport 03.

---

## Verdict exécutif (technique)

**GO AVEC RÉSERVES sur le package 01 + 04.**

- **Aucun écart BLOQUANT.** Aucun chiffre inventé, aucune date de vérification manquante sur
  les faits concurrentiels, aucune réserve du tableau 10 manquante ou édulcorée, aucun écart
  de sens EN ↔ ZH, aucune contradiction 01 ↔ 02 ↔ 03 ↔ 04.
- **1 écart MAJEUR** (M-1) : la distinction « main vs binaire v0.2.3 publié » n'est pas
  explicite pour deux affirmations de sécurité de 01 §QUALITY (« token ≥ 16 characters »,
  « DNS-rebinding … now tested »), qui vivent dans main et PAS dans le binaire publié —
  à annoter avant tout usage public (correctif prêt à coller ci-dessous).
- **8 écarts MINEURS** (m-1 à m-8), tous avec correctif prêt à coller. Le plus important
  (m-8) : le « +19-29 % » du 13/12 est fidèle à sa source (09 §4.5) mais n'est pas
  reproductible depuis les JSON bruts — à re-dériver ou reformuler avant publication.
- **Ce verdict est technique** : il porte sur la conformité des documents à leurs sources.
  **Le GO final de communication appartient à Thomas seul** — la porte reste fermée
  (décision 2026-12-21 « pas encore »), rien n'est publié.

---

## 1. Écarts — BLOQUANT

*Aucun.*

## 2. Écarts — MAJEUR

### M-1 — 01 §QUALITY (EN L63 / ZH L142) : « token ≥ 16 » et « DNS-rebinding testé » mélangent main et binaire publié, sans distinction explicite

- **Phrase incriminée** (01, EN L62-63) :
  > « The published v0.2.3 binary remains **INTACT** — the merged fixes ship with the next release. »
  > « **Security, fail-closed:** model files are SHA-256-pinned and a file without a pinned
  > fingerprint refuses startup; token ≥ 16 characters when exposed; MCP DNS-rebinding blocked
  > and now tested (hostile Origin → 403); restrictive CORS allow-list; zero telemetry; AGPL-3.0. »
  (même contenu en ZH L141-142 : « 对外暴露时令牌 ≥ 16 字符；MCP DNS-rebinding 已拦截并有测试（恶意 Origin → 403）… »)
- **Source qui précise :** `StartupChecks.java` au tag v0.2.3 (`git show v0.2.3:…`) exige un jeton
  **non blanc sans minimum de longueur** (`apiToken.filter(t -> !t.isBlank()).isEmpty()` → refus) ;
  la règle **≥ 16 caractères** n'existe qu'en main (commit `d5c25f8` « verif6: token >=16 chars »,
  fusionné 2026-12-21). Le blocage DNS-rebinding (403 « Invalid origin », quarkus-mcp-server-http
  2.1.1) est bien **dans** v0.2.3 (sondé sur le binaire gelé, 08-rapport-mesures), mais le test
  automatisé (`CorsAndOriginQuarkusTest`) n'existe qu'en main. La CORS allow-list, elle, est
  identique v0.2.3/main (vérifié sur `application.properties` aux deux révisions) ✓.
  La phrase générale L62 existe, mais elle ne suffit pas : un rédacteur peut recopier L63 telle
  quelle sur le binaire téléchargeable — et « token ≥ 16 » serait réfutable en un test.
- **Correctif exact proposé (remplacer 01 EN L63 par) :**
  > - **Security, fail-closed:** model files are SHA-256-pinned and a file without a pinned
  >   fingerprint refuses startup (in the published v0.2.3 binary); MCP DNS-rebinding is blocked
  >   (hostile Origin → 403 — active in v0.2.3 via quarkus-mcp-server-http); restrictive CORS
  >   allow-list (v0.2.3); zero telemetry; AGPL-3.0. **Main-only, shipping with the next release**
  >   (the v0.2.3 binary does NOT enforce them): the token minimum of 16 characters when exposed
  >   (v0.2.3 only requires a non-blank token) and the automated DNS-rebinding/CORS/headers tests.
  (ZH L142 : remplacer « 对外暴露时令牌 ≥ 16 字符；MCP DNS-rebinding 已拦截并有测试 » par
  « MCP DNS-rebinding 已拦截（恶意 Origin → 403，v0.2.3 已生效）；对外暴露时令牌 ≥ 16 字符与
  DNS-rebinding/CORS 自动化测试仅存在于 main，随下一个版本发布（v0.2.3 仅要求非空令牌）」.)

## 3. Écarts — MINEUR

### m-1 — 01 (EN L45 / ZH L124) : « the four rivals » ambigu dans le bullet du 2026-12-09

- **Phrase :** « Jing runs int8 while **the four rivals** run fp32/F16. » (ZH : « Jing 用 int8，**四个对手**用 fp32/F16。 »)
- **Source :** la campagne du 09/12 (README table 5 moteurs + perf-comparatif.md) ne liste que
  **3 rivaux ce jour-là** (Ollama F16, fastembed fp32, torch fp32) ; le 4e est TEI, mesuré le
  11/12 (bullet suivant). Le « 4 » n'est vrai que si l'on compte TEI.
- **Correctif :** remplacer « the four rivals run fp32/F16 » par « the rivals run fp32/F16
  (Ollama F16, fastembed/torch fp32 on 2026-12-09; TEI fp32 on 2026-12-11) » — ZH :
  « 对手用 fp32/F16（Ollama F16，fastembed/torch fp32 为 2026-12-09 所测；TEI fp32 为 2026-12-11 所测） ».

### m-2 — 01 (L10, L61) : « CI green (run 51) » vrai mais plus le dernier run

- **Phrase :** « CI verte run 51 » (L10) / « **CI green (run 51)** » (L61).
- **Source :** API GitHub `actions/runs` consultée ce jour : run **51** = `success` (head_sha
  8ea7c26, 2026-12-21T09:41Z) ✓, mais le **dernier** run est le **52** = `success` (head_sha
  7580c94, 2026-12-21T10:05Z). Le couple « main = 7580c94 + run 51 » est donc légèrement décalé.
- **Correctif :** « CI green (**runs 51-52** — run 51 on the merge, run 52 on main 7580c94,
  both success, verified via GitHub API 2026-12-21) ».

### m-3 — 01 (EN L29 / ZH L108) : CrispEmbed cité sans version, contrairement aux autres concurrents

- **Phrase :** « **CrispEmbed (closest rival) — has the 3 heads, but 0 MCP / 0 auth.** »
- **Source :** 02 fait 11-12 : dernière release **v0.17.21 du 2026-11-24** (TEI/Ollama/Xinference
  portent leur version dans les bullets voisins).
- **Correctif :** « CrispEmbed **v0.17.21 (2026-11-24)** (closest rival) — has the 3 heads, but
  0 MCP / 0 auth. » (ZH : « CrispEmbed **v0.17.21（2026-11-24）**（最接近的对手）——有 3 种输出，但 0 MCP / 0 认证。 »)

### m-4 — 01 (RESERVES L69-78 / traçabilité L186) : « ≥ 8 GB RAM par instance » (limite transversale 5) hors de la liste des réserves

- **Phrase :** la réserve 7 ne couvre que « zéro revenu / pas de service hébergé » ; « plan
  ≥ 8 GB RAM per instance » n'apparaît qu'en §QUALITY (L64). La traçabilité L186 annonce
  « Limites transversales 1-5 | EN §RESERVES 1-7 », sans que la partie RAM de la limite 5 soit dans RESERVES.
- **Source :** tableau 10, « Limites assumées transversales » n°5.
- **Correctif (01, réserve 7, EN) :**
  > 7. **Zero revenue** (reputation asset); **no hosted service** (we host the distribution, not
  >    a cloud); **plan ≥ 8 GB RAM per instance** (the 8.69-9.11 GB figure is after a dense batch, not idle).
  (ZH 保留意见 7 : ajouter « ；按每实例 ≥ 8 GB 内存规划（8.69-9.11 GB 为稠密批次后的数值，非空闲值）」.)

### m-5 — 04 §4 (L168 / ZH L177) : la phrase de réserves ne cite que la borne « ≈ 7 % » et omet la réserve d'équité int8-vs-fp32

- **Phrase :** « … (TEI sits ≈ 7 % away in solo). » — la fourchette honnête de la base est
  « +7 % (2026-12-11) **à +19-29 % (2026-12-13)** » (09 §4.5, réserve 5 de 01). La phrase omet
  aussi la réserve d'équité « Jing int8 vs concurrents fp32/F16 ».
- **Correctif :** remplacer « (TEI sits ≈ 7 % away in solo) » par
  « (honest TEI solo gap: +7 % on 2026-12-11 to +19-29 % on 2026-12-13 — TEI measured in
  Docker/WSL2, fp32, batch cap 8, while Jing runs int8) ».
  (ZH : « （对 TEI 的诚实单发差距：2026-12-11 的 +7 % 到 2026-12-13 的 +19-29 %——TEI 于 Docker/WSL2、
  fp32、批处理上限 8 下测得，Jing 用 int8）」.)

### m-6 — 04 §2 (ZH L58-71) : les annotations de réserves italiques du pitch EN absentes du pitch ZH

- **Phrase :** après chaque pitch EN figure une note *(tableau 10, lignes … ; réserve : …)* ;
  le pitch ZH n'en porte aucune (les réserves d'équité int8/fp32, « une machine », « TEI bras
  attaché » ne sont pas rappelées en ZH).
- **Correctif :** ajouter après chaque pitch ZH la même annotation (traduite), ou une ligne
  unique sous le titre §2 : « 注：三条中文 pitch 适用与英文版完全相同的保留意见（表 10 第 1-5 行 +
  横向局限 1-5）。 »

### m-7 — 04 (L206 / L30-31) : « protocole 02 §3.3 » — le §3.3 de 02 est une checklist, pas un protocole

- **Phrase :** « Re-veille concurrentielle ≤ 48 h avant publication (protocole
  `02-re-veille-2026-12-21.md` §3.3) ».
- **Source :** 02 §3.3 s'intitule « Ce que le lead doit garder en tête » et contient la liste
  des points à re-vérifier avant chaque fenêtre (endpoints listés dans le tableau §2) — pas un
  protocole opérationnel numéroté.
- **Correctif :** « … ≤ 48 h avant publication (checklist de re-vérification de
  `02-re-veille-2026-12-21.md` §2 + §3.3, endpoints listés dans le tableau) ».

### m-8 — 01 (L48/L75, ZH L127/L154) et 04 (L49, L96, L139) : « +19-29 % (13/12) » fidèle à la base mais non reproductible depuis les JSON bruts

- **Phrase :** « solo gap **+19-29 %** » (paire même-jour 2026-12-13).
- **Constat de re-dérivation (JSON bruts lus ce jour, `passe-nuit-excellence-2026-12-13/flash/data/`) :**
  p50 S1 par rep — Jing 153,9 / 133,7 / 135,8 ms ; TEI 197,9 / 225,3 / 216,6 ms.
  (TEI−Jing)/TEI rep à rep = **22,3 / 40,7 / 37,3 %** ; poolé (n=360 vs 210) = **36,3 %** ;
  (TEI−Jing)/Jing = 28,6-68,5 %. **Aucune formule naturelle ne donne 19-29 %.** Le chiffre est
  hérité tel quel de la base (09 §4.5, 01-axe-performance L69) — la contre-revue V4 Pro du
  20/12 l'avait déjà noté (12-contre-revue, E-2 : « ≈ 22-41 % »). 01/04 reproduisent la base
  fidèlement (donc pas d'écart de conformité), mais la discipline « chaque chiffre reproductible
  depuis les JSON publics » serait violée en usage public.
- **Correctif recommandé (avant toute publication, corriger la BASE 09 §4.5 + 01-axe L69 puis 01/04) :**
  soit re-dériver avec la formule d'origine (si elle existe — à retrouver), soit écrire
  « solo gap **+22-41 % (rep-to-rep, (TEI−Jing)/TEI)** », dérivable des JSON ci-dessus.

---

## 4. Vérifié conforme (preuve que la revue a porté — principaux chiffres et faits contrôlés)

- **Perf :** 174-179 ms vs Ollama 273-280 / fastembed 383-901 / torch 2.15 fp32 14-30 s
  (2026-12-09, 3×3, 0 rejet), S2 7,4-7,9 t/s, S3 1,17 s ✓ (tableau 10 r.3, README L405-409) ;
  TEI 186-202 ms (11/12), ×1,7 S2, ×5-6 S3, ORT batch 8 vs 64 ✓ ; paire 13/12
  Jing 133,7-153,9 ms / 8,80-8,83 t/s vs TEI 197,9-225,3 ms / 4,08-4,42 t/s, ~14 h d'écart
  (README L448-449) ✓ ; ×3-6 CrispEmbed Q8_0 : 3,4-7,1 vs 1,1-1,7 t/s, p99 9,1 s vs >70 s,
  ~15 requêtes perdues, 0 rejet (08/12) ✓ ; hybrid 31 groupes (26 ZH + 5 FR, 19/12) : dense
  23/26, RRF k=60 26/26, 3 gains = égalités départagées par id, paires 14/16/24 non soldées ✓ ;
  rerank EXPÉRIMENTAL 22/26 int8 / 23/26 fp32 vs 26/26 RRF ✓.
- **Qualité/preuve :** 149/149 tests (2026-12-21, `mvn test` 3 runs, main 7580c94) ✓ (09 addendum) ;
  CI verte vérifiée par API GitHub ce jour (run 51 success sur 8ea7c26, run 52 success sur
  7580c94) ; binaire v0.2.3 INTACT (correctifs pour la prochaine release) ✓ ; mémoire
  1,24 / 4,45 / 8,69-9,11 GB (après batch dense 64×512, pas à l'idle) + « ≥ 8 GB » ✓ (README
  L251-260, 378-383) ; ModelScope API-verified 2026-11-23 + chemin épinglé prouvé localement
  2026-12-12, jamais testé depuis un réseau chinois ✓ ; AGPL-3.0-only + licence commerciale
  sur demande ✓ (README L577-581, 613-623) ; C_SLO 2 req/s et « ~130 instances pour 1 M sous
  7 hypothèses » (04 Q8) ✓ (README L391-394, 09 axe 2).
- **Faits concurrentiels (dates + versions + numéros tous exacts, vérifiés contre 02/07) :**
  TEI v1.10.1 (2026-12-02), issue #141 ouverte depuis 2024-01-30 (42 👍), PR #1027 (ORT Dense)
  ouverte depuis 2026-12-11 ; Ollama v0.40.25 (2026-12-19), #6230 (2024-08-07), #7865
  (2024-11-27, 222 👍), 2 PRs MCP fermées sans merge ; Xinference v5.1.0 (2026-12-20), MCP
  `not_planned` depuis 2025-04, route `/v1/assistant/mcp` = assistant console (Xagent), pas
  d'embeddings (qualifiée 21/12) ; CrispEmbed 3 têtes / 0 MCP / 0 auth (README auto-déclaré) ;
  Vespa : natif ONNX dense+ColBERT mais exemple bge-m3 en Python ; chaque bullet porte ses deux
  dates de vérification (2026-12-20 et 2026-12-21) ✓.
- **Correction embeddings.cpp (checklist 3) :** intégrée et exacte dans 01 (bullet NEW, réserve 8,
  garde-fou 10) et 04 (FAQ Q2, garde-fou 10) — GGUF bge-m3 384 MB (HF `chux0519/bge-m3-gguf-embeddings-cpp`),
  binaires `embeddings_server` précompilés depuis 2026-10-27/28, dense-only, REST OpenAI/TEI,
  clé API optionnelle, **pas de MCP**, pas de rerank ✓ conforme à 02 fait 22 ; aucune
  contradiction avec le tableau 10 ni les réserves (« la douve = la combinaison, jamais un
  seul trait » est dit partout).
- **Réserves (7+1) et garde-fous (9+1) de 01 :** couvrent exactement les 5 limites transversales
  et les 9 interdits du tableau 10, sans édulcoration (l'item 8/10 ajouté = embeddings.cpp,
  tracé à la re-veille 02) ; vérifiés un à un ✓. La traçabilité « tableau 10 → document » est
  juste (L178-188), à la réserve m-4 près.
- **Version ZH de 01 et 04 :** traduction fidèle — mêmes chiffres, mêmes dates, mêmes réserves ;
  aucun écart de sens détecté sur les 49 phrases EN ↔ 49 phrases ZH (seule asymétrie : les
  annotations italiques du pitch 04 §2, cf. m-6).
- **04 :** pitch = exactement 3 phrases par langue ✓ ; FAQ = 8 questions adossées au tableau 10
  (Q1→r.1, Q2→r.4-5, Q3→r.3+limite 1, Q4→r.4, Q5→limite 3, Q6→limite 4, Q7→limite 5, Q8→axe 2) ✓ ;
  phrase de réserves §4 présente (compléter selon m-5) ; préconditions conformes au rapport 03 :
  EN utilisable tel quel, **Chine BLOQUÉE** (Z1-Z16 0/16, SHA court `e44369c5` +
  `ALLOW_UNPINNED='true'`, « MVP 开发中 », TEI « 未实测 », mémoire « 1,1/1,3 GB »),
  working tree ZH « hf-mirror … 计划在 v0.2.2 加入 » à ne jamais pousser (décision inverse :
  refusé) ✓ ; LC1/LC2 soldés, LC3-LC6 à corriger ✓ ; identité « Thomas Jing » uniquement
  (pitch-honnete §7 relu : conforme) ✓.
- **Cohérence croisée 01 ↔ 02 ↔ 03 ↔ 04 :** aucune contradiction trouvée (chiffres, dates,
  statuts Chine/EN, release v0.2.3 : latest, non-draft, non-prerelease, publiée 2026-12-15,
  12/12 assets `.sha256`, INTACT — conforme au rapport 03 §6).
- **Pièges connus (checklist 8) :** (b) le cas « 511 vecteurs colbert pour 512 tokens » n'est
  **pas cité** dans 01/04 — rien à corriger (le README L306-312 le documente si jamais cité) ;
  (c) « fastest in the world » n'apparaît que dans les listes d'interdiction et en **dénégation
  explicite** (FAQ Q3 « Is it the fastest in the world ? No — and we do not say it », phrase de
  réserves) — conforme ; (d) « 3 outputs, unique in the world » uniquement en contexte
  d'interdiction (bullet CrispEmbed + garde-fou 6) — conforme ; (e) « 1,27× » uniquement au
  garde-fou n°5 (attribution tierce a-ivanovitch, non datée, non reproduite) et à la ligne de
  traçabilité — conforme ; (f) aucune promesse GPU (toutes les mentions GPU sont des
  interdictions ou « zéro GPU mesuré ») ✓ ; (g) retrait OpenRouter 2026-11-13 + « pas revenu au
  2026-12-21 » (404) exact dans 01 L38 et 04 Q1 ✓.

---

## 5. Points non vérifiables (honnêteté)

1. **149/149 tests** : non ré-exécutés ici (session lecture seule) — adossés à l'addendum de 09
   (~06:05, `mvn test`, 3 runs) et au contexte du lead ; la suite ne peut pas être re-jouée sans
   modifier l'état du poste.
2. **« +19-29 % » (m-8)** : conforme à la base mais non reproductible depuis les JSON bruts —
   l'origine de la formule n'a pas été retrouvée dans les rapports de campagne du 13/12.
3. **Faits web de la re-veille (02)** : contrôlés ici pour la **conformité 01/04 ↔ 02/07**, pas
   re-vérifiés un à un sur GitHub (02 les a re-vérifiés ce jour avec URLs) — seule la CI a été
   re-vérifiée par API GitHub dans cette contre-revue.
4. **« ~15 requêtes perdues » (CrispEmbed, 08/12)** : adossé au tableau 10/06 ; les JSON du
   08/12 n'ont pas été re-parsés ici.
5. **Auto-description « 108 phrases » (01 L192)** : comptage déclaratif non recompté — sans
   portée factuelle sur le contenu.

---

*Contre-revue V4 Pro (effort max) — lecture seule, 2026-12-21. Verdict technique : GO AVEC
RÉSERVES sur le package 01+04 (0 bloquant, 1 majeur M-1, 8 mineurs m-1..m-8). Le GO final de
communication appartient à Thomas ; la porte reste fermée.*

---

## 6. Résolution par le lead (2026-12-21 ~12:05, après intégration)

| Écart | Résolution datée |
|---|---|
| M-1 | 01 §QUALITY EN/ZH réécrit avec la distinction explicite « actif dans le binaire v0.2.3 publié » vs « main-only, à paraître avec la prochaine release » (texte exact de la contre-revue appliqué). |
| m-1 | « four rivals » → « the rivals (Ollama F16, fastembed/torch fp32 on 09/12 ; TEI fp32 on 11/12) » EN/ZH. |
| m-2 | « CI run 51 » → « runs 51-52 (both success, GitHub API 2026-12-21) » EN/ZH (en-tête + §QUALITY). |
| m-3 | CrispEmbed v0.17.21 (2026-11-24) ajouté dans 01 EN/ZH et dans le pitch P1 EN/ZH de 04. |
| m-4 | « plan ≥ 8 GB RAM per instance » ajouté à la réserve 7 EN/ZH de 01 (déjà présent en FAQ Q8 de 04). |
| m-5 | Phrase de réserves 04 §4 complétée (fourchette complète + réserve d'équité int8/fp32 + TEI bras attaché) — appliquée combinée à m-8 (22-41 %, pas +19-29 %). |
| m-6 | Annotation « 注：以下三条中文 pitch 适用与英文版完全相同的保留意见（表 10 第 1-5 行 + 横向局限 1-5）… » ajoutée sous le titre §2 ZH de 04. |
| m-7 | « protocole 02 §3.3 » → « checklist de re-vérification de 02 §2 + §3.3, endpoints listés dans le tableau » (04 §6). |
| m-8 | « +19-29 % (13/12) » remplacé partout dans 01/04 par « 22-41 % (rep-by-rep (TEI−Jing)/TEI, dérivé des JSON bruts) » avec note d'origine ; la BASE (09 §4.5 + 01-axe-performance réserve 2 du §3) a été corrigée le 2026-12-21 ~12:10 sur GO explicite de Thomas (« (a) GO »), avec notes datées dans les deux rapports — voir le commit associé. |

**Verdict après résolution : GO AVEC RÉSERVES maintenu — les réserves étant les limites
assumées du produit (pas des corrections en attente). Le GO final de communication
appartient à Thomas ; la porte reste fermée, rien n'est publié ni poussé.**
