# 02 — Axe SCALABILITÉ (session FLASH) — bornes mesurées et protocoles prêts

**Rédigé :** 2026-12-13 (session FLASH). **Machine :** voir `01-performance-flash.md`.
**Artefact :** `quarkus-app` du commit `2febb54` (v0.2.2), port 8858, mêmes flags JVM.
**Statut global :** les **bornes mémoire v0.3 sont mesurées** (avec une réserve de session,
§2.4) ; les protocoles **E4 / E6 / systemd / Dockerfile / CI nginx expose sont prêts mais
NON exécutés** (fichiers cités §3). Le smoke Dockerfile local n'a pas été lancé.

## 1. Verdict exécutif

1. **Plafond ColBERT 16 mesuré en charge, pour la première fois** : une requête de 16 documents
   de 512 tokens est acceptée (200) et renvoie **103 730 299 octets de JSON** en
   **34,9-36,5 s** (4 mesures : 3 dans le stress de 01:16, 1 dans memclean à 06:44).
   17 documents → **400** (message nommant `jingembed.colbert.max-batch`).
2. **Arène sparse : jamais le facteur limitant.** 42 entrées par document de 512 tokens,
   payload 1 590 o : la mémoire sparse est négligeable. En revanche **le CPU l'est** :
   64 × 512 tokens dans une requête dépasse les 60 s d'attente → **503 `wait_timeout`**
   (60,09 s, Retry-After 15), **5 fois sur 5** entre 01:16 et 06:45.
3. **File (`queue-char-limit` 2^25 = 33 554 432 caractères) mesurée** : 64 requêtes
   concurrentes de 64 × 16 384 caractères (64 1,05 Mo) → **64/64 rejets**, dont
   **32 `queue_full` (Retry-After 60)** et **32 `wait_timeout` (Retry-After 15)**.
   Cohérent avec la limite : ~32 requêtes de 1,05 M caractères ≈ 33,6 M caractères admis.
4. **Drain bloquant, fait nouveau** : après un lot sparse 64 × 512 tokens rejeté en attente,
   le témoin dense suivant reçoit **8/8 × 503 `wait_timeout` à 60 s** : le lot en cours n'est
   pas annulé et continue d'occuper le slot unique. Ce n'est pas une fuite, c'est le prix de
   `inference-slots=1` + un lot géant.
5. **Mémoire : alerte.** Au repos après chargement + préchauffe : **WorkingSet 4 402 Mo,
   private 8 685 Mo**. Pic sous charge ColBERT/file : **WS 7 050 Mo, private 8 743 Mo**.
   Le chiffre de **1,24 Go** cité par l'audit du 2026-12-08 **n'est pas reproduit** ; le
   2026-12-09 mesurait déjà ~4,5 Go (uber-jar). **À vérifier avant toute publication d'un
   chiffre RSS** : méthode de mesure, arène ORT, pages partagées, sérialisation JSON.
6. Conséquence dimensionnement : à 4,4 Go WS au repos et >7 Go sous charge, **une instance
   par machine ≥ 8 Go** (la recommandation STRATEGIE §6 palier 0 est confirmée) ; **au plus
   deux instances** sur une machine 16 Go, et jamais sous charge ColBERT simultanée.

## 2. Résultats détaillés

### 2.1 Plafond ColBERT (arène) — `memclean`, 06:44:14-06:44:57

| Mesure | Valeur | Preuve |
|---|---|---|
| Requête | 16 textes × 512 tokens, `encoding_format=multivector` | `memclean-quarkus-app/memory-clean.json` |
| Statut | 200 | idem |
| Réponse | **103 730 299 o** de JSON, 511 lignes/document | idem |
| Durée | **36 461 ms** (corps 35 584 ms, parse client 807 ms) | idem |
| Répétitions | 3 × (34 924 / 36 027 / 36 128 ms) à 01:16 | `memory-quarkus-app/stress-memory.json` |
| Lot 17 | **400**, message « maximum is 16 for encoding_format multivector » | `smoke-quarkus-app/smoke-v022.json` |

Arène binaire théorique : 16 × 511 × 1 024 × 4 = **33,5 Mo** — la réponse JSON pèse 3× plus
que l'arène (sérialisation de 8,4 M de floats). **La mémoire de la réponse est le vrai coût**,
pas l'arène : à documenter comme limite de conception (pas de pagination).

### 2.2 Sparse long et file — saturation reproductible

| Test | Résultat | Preuve |
|---|---|---|
| 1 requête 64 × 512 tokens sparse | **503 `wait_timeout`** après 60 092 ms, Retry-After 15 | `memclean-quarkus-app` S3 |
| 4 requêtes séquentielles 64 × 512 tokens sparse | **4/4 × 503 `wait_timeout`** | `memory-quarkus-app` C |
| 64 requêtes concurrentes 64 × 16 384 car. | **64/64 × 503** : 32 `queue_full` RA 60 + 32 `wait_timeout` RA 15 | `memclean-quarkus-app` S5 |
| Témoin dense 8 × 16 courts, avant charge | 8/8 × 200, p50 10 250 ms (128 textes à ~8 t/s) | `memclean-quarkus-app` S1 |
| Témoin dense après le lot sparse rejeté | **8/8 × 503 `wait_timeout`** (60 s) | `memclean-quarkus-app` S4 |
| Témoin de récupération après drain | **INVALIDE** (session suspendue 4 h 15, statut 0) | `memclean-quarkus-app` S6 |

