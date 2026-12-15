# 04 — Journal d'exécution Flash (2026-12-14)

Une entrée par tâche : id, statut, preuve commande, test, mesure, commit.
Ordre imposé par `pro/02-plan-execution.md`. Gate d'entrée validé à 12:27.

---

## T0.1 — Baseline
- **Statut** : FAIT (2026-12-14 12:27 → 12:29).
- **Commande** : `MAVEN_OPTS='-Duser.home=C:\Users\thoma\Projets\DeepSeekHarness\AppliDeFolie\.mvn-home' mvn -B -ntp "-Dmaven.repo.local=C:\Users\thoma\Projets\DeepSeekHarness\AppliDeFolie\.m2repo" package`
- **Résultat** : `BUILD SUCCESS`, `Tests run: 98, Failures: 0, Errors: 0, Skipped: 0`, 1 min 35 s.
- **Preuve** : `flash/data/baseline.txt` ; log complet `docs/passe-code-2026-12-14/baseline-mvn.log`.
- **Observation** : `git status --short` avant modifications = 3 fichiers suivis modifiés (README_ZH.md,
  docs/LANCEMENT-CHINE.md, docs/STRATEGIE.md) + untracked (docs/L-ASCENSION-JING-EMBED.docx,
  docs/build_ascension_docx.py, docs/cursus/, docs/deploy/nginx-expose.conf, docs/formation-maths/,
  docs/passe-code-2026-12-14/, docs/passe-jour-excellence-2026-12-13/fix-workspace-default.ps1,
  docs/passe-lancement/) — fichiers d'autres sessions, non touchés.
- **Warning** : `Unrecognized configuration key "quarkus.micrometer.binder.jvm.enabled"` (non
  bloquant ; à relire en T17/C-I1).
- **Commit** : aucun (baseline).

## T0.2 — Journal + ETAT
- **Statut** : FAIT (2026-12-14 12:35).
- **Preuve** : ce fichier + `flash/ETAT.md` créés ; dossiers `flash/data/`, `flash/scripts/`.
- **Commit** : aucun (artefacts de dossier de passe, non versionnés — à décider en T22).

---

## T1 — C-C1 : message « encoding_format null »
- **Statut** : FAIT (2026-12-14 12:40).
- **Test ajouté** : `EmbeddingsResourceTest.oversizedBatchWithoutEncodingFormatNamesFloatInMessage`
  (lot 65 sans `encoding_format` → 400, message exact avec `encoding_format float`).
- **Avant/après** : rouge `Actual: … for encoding_format null …` (`flash/data/T1-red.log`) →
  vert (`flash/data/T1-green.log`).
- **Correctif** : `EmbeddingsResource.java` — `request.encodingFormat() == null ? "float" :
  request.encodingFormat()` dans le message de dépassement de lot.
- **Build complet** : 99/99 vert, BUILD SUCCESS (`flash/data/T1-package.log`).
- **Commit** : `9f40246` — `fix(api): show float instead of null in the 400 batch-size message (C-C1)`.

## T2 — C-C6 : écho tronqué du champ invalide
- **Statut** : FAIT (2026-12-14 12:44).
- **Test ajouté** : `EmbeddingsResourceTest.oversizedEncodingFormatEchoIsTruncatedInMessage`
  (`encoding_format` de 200 chars → 400, écho = 64 chars + `…(tronqué)`).
- **Avant/après** : rouge (200 chars réémis, `flash/data/T2-red.log`) → vert
  (`flash/data/T2-green.log`).
