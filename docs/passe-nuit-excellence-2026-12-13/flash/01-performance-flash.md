# 01 — Axe PERFORMANCE (session FLASH) — mesures du 2026-12-13

**Rédigé :** 2026-12-13 (session FLASH, mesure & production).
**Machine :** AMD Ryzen 5 7520U (4 cœurs physiques / 8 logiques, AVX2 sans AVX-512), 16 Go RAM,
Windows 11, JDK 25.0.3 Temurin, Node v24.14.0. Aucun autre serveur Java pendant les mesures
(vérifié : aucun processus `java` au début de chaque tranche ; le 2026-12-09 un serveur étranger
au repos tournait — ce n'est pas le cas cette nuit).
**Artefact mesuré :** `target/quarkus-app/quarkus-run.jar` construit depuis le commit **`2febb54`**
(= commit tagué v0.2.2), `quarkus-app` total **101 928 510 o** ; uber-jar de contrôle
`target/jing-embed-0.2.0-SNAPSHOT-runner.jar` **101 683 775 o**, sha256
`9b42910ae25f3a6e891b16510e6a97876efdbb2ee62e99f9836ab48661e2ea22`.
La version interne reste `0.2.0-SNAPSHOT` (normal : `versions:set` ne s'exécute que dans le job
release, sur le tag — même commit, même code).
**JVM flags (celles du launcher jpackage de production, release.yml) :**
`-Xms256m -Xmx1g -XX:MaxDirectMemorySize=512m -XX:MaxMetaspaceSize=256m
-XX:+ExitOnOutOfMemoryError -Djava.awt.headless=true --enable-native-access=ALL-UNNAMED`.
**Modèle :** `gpahal/bge-m3-onnx-int8` en cache local `.models` (570 Mo), port **8858**,
`-Djingembed.model.dir=<repo>\.models`.
**Instrument :** `scripts/bench.js` v2 **non modifié** (latence après lecture du corps, warmup
jeté par index, p50/p99 nearest-rank, `maxDriftMs`), sauf mention contraire. Campagnes
auto-contenues (verrou `.bench-lock` + serveur + mesures + kill de SON PID + libération en
`finally`) — scripts dans `flash/scripts/campagne.ps1`.

## 1. Verdict exécutif

1. **La v0.2.2 est mesurée sur l'artefact réel** : matrice S1/S2/S3 × 3 répétitions, warmup 50,
   **0 rejet sur les 2 436 requêtes mesurées**, drift d'émission ≤ 28,4 ms (seuil 50).
   S1 p50 **133,7-153,9 ms**, S2 **8,80-8,83 textes/s** (p50 1751,6-1828,6 ms),
   S3 p50 **157,9-186,3 ms**.
2. **Les têtes v0.3 sont mesurées pour la première fois** (p50/p99 + payloads) :
   sparse 135-138 ms / 1 001 o sur texte court ; ColBERT 141-147 ms / **356 027 o** ;
   sur texte de 512 tokens (séquentiel, 1 doc) : sparse **2 250-2 265 ms** / 1 590 o,
   ColBERT **2 477-2 868 ms** / **6 483 281 o**.
3. **La borne du lot long est mesurée, pas calculée** : 64 textes de 512 tokens dans **une**
   requête sparse dépassent le budget d'attente de 60 s → **503 `wait_timeout`** (60,09 s,
   Retry-After 15), **5 fois sur 5** (3 runs + 1 memclean + 1 stress). Le `max-batch=64` est
   inatteignable pour des documents longs sans casser le SLO d'attente.
4. **Démarrage à froid : 126,7-146,7 s** (9 démarrages, médiane 134,7 s) entre le lancement et
   `/v1/health` (vérification d'intégrité SHA-256 + initialisation ONNX). À documenter comme
   limite produit.
5. **Ce que je ne peux PAS conclure** : le re-run TEI « le même jour » a été **tenté à
   11:18** mais le conteneur n'a jamais répondu (voir §7) ; le contrôle uber-jar n'a pas été
   exécuté non plus. L'écart spectaculaire avec les cellules du 2026-12-09 (S3 528-1170 ms →
   158-186 ms) reste **inexpliqué** et ne doit pas être attribué à la v0.3 sans ce contrôle.

