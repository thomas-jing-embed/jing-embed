# 00 — Synthèse FLASH (mesure & production) — Passe Nuit d'Excellence 2026-12-13

**Rédigée par :** lead (session FLASH, mesure & production), 2026-12-13.
**Périmètre :** performance · scalabilité · production (v0.2.2). Les axes sécurité, design,
fonctionnel/stratégie sont couverts par la session Pro (`pro/`, lue et citée ici, pas dupliquée).
**Machine :** AMD Ryzen 5 7520U (4C/8T, AVX2), 16 Go, Windows 11, JDK 25, Node 24.
**Règle tenue :** rien sans mesure datée ; chaque « à vérifier » est marqué ; aucune écriture
hors de `docs/passe-nuit-excellence-2026-12-13/flash/`.

---

## 1. Verdict en une page

1. **LIVRABLE N°1 FAIT : v0.2.2 publiée et vérifiée.**
   Tag annoté `v0.2.2` sur `2febb54` (poussé 00:07), CI run 49038366576 **success**,
   release **12/12 assets**, badge **Latest**, corps EN+ZH **9 426 caractères**, tests
   **98/98** avant (local) et après (CI sur le tag), smoke artefact **27/27 PASS**, intégrité
   d'un asset téléchargé **sha256 OK**. → `03-production-flash.md`
2. **Performance : la v0.2.2 et les têtes v0.3 sont mesurées.**
   S1 p50 **133,7-153,9 ms**, S2 **8,80-8,83 textes/s**, S3 p50 **157,9-186,3 ms**,
   0 rejet sur 2 436 requêtes mesurées, drift ≤ 28,4 ms. Têtes v0.3 (première mesure) :
   sparse **135-138 ms / 1 001 o** (court), **2,25-2,27 s / 1 590 o** (512 tokens) ;
   ColBERT **141-147 ms / 356 027 o** (court), **2,48-2,87 s / 6 483 281 o** (512 tokens).
   → `01-performance-flash.md`
3. **Scalabilité : bornes mémoire v0.3 mesurées, protocoles prêts.**
   Plafond ColBERT 16 en charge : 200, **103 730 299 o** de JSON, **34,9-36,5 s** ;
   17 → 400. File : 64 requêtes de 1,05 Mo → **64/64 rejets** (32 `queue_full` RA60,
   32 `wait_timeout` RA15). Lot sparse 64 × 512 tokens → **503 `wait_timeout` 5/5**.
   Mémoire : **4,40 Go WS / 8,69 Go private au repos**, pic **7,05 Go** sous charge —
   **le chiffre de 1,24 Go n'est pas reproduit**. E4/E6/systemd/Docker/nginx-CI : **prêts,
   non exécutés**. → `02-scalabilite-flash.md`
4. **Ce qui n'a PAS été fait (à dire avant qu'on me le reproche) :** le **re-run TEI le même
   jour** (la réserve « cellules de jours différents » **reste entière**), le **contrôle
   uber-jar** (écart 12-09 vs 13-12 inexpliqué), le **smoke Dockerfile local**, l'exécution
   E4/E6/systemd. Cause principale : **deux suspensions de session** (§4), pas un choix.
