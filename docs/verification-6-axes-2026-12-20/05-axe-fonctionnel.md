# 05 — Axe fonctionnel : chaque promesse du README contre le comportement réel

> Agent « fonct » — mission Champion « vérification 6 axes avant communication », 2026-12-20 soir.
> Périmètre : README.md (main @ `3ee3168`, C1-C5 fusionnés) confronté à `src/main/java/**`,
> `src/test/**` (131 tests) et aux données de campagne datées. **Distinction systématique** entre le
> **binaire PUBLIÉ v0.2.3** (gelé, tag `53b3d9c`, le plus récent que les utilisateurs téléchargent) et
> **main** (`3ee3168`, correctifs C1-C5 qui vivront dans la PROCHAINE release).
> Méthode : lecture du code (ressources, moteurs, batching, MCP, filtres), des tests (nommés dans le
> tableau), des données datées ; selftests `node scripts/hybrid.mjs --selftest` et
> `node scripts/eval/scoring.mjs --selftest` exécutés ce soir (zéro réseau, lecture seule) — les deux
> verts. Aucun build, aucun serveur, aucune campagne (contrainte commune) ; aucun git write.

---

## 1. Verdict exécutif

**Le socle fonctionnel promis par le README est PROUVÉ : aucune promesse ne s'effondre.** Les 11 axes
tiennent sur le code, et la grande majorité sur « code + test + donnée datée » : les 3 moteurs et le
fail-fast de chargement, la table de config (défauts conformes), les 12 endpoints REST/Quarkus, les
5 outils MCP sur `/mcp`, la validation d'entrée (400, jamais de découpage), `encoding_format`
float/sparse/multivector avec caps 64/2048/16, le 400 explicite « tête absente » (jamais de repli
silencieux), les 503 causaux (Retry-After + `error.cause`), la recette RRF k=60 (`hybrid.mjs`,
selftest vert, `scoring.mjs` partagé par les outils de campagne), le rerank « EXPERIMENTAL » documenté
(22/26 int8, 23/26 fp32, 26/26 RRF — chiffres conformes aux rapports datés 2026-12-19), le cap 20 docs
du rerank MCP et son coût 55,8-59,6 s (données T20 datées 2026-12-14), l'absence de télémesure (aucun
texte journalisé — seul client réseau = téléchargeur de modèle), no-store/nosniff/gzip/4 Mo, l'AGPL
cohérente (LICENSE + CONTRIBUTING DCO + THIRD-PARTY-NOTICES + pom), et les promesses §China launch
(RESULTAT-2026-12-12 : 4 pins, fail-closed, 2,3 Go, 1024 dims, 1,9 s/embedding, warmup 191 s, « pas
testé depuis un réseau chinois »).

