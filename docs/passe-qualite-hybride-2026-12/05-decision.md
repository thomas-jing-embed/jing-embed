# 05-decision.md — Décision datée : le rerank MaxSim est « expérimental » sur le banc-zh (2026-12-19)

> **Mission Champion** : réparer le rerank (qualité), sans rien casser, sans halluciner.
> **Auteur :** lead (fil « Champion »). **Décision datée du 2026-12-19, 20:15 Europe/Paris.**
> **Règle tenue :** zéro changement au binaire v0.2.3 gelé (tag `53b3d9c`, HEAD `ced14e3`),
> diagnostic d'abord, code ensuite, preuve datée à chaque étape. Aucun fichier du dépôt modifié
> hors `docs/passe-qualite-hybride-2026-12/` (dossier de la mission) et `.models/` (ignoré par
> git — `git status` vérifié le 2026-12-19 20:00 : les seuls fichiers modifiés du dépôt
> (`README_ZH.md`, `docs/LANCEMENT-CHINE.md`, `docs/STRATEGIE.md`) relèvent d'autres sessions).

---

## 1. Verdict exécutif

1. **Aucune correction de recette n'est justifiée par les données** : 12 variantes de scoring
   client mesurées sur l'int8 livré, aucune n'atteint le RRF (26/26) — meilleure `guard-0.5` =
   25/26 (verrou : groupe 14, où le colbert int8 est le plus confiant et faux).
2. **fp32 mesuré** (export a-ivanovitch 3-têtes, mêmes poids, sorties renommées, binaire gelé
   inchangé) : rerank **23/26** vs **22/26** int8. Le fp32 corrige **un seul** groupe (24) ;
   les échecs **10/14/16 sont communs aux deux précisions** → ce ne sont pas des artefacts int8.
3. **DÉCISION : documenter le rerank comme EXPÉRIMENTAL.** Le critère spec v03 §7.4
   (« rerank : success@1 ≥ RRF, jamais de dégradation ») n'est rempli dans **aucune** précision
   (22/26 et 23/26 < 26/26). Aucun diff de code, aucun changement au binaire, aucun commit.
4. **Pipeline recommandé : RRF k=60 (dense+sparse), 26/26.** Dense seul : 23/26. Rerank MaxSim :
   optionnel, avec l'avertissement documenté (§7).
5. **Banc non solidifié sur 14/16** : re-jugées par Thomas le 2026-12-19 → « je ne sais pas »
   sur les deux (2e tour) ; la paire 24 reste contestée (Thomas maintient que le doc 71 répond →
   selon son verdict, les 3 modes y échouent). Toute conclusion reste « **signal, pas preuve** ».

---

## 2. L'arbre de décision de la mission — et où chaque branche a mené

| Branche | Résultat daté (2026-12-19) |
|---|---|
| **Corriger la recette** (scoring client) | **NON** — 12 variantes mesurées (raw, meanq, sqrtd, divd, rrf3, guard-0.1/0.2/0.5, clsQ, clsQD, clsQDz, dropZ) sur int8 : maximum 25/26 ; la seule variante à 26/26 (guard-0.5 **en fp32**) dégénère en RRF pur (0 désaccord vs RRF = rerank désactivé partout) ; θ calibré sur le même banc = aucun pouvoir de généralisation démontré (rejeu §4.2/§6, diagnostic §3). |
| **Mesurer fp32** | **FAIT** — export `a-ivanovitch/bge-m3-onnx` (révision `4a0a20c5`, 2,27 Go, SHA-256 vérifiés = oids LFS), chargé par le binaire gelé via `-Djingembed.model.*` uniquement. Sorties du graphe renommées `dense/sparse/colbert` → `dense_vecs/sparse_vecs/colbert_vecs` (chirurgie de métadonnées, poids externes intacts, vérifié). Résultat : voir §4. |
| **Documenter expérimental** | **DÉCISION FINALE** (voir §6). |

---

## 3. Chronologie datée des mesures (preuve à chaque étape)

| Heure (Paris) | Étape | Résultat clé |
|---|---|---|
| 13:08 / 13:10 | Campagne d'origine (binaire gelé) | dense 23/26 · RRF 26/26 · rerank 22/26 (2 runs identiques) |
| 13:44 | **Reproduction** (rejeu phase 1, 5 SHA-256 + git vérifiés) | **strictement identique** (ordres et scores, 0 diff) |
| 13:47 | Sonde int8 multivector | normes L2 = 1,000000 ; 1 vecteur nul terminal sur textes courts ; CLS servi ; troncature silencieuse 511 |
| 13:47→13:49 | A/B 8 variantes int8 | aucune > 25/26 ; sqrtd 7/26, divd 3/26 |
| 16:58→17:00 | A/B 4 variantes CLS/zéro int8 | **aucun top-1 modifié** — hypothèse CLS réfutée |
| 19:29→19:44 | Téléchargement fp32 (2,27 Go, ECONNRESET puis OK 845 s) | SHA-256 = oids LFS ✔ |
| 19:58 | 1re tentative fp32 | 400 « available heads: [DENSE] » — noms de sorties non reconnus |
| 20:05→20:08 | Chirurgie de métadonnées (lead) | `model_fp32.renamed.onnx` (3 223 793 o, SHA-256 `5c6bfddd…`), sorties renommées, références externes intactes |
| 20:08→20:14 | **Campagne fp32 complète** | §4 |
| 20:14 | Hygiène finale | verrou absent, port libre, 0 java |

---

## 4. Chiffres décisifs — int8 (livré) vs fp32 (référence)

### 4.1 Modes canoniques (banc-zh 26 groupes + bloc FR v9-rag 5 groupes)

| Mode | int8 (binaire gelé tel quel) | fp32 (mêmes poids non quantifiés) |
|---|---|---|
| dense | 23/26 (échecs 10, 14, 16) | **23/26** (identiques) |
| hybride RRF k=60 | **26/26** | **26/26** |
| rerank MaxSim | **22/26** (échecs 10, 14, 16, 24) | **23/26** (échecs 10, 14, 16 — corrige 24) |
| FR (3 modes) | 5/5 | 5/5 |

### 4.2 Les 4 groupes litigieux — rerank, int8 vs fp32

| g | int8 : ordre / marge brute / marge norm. | fp32 : ordre / marge brute / marge norm. | Verdict |
|---|---|---|---|
| 10 (fausse définition) | 29,28,30 ✗ / −0,857 / −0,236 | 29,28,30 ✗ / −0,148 / −0,046 | **commun aux deux précisions** (Thomas a confirmé 28 pertinent → échec humainement confirmé) |
| 14 (barème congés) | 41,40,42 ✗ / −0,412 / −0,545 | 41,40,42 ✗ / −0,305 / −0,402 | **commun** — le colbert reste faux et plutôt confiant (label 40 non confirmé par Thomas) |
| 16 (règle fausse) | 48,46,47 ✗ / −0,486 / −0,173 | 48,46,47 ✗ / −1,095 / −0,322 | **commun** — et la marge fp32 se CREUSE (label 46 non confirmé par Thomas) |
| 24 (chengyu) | 72,70,71 ✗ / −0,078 / −0,067 | **70,72,71 ✔** / +0,088 / +0,058 | **int8 seul en tort ici** — le fp32 renverse vers 70 (verdict de Thomas : 71 → selon lui les 3 modes échouent de toute façon) |

Lecture : l'int8 cause exactement **1** échec sur 4 (groupe 24, marge quasi nulle) ; les 3 autres
sont des échecs du **scoring MaxSim lui-même**, identiques en fp32.

### 4.3 Variantes (banc-zh)

| Variante | int8 | fp32 |
|---|---|---|
| raw (= recette actuelle) | 22/26 | 23/26 |
| meanq / clsQ / clsQD / clsQDz / dropZ | 22/26 | 23/26 |
| rrf3 | 23/26 | 23/26 |
| guard-0.1 / guard-0.2 | 23/26 · 24/26 | 24/26 · 24/26 |
| **guard-0.5** | **25/26** (échec 14) | **26/26 = RRF pur** (marges colbert des 4 litiges 0,046/0,402/0,322/0,058 — toutes ≤ 0,5 → bascule RRF partout, 0 désaccord) |
| sqrtd / divd | 7/26 · 3/26 | 8/26 · 3/26 (divd casse FR-1 et FR-4 en fp32) |

---

## 5. Verdicts par hypothèse (final, daté 2026-12-19)

| Hypothèse | Verdict | Preuve |
|---|---|---|
| **H1 — biais de longueur de la somme MaxSim** | **RÉFUTÉE** (sur ce banc) | Les 4 échecs choisissent un doc plus COURT que le pertinent ; corrélation colbert↔longueur (0,46/0,36) < témoin dense (0,54/0,54) ; normalisation ÷|d| s'effondre (3/26) ; confondant du banc consigné (pertinent = plus long dans 26/26 groupes). |
| **H1' — inclusion du CLS / vecteur nul (écart à la référence FlagEmbedding)** | **RÉFUTÉE** (sur ce banc) | clsQ/clsQD/clsQDz/dropZ : aucun top-1 modifié (int8). Le fp32 (0 vecteur nul, CLS normé) ne change pas non plus 10/14/16. |
| **H2 — têtes ColBERT int8 dégradées** | **PARTIELLEMENT confirmée, effet petit** | fp32 corrige 24/26 → 23/26 (+1 groupe) ; calibration int8 dégradée (g14 : marge 0,545 vs 0,402 fp32 — l'int8 est sur-confiante sur sa pire erreur). Mais H2 n'explique PAS 10/14/16. |
| **H3 — MaxSim inadapté à ce banc** | **CONFIRMÉE en signal** (pas une preuve — 26+5 groupes) | 3 échecs sur 4 communs aux deux précisions, structurés (fausses définitions/règles courtes, miroir lexical faux) ; le rerank dégrade vs RRF dans les deux précisions ; littérature : FlagEmbedding divise par \|q\| mais cela ne change pas les classements intra-requête (sentence-transformers) — l'écart de recette réel (CLS) ne change rien non plus. |

---

## 6. Décision datée

**DÉCISION (2026-12-19, 20:15 Europe/Paris, lead) : documenter le rerank MaxSim comme
« expérimental » — aucune correction de recette, aucun changement au binaire.**

Justification chiffrée :
1. Aucune des 12 variantes client ne respecte « rerank ≥ RRF » sur la config livrée (int8) :
   max 25/26 vs 26/26. Corriger la recette vers l'une d'elles serait remplacer un échec mesuré
   par un autre (et θ = 0,5…0,55 serait du calibrage sur le banc lui-même).
2. Le fp32 ne sauve pas le rerank : 23/26 < 26/26, échecs 10/14/16 persistants. La dégradation
   n'est donc pas réparable par la précision ni par la recette côté client.
3. La seule « victoire » (guard-0.5 fp32 = 26/26) est un rerank qui ne se déclenche jamais
   (0 désaccord vs RRF) — elle confirme que le rerank n'apporte pas de signal sur ce banc,
   elle n'en apporte pas.

Conséquences immédiates (cette mission) : **zéro diff de code, zéro commit, zéro push** —
la branche « si correction » de la mission n'est pas déclenchée, et la campagne complète de
re-vérification a déjà été exécutée deux fois (13:44 repro identique ; 20:08 fp32), preuves
datées consignées.

---

## 7. Ce que la décision implique (propositions à appliquer APRÈS le gel du 22/12, avec ton accord)

Textes proposés, à intégrer tels quels ou amendés — rien n'est modifié aujourd'hui :

**`docs/recette-hybride.md`, §7 (Limites honnêtes), à ajouter :**
> Le rerank ColBERT MaxSim est **expérimental**. Mesuré le 2026-12-19 sur le banc-zh
> (26 groupes ZH + 5 FR, binaire v0.2.3, rapport `docs/passe-qualite-hybride-2026-12/`) :
> success@1 rerank = 22/26 (export int8) et 23/26 (export fp32), contre 26/26 pour le RRF k=60
> seul. Le rerank DÉGRADE donc le classement sur ce banc dans les deux précisions ; il ne doit
> être activé qu'en connaissance de cause (option `--rerank`), jamais présenté comme un gain
> de qualité garanti.

**`README.md` (et README_ZH après traduction) :** même phrase dans la section hybride/rerank,
avec le lien vers le rapport.

**Porte de communication (Chine / public) :** ne pas revendiquer « RRF + rerank » comme
fonctionnalité de qualité ; garder « signal, pas preuve » (31 groupes) ; la position honnête
reste « hybride RRF mesuré 26/26, rerank expérimental mesuré en dégradation ».

**Backlog (inchangé, post-22/12) :** le chantier « worker rerank dédié » (head-of-line,
T20) reste séparé et valable — mais sa motivation doit être reformulée : ce n'est plus
« activer le rerank », c'est « servir une option expérimentale sans famine du témoin ».
Améliorer la QUALITÉ du rerank exigerait un autre reranker (ex. cross-encoder), pas une
retouche de MaxSim — hors périmètre de cette mission.

---

## 8. Le banc et les re-jugements de Thomas (2026-12-19)

| Paire | Verdict de Thomas (2e tour, 2026-12-19) | Conséquence |
|---|---|---|
| 10 | **confirmé** (28 pertinent) | échec dense/rerank confirmé humainement ; seul le RRF est correct |
| 14 | **« je ne sais pas »** (non tranchée) | banc NON solidifié sur cette paire — le label 40 reste « attendu, non confirmé » |
| 16 | **« je ne sais pas »** (non tranchée) | idem — label 46 non confirmé |
| 24 | **contestée** (le doc 71 répond, pas le 70) | selon son verdict, dense, RRF et rerank échouent tous les trois sur cette paire |

→ Le banc n'est **pas solidifié** sur les paires 14/16 (livrable « banc solidifié » de la
mission : re-jugements obtenus, verdict = non tranchés) ; toute lecture des chiffres
(23/26 · 26/26 · 22-23/26) porte cette réserve, plus la réserve « signal, pas preuve » du
petit banc (règle roadmap §3.1).

---

## 9. Réserves honnêtes (à lire avant toute citation)

1. 26 + 5 groupes = petit banc ; toutes les conclusions sont des signaux datés, pas des preuves.
2. Confondant structurel du banc : le pertinent est le document le plus long dans 26/26 groupes.
3. L'export fp32 utilisé est **tiers** (a-ivanovitch), révision épinglée, validation publiée par
   son auteur (dense 1,000000, ColBERT Δrel 0 % avec CLS fix) — non revue par les pairs ; les
   sorties ont été renommées par métadonnées (calculs intacts, vérifié par relecture du graphe).
4. Troncature silencieuse à 511 tokens (int8) / 512 (fp32) — sans effet sur ce banc (docs ≤ ~100
   caractères) mais consignée (spec v03 Q8, à rendre visible un jour).
5. Les labels des paires 14/16 ne sont pas confirmés par Thomas ; la paire 24 est contestée.
6. Seul benchmark public de l'int8 = tête dense −1,1 % (memsearch/Zilliz, source secondaire) ;
   la tête ColBERT int8 n'avait jamais été mesurée avant cette mission (22/26 vs 23/26).

---

## 10. Fichiers produits (tous dans `docs/passe-qualite-hybride-2026-12/`)

- `01-resultats.md` — campagne d'origine (19/12 matin).
- `02-diagnostic-donnees.md` + `data/02-diagnostic-tables.json` + `campagne/analysis/diagnostic.mjs`.
- `03-litterature.md` + `data/03-sources.json` (32 sources, consultées 2026-12-19).
- `04-rejeu-variantes.md` — rejeu complet : repro (13:44), sonde int8, 8+4 variantes int8,
  campagne fp32 (19:58 et 20:08), tous tableaux.
- `data/2026-12-19T{131050,134434,134730,165802,195850,200900}-*` — JSON bruts + méta + logs.
- `campagne/` — outils réutilisables : `eval-zh.mjs`, `eval-zh-variants.mjs`,
  `sonde-multivector.mjs`, `campagne.ps1`, `campagne-variantes.ps1`, `campagne-fp32.ps1`,
  `download-fp32.mjs`, `download-wheels.mjs`, `analysis/{diagnostic.mjs, probe-onnx.mjs,
  rename-heads.py}`, `fetch-helper.mjs`.
- `.models/a-ivanovitch-bge-m3-onnx/` (ignoré par git) : `model_fp32.onnx`, `model_fp32.onnx.data`,
  `model_fp32.renamed.onnx`, tokenizers — l'export fp32 3-têtes local, rechargeable par
  configuration (`-Djingembed.model.file=model_fp32.renamed.onnx …`), sans toucher au binaire.

*Aucun autre fichier du dépôt modifié, aucun build, aucun commit, aucun push.*
