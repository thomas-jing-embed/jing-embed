# 01-resultats.md — Campagne qualité hybride v0.2.3 : banc-zh (26 groupes ZH) + bloc RAG v9 (5 groupes FR)

> **Règle de publication :** « signal, pas preuve ». Chiffres datés du 2026-12-19, mesurés sur le
> binaire v0.2.3 **gelé** (tag `53b3d9c`) tel quel. Un résultat négatif est publié tel quel —
> c'est un résultat. Aucun code modifié, aucun commit, aucun push.
>
> **Auteur :** lead (fil « Champion »), 2026-12-19. **Jugements humains :** Thomas, 2026-12-19
> après-midi (deux tours), règle de jugement du banc-zh (§6 de `docs/passe-perfection-2026-12-08/banc-zh.md`).

---

## 1. Ce qui a été mesuré (binaire, machine, protocole)

| Élément | Valeur consignée |
|---|---|
| Binaire | `target/quarkus-app/quarkus-run.jar` (fast-jar), construit le 2026-12-15 14:27 |
| Empreinte lanceur | SHA-256 `f82be2a4e2663979366d14f7dbb881298ec86276e3232e9de7cdc5f898ecc9f8` |
| Empreinte app jar | SHA-256 `05f4fd3e75d239a31132edea23c1f3dccc279291c5757513e96e86f9306171e8` |
| **Preuve binaire = tag v0.2.3** | `git diff --stat 53b3d9c HEAD -- src/ pom.xml` = **vide** ; aucun commit n'a touché `src/` depuis le build du 12-15 (vérifié `git log --since=2026-12-15 -- src/ pom.xml` = vide). Le binaire local est fonctionnellement identique aux sources du tag v0.2.3 (`53b3d9c5f4d3…`). |
| HEAD au moment de la mesure | `ced14e3cc7595750c25319df4c17e1be0ae383d3` (tag `v0.2.3` = `53b3d9c5f4d3…`) |
| Modèle | `gpahal/bge-m3-onnx-int8` (3 têtes), SHA-256 des 3 fichiers **conformes aux pins** de `application.properties` (`16de7ea1…`, `249df077…`, `cfc8146a…`) |
| Serveur | Java OpenJDK 25.0.3, port **8858**, flags production (`-Xms256m -Xmx1g -XX:MaxDirectMemorySize=512m … -Djingembed.model.dir=.models -Dquarkus.http.port=8858`) |
| Machine | THOMAS (poste habituel des campagnes), `node` v24.14.0 côté client |
| Verrou / hygiène | `.bench-lock` acquis en `try/finally`, serveur prêt en 7-11,5 s, **kill de mon PID uniquement**, verrou libéré ; vérifié après campagne : verrou absent, port 8858 libre, 0 processus java |
| Déterminisme | 2 exécutions indépendantes (13:08 et 13:10) → **groupes et agrégats strictement identiques** (comparaison JSON faite) — 1 exécution par banc suffit pour la qualité (la règle des 3 répétitions vaut pour les latences, pas pour un classement) |

**Écart assumé avec la spec v03 §7.3 :** `eval-zh.mjs` n'a pas été écrit dans `scripts/eval/` mais
dans `docs/passe-qualite-hybride-2026-12/campagne/`, car la mission limite les écritures à ce dossier
(« aucun autre fichier modifié »). Même logique, mêmes formules (RRF k=60, MaxSim — `scripts/hybrid.mjs`
`--selftest` re-vérifié vert avant la campagne). Le script lit `banc-zh.json` directement et
**contrôle l'intégrité avant toute mesure**.

## 2. Intégrité banc-zh — ✔ OK

| Contrôle | Attendu | Mesuré |
|---|---|---|
| Groupes | 26 | **26** ✔ |
| Lignes | 78 | **78** ✔ |
| Positifs (label 1) | 26 | **26** ✔ |
| Négatifs (label 0) | 52 | **52** ✔ |
| Structure par groupe | 1 requête + 3 candidats, exactement 1 positif | ✔ (contrôlé par le script, `INTEGRITE-OK`) |