- **Correctif** : `EmbeddingsRequest.java` — constante `ECHO_MAX_CHARS = 64` + helper `echo()`
  utilisé par `outputHead()`. Message final borné : 146 caractères (le plan disait « ≤ ~100 » à
  titre indicatif ; l'écho est bien borné à 64 + marqueur).
- **Build complet** : 100/100 vert, BUILD SUCCESS (`flash/data/T2-package.log`).
- **Commit** : `ad55711` — `fix(api): cap the echoed invalid encoding_format to 64 characters (C-C6)`.

## T3 — C-C3 : `usage.truncated` vrai dès le pré-découpage
- **Statut** : FAIT (2026-12-14 12:49).
- **Tests ajoutés** : `OnnxEmbeddingEnginePreTruncationTest` (4 tests, sans modèle) : texte court
  intact, texte à la limite exacte non coupé, texte 16 384 → coupé à 4 096 + drapeau, constante
  `PRE_TRUNC_CHARS_PER_TOKEN == 8`.
- **Avant/après** : rouge (compilation sans `preTruncate`/`PreTruncation`, `T3-red.log`) → vert
  (`T3-green.log`).
- **Correctif** : `OnnxEmbeddingEngine.java` — extrait `PRE_TRUNC_CHARS_PER_TOKEN = 8`, record
  `PreTruncation(text, truncated)`, méthode package-private `preTruncate(String, int)` ;
  `tokenizeChunk` pose `truncated[i] = true` dès que la coupe s'applique.
- **Non-régression réelle** : smoke T19 (`16 384 × "a"` → `usage.truncated=true`).
- **Build complet** : 104/104 vert, BUILD SUCCESS (`flash/data/T3-package.log`).
- **Commit** : `f38ca46` — `fix(engine): flag usage.truncated when the pre-truncation cut applies (C-C3)`.

## T4 — C-C4 : `created` stable
- **Statut** : FAIT (2026-12-14 12:55).
- **Test ajouté** : `EmbeddingsResourceTest.modelsCreatedIsStableAcrossCalls` (deux appels à 1,1 s
  d'écart → même `created`).
- **Avant/après** : rouge `expected: <1797248418> but was: <1797248420>` (`T4-red.log`) → vert
  (`T4-green.log`).
- **Correctif** : `EmbeddingsResource.java` — champ `private final long modelCreated =
  System.currentTimeMillis() / 1000;` (instant du bean), utilisé par `/v1/models` ; le bean est
  bien un singleton (test stable sans annotation de scope ajoutée).
- **Note Q1bis** : changement observable aligné OpenAI, noté au journal ; revert = une ligne.
- **Build complet** : 105/105 vert, BUILD SUCCESS (`flash/data/T4-package.log`).
- **Commit** : `36baf0f` — `fix(api): keep /v1/models created stable at bean creation time (C-C4)`.

## T5 — C-A5 : Retry-After par tête
- **Statut** : FAIT (2026-12-14 12:58).
- **Test ajouté** : `DynamicBatchingEngineTest.retryAfterColbertUsesTheColbertBatchCap` — moteur
  lent multi-têtes (1,2 s/lot), file ColBERT (plafond 1 texte/lot) : rejet `QUEUE_FULL` avec
  `retryAfter ≥ 10` attendu (file 10 + en vol 1). Le dense reste à 7 (test existant
  `queueOverflowRejectsFast` toujours vert).
- **Avant/après** : rouge `Retry-After par tête ColBERT attendu ≥ 10, reçu : 7` (`T5-red.log`)
  → vert, 14/14 tests de la classe (`T5-green.log`).
- **Correctif** : `DynamicBatchingEngine.java` — `dynamicRetryAfter(OutputHeads head)` divise par
  `maxBatchFor(head)` ; les deux appels de `submit` passent `head`.
- **Build complet** : 106/106 vert, BUILD SUCCESS (`flash/data/T5-package.log`).
- **Commit** : `38a8ef1` — `fix(batching): compute Retry-After with the rejected head's batch cap (C-A5)`.

## T6 — C-A6 : contrôle de taille avant découpage
- **Statut** : FAIT (2026-12-14 13:06).
- **Tests ajoutés** : `denseResultSizeMismatchFailsTheWholeBatchCleanly` et
  `headsResultSizeMismatchFailsTheWholeBatchCleanly` (moteur renvoyant n−1 vecteurs → toute la
  requête échoue avec `IllegalStateException("engine result size mismatch")`).
- **Avant/après** : rouge `IndexOutOfBoundsException: toIndex = 2` (`T6-red.log`) → vert,
  16/16 tests de la classe (`T6-green.log`).
- **Correctif** : `DynamicBatchingEngine.java` — contrôle `result.*().size() == allTexts.size()`
  (vecteurs/entrées + `tokenCounts` + `truncated`) en tête de `completeDense` et `completeHeads` ;
  l'exception est propagée à toutes les futures par le `catch` de `execute`.
- **Build complet** : 108/108 vert, BUILD SUCCESS (`flash/data/T6-package.log`).
- **Commit** : `f4895d5` — `fix(batching): fail the whole batch when the engine returns a short result (C-A6)`.

## T7 — C-A4 : double-check `running` après `offer`
- **Statut** : FAIT (2026-12-14 13:09).
- **Test ajouté** : `DynamicBatchingEngineTest.closeSubmitRaceNeverLeavesAClientHanging` — 500
  itérations × 4 submits virtuels concurrents à `close()`, wait-ms=60 s, plafond 2 s par itération ;
  causes admises : succès, `SHUTTING_DOWN`, `WAIT_TIMEOUT`.
- **Avant/après** : rouge « itération 1 : un submit est resté bloqué > 2 s » (`T7-red.log`, avec
  l'ancien moteur de test) → vert 3 runs de suite (`T7-green-run1..3.log`).
- **Ajustement de test** : moteur de test `IgnoreInterruptEngine` (« ONNX-like » : un lot en cours
  n'échoue pas sur l'interrupt de `close()`) — sans lui, flake `IllegalStateException: interrupted`
  venant du moteur de test, pas du code (runs 2/3 avant ajustement).
- **Correctif** : `DynamicBatchingEngine.java` — `state` de l'item conservée dans `pending` ;
  si `!running` après `queue.offer` et `queue.remove(pending)` vrai → décompte chars +
  `SHUTTING_DOWN` 120 s (métrique `not-running`).
- **Build complet** : 109/109 vert, BUILD SUCCESS (`flash/data/T7-package.log`).
- **Commit** : `9272fb4` — `fix(batching): re-check running after offer to end the close/submit race (C-A4)`.

## T8 — C-H3 : exceptions dans les logs MCP
- **Statut** : FAIT (2026-12-14 13:15).
- **Correctif** : `EmbeddingMcpTools.java` — 5 sites `LOG.errorf("MCP tool X failed: %s", e.getMessage())`
  → `LOG.errorf(e, "MCP tool X failed")` (la stacktrace est conservée).
- **Incident & correction** : un passage PowerShell `Set-Content` a ajouté un BOM → compilation
  rouge (`illegal character: '\ufeff'`), BOM retiré (diff final = 5 lignes exactement).
- **Test** : aucun changement de comportement — build complet 109/109 vert
  (`flash/data/T8-package.log`).
- **Commit** : `46484ba` — `fix(mcp): log the exception with MCP tool failures (C-H3)`.

## T9 — C-I3 : validation + timeout du sampler RSS
- **Statut** : FAIT (2026-12-14 13:24).
- **Test ajouté** : `DelegatingEmbeddingEngineValidationTest.rssRefreshSecondsDoitEtreAuMoins1`
  (1 et 60 OK ; 0 et −5 → `IllegalStateException` nommant `rss-refresh-seconds`). Test rouge avant
  correctif : méthode `validateRssRefreshSeconds` inexistante (`T9-red.log`).
- **Correctif** : `DelegatingEmbeddingEngine.java` — `@ConfigProperty("jingembed.metrics.rss-refresh-seconds")`
  + méthode pure `validateRssRefreshSeconds(long)` appelée dans `init()` ; `WindowsRssProbe.java` —
  `p.waitFor(30, SECONDS)` sinon `destroyForcibly()`, lecture de la sortie APRÈS la sortie du
  process (sortie < 100 o), interruption restaurée.
- **Tests** : `WindowsRssProbeTest` 3/3 vert ; 4/4 sur les deux classes (`T9-green.log`).
- **Build complet** : 110/110 vert, BUILD SUCCESS (`flash/data/T9-package.log`).
- **Commit** : `312274f` — `fix(metrics): validate the RSS sampler interval and bound the sampler wait (C-I3)`.

## T10 — C-D4 : bump MCP 2.1.1
- **Statut** : FAIT (2026-12-14 13:20).
- **Correctif** : `pom.xml` — `<mcp.version>2.1.0</mcp.version>` → `2.1.1` (+ commentaire
  cohérent) ; `THIRD-PARTY-NOTICES.md` — version quarkus-mcp-server-http 2.1.0 → 2.1.1
  (exigé par C-D4 de la revue).
- **Téléchargement** : 2.1.1 récupéré depuis Maven Central (local `.m2repo` n'avait que 2.1.0 ;
  `Invoke-WebRequest`/`curl.exe` échouent sur ce poste mais node fetch et Maven OK).
- **Build complet** : 110/110 vert, BUILD SUCCESS (`flash/data/T10-package.log`).
- **Smoke MCP 14/14** : reporté en T19 (phase 4) comme prévu au plan.
- **Commit** : `b112cd7` — `build(mcp): bump quarkus-mcp-server from 2.1.0 to 2.1.1 (C-D4)`.

## T11 — C-J2 : `timeout-minutes` sur les jobs CI
- **Statut** : FAIT (2026-12-14 14:23).
- **Correctif** : `.github/workflows/release.yml` — `timeout-minutes: 45` sur `build-test`,
  `build-gpu`, `nginx-e2e` ; `timeout-minutes: 120` sur `release`.
- **Validation** : `yq` absent, PyYAML absent → relecture manuelle du diff (4 lignes ajoutées,
  indentation des jobs vérifiée) ; la CI du prochain push validera (push interdit sans accord).
- **Build complet** : 110/110 vert, BUILD SUCCESS (`flash/data/T11-package.log`).
- **Commit** : `e2d1ffd` — `ci: bound every job with timeout-minutes (C-J2)`.

## T12 — C-J3 : URL de doc systemd
- **Statut** : FAIT (2026-12-14 14:28).
- **Correctif** : `docs/deploy/jing-embed.service` — `Documentation=https://github.com/jing-embed/jing-embed`
  → `https://github.com/thomas-jing-embed/jing-embed` (1 ligne, diff vérifié).
- **Build complet** : 110/110 vert, BUILD SUCCESS (`flash/data/T12-package.log`).
- **Commit** : `a6f81db` — `docs(deploy): fix the systemd Documentation URL (C-J3)`.

---

## Phase 2 — correctifs de concurrence plus profonds

## T13 — C-A2 : fermeture après le worker
- **Statut** : FAIT (2026-12-14 15:20).
- **Test ajouté** : `DynamicBatchingEngineTest.closeWaitsForTheWorkerBeforeClosingTheDelegate` —
  moteur `SlowNonInterruptibleEngine` (11,5 s, ignore les interrupts comme un `session.run` natif,
  `AtomicBoolean closed` + `batchFinished`) ; assertions : `close()` ≥ 11 s, worker fini avant le
  retour, délégué fermé, future du lot complétée en succès ; test existant
  `closeUnblocksPendingAndRejectsNew` conservé vert.
- **Écart au plan justifié** : le plan disait 5 s ; 5 s < ancien `join(10 s)` donc le défaut ne se
  démontre pas. 11,5 s > 10 s : rouge `close() a rendu la main avant la fin du lot (10000 ms)`
  (`T13-red.log`) → vert 3 runs (`T13-flake-run1..3.log`).
- **Correctif** : `DynamicBatchingEngine.java` — `close()` : `running=false`, `worker.interrupt()`,
  `worker.join()` **sans timeout**, puis fermeture du délégué seulement après (workerAlive=false).
- **Config/README** : `application.properties` — `quarkus.shutdown.timeout=90s` (lot pire cas
  mesuré 60,09 s + marge ; valeur à VALIDER par E6 non exécuté au 2026-12-14) ; README —
  nouvelle sous-section « Graceful shutdown (drain) » sous Run.
- **Q5 (défaut (a))** appliqué : attente illimitée du lot courant. **Journal** : borne d'arrêt =
  durée du lot courant (≤ ~60-90 s pire cas).
- **Flake corrigé** : le package a révélé un flake de mon test T5 (`retryAfter` 9 au lieu de ≥10,
  `queuedTexts` incrémenté après l'offer → retard de quelques unités). Scénario élargi (file 30,
  36 soumissions, seuil ≥ 15), 3 runs verts (`T5-robust-run1..3.log`) — durcissement inclus dans
  le commit T13 (les deux ne peuvent pas être séparés sans commit rouge).
- **Build complet** : 111/111 vert, BUILD SUCCESS (`flash/data/T13-package.log`).
- **Commit** : `a8e00e6` — `fix(batching): wait for the worker before closing the delegate; set shutdown timeout (C-A2)`.

## T14 — C-A1 + C-A3 : comptabilité exacte de la file
- **Statut** : FAIT (2026-12-14 15:20).
- **Tests ajoutés** (3) : `timedOutItemStillCountsAgainstTheCharBudget` (rouge avant :
  `le texte mort doit rester compté dans la file ==> expected: <60> but was: <0>`),
  `workerDrainLeavesQueuedCharsAndQueueDepthAtZero` (garde), `concurrentAdmissionsNeverExceedTheCharBudget`
  (16 threads × 100 chars, budget 1000, 30 lot long → ≥ 6 refus char-limit, admis ≤ 10).
  Les tests 2 et 3 passaient déjà avant le correctif : le code faisait `addAndGet` PUIS check
  (pas check-then-act) — la borne d'admission tenait, le défaut mesurable était la fuite du
  compteur au timeout (C-A1) ; C-A3 est rendu atomique par `accumulateAndGet` (+ rollback).
- **Correctif** : `DynamicBatchingEngine.java` — `Pending.chars` ; admission
  `queuedChars.accumulateAndGet(chars, …)` → > limite : rollback + `QUEUE_FULL` ; le décompte
  est fait par l'OUVRIER aux 4 sites du runLoop (spillover repêché, drain, take, fenêtre) +
  vidange finale ; le `finally` du client ne décompte plus ; invariant écrit en commentaire.
  `metrics.requestWait` reste dans le finally.
- **Non-régression** : `charLimitRejetteLesTextesTropLongs`, `charLimitEstCompteeAvecLaBonneCause`
  verts ; 21/21 `DynamicBatchingEngineTest` (`T14-green.log`).
- **Build complet** : 114/114 vert (`T14-package.log`).
- **Commit** : `ac54c45` — `fix(batching): account queued chars until the worker removes the item (C-A1, C-A3)`.
- **Mesure S1** : reportée à T21 (phase 4) — la phase 2 n'est pas considérée livrée avant ce
  comparatif ; commits locaux uniquement, aucun push.

---

## Phase 3 — tests MCP + nginx

## T15 — C-G1 : tests MCP en CI (aucune dépendance nouvelle)
- **Statut** : FAIT (2026-12-14 15:30).
- **Fichier créé** : `src/test/java/io/jingembed/McpToolsQuarkusTest.java` (QuarkusTest, moteur
  hash du profil de test) — client JSON-RPC Streamable HTTP en rest-assured pur, protocole
  copié du smoke réel `docs/passe-jour-excellence-2026-12-13/scripts/mcp-smoke.mjs`
  (initialize → notifications/initialized → tools/list | tools/call ; réponse JSON ou SSE
  `data:` ; header `mcp-session-id` suivi s'il est émis).
- **10 tests / ~30 assertions** : les 5 outils listés ; `embed("bonjour")` → model hash-512,
  dimension 512, embedding[512] ; `similarity` ∈ [0,1] ; `embed_sparse` et `similarity_sparse`
  et `rerank` → erreur explicite « …unavailable… » sur moteur hash (le message réel vient de
  `IllegalArgumentException: Head X unavailable — engine without multi-head support`, pas
  « available: float » comme le plan l'imaginait : `DelegatingEmbeddingEngine` implémente
  toujours MultiHeadEmbeddingEngine) ; `rerank` 21 docs → « too many documents » ; query
  blanche → erreur ; `embed` blanc → erreur ; `similarity` blanc → erreur.
- **Détail protocole** : `rerank` exige l'argument `top_k` (schéma MCP) — comme dans le smoke
  de référence ; premier run : 3 erreurs « Missing required argument: top_k », corrigé.
- **Build complet** : 124/124 vert (`T15-package.log`).
- **Commit** : `326a41c` — `test(mcp): cover the 5 MCP tools over /mcp in CI (C-G1)`.

## T16 — C-J1 : sonde de bascule exemptée dans la config de référence + CI
- **Statut** : FAIT (2026-12-14 15:40) ; **validation CI en attente du push** (interdit sans accord).
- **Correctifs** : `docs/deploy/nginx.conf` — ajout des `location = /v1/ready`,
  `/q/health/live`, `/q/health/ready` hors `limit_req` (aligné sur nginx.fleet.conf l.171 et
  nginx-expose.conf l.101) ; `.github/workflows/release.yml` job `nginx-e2e` — nouveau pas
  « Sondes exemptées du rate limiting (bascule sous flood) » : flood 60 requêtes en fond +
  `curl -sf /v1/ready | grep -q '"status":"ok"'` ×3 + `/q/health/live` 200 pendant le flood.
- **Validation locale** : `nginx` absent du poste → pas de `nginx -t` local ; accolades
  équilibrées (9/9), diff relu ; relecture YAML (yq/PyYAML absents).
- **Build complet** : 124/124 vert (`T16-package.log`).
- **Commit** : `6aa5b56` — `fix(deploy): exempt the failover and SmallRye probes from rate limiting; test under flood (C-J1)`.

## Fin de phase 3 (T15-T16)
- Tests : 124/124 verts (98 baseline + 26 nouveaux). Commits locaux : `9f40246` → `6aa5b56`.
- Preuve end-to-end `nginx-e2e` : nécessite un push (non autorisé) → consigné `EN ATTENTE DE PUSH`.

---

## Phase 4 — mesures sur serveur réel

## T17 — C-I1 : doublon `jvm_gc_pause_seconds` dans `/q/metrics`
- **Statut** : FAIT (2026-12-14 15:27) — **résultat : AUCUN DOUBLON, aucun code changé**.
- **Campagne** : `powershell -NoProfile -ExecutionPolicy Bypass -File flash/scripts/t17-metrics.ps1`
  (verrou `.bench-lock` try/finally, serveur hash port 8858, scrape, kill de SON PID, verrou
  libéré, port rendu libre). Machine THOMAS, date 2026-12-14 15:27, git HEAD `6aa5b56`,
  flags production, `-Djingembed.engine=hash` ; artefact `target/quarkus-app/quarkus-run.jar`
  sha256 `501c3e01…` (`flash/data/t17-meta.json`).
- **Résultat brut** : `flash/data/metrics-scrape.txt` (20 624 o) — 74 familles `# TYPE`
  distinctes, **aucune famille émise deux fois** ; `jvm_gc_pause_seconds` : **0** ligne
  `# TYPE` (famille absente, donc pas de doublon possible).
- **Accident & correction** : premier essai en échec — en PowerShell 5.1, le stderr d'un natif
  (node fetch pendant que le serveur n'écoute pas encore) lève une erreur quand
  `ErrorActionPreference=Stop` ; helper `Invoke-Fetch` (Continue + `$LASTEXITCODE`) ajouté ;
  deuxième essai CAMPAGNE-OK.
- **Observation à transmettre (hors plan, non modifiée)** : la config
  `quarkus.micrometer.binder.jvm.enabled=true` est signalée « Unrecognized configuration key »
  par Quarkus 3.40.1.2 (warning au démarrage) — ligne sans effet, mais les binders JVM par
  défaut émettent bien les familles `jvm_*` (vérifié dans le scrape). Aucune action (périmètre).
- **Acceptation** : `metricsShape` (dans `MetricsQuarkusTest`) verte dans le package 124/124.
- **Commit** : aucun (C-I1 non confirmé).

## T18 — C-B1 : protocole d'attribution mémoire (2 runs × 2 variantes)
- **Statut** : FAIT (2026-12-14 15:34 → 15:56).
- **Protocole** : `flash/scripts/t18-memory.ps1` (verrou `.bench-lock` try/finally, serveur int8
  port 8858 flags production + `-Djingembed.model.dir=<repo>\.models`, échantillon toutes les
  2 s — 1 s pendant la requête — WS/private/virtual, corrélation logs `ONNX warmup done` /
  `Jing-Embed ready`, 30 s repos, requête dense 64 × ~512 tokens via `t18-request.mjs`, puis
  attente de la fin RÉELLE du lot ouvrier (healthz `queueDepth==0 && lastBatchAgeMs<3000`,
  car le client expire à 60 s alors que l'inférence continue), 30 s après, scrape `/q/metrics`
  final). Données : `flash/data/T18-reference/run{1,2}/`, `T18-reduced/run{1,2}/`,
  synthèse `flash/data/T18-synthese.json`.
- **Découverte de protocole** : la requête dense 64×512 dure ~150 s d'inférence pure
  (`jingembed_inference_duration_seconds_sum`, count=1, batch_size=64) → le client reçoit
  503 `wait_timeout` à ~60,5 s (wait-ms=60 s) dans TOUS les runs ; le lot s'exécute quand
  même (metrics). Protocole complété (phase `drain`) pour ne mesurer le « après » réellement
  qu'après la fin du lot. Run préliminaire sans drain archivé `T18-reference/run1-prelim/`.
- **Chiffres (machine THOMAS, 2026-12-14, 2 runs par variante, artefact quarkus-app)** :

  | variante | run | cold start | warmup | repos WS | repos private | pic WS | pic private | après WS | après private | inférence 64×512 |
  |---|---|---|---|---|---|---|---|---|---|---|
  | référence (warmup plein) | 1 | 152,4 s | 141,7 s | 4 139,9 Mo | 4 453,9 Mo | 6 170,9 Mo | 8 691 Mo | 4 264,9 Mo | 8 691 Mo | 150,7 s |
  | référence | 2 | 156,8 s | 145,9 s | 4 353,9 Mo | 4 453 Mo | 6 616,3 Mo | 8 689,1 Mo | 3 877,5 Mo | 8 689,1 Mo | 154,7 s |
  | réduit (1 texte court) | 1 | 10,7 s | 81 ms | 1 141,8 Mo | 1 237,4 Mo | 4 359,7 Mo | 4 448,3 Mo | 4 359,7 Mo | 4 448,3 Mo | 148,4 s |
  | réduit | 2 | 8,7 s | 99 ms | 1 151,3 Mo | 1 237,4 Mo | 4 357,4 Mo | 4 447,4 Mo | 4 357,4 Mo | 4 447,4 Mo | 149,9 s |

  (client : 503 wait_timeout à 60,39-60,68 s dans les 4 runs ; virtual pic 14,43 Go en
  référence, 10,18 Go en réduit ; jars sha : référence `501c3e01…`, variante réduite
  `82e251a7…` ; le rebuild post-revert donne un autre sha — builds non reproductibles au
  bit près, mêmes sources.)
- **Conclusion honnête** : l'hypothèse n°1 de la revue (« le warmup force l'arène au pire
  cas → 8,7-9,1 Go au repos ») est **infirmée telle quelle** : au repos après warmup PLEIN,
  private = 4,45 Go (WS 4,14-4,35 Go) ; les 8,69-9,11 Go n'apparaissent qu'APRÈS un lot
  dense 64×512 (ce qui explique le 9,11 Go de l'audit 13/12 : il suivait une préchauffe
  longue). La variante réduit : repos 1,24 Go, après lot long 4,45 Go, cold start 8,7-10,7 s
  au lieu de 152,4-156,8 s, inférence du 1er lot long 148,4-149,9 s vs 150,7-154,7 s
  (comparable, pas plus lente). Coût non mesuré : latence d'un PREMIER appel court
  (init des kernels) avec warmup réduit → à mesurer (S1) avant tout commit.
- **Q2 (défaut appliqué : publier, ne rien committer)** : variante patchée localement
  (`warmup()` = `List.of("Jing-Embed warmup")`), 2 runs, **REVERTÉE** (`git checkout`), rebuild
  du code committé 124/124 ; aucun fichier de la variante dans les commits.
- **Commit** : aucun (Q2 défaut).

## T19 — C-C3 (smoke réel) + T10 (smoke MCP) : `smoke-t19.mjs` augmenté
- **Statut** : FAIT (2026-12-14 16:03).
- **Campagne** : `flash/scripts/t19-smoke.ps1` (verrou, serveur int8 port 8858 flags production,
  kill de SON PID, verrou libéré). Machine THOMAS ; jar sha `56bdbc71…` (rebuild post-revert T18).
- **Fichier** : `flash/scripts/smoke-t19.mjs` (nouveau, les originaux 13/12 intacts) = les 27
  assertions de smoke-v022 + 3 assertions C-C3 (`{"input":"a"×16384}` → 200,
  `usage.truncated=true`, 1024 dims) + les 14 assertions MCP de mcp-smoke.mjs.
- **Résultat** : **44/44 PASS** (`api=30`, `mcp=14`), `failures=0`, ready en 155,5 s ;
  JSON daté `flash/data/T19/smoke-t19.json` + `meta.json`.
- **Preuves** : C-C3 réel = `usage.truncated=true` sur le texte de 16 384 caractères ;
  MCP 14/14 après bump 2.1.1 (T10) et tests CI (T15).
- **Commit** : aucun (mesure).

## T20 — C-D1 : saturation rerank MCP (protocole securite-agent §3.5)
- **Statut** : FAIT (2026-12-14 16:09 → 16:26) ; variante sémaphore mesurée puis **revertée**.
- **Campagne** : `flash/scripts/t20-rerank.ps1` + `t20-rerank.mjs` (verrou, serveur int8 port
  8858 flags production, allow-remote=false ; 3 répétitions du pire cas rerank query 512 tokens
  + 20 docs × 512 tokens ; concurrence 1/5/10/20 avec 10 témoins `embed` 1 texte lancés pendant
  la saturation ; échantillonnage CPU/WS/private du process java toutes les 2 s). 8 cœurs.
  Données : `flash/data/T20-nosemaphore/` (service committé) et `flash/data/T20-semaphore2/`
  (variante `RERANK_MAX_CONCURRENT = 2`, non committée).
- **SANS sémaphore** (`T20-nosemaphore`) :
  - repos : témoin `embed` n=20 → **p50 249,8 ms, p99 676,3 ms** (0 erreur) ;
  - **pire cas rerank : 3/3 ok, appel complet 55,8-59,6 s, inférence réelle 46,6-50,0 s**
    (batch 21 textes = 2 chunks internes 16+5) — à ~0-4 s de la limite wait-ms=60 s ;
  - concurrence : c=1 → rerank ok 58,5 s, **témoin p50 49,1 s (×196,6 le repos, 10/10 servis)** ;
    c=5 → rerank 1/5 ok, autres 60 s → `overloaded` ; **témoin 10/10 en erreur** (wait_timeout) ;
    c=10 → 1/10 ok ; témoin 10/10 erreurs ; c=20 → 1/20 ok ; témoin 10/10 erreurs ;
  - CPU : 62,6 % des 8 cœurs (c=1), 80,4 % (c=5), 77,5 % (c=10), 71,2 % (c=20) ; heap JVM
    utilisé ~10-20 Mo après (l'arène ONNX est du natif) ; `jingembed_batch_size_current` etc.
    dans `metrics` non scrapés pendant — CPU/mémoire brutes dans `cpu-mem.csv`.
- **VARIANTE sémaphore=2** (`T20-semaphore2`, `tryAcquire(200 ms)` → `overloaded` cause
  `rerank_busy`, revertée) :
  - repos p50 182,9 ms ; pire cas 3/3 ok, 58,1-61,9 s (inférence 49,3-50,8 s) ;
  - c=1 → rerank 67,2 s, témoin p50 57,6 s (×315) ; c=5/10/20 → 1/c ok, les autres rejetés en
    **236-290 ms** (au lieu de 60 s) ; **témoin 10/10 erreurs malgré tout** (c=5/10/20).
  - **Conclusion** : le sémaphore borne à 2 les reranks exécutés et rejette vite les excès, mais
    **ne corrige pas la famine du témoin** : la cause racine est le worker unique de batching
    immobilisé ~49 s par un lot ColBERT 21 textes (head-of-line blocking), pas la concurrence
    MaxSim.
- **Q6 (défaut appliqué : rien committé, valeur proposée consignée)** : proposition à Thomas —
  ne pas committer le sémaphore seul ; si une protection est voulue, elle exige un worker/une
  file dédiés au rerank (ou un rejet quand la file est occupée) + une note de limites README
  « un rerank pire cas monopolise le batching ~50 s » ; valeur proposée = 2 (à re-mesurer après
  un vrai correctif). Variante patchée, buildée (124/124), mesurée, puis `git checkout` ; rebuild
  du code committé 124/124 (`T20-revert-build.log`) ; aucun fichier de la variante committé.
- **Acceptation** : rapport daté « coût pire cas = 55,8-59,6 s ; dégradation témoin = ×196,6 à
  c=1, indisponible (10/10 timeouts) à c≥5 ».
- **Commit** : aucun (Q6 défaut).

## T21 — référence de performance post-changements (S1, garde-fou final)
- **Statut** : FAIT (2026-12-14 16:33 → 16:39).
- **Protocole identique au 13/12** (`t21-s1.ps1`, verrou, serveur int8 flags production,
  préchauffe 1 lot 16c×64, S1 open-loop 3 req/s × 120, warmup 0, 3 reps, drift ≤ 50 ms) ;
  JSON : `flash/data/T21/` (s1-rep1..3.json, prechauffe-16c64.json, meta.json). Commit
  courant `6aa5b56`, jar sha `cb7935f1…`.
- **S1 courant** : p50 **184,85 / 216,89 / 198,18 ms** (p99 307,4 / 432,4 / 303,4 ms ; drift
  13,5 / 20,7 / 17,4 ms ; 120/120 ×3) ; préchauffe p50 2245,5 ms.
- **Écart vs 13/12** (p50 133,69-153,87 ms, commit `2febb54`) : **+18,3 % à +40,9 %** (> +5 %).
  → contrôle A/B **le même jour** avec le baseline d'avant la passe (worktree détaché `29d8079`,
  artefact buildé, même protocole, `flash/data/T21-baseline/`) : p50 **198,55 / 193,05 /
  200,77 ms** (préchauffe p50 2820 ms). Le baseline d'aujourd'hui est donc lui aussi
  ~+25-30 % plus lent que le 13/12 ; le courant et le baseline se chevauchent
  (-7 % à +12 % courant vs baseline) → **aucune régression attribuable aux changements** ;
  la dérive vs 13/12 est environnementale (préchauffe 13/12 1714 ms vs 2245-2820 ms le 14/12).
- **Bisect T13/T14** : non nécessaire après l'A/B même jour (parité) — l'écart au 13/12 est
  reproduit par le baseline d'aujourd'hui. Pas de commit de phase 2 retiré.
- **Commit** : aucun (mesure) ; worktree baseline supprimé après relevé.

---

## Questions Thomas (03-questions-pour-thomas.md : AUCUNE décision écrite) — défauts appliqués

### Q1 — C-C2 (rejet des scalaires) : défaut = PRÉPARER sur branche de travail, ne pas committer
- Branche `flash/q1-cc2-scalaires` créée dans un worktree séparé `.work-q1-cc2`
  (HEAD `8dd4cd4`, **aucun commit** ; modifications laissées dans l'arbre de travail).
- Diff : `EmbeddingsRequest.texts()` refuse Number/Boolean (plus de stringification) ;
  tests : `embeddingsAcceptScalarEntries` remplacé par `embeddingsRejectScalarEntries` (400,
  message exact) + `tokenArrayEntriesAreRejected` (`{"input":[1,2,3]}` → 400).
- Validation dans le worktree : `EmbeddingsResourceTest` **23/23 vert** (`flash/data/Q1-variant-test.log`).
- Patch exporté : `flash/data/Q1-cc2-scalaires.patch`. **Rien dans main.**
- À décider par Thomas : (a) rejeter (committer la branche) ou (b) conserver la stringification.

### Q2 — C-B1 : défaut = mesurer/publier, ne rien committer → T18 (fait, variante revertée).

### Q3 — C-E1 : défaut = message d'erreur enrichi seul (option b)
- **Commit `266b635`** : `ModelConfig.verifyFileIntegrity` — le message « Integrity violation »
  nomme désormais le fichier (chemin absolu) et donne la commande de purge exacte
  (Windows `del`, Linux/macOS `rm`) + rappel d'épinglage ; **pas** de re-téléchargement auto.
- Test `ModelConfigTest.integrityVerification` étendu (chemin, « Delete it », `del`, `rm`) —
  6/6 vert (`flash/data/Q3-test.log`) ; build 124/124 (`Q3-package.log`).

### Q4 — C-H2 : défaut = refuser `hf-mirror.com`, documenter
- Aucune modification de l'allowlist (huggingface.co / modelscope.cn uniquement).
- **Commit `8dd4cd4`** : README — `hf-mirror.com` non accepté ; int8 en Chine =
  HuggingFace (VPN) ; sans VPN → fp32 `BAAI/bge-m3` + ModelScope.
- Note : `README_ZH.md` (do-not-touch) contient encore « hf-mirror prévu en v0.2.2 »
  (désormais périmé) — signalé, non modifié.

### Q5 — C-A2 : défaut (a) attente illimitée du lot courant → appliqué en T13 (`join()` sans
timeout + `quarkus.shutdown.timeout=90s`).

### Q6 — C-D1 : défaut = rien committé, valeur proposée consignée → T20 (sémaphore=2 mesuré
puis reverté ; proposition : ne pas committer seul, cause racine = worker unique bloqué ~49 s).

### Q7 — C-I4 : défaut (b) traduction des logs après le lancement → rien fait.

### Q8 — C-J5 : défaut (b) archiver sous `docs/` avec une note
- **Commit `349ca53`** : `git mv scripts/push-public.ps1 → docs/deploy/archive/push-public.ps1`
  + `docs/deploy/archive/README.md` (note) ; **commit `d9c582e`** : bannière
  « ARCHIVÉ / NE PAS L'EXÉCUTER » en tête du script.
- Référence historique périmée dans `docs/lancement/MESSAGE-NOUVELLE-DISCUSSION.md` laissée
  telle quelle (message historique).

## T22 — Clôture Flash
- **Statut** : FAIT (2026-12-14 16:50) → `flash/ETAT.md` = **EXECUTION-TERMINEE**.
- **Build final** au HEAD `d9c582e` : 124/124 vert, BUILD SUCCESS (`flash/data/T22-final-package.log`).
- **git status** : seules modifications suivies = `README_ZH.md`, `docs/LANCEMENT-CHINE.md`,
  `docs/STRATEGIE.md` (autres sessions, jamais touchées) ; untracked = fichiers des autres
  sessions + `docs/passe-code-2026-12-14/` (cette passe) + `.work-q1-cc2/` (worktree Q1).
- **Commits** : 20 commits locaux depuis `29d8079` ; **aucun push, aucun tag, aucune release**.
- **Vérif finale** : `.bench-lock` absent, port 8858 libre, aucun serveur résiduel.

---

## Décisions prises après délégation de Thomas (2026-12-14 ~17:00 → 17:20)
Thomas (message : « Je te suis dans tes décisions ») a délégué les décisions restantes.

- **Q1 → option (a) : committé `9264a00`** — `EmbeddingsRequest.texts()` rejette toute entrée
  non-chaîne (Number/Boolean/tableau) → 400 explicite ; tests `embeddingsRejectScalarEntries`
  + `tokenArrayEntriesAreRejected` (remplace `embeddingsAcceptScalarEntries`) ; 23/23 sur la
  classe, **125/125 global**. Patch UTF-8 re-exporté via `cmd /c git diff` (la redirection
  `>` de PowerShell 5.1 écrit en UTF-16 et `git apply` le refuse) ; branche/worktree Q1
  supprimés après application.
- **Q2 → option (a) : committé `a5f324a`** — `warmup()` = 1 texte court ; mesure
  complémentaire avant décision (`flash/data/Q2-reduced-warmup*/`, scripts
  `q2-first-requests.*`) :
  - run 1 : cold start 11,73 s ; dense court #1 **785,2 ms** puis 393,9 → 287,7 → 260,9 → 225,0 ;
    sparse #1 204,7 ms ; colbert #1 351,7 ms ; S1 p50 204,1 / 209,4 / 210,5 ms (p99 532 / 1305 /
    1266 ms — bruit machine : Docker Desktop + navigateurs actifs, préchauffe 2317 ms) ;
  - run 2 : cold start 8,03 s ; dense court #1 **520,1 ms** puis 192,6 → 175,6 → 169,1 → 190,1 ;
    sparse #1 209,2 ms ; colbert #1 215,8 ms ; S1 p50 148,8 / 183,8 / 188,6 ms (p99 273 / 320 /
    353 ms ; préchauffe 1909 ms).
  → surcoût unique ~0,3-0,5 s au premier appel court, aucun mur ; S1 dans la plage du jour
  (T21 184,9-216,9 ; baseline même jour 193,0-200,8). README mis à jour : attribution mémoire
  réconciliée (idle 4,45 Go / post-lot-long 8,69-9,11 Go avec warmup plein ; 1,24 / 4,45 avec
  warmup réduit), cold start (~9-12 s vs 127-147 s), re-mesure S1 post-passe avec A/B même
  jour, note de limite rerank (Q6).
- **Q6 → pas de commit du sémaphore** ; limite documentée dans le README (`a5f324a`) : pire
  cas 55,8-59,6 s, témoin ×196 à c=1, timeouts c≥5, sémaphore=2 inefficace sur la famine.
- **Push** : `git push origin main` — `29d8079..a5f324a main -> main` (22 commits ; aucun tag,
  aucune release) ; escalade danger-full-access accordée pour Git Credential Manager.
- **CI** sur `a5f324a` (run 49331328983) : `build-test` ✅, `build-gpu` ✅, `nginx-e2e` ✅
  (dont le nouveau pas « Sondes exemptées du rate limiting (bascule sous flood) »), `release`
  skipped (pas de tag). La preuve end-to-end T16 est acquise.
- **Aucun tag/release** : v0.2.2 reste l'artefact du 22/12 ; v0.2.3 à décider après le
  lancement (ou avant le gel si le propriétaire des matériaux de lancement/README_ZH suit).

## Fin de phase 1 (T1-T12)
- 12/12 tâches faites, 110/110 tests verts (98 baseline + 12 nouveaux), 12 commits locaux
  (`9f40246` → `a6f81db`), aucun push/tag/release.
- Aucun fichier do-not-touch touché ; aucun fichier d'une autre session modifié.

---