5. **Conséquence pour la date du 14/12 :** le binaire est prêt et publiable ; les écarts qui
   restent sont **documentaires** (README EN non patché — hors périmètre d'écriture FLASH) et
   **de preuve** (TEI même jour, GPU, VPS Chine), pas des défauts du binaire. La décision
   elle-même appartient à `pro/question-date-14-12.md` ; je n'ai pas mesuré d'élément qui
   l'invalide.

---

## 2. État par livrable (fait / partiel / non fait)

| Livrable | Statut | Preuve |
|---|---|---|
| v0.2.2 build+tests AVANT | **fait** | `data/build-avant-summary.txt` : 98/98, 18 fichiers surefire |
| v0.2.2 tag + push | **fait** | tag annoté Thomas Jing sur `2febb54`, poussé 00:07 |
| v0.2.2 CI + 12/12 assets | **fait** | run 49038366576 attempt 3 success ; 12 assets ; Latest ; 1 sha256 vérifié |
| v0.2.2 release notes EN/ZH | **fait** | `release-notes-v0.2.2.md` (EN + ZH), publié (9 426 car.) |
| Smoke artefact v0.2.2 (27 checks) | **fait** | `data/smoke-quarkus-app/smoke-v022.json` |
| Matrice dense S1/S2/S3 ×3 (v0.2.2) | **fait** | `data/dense-quarkus-app/` (9 JSON + meta) |
| Latence/payloads sparse | **fait** | `data/heads-quarkus-app/head-sparse-*` |
| Latence/payloads ColBERT | **fait** | `data/heads-quarkus-app/head-multivector-*` |
| Re-run TEI **le même jour** (13/12) | **NON FAIT** | suspension §4 ; réserve comparative intacte |
| Contrôle uber-jar (mêmes flags) | **NON FAIT** | écart 12-09 inexpliqué — **à vérifier** |
| Bornes mémoire v0.3 (arène/file/plafond) | **partiel** | `data/memclean-quarkus-app/` ; S6 invalide (suspension) — **à vérifier** |
| Protocoles E4/E6/systemd/Docker/nginx-CI | **prêts, non exécutés** | `10-protocoles-scalabilite.md`, `scripts/ci-nginx-expose-job.yml` |
| Protocole GPU RunPod/Vast + scripts | **prêt, non exécuté** | `09-protocole-gpu-runpod-vast.md`, `scripts/gpu-bench.sh` |
| Compte rendu d'incidents | **fait** | `JOURNAL.md` + §4 ci-dessous |

---

## 3. Écarts résiduels priorisés (avec preuve et marquage)

### P1 — à traiter avant toute communication de performance

1. **Re-run TEI le même jour : ABSENT.** Les cellules publiées restent Jing 2026-12-09
   (174-179 ms / 7,4-7,9 t/s / 528-1 170 ms) vs TEI 2026-12-11 (186-202 ms / 4,1-4,9 t/s /
   2,5-6,8 s) ; la mesure v0.2.2 du 13/12 (plus rapide) n'a **pas** de cellule TEI du même
   jour en face. Toute phrase « n°1 aujourd'hui » serait sans mesure. **Tentative du 13/12
   à 11:18-11:41 : échec daté** — conteneur vivant, 2,49 GiB chargés à 90 s, `/health` muet
   après 20 min (9 min le 12/11) ; relance conseillée avec `-WaitMinutes 40`.
   *Cause première :* suspension de session 01:26→06:41 puis 06:48→11:04.
2. **Écart 12-09 → 13-12 inexpliqué (×3 en S3).** Deux variables non contrôlées : artefact
   (uber-jar vs quarkus-app) et flags JVM (non consignés le 12-09) ; la machine était aussi
   plus chargée le 12-09 (serveur étranger ~4,5 Go WS). **À vérifier** par le contrôle
   uber-jar avec les flags exacts de production (script prêt : `campagne.ps1 -Artifact uberjar`).
3. **Mémoire : 4,40 Go WS / 8,69 Go private au repos, 7,05 Go sous charge.** Cela contredit le
   chiffre de **1,24 Go** (agent-24, 2026-12-08) et confirme l'ordre de 4,5 Go du 12-09.
   Conséquence : instance ≥ 8 Go, **au plus 2 instances sur 16 Go**. **À vérifier** : méthode
   de mesure (WS vs RSS vs commit, arène ORT, sérialisation JSON) avant de citer un chiffre
   public ; le README ne doit pas citer 1,24 Go.

### P2 — produit / scalabilité (documentés, non bloquants pour le 14/12)

4. **Lot long = 503 attendu** : 64 × 512 tokens sparse → `wait_timeout` à 60,09 s (5/5).
   `max-batch=64` n'est pas tenable pour documents longs ; l'effective batch utile est plus
   proche de 8-16 sur ce CPU. **À documenter** (release notes : fait) et **à vérifier** en
   production (charge réelle, pas le banc).
5. **Drain bloquant** : après un lot long rejeté, le témoin dense suivant reçoit 8/8 × 503 à
   60 s (lot en vol non annulé). Le témoin de récupération manque (S6 invalide) — **à vérifier**
   avant d'affirmer que le service récupère seul.
6. **E4/E6/systemd/Dockerfile/nginx expose** : protocoles/scripts prêts, **aucune exécution**.
   Le job CI nginx expose **dépend d'un fichier non committé** (`docs/deploy/nginx-expose.conf`,
   autre session) : sans commit, il ne peut pas être câblé.

### P3 — cosmétique / documentation

7. **Message d'erreur dense** : un lot dense > 64 renvoie `"... for encoding_format null"`
   (le champ absent est interpolé en « null ») — mesuré au smoke ; cosmétique, **à corriger**
   dans un prochain lot (`EmbeddingsResource` l.86-88).
8. **`sparse.max-entries=2048` est un plafond mort** en config par défaut (42 entrées mesurées
   sur 512 tokens) — le documenter ainsi, ne pas le présenter comme une borne atteignable.
9. **Démarrage à froid 126-147 s** (9 mesures) : à documenter comme limite produit
   (vérification SHA-256 + init ONNX), pas comme un bug.

---

## 4. Incident de session (à lire avant la contre-expertise)

Deux suspensions de session, horodatées par les logs et les JSON :

- **~01:26 → 06:41 (5 h 15)** : après la mise en file du job macOS. Aucune mesure exécutée.
  Le runner macOS a terminé à **05:42:40Z** pendant la suspension (4 assets) — la release
  était donc complète avant la reprise, même si personne ne la vérifiait.