## 3. Résultat principal — success@1 sur les 26 groupes ZH

| Mode | success@1 | Rang moyen du pertinent | Marge brute moyenne (échelle du mode) | Marge normalisée moyenne |
|---|---|---|---|---|
| **dense seul** (cosinus) | **23/26** | 1,115 | 0,0894 (cos) | 0,5233 |
| **hybride RRF k=60** | **26/26** | **1,000** | 0,000476 (RRF) | 0,5233 |
| **RRF + rerank** (MaxSim) | **22/26** | 1,154 | 1,7589 (MaxSim) | 0,4735 |

**Le rerank dégrade le classement** : 22/26 < 26/26 (RRF) **et** < 23/26 (dense seul). C'est le
résultat négatif de la campagne — publié tel quel, sans atténuation (critère spec §7.4 :
« success@1 ≥ RRF, jamais de dégradation » → **critère NON rempli**).

**L'hybride RRF est le seul mode à 26/26** : il retourne les 3 groupes que le dense rate
(10, 14, 16). Mais voir §5 et §6 : ces 3 gains reposent sur des **égalités RRF parfaites**
(marge réelle nulle) départagées par id, et 2 d'entre eux (14, 16) portent sur des paires que
Thomas n'a **pas tranchées**.

*Marge normalisée = marge / (score max − score min) du groupe — définie par le script de campagne
pour comparer des modes dont les échelles brutes sont incomparables (cosinus borné [0,1], RRF
quantifié ~0,032, MaxSim somme non bornée).*

### Tableau des 26 groupes (ordre des candidats par mode ; ✔ = pertinent en tête)

| g | Registre | Difficulté | dense | hybride | rerank |
|---|---|---|---|---|---|
| 1 | courant | facile | 1,3,2 ✔ | 1,3,2 ✔ | 1,3,2 ✔ |
| 2 | courant | facile | 4,5,6 ✔ | 4,5,6 ✔ | 4,5,6 ✔ |
| 3 | courant | facile | 7,8,9 ✔ | 7,8,9 ✔ | 7,8,9 ✔ |
| 4 | courant | facile | 10,11,12 ✔ | 10,11,12 ✔ | 10,11,12 ✔ |
| 5 ⚑ | courant | moyenne | 13,15,14 ✔ | 13,15,14 ✔ | 13,15,14 ✔ |
| 6 | courant | facile | 16,18,17 ✔ | 16,18,17 ✔ | 16,18,17 ✔ |
| 7 | technique | moyenne | 19,20,21 ✔ | 19,20,21 ✔ | 19,20,21 ✔ |
| 8 | technique | moyenne | 22,23,24 ✔ | 22,23,24 ✔ | 22,23,24 ✔ |
| 9 | technique | difficile | 25,26,27 ✔ | 25,26,27 ✔ | 25,26,27 ✔ |
| 10 ✦ | technique | difficile | 29,28,30 **✗** | 28,29,30 ✔ | 29,28,30 **✗** |
| 11 | technique | difficile | 31,32,33 ✔ | 31,32,33 ✔ | 31,32,33 ✔ |
| 12 | technique | moyenne | 34,35,36 ✔ | 34,35,36 ✔ | 34,35,36 ✔ |
| 13 | juridique-travail | difficile | 37,39,38 ✔ | 37,38,39 ✔ | 37,38,39 ✔ |
| 14 ⚑✦ | juridique-travail | moyenne | 41,40,42 **✗** | 40,41,42 ✔ | 41,40,42 **✗** |
| 15 | juridique-travail | moyenne | 43,44,45 ✔ | 43,44,45 ✔ | 43,44,45 ✔ |
| 16 ⚑✦ | juridique-travail | facile | 48,46,47 **✗** | 46,48,47 ✔ | 48,46,47 **✗** |
| 17 | juridique-travail | facile | 49,50,51 ✔ | 49,50,51 ✔ | 49,50,51 ✔ |
| 18 | medical | facile | 52,54,53 ✔ | 52,54,53 ✔ | 52,54,53 ✔ |
| 19 | medical | moyenne | 55,56,57 ✔ | 55,56,57 ✔ | 55,56,57 ✔ |
| 20 ⚑ | medical | moyenne | 58,60,59 ✔ | 58,60,59 ✔ | 58,60,59 ✔ |
| 21 | medical | facile | 61,62,63 ✔ | 61,62,63 ✔ | 61,62,63 ✔ |
| 22 | medical | moyenne | 64,65,66 ✔ | 64,65,66 ✔ | 64,65,66 ✔ |
| 23 | litteraire | moyenne | 67,69,68 ✔ | 67,68,69 ✔ | 67,68,69 ✔ |
| 24 ✦ | litteraire | difficile | 70,72,71 ✔ | 70,71,72 ✔ | 72,70,71 **✗** |
| 25 ⚑ | litteraire | difficile | 73,74,75 ✔ | 73,74,75 ✔ | 73,75,74 ✔ |
| 26 | litteraire | moyenne | 76,78,77 ✔ | 76,77,78 ✔ | 76,78,77 ✔ |