## 2. Résultats — matrice dense v0.2.2 (3 répétitions, port 8858)

| Scénario | Rep | OK | p50 (ms) | p99 (ms) | Débit | Drift max |
|---|---|---|---|---|---|---|
| S1 open-loop 3 req/s ×120 | 1 | 120/120 | 153,87 | 367,58 | 3,01 req/s | 16,13 ms |
| S1 | 2 | 120/120 | 133,69 | 206,49 | 3,01 req/s | 15,30 ms |
| S1 | 3 | 120/120 | 135,80 | 232,45 | 3,01 req/s | 14,92 ms |
| S2 fermé 16c ×512 | 1 | 512/512 | 1828,61 | 2549,01 | **8,803 t/s** | 0 |
| S2 | 2 | 512/512 | 1751,63 | 2279,00 | **8,813 t/s** | 0 |
| S2 | 3 | 512/512 | 1795,55 | 2841,22 | **8,829 t/s** | 0 |
| S3 open-loop 6 req/s ×180 | 1 | 180/180 | 186,34 | 825,42 | 5,95 req/s | 28,44 ms |
| S3 | 2 | 180/180 | 174,76 | 454,46 | 6,01 req/s | 19,41 ms |
| S3 | 3 | 180/180 | 157,92 | 555,13 | 6,00 req/s | 18,57 ms |

- **Preuve brute :** `flash/data/dense-quarkus-app/jing-quarkus-app-s{1,2,3}-rep{1,2,3}.json`
  (+ `meta-s1.json`, `meta-s2.json`, `meta-s3.json`, `campagne.log`).