- **~06:48 → 11:04 (4 h 16)** : la campagne `memclean` avait terminé S1-S5 (06:44-06:48) ;
  S6 (témoin de récupération) est resté bloqué puis a échoué après **15 330 663 ms**.
  S6 est **déclaré invalide**, pas recyclé en silence.

Effets : TEI même jour tenté mais échoué (cause datée §3 P1), contrôle uber-jar jamais lancé,
smoke Dockerfile non lancé ; délai de publication du corps de release (11:05) alors que la
release existait depuis 00:26. Tout le reste a été exécuté et daté.

---

## 5. Avocat du diable — ce que la contre-expertise va attaquer, et ma réponse

| Attaque | Réponse |
|---|---|
| « Vous n'avez pas fait le re-run TEI du même jour » | Exact, déclaré (P1), cause datée, réserve publiée ; aucun chiffre TEI du 13/12 n'est affirmé. |
| « Vos chiffres contredisent le 12-09 » | Oui, écart documenté ; artefacts/flags/état machine différents ; **aucune attribution** sans contrôle uber-jar (script prêt). |
| « Le >1,24 Go mémoire est faux/incohérent » | Je le dis : 4,40 Go WS / 8,69 Go private mesurés, contre 1,24 Go antérieur non reproduit ; **à vérifier** par une mesure instrumentée. |
| « Votre pic 7,05 Go attribue à tort l'arène ColBERT » | Je ne l'attribue pas : le pic inclut la réponse 104 Mo et les corps de requête ; le JSON le montre. |
| « Les longues latences séquentielles ne sont pas comparables au S1 » | Exact : protocole séquentiel déclaré, p99 sur 25 points signalé fragile, pas mis dans le tableau S1/S2/S3. |
| « Vous avez modifié les release notes Pro » | Oui, uniquement pour remplacer « jamais mesuré » par les mesures du jour, et ajouter les limites mesurées ; le reste est conservé daté. |
| « Le README n'est pas à jour » | Hors périmètre d'écriture (`flash/`) ; patch Pro prêt (`pro/patch-readme-en-v022.md`) ; fait vrai depuis le tag. |
| « Avez-vous vérifié les 12 assets ? » | Compte API 12/12 + un téléchargement sha256 vérifié ; les 12 téléchargements (≈ 8,4 Go) n'ont pas été faits — déclaré. |
| « Des fichiers hors flash ont-ils été touchés ? » | `git status` final : seuls les fichiers d'autres sessions déjà modifiés/untracked avant la nuit + `flash/` ; aucun contenu hors `flash/` produit par cette session (les caches temporaires `.gh-tmp`/`.tmp-verify` sont supprimés en fin de session). |

---

## 6. Ce que la session Pro apporte (rappel, non rejugé ici)

- Sécurité : 0 P0/P1 sur la surface v0.3, 2 P3 + 1 mesure à faire (`pro/securite-agent.md`).
- Design : README EN patché (à appliquer), About/topics, checklist Thomas (`pro/design-agent.md`,
  `pro/checklist-thomas-lundi-14-12.md`).
- Fonctionnel/stratégie : pitch v2 EN/ZH, HelloGitHub figé, pack VPS Chine, critères de date
  (`pro/fonctionnel-strategie-agent.md`, `pro/question-date-14-12.md`).
- La session Pro a elle-même listé ses limites (verdicts statiques, textes ZH à relire) —
  cohérent avec mes mesures, aucune contradiction relevée sur les bornes statiques
  (arène 32 MiB, sparse ≤ 512, MaxSim) que mes chiffres confirment qualitativement.

---

## 7. Fichiers de cette session (tous sous `flash/`)

- Rapports : `00-synthese-flash.md` (ce fichier), `01-performance-flash.md`,
  `02-scalabilite-flash.md`, `03-production-flash.md`,
  `09-protocole-gpu-runpod-vast.md`, `10-protocoles-scalabilite.md`.
- Notes de release publiées : `release-notes-v0.2.2.md`.
- Données brutes : `data/dense-quarkus-app/`, `data/heads-quarkus-app/`,
  `data/smoke-quarkus-app/`, `data/memclean-quarkus-app/`, `data/memory-quarkus-app/`,
  `data/tei/` (vide : campagne non exécutée), `data/build-*.log`, `data/artefacts-locaux.txt`.
- Scripts : `scripts/campagne.ps1`, `campagne-tei.ps1`, `bench-head.mjs`, `smoke-v022.mjs`,
  `stress-memory.mjs`, `memory-clean.mjs`, `gpu-bench.sh`, `ci-nginx-expose-job.yml`.
- Journal : `JOURNAL.md` (chronologie datée, incidents, décisions).