⚑ = paire lexicale de la spec §7.5 · ✦ = paire litigieuse (jugée par Thomas, §6).

**Ventilation :** registres — courant 6/6 partout ; technique dense 5/6, hybride 6/6, rerank 5/6 ;
juridique-travail dense 3/5, hybride 5/5, rerank 3/5 ; médical 5/5 partout ; littéraire dense 4/4,
hybride 4/4, rerank 3/4. Difficulté — facile dense 8/9, hybride 9/9, rerank 8/9 ; moyenne 10-11-10 ;
difficile dense 5/6, hybride 6/6, rerank 4/6.

## 4. Le mécanisme des 3 groupes retournés par l'hybride (10, 14, 16)

Le sparse inverse exactement l'erreur du dense sur ces 3 groupes — et RRF aboutit à une
**égalité parfaite** départagée par l'ordre des id (convention déterministe du script) :

| Groupe | cos pertinent | cos meilleur distracteur | sparse pertinent | sparse distracteur | RRF pertinent | RRF distracteur |
|---|---|---|---|---|---|---|
| 10 (transaction) | 0,6955 (28) | **0,7679** (29, fausse définition) | **0,3737** (28) | 0,2196 (29) | 0,032522 | **0,032522 — égalité** (28 gagne par id) |
| 14 (congés) | 0,6533 (40) | **0,6831** (41, jours fériés) | **0,3673** (40) | 0,1992 (41) | 0,032522 | **0,032522 — égalité** (40 gagne par id) |
| 16 (salaire d'essai) | 0,7033 (46) | **0,7294** (48, règle FAUSSE) | **0,4321** (46) | 0,3068 (48) | 0,032522 | **0,032522 — égalité** (46 gagne par id) |

**À lire honnêtement :** la marge réelle de l'hybride sur ces 3 groupes est **zéro** — le gain
tient à une égalité RRF départagée par convention, pas à une séparation franche. Le sparse fait
bien son travail (il classe le pertinent 1er sur ces 3 groupes), mais la fusion k=60 transforme
son avantage en égalité. Sur un groupe de 3 candidats, la marge RRF ne peut prendre que quelques
valeurs quantifiées : 0 (égalité), 0,000529 (1er+1er vs 2e+2e), 0,000785 (1er+1er vs 2e+3e).
C'est pour cela que la marge normalisée (§3) est plus informative que la marge brute en RRF.

## 5. Les 5 paires lexicales (spec §7.5) — marge par mode

| Groupe | Piège | dense (success / marge cos / marge norm.) | hybride (success / marge RRF / marge norm.) | rerank (success / marge MaxSim / marge norm.) |
|---|---|---|---|---|
| 5 | 退票 vs 改签 | ✔ / 0,0793 / 0,4974 | ✔ / 0,000529 / 0,5081 | ✔ / 0,967 / 0,3600 |
| 14 | barème 年休假 (3 ans → 5 jours) | ✗ / −0,0298 / −0,5852 | ✔ / 0 / 0 | ✗ / −0,412 / −0,5451 |
| 16 | plancher 80 % vs durée d'essai | ✗ / −0,0261 / −0,2029 | ✔ / 0 / 0 | ✗ / −0,486 / −0,1728 |
| 20 | 血压计 vs 高血压 | ✔ / 0,1606 / 0,8194 | ✔ / 0,000529 / 0,5081 | ✔ / 3,260 / 0,7944 |
| 25 | 买单 / 点单 / AA制 | ✔ / 0,0773 / 0,8739 | ✔ / 0,000529 / 0,5081 | ✔ / 0,755 / 0,5062 |

- **success@1 sur les 5 paires : dense 3/5 · hybride 5/5 · rerank 3/5.** L'hybride gagne
  exactement là où le dense risque (14 et 16 — les termes exacts chiffrés), conformément à
  l'hypothèse de la spec. **Mais** ces deux gains sont des égalités RRF (§4) et les verdicts de
  ces deux paires n'ont **pas été confirmés par Thomas** (§6).
- **Critère « marge ≥ dense seul »** : en marge brute, la comparaison n'a pas de sens (échelles
  incomparables — la spec ne le précisait pas). En marge normalisée : **3/5** (✔ sur 5, 14, 16 ;
  ✗ sur 20 et 25, où le dense sépare déjà mieux que la fusion). Critère **partiellement rempli**,
  à lire avec la réserve des égalités.