- **RSS pendant S2** : WorkingSet **4 545,9-4 554,4 Mo**, private **8 698-8 701 Mo** (voir
  l'alerte mémoire au §5 et le rapport scalabilité).
- **Chauffe** : 1 lot 16c×64 avant chaque tranche (`prechauffe-16c64.json`, 64/64 OK).
- **Comparaison avec les cellules publiées** (mêmes scénarios, autre artefact/JVM) :
  2026-12-09 Jing uber-jar S1 174-179 ms, S2 7,4-7,9 t/s, S3 528-1 170 ms ;
  2026-12-11 TEI 1.10.1 S1 186-202 ms, S2 4,1-4,9 t/s, S3 2,5-6,8 s.
  **La mesure du 13/12 est plus rapide de 20-25 % en S1, 12-15 % en S2, ×3 en S3** — voir
  §6 (avocat du diable) : ne pas l'attribuer au code sans contrôle d'artefact.

## 3. Résultats — têtes v0.3, première mesure de latence et de payload

**Protocole court** (identique au S1) : open-loop 3 req/s × 120, warmup 50, 3 reps, 70 mesures
publiées par rep. **Protocole long** : 30 requêtes **séquentielles** (concurrency 1), warmup 5,
3 reps, 25 mesures par rep — le 3 req/s n'est pas tenable (voir §4). Payload = octets JSON
**décompressés** (`accept-encoding: identity`), pas la taille binaire des tenseurs.

| Tête / texte | p50 (ms) | p99 (ms) | Payload JSON | Tokens (p50) | Entrées sparse |
|---|---|---|---|---|---|
| `sparse` / 29 tokens | **134,89-137,89** | 222,34-270,01 | **1 001 o** | 29 | 24 |
| `sparse` / 512 tokens | **2 249,67-2 264,95** | 2 889,50-3 322,45 | **1 590 o** | 512 | 42 |
| `multivector` / 29 tokens | **141,14-147,31** | 253,39-283,87 | **356 027 o** | 29 | — |
| `multivector` / 512 tokens | **2 476,86-2 867,71** | 2 832,81-4 036,32 | **6 483 281 o** | 512 (511 lignes) | — |

- **Preuves :** `flash/data/heads-quarkus-app/head-{sparse,multivector}-{short,long}-rep{1,2,3}.json`
  (+ `meta-*.json`). Les runs open-loop 3 req/s sur texte long, qui ont saturé, sont archivés
  dans `flash/data/heads-quarkus-app/openloop-sature/` (503 `wait_timeout`, 113/120).
- **Lecture honnête :**
  - le sparse est **13× plus petit que le dense** pour un texte court (1 001 o vs 12 937 o) et
    son coût CPU est proche du dense (135 ms vs 134-154 ms) ;
  - le ColBERT coûte **26× le dense en charge utile** (356 Ko vs 12,9 Ko pour 29 tokens) et
    **2,5-2,9 s/doc** sur 512 tokens — c'est le coût du rerank, pas une régression ;
  - p99 long = **25e valeur de 25** : fragile par construction, écrit tel quel ;
  - la latence ColBERT court inclut le parsing JSON côté client (sémantique de `bench.js` ;
    `parseMs` est dans les JSON pour isoler la part client).
- **Détail de forme** : `usage.prompt_tokens=512` mais **511 lignes ColBERT** (le mask exclut
  une position spéciale) — mesuré au smoke et confirmé ici ; `rows == tokens` côté API.

## 4. Saturation mesurée par les têtes (fait produit, pas incident)

À 3 req/s, un texte de 512 tokens en sparse coûte ~2,25 s : la capacité mono-slot est
~0,44 doc/s, donc **3 req/s sature** (113/120 réponses 503 `wait_timeout`, Retry-After 15,
après ~60 s d'attente). Ce n'est pas un bug : c'est la conséquence mesurée de
`inference-slots=1` + `wait-ms=60 s`. **Conséquence produit :** pour des documents longs, le
débit réel est ~0,4-0,5 doc/s par instance et le lot de 64 n'amortit rien au-delà du budget
d'attente. Le smoke v0.3 n'avait vérifié que les formes ; c'est la première mesure de ce coût.

## 5. Smoke du contrat API v0.2.2 (artefact réel) — 27/27 PASS

`flash/data/smoke-quarkus-app/smoke-v022.json` (3e passe ; les 2 premières sont dans
`campagne.log` : deux assertions du harnais étaient fausses — tokens ColBERT à 511 et message
400 imbriqué sous `error.message` — corrigées, aucune n'était un défaut produit).

Preuves vérifiées sur l'artefact : `usage.truncated=false` sur texte court, **`true` sur 4 000
caractères** ; 1024 dims ; sparse index strictement croissants, valeurs > 0 ; ColBERT 511
lignes × 1024 ; **lot ColBERT 16 accepté / 17 → 400** ; **dense 64 accepté / 65 → 400** ;
`encoding_format` inconnu → 400 ; payloads : dense court 12 937 o, dense 64 textes 818 828 o,
ColBERT 16 textes courts 5 694 250 o.

## 6. Avocat du diable — attaques sur mes propres chiffres

1. **L'écart avec le 2026-12-09 n'est pas attribuable.** L'artefact d'hier était l'uber-jar
   (101,68 Mo) et les flags JVM de lancement ne sont pas consignés dans le rapport du 12-09 ;
   aujourd'hui c'est `quarkus-app` + flags jpackage. Deux variables (packaging, flags) ne sont
   pas contrôlées. Le contrôle uber-jar prévu (mêmes flags) **n'a pas été exécuté** —
   suspension de session. Toute phrase du type « la v0.3 accélère le dense » serait fausse.
2. **La machine n'est pas dans le même état** : le 12-09 un serveur Java étranger au repos
   occupait ~4,5 Go de WorkingSet ; cette nuit aucun autre serveur. La pression mémoire de
   l'époque peut expliquer une partie de l'écart (surtout S3, bistable).
3. **S1 rep 1 est systématiquement plus lent** (153,9 ms vs 133,7/135,8 ; p99 367,6) : le warmup
   de 50 requêtes ne suffit pas à effacer complètement le JIT de la première passe. Publier la
   pire passe, jamais la meilleure.
4. **Les têtes ne sont pas comparables au dense du tableau** : le protocole long est séquentiel
   (concurrency 1) et le payload JSON n'est pas la taille binaire. Les chiffres sont étiquetés
   comme tels ; ne pas les mettre dans le même tableau que S1/S2/S3 sans le dire.
5. **Le p99 « long » repose sur 25 points** (et 30 requêtes dont 5 jetées). C'est un ordre de
   grandeur, pas un percentile de production.
6. **Le 503 sparse long est un choix d'architecture**, pas une panne : `wait-ms=60 s` protège la
   latence en rejetant au lieu d'empiler. Mais il révèle que `max-batch=64` n'est pas tenable
   pour 512 tokens — la limite utile est plutôt 8-16 sur ce CPU.
7. **Le payload sparse est petit mais la tête n'est pas un remplacement du dense** : espace et
   sémantique différents (poids lexicaux, score non borné pour `similarity_sparse`).
8. **Aucune mesure TEI le 13/12** : la réserve « cellules de jours différents » du comparatif
   **reste entière**. Ce rapport ne prétend pas que Jing est n°1 aujourd'hui ; il publie des
   cellules Jing datées et rappelle TEI daté du 12/11.

## 7. Incident de session (transparence obligatoire)

Deux suspensions de session ont interrompu la nuit : **~01:26→06:41 (5 h 15)** puis
**~06:48→11:04 (4 h 16)**. Conséquences : (a) le re-run TEI du même jour n'a pu être **tenté
qu'à 11:18**, et il a échoué : conteneur `tei-bge-m3` **vivant** (pas d'OOM), modèle en cours
de chargement (**2,49 GiB/10 GiB à 90 s**, 8,5 % CPU sur un conteneur de diagnostic), mais
`/health` muet après **20 min** alors que la même image avait chargé en **9 min le 2026-12-11**
(7,3-9 min mesurés les 10-11/12) — cause probable : WSL2/Docker Desktop froid après 9 h 30 de
suspension + lecture des 2,3 Go via bind mount Windows ; **à vérifier** par une relance avec
`-WaitMinutes 40` (paramètre ajouté au script). (b) le contrôle uber-jar n'a pas été fait ;
(c) la campagne memclean a exécuté S1-S5 entre 06:41 et 06:48 puis S6 a échoué après 4 h 15
d'attente (résultat S6 déclaré invalide) ; (d) la jambe macOS de la CI, lancée à 01:26, a
attendu son runner et n'a publié ses 4 assets qu'à **05:42:40Z**. Les timestamps des JSON et
des logs permettent de le vérifier ligne à ligne.

## 8. Fichiers produits (tous sous `flash/`)

- `data/dense-quarkus-app/` : 9 JSON de matrice + 3 meta + CSV RSS + logs serveur.
- `data/heads-quarkus-app/` : 12 JSON de têtes + meta + `openloop-sature/` (preuve 503).
- `data/smoke-quarkus-app/` : smoke 27/27 + logs.
- `data/build-avant-summary.txt`, `data/artefacts-locaux.txt`, `data/build-avant.log`,
  `data/build-uberjar.log`.
- `scripts/campagne.ps1`, `scripts/bench-head.mjs`, `scripts/smoke-v022.mjs`,
  `scripts/stress-memory.mjs`, `scripts/memory-clean.mjs`.
- `JOURNAL.md` (chronologie datée), `04-…` voir synthèse.

## 9. Reproduire

```powershell
# depuis la racine du dépôt, machine au repos (aucun java), port 8858 libre
powershell -NoProfile -ExecutionPolicy Bypass -File docs\passe-nuit-excellence-2026-12-13\flash\scripts\campagne.ps1 -Mode smoke -Artifact quarkus
powershell ... -Mode dense -Artifact quarkus -Scenarios s1   # puis s2, s3
powershell ... -Mode heads -Artifact quarkus -Heads sparse -Texts short,long
powershell ... -Mode heads -Artifact quarkus -Heads sparse -Texts long -Sequential -HeadRequests 30 -HeadWarmup 5
# etc. Chaque appel est auto-contenu ; ne jamais lancer deux campagnes en parallèle.
```