Lecture : `queue-char-limit` **fonctionne** (32 rejets immédiats `queue_full`), mais les 32
requêtes admises (≈ 33,6 M caractères, sous la limite) **patientent 60 s puis sont rejetées en
`wait_timeout`** — le lot de 64 × 512 tokens qu'elles déclenchent ne tient pas dans le budget.
La file protège la mémoire, pas la latence au-delà de 60 s.

### 2.3 Mémoire (WorkingSet / private, échantillonnage 400 ms)

| Moment | WorkingSet | Private | Preuve |
|---|---|---|---|
| Au repos, modèle chargé, file vide (après préchauffe) | **4 402 Mo** | **8 685 Mo** | `memclean-quarkus-app/meta-clean.json` |
| Pic sous charge (ColBERT 16 longs + file) | **7 050 Mo** | **8 743 Mo** | idem |
| Après la charge | 4 845 Mo | — | idem |
| Pendant S2 dense (512/512, 3 reps) | 4 546-4 554 Mo | 8 698-8 701 Mo | `dense-quarkus-app/meta-s2.json` |
| Stress v1 (01:16-01:26, lots 64 longs) | pic 7 306 Mo | 8 773 Mo | `memory-quarkus-app` (log) |

**Réserve explicite :** ces chiffres sont des WorkingSet Windows, pas un RSS page-cache-propre.
Le pic de 7,05 Go inclut la sérialisation de la réponse 104 Mo, les 64 corps de requête de
1,05 Mo et les lots longs — il n'est pas attribuable à la seule arène ColBERT. **« À vérifier »** :
refaire la mesure avec un outil qui distingue mémoire privée commit / working set / pages
partagées (le chantier métriques ORT est ouvert).

### 2.4 Incident de mesure (transparence)

La campagne `memclean` a démarré à **06:41:35**, exécuté S1-S5 de 06:44:14 à 06:48:23, puis la
session a été **suspendue 4 h 16** : le témoin S6 a échoué après **15 330 663 ms** (connexion
morte). Les chiffres S1-S5 sont datés et lisibles dans le JSON ; **S6 est déclaré invalide**,
et le pic « après charge » (4 845 Mo) a été lu à la reprise à 11:04 — à ne pas surinterpréter.

## 3. Protocoles prêts, non exécutés (livrables de préparation)

| Élément | Fichier | Statut |
|---|---|---|
| E4 — linéarité 2 machines | `10-protocoles-scalabilite.md` §1 | **prêt** ; piège `limit_req 10 r/s` identifié (doit être levé pour le test de débit) |
| E6 — bascule douce SIGTERM (0×5xx) | `10-protocoles-scalabilite.md` §2 | **prêt** ; comportement codé `SHUTTING_DOWN` + Retry-After 120, drain Quarkus à mesurer |
| systemd Linux réel | `10-protocoles-scalabilite.md` §3 | **prêt** (commandes exactes, mapping `JINGEMBED_MODEL_DIR` marqué à vérifier) |
| Dockerfile Linux | `10-protocoles-scalabilite.md` §4 | **prêt** ; smoke local **NON exécuté** (suspension de session) |
| Job CI nginx expose | `scripts/ci-nginx-expose-job.yml` | **prêt** ; dépendance bloquante : `docs/deploy/nginx-expose.conf` doit être committé (fichier d'une autre session) |
| GPU RunPod/Vast.ai | `09-protocole-gpu-runpod-vast.md` + `scripts/gpu-bench.sh` | **prêt** ; exécution après accord de dépense ; CUDA 13/cuDNN 9 = inconnue n°1 |

**Aucun de ces protocoles n'a été exécuté cette nuit** : E4/E6 exigent 2 VPS Linux ; systemd
exige un VPS ; le smoke Dockerfile local a été empêché par la suspension. Les commandes sont
prêtes à copier, avec leurs critères d'acceptation.

## 4. Avocat du diable

1. **Le pic 7,05 Go n'est pas l'arène** : il mélange sérialisation JSON (104 Mo), 64 corps de
   requête et lots longs. Ne pas écrire « ColBERT consomme 2,6 Go de plus » : c'est faux tel
   quel ; écrire « le pic de la campagne sous charge ColBERT+file est 7,05 Go, attribution à
   faire ».
2. **Le 503 sparse 64-longs est un test au-delà de la capacité** : 64×512 tokens sur un slot
   unique = >60 s de calcul ; le rejet est le comportement attendu. La conclusion utile est
   « le lot max n'est pas atteignable pour des documents longs », pas « le serveur tombe ».
3. **Le témoin S4 à 8×503** est une conséquence du lot précédent encore en vol — il prouve le
   drain bloquant, pas une panne. Il manque le témoin de récupération (S6 invalide) : **ne pas
   affirmer que le serveur récupère sans mesure** — c'est précisément « à vérifier ».
4. **La mesure 1,24 Go vs 4,4 Go** : deux méthodes, deux époques, deux artefacts. Le chiffre
   1,24 Go (agent-24, 2026-12-08) doit être retiré des affirmations publiques tant que
   l'écart n'est pas expliqué.
5. **E4/E6 non exécutés** : la doctrine « le débit se multiplie par les machines » reste une
   prédiction, pas une mesure du 2026-12-13. Le protocole lève le piège du rate-limit, mais
   aucun chiffre de linéarité n'existe encore.

## 5. Reproduire

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File docs\passe-nuit-excellence-2026-12-13\flash\scripts\campagne.ps1 -Mode memclean -Artifact quarkus
```
Puis, sur 2 VPS : voir `10-protocoles-scalabilite.md` (E4/E6), et `ci-nginx-expose-job.yml`
pour le job de validation de l'exposition.
