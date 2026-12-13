# 01 — Synthèse de la passe du 2026-12-13 (jour)

**Rédigée :** 2026-12-13 15:50 (Europe/Paris), session FLASH. **Objectif :** consolider le
pack de lancement du 22/12 et vérifier tous les axes, sans régression. **Livraison publique
v0.2.2 inchangée** (même commit `2febb54`, 12/12 assets, Latest).

## 1. Ce qui a été fait aujourd'hui

| # | Action | Preuve |
|---|---|---|
| 1 | **README EN corrigé** : MCP 5 outils, `encoding_format` + `usage.truncated`, re-mesure v0.2.2, comparatif TEI **même jour**, chemin Chine 2026-12-12, plafonds par tête, Roadmap v0.2.2 « shipped » avec latences mesurées | `README.md` (commit `9054fdd`) |
| 2 | **Contradiction mémoire publique supprimée** : le README ne dit plus « RSS ~1,27 Go » ; il publie 4,40 Go WS au repos / 7,05 Go pic / 8,69-8,74 Go private (13/12), « non reproduit », ≥ 8 Go par instance | `README.md` § JVM flags + Performance |
| 3 | **GitHub About rempli** (description, website, 10 topics) | API GitHub (vérifié) |
| 4 | **Note macOS obsolète retirée** de la release v0.2.1 ; `Latest` toujours v0.2.2 | API GitHub (vérifié) |
| 5 | **TEI re-mesuré le même jour** : S1/S2/S3 ×3, 0 rejet, conteneur prêt en 9 min 24 s | `flash/data/tei/` (9 JSON + meta) |
| 6 | **Smoke MCP 14/14** : 5 outils listés et appelés sur l'artefact v0.2.2 (`embed`, `similarity`, `embed_sparse`, `similarity_sparse`, `rerank`) | `data/mcp-smoke.json` |
| 7 | **Hybride RRF** : `scripts/hybrid.mjs --selftest` = SELFTEST-OK ; grep secrets fort = 0 hit | sorties console |
| 8 | **Commit + push** `9054fdd` : README + rapports nuit (flash+pro) + passe du jour ; 136 fichiers, 28 094 insertions | `origin/main` = `4c4d4f1` |
| 9 | **Corps de la release v0.2.2 mis à jour** : comparatif TEI même-jour + smoke MCP 5 outils (10 320 caractères) | release GitHub |
| 10 | **Contrôle uber-jar S1** : 147,1-154,6 ms p50 — identique à `quarkus-app` (133,7-153,9 ms) → **le packaging n'explique pas l'écart 12-09** ; ce sont les flags/l'état machine | `flash/data/dense-uberjar/` (uberjar) |
| 11 | **Audit mémoire** : compteurs après préchauffe **4,72 Go WS / 9,11 Go private** ; `jcmd` (NMT) refusé par le sandbox (attach Access denied) — attribution JVM vs ORT encore à faire ; le README est déjà honnête et qualifié | `data/audit-process.txt` |

## 2. Résultat majeur : comparatif **même jour** (2026-12-13)

Même machine (Ryzen 5 7520U, 16 Go), même `scripts/bench.js` v2, 3 reps, warmup 50, drift
≤ 33,6 ms, **0 rejet** :

| Serveur | S1 p50 | S2 débit | S3 p50 (pire passe) |
|---|---|---|---|
| **Jing-Embed v0.2.2 int8** | **133,7 / 135,8 / 153,9 ms** | **8,80 / 8,81 / 8,83 t/s** | **157,9 / 174,8 / 186,3 ms** |
| TEI 1.10.1 fp32 (CPU Docker) | 197,9 / 225,3 / 216,6 ms | 4,42 / 4,37 / 4,08 t/s | 6 605 / 6 078 / 7 578 ms |

- **S1** : Jing ~1,4-1,7× plus rapide.
- **S2** : Jing ~2,0-2,2× le débit de TEI.
- **S3** : Jing ~33-48× plus rapide (TEI s'effondre en file à 6 req/s).
- **Réserve résiduelle** : les deux campagnes sont à ~14 h d'écart le même jour (Jing la
  nuit, TEI l'après-midi) ; TEI = fp32 dans Docker/WSL2, batch matériel plafonné à 8
  séquences ; l'artefact Jing du 13/12 (quarkus-app + flags jpackage) diffère des cellules
  du 12-09 (uber-jar, flags non consignés).
- **Contrôle uber-jar (S1)** : 147,1 / 147,3 / 154,6 ms p50 — **identique** à quarkus-app
  (133,7-153,9). Le packaging est donc **exclu** comme cause de l'écart 12-09 vs 13-12 ;
  restent les flags JVM non consignés le 12-09 et l'état machine de l'époque (serveur
  étranger au repos, ~4,5 Go WS). Le contrôle S2/S3 complet reste optionnel.
- **CI** : le run du commit `9054fdd` a échoué sur un **429 Maven Central** (ONNX Runtime),
  infra ; le commit suivant `4c4d4f1` est **vert** (1 min 53 s) ; relance de la jambe en
  échec demandée. Aucun échec de test produit.

## 3. État de vérification par axe

| Axe | Vérifié | Reste |
|---|---|---|
| Performance | Jing v0.2.2 S1/S2/S3 ×3 ; têtes sparse/ColBERT ; **TEI même jour** | contrôle uber-jar (écart 12-09) |
| Scalabilité | bornes mémoire mesurées et **publiées honnêtement** ; plafonds 16/17 et 64/65 | audit NMT détaillé ; E4/E6/systemd non exécutés |
| Sécurité | rapport Pro 0 P1/P2 ; grep secrets 0 hit | bump MCP 2.1.1 (P3, plus tard) |
| Design | README EN à jour ; About/topics ; note macOS retirée | patch README ZH (autre session) ; frontend GPT |
| Fonctionnel | **MCP 5 outils 14/14** ; RRF selftest ; release notes EN/ZH | qualité hybride (protocole 26 groupes ZH) |
| Production | release 12/12 Latest ; corps EN/ZH à jour ; tests 98/98 (commit tagué, aucun code modifié depuis) | — |

## 4. Ce qui reste (après aujourd'hui)

1. **Contrôle uber-jar** (S1/S2/S3 ×3, mêmes flags) — explique l'écart 12-09 vs 13-12.
2. **Audit mémoire NMT/`jcmd`** — attribuer les 8,69 Go private ; le README est déjà honnête
   (chiffres qualifiés), l'audit est un plus.
3. **Frontend** — génération GPT-6.3 Astra (brief `flash/11-brief-frontend-demo.md`),
   intégration à `/demo/`, captures 375/768/1440.
4. **E4/E6/systemd** (VPS requis) ; **Dockerfile local** ; **GPU** (dépense) ; **VPS Chine**
   (compte/téléphone) — hors journée.
5. **README ZH** : autre session ; ne pas toucher.
6. **Gel du 21/12** : re-vérifier release 12/12, CI, README, About, textes figés.

## 5. Décision

**Lancement public maintenu au 22/12.** Aujourd'hui a comblé le trou de preuve principal
(TEI même jour), prouvé le delta MCP, corrigé une affirmation publique fausse (mémoire) et
rempli la vitrine GitHub. Aucun P0/P1 nouveau. Le gel reste au 21/12 au soir, avec les
quatre contrôles : release 12/12 + Latest, CI verte, README/About à jour, textes figés.