## 6. Paires litigieuses — verdicts de Thomas (règle banc-zh §6)

Les 4 paires où les modes divergent ou échouent ont été soumises à Thomas (jugement en français
seul, verdict binaire par document ; rappel de la règle §6.5 : une réponse fausse = non pertinent).
Premier tour puis relecture ciblée ; consigné le 2026-12-19 après-midi.

| Paire | Litige mesuré | Verdict de Thomas | Conséquence consignée |
|---|---|---|---|
| **10** (transaction) | dense et rerank classent 1er la **fausse définition** (29) ; hybride classe 28 | **Verdict attendu CONFIRMÉ** (doc 28 pertinent) | Échec de dense et rerank **confirmé humainement** ; l'hybride est le seul mode correct sur cette paire |
| **14** (congés) | dense et rerank classent 41 (jours fériés) 1er ; hybride classe 40 (barème) | **Non tranchée** (« je ne sais pas » à la relecture — 1er choix non maintenu) | Verdicts attendus **non confirmés** : le gain de l'hybride sur cette paire reste un signal reposant sur un label non validé |
| **16** (salaire d'essai) | dense et rerank classent 48 (règle **fausse**) 1er ; hybride classe 46 (plancher 80 %) | **Non tranchée** (« je ne sais pas ») | Idem paire 14 — le label attendu (48 = non pertinent, règle §6.5) n'est pas confirmé par Thomas |
| **24** (chengyu) | rerank classe 72 (祸不单行) 1er ; dense et hybride classent 70 (塞翁失马) | **Thomas maintient que le doc 71 (破釜沉舟) répond** — verdict attendu (70) contesté | Par sa règle de lecture, **aucun des 3 modes ne classe le doc 71 en 1er** (dense→70, hybride→70, rerank→72) : sur cette paire, les 3 modes sont en échec selon son verdict |

**Lecture d'ensemble des jugements :** sur les 4 paires litigieuses, 1 verdict confirmé (10 — où
l'hybride est le seul mode correct), 2 non tranchés (14, 16), 1 contesté (24). La supériorité
mesurée de l'hybride (26/26 vs 23/26) repose donc pour 2 de ses 3 gains sur des labels que le
juge humain n'a pas validés, et pour les 3 sur des égalités RRF. **C'est exactement la réserve
« signal, pas preuve » que ce rapport doit porter.**

## 7. Extension FR — bloc RAG benchmark-v9 (ids 19-28, 5 groupes)

Même serveur, même protocole (labels v9 déjà jugés — aucun re-jugement, conforme au protocole) :

| Mode | success@1 FR |
|---|---|
| dense | **5/5** |
| hybride RRF | **5/5** |
| rerank | **5/5** |

Aucune divergence entre modes, marges denses confortables (0,083 à 0,190 en cosinus). Sur ce
bloc, le banc est **saturé** pour les 3 modes : il devient un test de non-régression, pas une
preuve de supériorité. **Total mesuré : 26 ZH + 5 FR = 31 groupes.**

## 8. Verdict sur les critères de la spec v03 (§7.4)

| Critère | Verdict |
|---|---|
| dense seul ≥ 24/26 | **✗ NON REMPLI** — 23/26 (échecs 10, 14, 16) |
| hybride : success@1 ≥ dense | **✔** — 26/26 vs 23/26 (3 groupes retournés : 10, 14, 16) |
| hybride : marge ≥ dense sur les 5 paires lexicales | **◐ Partiel** — 5/5 en success@1 ; 3/5 en marge normalisée ; les 3 gains sont des égalités RRF (marge brute nulle) départagées par id |
| rerank : success@1 ≥ RRF (jamais de dégradation) | **✗ NON REMPLI** — 22/26 < 26/26 ; dégrade aussi vs dense seul (22 < 23) ; casse la paire 24 et ne corrige ni 10, ni 14, ni 16 |
| Banc saturé ? | Non pour le dense (23/26) ; **oui pour l'hybride (26/26)** → pour l'hybride, le banc devient un test de non-régression, pas une preuve de supériorité — écrit noir sur blanc |
| Résultat négatif | **Publié tel quel** : le rerank MaxSim est contre-productif sur ce banc (marge normalisée moyenne 0,4735 vs 0,5233 pour dense et hybride) |

## 9. Réserves honnêtes (à lire avant toute citation)

1. **26 + 5 groupes = petit banc.** Toute conclusion porte la mention « signal, pas preuve »
   (règle roadmap §3.1). Aucun « l'hybride bat le dense » sans cette réserve.
2. **Les 3 gains de l'hybride sont des égalités RRF départagées par id** (marge nulle, §4) —
   un changement de convention de départage (ou un 4e candidat) pourrait les faire basculer.
3. **2 gains sur 3 portent sur des labels non confirmés** par Thomas (14 et 16 « non tranchées ») ;
   sur la paire 24, le jugement de Thomas invalide les 3 modes à la fois.
4. **Le rerank dégrade** (22/26). Avant de communiquer sur « RRF + rerank », il faut comprendre
   pourquoi MaxSim choisit la fausse définition (10), le mauvais barème (14), la règle fausse (16)
   et le chengyu opposé (24) — mesure int8, pas un défaut démontré de l'export fp32.
5. Mesures sur l'export **int8** (gpahal) ; la parité qualité int8 vs fp32 n'est pas l'objet de
   cette campagne. 1 exécution par banc (déterminisme démontré par 2 runs identiques, §1).
6. Jugement humain partiel : seules les **4 paires litigieuses** ont été soumises à Thomas
   (périmètre de la mission), pas les 26 paires du protocole complet de validation du banc.

## 10. Fichiers produits (tous dans `docs/passe-qualite-hybride-2026-12/`)

- `01-resultats.md` — ce rapport.
- `data/2026-12-19T131050-banc-zh.json` — JSON brut ZH : 26 groupes, scores et classements des
  3 modes par candidat, agrégats complets.
- `data/2026-12-19T131050-v9-rag.json` — JSON brut FR : 5 groupes, idem.
- `data/2026-12-19T131050-meta.json` — consignation : SHA-256, git, Java, commandes, machine.
- `data/2026-12-19T130816-*` — première exécution (script alors interrompu après écriture du
  JSON, avant la ligne de log finale) : conservée car ses groupes/agrégats sont **strictement
  identiques** à la seconde exécution — preuve de déterminisme.
- `campagne/eval-zh.mjs`, `campagne/fetch-helper.mjs`, `campagne/campagne.ps1` — outils de la
  campagne (verrou, serveur, mesure, kill de son PID), réutilisables tels quels.

Aucun autre fichier du dépôt n'a été modifié, aucun commit, aucun push.