**Trois inexactitudes documentaires** sont proposées en correction (§3), dont une seule touche au
binaire publié : le paragraphe `encoding_format`/truncation (« one L2-normalized 1024-dim vector per
real token », « never silent ») **n'est pas exact pour v0.2.3** — l'export int8 sert 511 vecteurs pour
512 tokens (le 512e n'existe pas dans le tenseur) dont un vecteur EOS nul (norme 0), avec
`usage.truncated=false` ; `main` filtre les vecteurs nuls (C2) mais le cap 511 de l'export demeure et
le README ne le mentionne nulle part (seule la recette-hybride §7 le documente). Les deux autres :
« queue_full (7 s) » est le **plancher** d'une formule dynamique [7, 60] s (04d9105) jamais documentée
au README ; et la table de configuration omet `jingembed.colbert.max-batch` / `jingembed.sparse.max-entries`
(présents dans la prose) tandis que « no blank entries » est vrai pour les chaînes vides mais pas pour
les chaînes blanc-espace (acceptées côté REST, tokenisées en `<s>` seul).

**10 demandes de sonde** déposées pour les promesses comportementales sans test automatisé
([F1]-[F10] dans `mesures-demandees.md`, §4 les liste). Verdict global : **GO fonctionnel** pour la
communication, sous réserve d'appliquer les 3 corrections documentaires avant le gel du 21/12.

---

## 2. Tableau promesse-par-promesse

Légende verdicts : **PROUVÉ** = code + test ou donnée datée ; **CODE-SEUL** = code vérifié mais aucun
test → test manquant (§4) + demande de sonde ; **INEXACT** = la promesse est incomplète/fausse pour le
binaire publié → correction exacte au §3.

| # | Promesse (source README) | Preuve (code / tests / données) | Verdict | Écart |
|---|---|---|---|---|
| 1.1 | Engines : `onnx` défaut = bge-m3 int8 gpahal, 1024 dims, MIT, ~570 Mo | `DelegatingEmbeddingEngine` défauts (repo gpahal/bge-m3-onnx-int8, engine=onnx) ; THIRD-PARTY-NOTICES (weights MIT) ; README tailles mesurées 2026-12-07 | PROUVÉ | — |
| 1.2 | int8 sert les 3 têtes (dense+sparse+colbert) | Têtes découvertes du graphe (`OnnxEmbeddingEngine.load` : findName dense_vecs/sparse_vecs/colbert_vecs) ; donnée datée : campagne C3 2026-12-20 « model outputs: [dense, sparse, colbert] » + passe-qualite 01 (int8 3 têtes, 3 modes mesurés) | PROUVÉ | — |
| 1.3 | BAAI fp32 ~2,3 Go, dense-only, espace DIFFÉRENT (cos ≈ 0,98, mesuré 2026-12-08), « never mix both spaces » | Avertissement au chargement `OnnxEmbeddingEngine` L214-218 ; données : `docs/passe-perfection-2026-12-08/perf-comparatif.md` (0,982814/0,984402/0,983342 vs torch, 2026-12-08/09) ; china-test : `Available heads [DENSE]`, 2 266 820 608 o | PROUVÉ | Le README dit « token embeddings + CLS pooling » : en réalité le serveur consomme la sortie `sentence_embedding` pré-poolée de l'export (pooling dans le graphe BAAI, pas côté serveur) — formulation à préciser, pas une fausseté |
| 1.4 | ModelScope fp32 (mainland China, no VPN) | Allowlist `ModelConfig.requireValidBaseUrl` (modelscope.cn) ; RESULTAT-2026-12-12 : téléchargement réel complet + SHA vérifiés | PROUVÉ | — |
| 1.5 | `hash` = déterministe, sans sens, 0 téléchargement, smoke seulement | `HashEmbeddingEngine` (sign hashing SHA-256, L2-normalisé) ; `VectorsTest.hashEngineDeterministicAndNormalized` | PROUVÉ | — |
| 1.6 | « Startup fails loudly — no silent fallback » (échec de chargement → arrêt) | `DelegatingEmbeddingEngine.init()` : exception → startup Quarkus aborté (aucun catch→repli) ; `ExecutionProviderTests.cudaIndisponibleEchoueAvantToutTelechargement`, `modeleSansEmpreinteRefuseParDefaut` ; CUDA fail-fast L109-141 | PROUVÉ (sous-chemins testés ; pas de test e2e « load cassé → arrêt ») | — |
| 2.1 | Table de config : chaque propriété existe, défaut + description conformes (engine, dim, model.repo/revision/file/extra-files/base-url/dir/expected-sha256/allow-unpinned, max-tokens, max-batch, max-chars, inference-slots, execution-provider, cuda.device-id, batching.*, allow-remote, api-token, health.*, metrics.*) | `application.properties` + défauts code `DelegatingEmbeddingEngine`/`EmbeddingsResource` comparés un à un : tous conformes (revision=2b34e84d…, queue-char-limit=33554432, wait-ms=60000, etc.) ; validation au démarrage (20+ contrôles dans `init()`, `StartupChecks`, `onStart`) | PROUVÉ | **2 clés citées dans la prose mais ABSENTES de la table** : `jingembed.colbert.max-batch` (16) et `jingembed.sparse.max-entries` (2048) → correction §3.3. Nuance : repo/file/base-url/revision vivent en défaut CODE (commentés dans le .properties), pas en lignes actives |
| 2.2 | Mapping `JINGEMBED_*` (non-alphanum → `_`, majuscules) | SmallRye Config (mapping intégré) ; preuve d'usage datée : CI `release.yml` L57 `JINGEMBED_ENGINE=hash` sur le binaire packagé + RESULTAT-2026-12-12 (7 variables `JINGEMBED_MODEL_*` appliquées réellement) | PROUVÉ | Pas de test exhaustif des ~20 clés → sonde [F10] |
| 3.1 | POST /v1/embeddings OpenAI-compatible, `input` string\|liste | `EmbeddingsResource.embeddings` + `EmbeddingsRequest.texts()` ; `EmbeddingsResourceTest.embeddingsSmoke`, `embeddingsAcceptSingleString`, `densePathIgnoresUnknownFieldsStill` | PROUVÉ | — |
| 3.2 | GET /v1/models (shape OpenAI, `created` stable) | `EmbeddingsResource.models` ; `modelsHasOpenAIShape`, `modelsCreatedIsStableAcrossCalls` | PROUVÉ | — |
| 3.3 | GET /v1/health (status, model, dimension) | `EmbeddingsResource.health` ; `healthJson` | PROUVÉ | — |
| 3.4 | GET /v1/healthz + /v1/ready (JSON détaillé, 200 ok / 503 degraded) | `healthBody` + `HealthEvaluator.ready` ; `healthz`, `readyReturnsOkJson`, `HealthChecksMappingTest` (6 tests), `healthzOkAvecQueueCapacityZero` | PROUVÉ | — |
| 3.5 | GET /q/health/live + /q/health/ready (SmallRye : liveness=worker, readiness=worker+queue+stall) | `WorkerLivenessCheck` (@Liveness), `WorkerReadinessCheck` (@Readiness) ; `MetricsQuarkusTest.smallryeHealth` | PROUVÉ | — |
| 3.6 | GET /q/metrics (jingembed_* + JVM/process/HTTP/MCP binders, jeton requis si allow-remote) | `JingMetrics` (12+ mètres jingembed_*), `application.properties` (binders JVM/HTTP/MCP activés), `MetricsTokenFilter` ; `metricsShape`, `metricsSansJeton401`, `metricsAvecJeton200`, `cheminPersonnaliseProtegeAussi` | PROUVÉ | — |
| 3.7 | MCP `/mcp` avec 5 outils (embed, similarity, embed_sparse, similarity_sparse, rerank) | `EmbeddingMcpTools` (5 × @Tool), extension quarkus-mcp-server-http 2.1.1 (root-path `mcp` par défaut) ; `McpToolsQuarkusTest.toolsListContainesLesCinqOutils` (tools/list réel JSON-RPC) | PROUVÉ | — |
| 4.1 | « single inference pass, never split » ; > max-batch 64 → 400 | Rejet API avant moteur (`EmbeddingsResource` L87-92) + découpage interne ONNX par maxBatch ; `oversizedBatchIsRejected`, `oversizedBatchWithoutEncodingFormatNamesFloatInMessage`, `oversizedSingleHeadRequestIsProcessedWhole`, `concurrentRequestsAreMergedAndServedInOrder` | PROUVÉ | — |
| 4.2 | « usage reports real token counts » | Somme des `tokenCounts` (ids réellement tokenisés, post-troncature) ; test API sur moteur hash `usageCountsRealTokens` (7 = 2+2+3) | CODE-SEUL | **Pas de test API avec le moteur ONNX** (vrais ids) → test manquant + sonde [F2] |
| 4.3 | « no blank entries, no token arrays » | `EmbeddingsRequest.texts()` rejette null/vide/scalaires/listes de nombres (Q1/C-C2) ; `blankInputIsRejectedWithOpenAIErrorShape`, `nullEntryIsRejected`, `embeddingsRejectScalarEntries`, `tokenArrayEntriesAreRejected`, `tokenArrayEntryIsRejected` | PROUVÉ (nuance) | REST rejette les chaînes **vides**, PAS les blanc-espace (acceptées → `<s>` seul) ; MCP rejette les deux (`isBlank`) → correction §3.4 |
| 4.4 | max-chars 16 K REST + MCP | Contrôle REST `text.length() > maxChars` + contrôle dans les 5 outils MCP ; `oversizedTextIsRejected` (16385 → 400) | CODE-SEUL | Test REST ✓ mais **aucun test MCP** du max-chars → sonde [F6] |
| 5.1 | encoding_format : float défaut, sparse (index→poids croissants, ≥0, cap 2048), multivector (ColBERT, vecteur L2-normalisé 1024d par token réel, `tokens` = compte, cap colbert.max-batch 16) | `EmbeddingsRequest.outputHead()` (défaut float) ; `readSparseRow` (agrégation par token_id, ReLU, top-2048, tri croissant) ; `readColbertRow` + `ColbertVector` ; `unknownEncodingFormatIsRejected` | PROUVÉ (sauf frontière 512 — voir 6.1) | Cap 2048 appliqué dans le code mais **non testé** → sonde [F7]. « 42 entries sur 512 tokens » : donnée 01-performance-flash (2026-12-13) L81 ✓ |
| 5.2 | ColBERT cap 16 → 17 = 400 | `colbertBatchCapIs16` (message exact avec nom de la clé) + `EmbeddingsResource` L86-92 | PROUVÉ | — |
| 5.3 | Tête absente = 400 explicite, jamais de repli silencieux | `EmbeddingsResource` L116-126 (400 listant `available heads` + `model outputs`, C3) ; `sparseHeadUnavailableOnHashEngineIsExplicit400`, `multivectorHeadUnavailableOnHashEngineIsExplicit400` ; donnée fp32 : china-test « Available heads [DENSE] » | PROUVÉ | v0.2.3 (gelé) n'a PAS la liste `model outputs` dans le 400 (C3 = post-gel) — la promesse « 400 explicite » tient quand même dans les deux versions |
| 6.1 | « Truncation is explicit… usage.truncated true sinon false — never silent » | Drapeau posé par `tokenizeChunk` (pré-découpage C-C3 + coupe à max-tokens) et servi pour les 3 têtes (L110-112, L148-150) ; `OnnxEmbeddingEnginePreTruncationTest` (4 tests), `HeadBatchTest.anyTruncated*`, smoke 2026-12-13 (truncated=true sur 4 000 chars) ; texte > 512 tokens → 511 pour colbert mesuré (logs DEBUG + 01-performance-flash « 512 (511 lignes) ») | **INEXACT pour le binaire publié** (v0.2.3) | v0.2.3 sert 511 vecteurs pour 512 tokens (le 512e n'existe pas dans l'export int8) dont un **vecteur EOS nul (norme 0, pas L2-normalisé)**, avec `usage.truncated=false` — le README (tag ET main) n'en dit rien ; `main` filtre les vecteurs nuls (C2) mais le cap 511 demeure → correction §3.1. Aucun test API `truncated=true` → sonde [F1] |
| 7.1 | 503 : Retry-After causaux queue_full 7 s / wait_timeout 15 s / shutting_down 120 s / slots_full 1 s + `error.cause` | `InferenceBusyException` (4 raisons, valeurs), `ErrorMappers.busy` (Retry-After + cause) ; `DynamicBatchingEngineTest.queueOverflowRejectsFast` (7 s), `waitTimeoutRejetteApresLeBudget` (15 s), `closeUnblocksPendingAndRejectsNew` (120 s), `MetricsQuarkusTest.overloadedCounterDeterministe` (HTTP 503 + Retry-After 7 + cause queue_full) | PROUVÉ (nuance) | `queue_full` = **plancher 7 s d'une formule DYNAMIQUE** `max(7, min(60, (file+vol)÷maxBatch × EMA du temps de lot))` (`dynamicRetryAfter`, tests `retryAfterDynamiqueEstimeLaVidange`, `retryAfterColbertUsesTheColbertBatchCap`) — le README ne documente pas la formule → correction §3.2. `slots_full` 1 s : code seul, jamais mesuré → sonde [F5] |
| 7.2 | 503 sans Retry-After = nginx (discriminateur) | Serveur : Retry-After toujours posé (`ErrorMappers`) ; nginx : `limit_req_status 503` sans en-tête ajouté (`docs/deploy/nginx.conf`), CI `nginx-e2e` (release.yml, vrai nginx + vrai flood) | PROUVÉ (structurel) | Le CI vérifie les codes 503 mais pas l'ABSENCE d'en-tête Retry-After → sonde [F8] |
| 8.1 | Recette RRF k=60 : dense+sparse → top-K → MaxSim optionnel (`scripts/hybrid.mjs`) | Script lu ligne à ligne : encode float + sparse, `rankBy`, fusion `1/(60+rang)`, rerank optionnel top-K ; **selftest exécuté ce soir : SELFTEST-OK** (exemple A/B/C calculé à la main = recette-hybride §2) ; cohérent avec recette-hybride §4 | PROUVÉ | — |
| 8.2 | `scripts/eval/scoring.mjs` partagé (C5) | Fichier présent sur main avec selftest (exécuté : SELFTEST-OK) ; importé par `eval-zh.mjs`, `eval-zh-variants.mjs`, `analysis/scoring-diff.mjs` | PROUVÉ | `hybrid.mjs` n'importe PAS encore scoring.mjs (copies locales, en-tête : « branché APRÈS le gel du 22/12 ») — état assumé, à solder |
| 8.3 | recette-hybride §7 : rerank EXPÉRIMENTAL (22/26 int8, 23/26 fp32, vs 26/26 RRF, mesuré 2026-12-19) | §7 lu : chiffres conformes aux rapports `01-resultats.md` (23/26 · 26/26 · 22/26, gelé 53b3d9c) et `05-decision.md`/`04-rejeu-variantes.md` (fp32 23/26) ; README L508-514 idem (C7) | PROUVÉ | — |
| 9.1 | Rerank MCP : cap 20 documents | `RERANK_MAX_DOCS = 20` ; `rerankRefuseAuDelaDeVingtDocuments` (21 → « too many documents ») | PROUVÉ | — |
| 9.2 | Coût pire cas 55,8-59,6 s (T20, 2026-12-14) documenté au README | README L437-445 + données `docs/passe-code-2026-12-14/flash/data/T20-nosemaphore/t20-rerank.json` (inference 46,6-50,08 s, ×196,57) + ETAT/contre-revue (55,82/59,62/59,55 s) | PROUVÉ | — |
| 10.1 | No telemetry / textes jamais loggés | Revue exhaustive des 33 LOG.* : uniquement compteurs/raisons/noms, jamais de contenu texte ; seul client réseau = `ModelDownloader` (démarrage) ; FAQ « fully offline-capable » : aucun autre appel sortant | PROUVÉ (inspection de code conclusive) | Pas de test automatisé possible réellement (revue code) |
| 10.2 | Cache-Control: no-store ; nosniff ; gzip ; corps 4 Mo | `application.properties` : `quarkus.http.header."Cache-Control".value=no-store`, `"X-Content-Type-Options".value=nosniff`, `quarkus.http.enable-compression=true`, `quarkus.http.limits.max-body-size=4m` | CODE-SEUL | Aucun test d'en-têtes/de corps → sonde [F3]/[F4] |
| 10.3 | « MCP DNS-rebinding protection with Origin validation » | Pas dans le code Jing-Embed : c'est la protection INTÉGRÉE de quarkus-mcp-server-http 2.1.1 — vérifié dans le jar : `dns-rebinding-check.enabled` **par défaut true** (`McpHttpServerRuntimeConfig$Http`, `HttpMcpServerRecorder`) | PROUVÉ (extension, défaut actif, non configuré par Jing-Embed) | Aucun test Jing-Embed ne l'exerce → sonde [F9]. Formulation README à préciser (« fourni par l'extension MCP, actif par défaut ») |
| 10.4 | AGPL-3.0 : LICENSE, CONTRIBUTING (DCO `git commit -s`), THIRD-PARTY-NOTICES cohérents | LICENSE = GNU AGPL v3.0 (661 l.) ; pom `<licenses>` AGPL-3.0 ; CONTRIBUTING = AGPL + DCO ; NOTICES = Quarkus/Netty/DJL Apache-2.0, ORT + weights bge-m3 MIT, cohérents | PROUVÉ | — |
| 11.1 | §China launch : chemin ModelScope prouvé localement 2026-12-12 (pinned revision + 4 SHA, fail-closed, ~2,3 Go, 1024 dims) | `docs/passe-excellence-2026-12-10/data/china-test/RESULTAT-2026-12-12.md` : révision e44369c5…, 4 empreintes, téléchargement 2 266 820 608 o, SHA vérifiés, 200/1024 dims | PROUVÉ | — |
| 11.2 | « not yet tested from a mainland network » | RESULTAT-2026-12-12 §Limite honnête + conclusion (« depuis la France (Toulouse)… exige un VPS en Chine ») | PROUVÉ (l'honnêteté est elle-même vérifiée) | — |
| 11.3 | fp32 ≈ 1,9 s/embedding + warmup ≈ 191 s « documented, not a bug » | RESULTAT-2026-12-12 : warmup 191 s, POST 1 923 ms (18 tokens) ; README L456-457 formule identique | PROUVÉ | — |

---

## 3. Promesses inexactes — corrections documentaires exactes (diffs proposés)

### 3.1. README : paragraphe `encoding_format` / « never silent » — inexact pour le binaire PUBLIÉ v0.2.3

**Constats vérifiés** : (a) le README au tag `53b3d9c` ET sur main (les deux paragraphes n'ont pas
bougé) promet « multivector (ColBERT: one L2-normalized 1024-dim vector per real token, `tokens`
field = token count) » et « usage.truncated is true (false otherwise — never silent) » ; (b) le
binaire gelé (`git show 53b3d9c` + smoke v0.2.2 du 2026-12-13 « tokens ColBERT à 511 » + logs DEBUG
2026-12-20 `output seq=511 inputMaxLen=512`) sert, pour une entrée de 512 tokens : **511 vecteurs**
(le 512e n'existe pas dans le tenseur colbert de l'export int8) dont le **vecteur EOS terminal
tout-zéro** (`Vectors.l2Normalize` laisse un vecteur nul à norme 0 — pas « L2-normalisé »), avec
`usage.truncated=false` (la coupe n'est pas la troncature serveur). Sur main, C2 filtre les vecteurs
nuls (510 vecteurs à 512 tokens) mais le cap 511 de l'export demeure (irréparable côté serveur).

**Correction proposée (après le paragraphe « Truncation is explicit… », actuellement L288-289) :**

> **Note (published v0.2.3 vs `main`):** in the int8 export, the colbert graph returns 511
> vectors for a 512-token input (the 512th token's vector does not exist in the export tensor)
> and the terminal EOS vector is all-zero. The published v0.2.3 binary serves them as-is —
> `usage.truncated` stays `false` at this boundary (this is an export-level limit, not the
> server's token truncation). `main` drops all-zero vectors when reading colbert rows (measured
> 2026-12-20 — `docs/recette-hybride.md` §7); the 511-row limit itself cannot be fixed
> server-side.

et, dans le paragraphe `encoding_format` (L282-284), remplacer « one L2-normalized 1024-dim vector
per real token » par « one L2-normalized 1024-dim vector per real token (zero vectors dropped on
`main`; v0.2.3 serves the terminal zero EOS vector) ».

### 3.2. README : « queue_full (7 s) » = plancher d'une formule dynamique non documentée

Depuis 04d9105 (2026-12-09), `DynamicBatchingEngine.dynamicRetryAfter` renvoie
`max(7, min(60, ceil((queuedTexts + inflightTexts) / maxBatch(tête)) × EMA(α=0,2) du temps de lot))`.
Le README L474 dit « `queue_full` (7 s) ». **Correction proposée (L473-475) :**

> `queue_full` (7 s minimum — dynamic since 2026-12-09: `max(7, min(60, drain estimate))` from
> queued+inflight texts ÷ maxBatch × recent batch service time), `wait_timeout` (15 s),
> `shutting_down` (120 s), `slots_full` (1 s).

### 3.3. README : table de configuration incomplète (2 clés citées dans la prose)

**Correction proposée (deux lignes à ajouter à la table, après `jingembed.max-chars`) :**

| `jingembed.colbert.max-batch` | `JINGEMBED_COLBERT_MAX_BATCH` | `16` | Max texts per `multivector` request (17 → HTTP 400; ≈ 32 MiB output arena per chunk) |
| `jingembed.sparse.max-entries` | `JINGEMBED_SPARSE_MAX_ENTRIES` | `2048` | Max vocabulary-index → weight pairs per sparse text |

### 3.4. README : « no blank entries » (L278) — préciser vide vs blanc-espace

REST rejette les chaînes **vides** (`isEmpty`), pas les blanc-espace (tokenisées en `<s>` seul) ;
les outils MCP rejettent les deux (`isBlank`). **Correction proposée :** « no **empty** entries »
(pour REST) — ou, mieux, aligner le code sur `isBlank` et garder « no blank entries ». Décision
produit à trancher ; en l'état, la formulation du README est plus stricte que le comportement REST.

---

## 4. Tests manquants (backlog)

Tous verrouilleraient des promesses aujourd'hui « CODE-SEUL » (sondes [F*] correspondantes déposées) :

1. **`usage.truncated=true` à travers l'API** (dense + multivector, moteur ONNX) — le plus important :
   la promesse « never silent » n'a aucun test HTTP avec `true` ([F1]).
2. **`usage` = vrais comptes de tokens ONNX** (le test actuel ne couvre que le moteur hash / mots) ([F2]).
3. **En-têtes durcis + gzip** : no-store, nosniff, Content-Encoding sur réponses réelles ([F3]).
4. **Limite de corps 4 Mo** (413/400, serveur vivant) ([F4]).
5. **503 `slots_full` = 1 s** (batching off + inference-slots=1) ([F5]).
6. **max-chars 16 K côté MCP** (les 5 outils) ([F6]).
7. **Cap sparse 2048** (exactement 2048 paires, ordre croissant, valeurs ≥ 0) ([F7]).
8. **Discriminateur 503 nginx (sans Retry-After) vs serveur (avec)** ([F8]).
9. **DNS-rebinding MCP** : exercer la protection intégrée (Origin étranger + SSE) ([F9]).
10. **Mapping `JINGEMBED_*` exhaustif** sur le binaire packagé ([F10]).
11. (Ni test ni sonde : `hybrid.mjs` doit importer `scoring.mjs` après le gel — supprimer les copies
    locales ; état assumé par l'en-tête de scoring.mjs.)
12. (Décision produit, pas un test : REST « blank » = vide ou blanc-espace — §3.4.)

---

## 5. Réserves

1. **Versioning README** : plusieurs paragraphes (truncation/encoding_format, config) décrivent un
   comportement **post-C2 (main)** sans le dire, alors que le binaire que les utilisateurs
   téléchargent aujourd'hui est v0.2.3. Le §3.1 est le seul cas où l'écart change un comportement
   observable ; il faut l'écrire avant le gel.
2. **Preuves de test** : je n'ai pas relancé la suite (interdiction de build) — les 131/131 datent
   du commit final 8383716 (fusion C1-C5, campagne finale identique, frozenJarIntact=true, log du
   jour). Les deux selftests Node (hybrid, scoring) ont été exécutés ce soir : verts.
3. **DNS-rebinding** : vérifié au niveau de la config de l'extension (flag défaut `true`), pas en
   comportement — la promesse README repose entièrement sur quarkus-mcp-server-http 2.1.1, pas sur
   du code Jing-Embed ([F9]).
4. **« CLS pooling » du fp32** (README table Engines) : le serveur consomme `sentence_embedding`
   pré-poolée par l'export BAAI ; le pooling est dans le graphe, pas côté serveur — formulation à
   préciser (§2, ligne 1.3), sans impact sur l'essentiel (« espace différent, cos ≈ 0,98 » est exact).
5. **T20** : le chemin de données README (`flash/data/T20-*`) pointe en réalité
   `flash/data/T20-nosemaphore/t20-rerank.json` — le glob `T20-*` matche aussi `T20-nosemaphore/`
   (coïncidence heureuse) ; les chiffres cités (55,8-59,6 s) sont exacts d'après le JSON + l'ETAT.
6. **`jingembed.colbert.max-batch` / `sparse.max-entries`** : présents dans la prose et dans
   application.properties mais absents de la table README — ajouter (§3.3) sans changer de défauts.
7. Le binaire gelé v0.2.3 **reste intact** : toutes les corrections proposées sont documentaires
   (README main) ou déjà faites sur main (C1-C5) — aucune n'exige de re-publier.

*Rapport écrit le 2026-12-20 par l'agent « fonct » (axe 5). Lecture seule du code, des tests et des
données ; aucune modification du binaire ni du code.*
