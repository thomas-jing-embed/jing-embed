# 00 — Revue de code Jing-Embed (session Pro, lecture seule)

**Auteur :** lead (session V4 Pro). **Date :** 2026-12-13/14. **HEAD :** `29d8079` (main),
tag v0.2.2 = `2febb54`. **Méthode :** lecture intégrale de `src/main/java` (38 fichiers),
`src/test/java` (19 fichiers), `pom.xml`, `application.properties`, `scripts/`, `.github/workflows`,
`docs/deploy`, README, EXIGENCES-PERFORMANCE, PLAN-PRODUCTION, STRATEGIE, et les rapports des
passes 2026-12-13 (flash/00-03, pro/00, pro/securite-agent, passe-jour 01-synthese).
**Aucun serveur lancé, aucun benchmark exécuté, aucun fichier modifié hors `pro/`.**

Règle tenue : chaque constat porte fichier:ligne ; chaque correctif proposé porte un test ou une
mesure ; « bug latent », « dette assumée » et « optimisation spéculative » sont distingués.

---

## 1. Cartographie

### 1.1 Modules (src/main/java, par responsabilité)

| Package | Fichiers | Rôle |
|---|---|---|
| `api` | `EmbeddingsResource` (204 l.), `EmbeddingsRequest` (73), `EmbeddingsResponse` (48), `ErrorMappers` (58), `ApiTokenFilter` (51), `TokenCheck` (19) | Contrat REST OpenAI + erreurs + jeton |
| `embedding` | `DynamicBatchingEngine` (528), `OnnxEmbeddingEngine` (657), `DelegatingEmbeddingEngine` (282), `HashEmbeddingEngine` (79), `BatchMath` (67), `ColbertMath` (62), `Vectors` (42), records (`EmbeddingBatch`, `HeadBatch`, `SparseVector`, `ColbertVector`, `EngineHealthSnapshot`), `InferenceBusyException`, `MultiHeadEmbeddingEngine`, `OutputHeads` | Inférence ONNX, mutualisation, têtes v0.3, santé |
| `mcp` | `EmbeddingMcpTools` (222), `McpTokenFilter` (57) | 5 outils MCP + jeton |
| `model` | `ModelConfig` (132), `ModelDownloader` (178) | Validation, téléchargement, SHA-256 |
| `config` | `StartupChecks` (63) | Refus d'exposition nue |
| `metrics` | `JingMetrics` (163), `BatchingMetrics`, `HealthEvaluator`, `MemoryGauges`, 3 sondes mémoire, `WorkerLivenessCheck`, `WorkerReadinessCheck`, `MetricsTokenFilter` | Micrometer + health |

### 1.2 Flux d'une requête REST `POST /v1/embeddings`

1. **Vert.x/Nettу** reçoit (corps borné 4 Mo, gzip) → `ApiTokenFilter` (401 si `allow-remote`
   sans jeton ; santé exemptée) → `EmbeddingsResource.embeddings()` sur **thread virtuel**
   (`@RunOnVirtualThread`).
2. **Validation** : `EmbeddingsRequest.texts()` (l.28-57 : chaîne ou liste, entrées non nulles,
   non vides — **les `Number`/`Boolean` sont stringifiés**, l.44-48) ; `outputHead()` (l.60-72 :
   `float`/`sparse`/`multivector`, sinon 400) ; taille de lot ≤ 64 (≤ 16 pour `multivector`) ;
   chaque texte ≤ 16 384 caractères.
3. **Soumission** au `DynamicBatchingEngine` (`submit`, l.140-188) : admission sous budget de
   caractères (2^25) puis file bornée 256 ; attente sur `CompletableFuture` ≤ 60 s.
4. **Ouvrier unique** (thread plateforme `jing-embed-batcher`) : draine la file par tête,
   fenêtre 2 ms, lot ≤ plafond de la tête → `OnnxEmbeddingEngine.embedHeads`.
5. **Inférence** : tokenisation DJL (troncature interne désactivée, troncature maison à
   `max-tokens` avec drapeau) → `session.run` **élagué à la sortie demandée** → lecture
   dense poolé / CLS, ou sparse (agrégation par token_id, top-K), ou ColBERT (tokens réels,
   L2 par token).
6. **Réponse** : `usage{prompt_tokens,total_tokens,truncated}` + `data[]` dense/sparse/colbert.
   Erreurs : 400 OpenAI-shaped (`ErrorMappers`), 503 + `Retry-After` + `cause` additive
   (`queue_full`/`wait_timeout`/`shutting_down`/`slots_full`).

### 1.3 Flux MCP (Streamable HTTP `/mcp`)

- Routes Vert.x de l'extension `quarkus-mcp-server-http` (hors JAX-RS) → `McpTokenFilter`
  (`@RouteFilter(900)`, suit le root-path configuré).
- 5 outils : `embed`, `similarity` (dense, un lot de 2), `embed_sparse`, `similarity_sparse`
  (produit scalaire non borné), `rerank` (MaxSim, ≤ 20 docs). Retour `String` → exécution sur
  **thread worker Vert.x** (doc 2.1.x), pas l'event loop.
- Bornes : `maxChars` par texte ; rerank ≤ 20 docs ; `top_k` sanitisé ; erreurs JSON génériques
  (`overloaded` + `cause` + `retryAfterSeconds` pour la saturation).

### 1.4 Flux modèle / téléchargement

- Démarrage → `DelegatingEmbeddingEngine.init()` : validation de config (bornes, provider,
  repo/fichier/révision/base-url anti-SSRF/traversal) → `OnnxEmbeddingEngine.load()` :
  fail-fast CUDA **avant** tout réseau → `ModelDownloader.download` (3 tentatives, `.part-<uuid>`
  + move atomique, redirections suivies, **pas de reprise**) → **SHA-256 épinglé obligatoire**
  (échappatoire `allow-unpinned`) → `createSession` → **warmup** (lot de `maxBatch` textes dont
  un long sur deux — pire cas 64 × ~512 tokens, l.249-262) → prêt.
- Cold start mesuré 126-147 s (SHA + init ONNX + warmup), documenté.

### 1.5 Flux métriques / santé

- `/q/metrics` Prometheus : mètres `jingembed_*` (file, batch, surcharge par cause, mémoire
  commit/RSS, heartbeat) + binders JVM/HTTP/MCP ; jeton dès `allow-remote`.
- `/v1/healthz` et `/v1/ready` : 200 `ok` / 503 `degraded` selon `HealthEvaluator.ready` =
  worker vivant ∧ file < 90 % ∧ chars < 90 % ∧ (file vide ∨ heartbeat < 30 s).
- `/q/health/live|ready` (SmallRye) : liveness = worker vivant ; readiness = mêmes conditions.
- RSS : Linux `/proc` par scrape ; Windows = `powershell.exe Get-Process` toutes les 60 s.

---

## 2. Constats par dimension

### 2.1 Concurrence — DynamicBatchingEngine

**C-A1 (P2) — Le budget `queue-char-limit` est libéré au timeout du CLIENT, pas au retrait réel de la file : des textes morts occupent la file sans être comptés.**
- Preuve : `submit()` l.184-187 — `finally { queuedChars.addAndGet(-chars); }` s'exécute quand le
  client sort (timeout l.174-177 ou résultat), alors que le `Pending` reste **physiquement** dans
  la file/spillover jusqu'à ce que l'ouvrier le saute à l'exécution (`!p.future.isCancelled()`,
  l.274, l.349).
- Impact démontrable : sous saturation avec timeouts, l'admission en caractères sous-compte les
  textes déjà en attente → le pic mémoire réel peut dépasser le budget affiché (borne molle).
  Pire cas borné : file 256 pleine d'items morts non comptés → jusqu'à ~2× le budget de 2^25 chars
  (≈ 128 MiB de texte en file au lieu de 64) — borné par la CAPACITÉ de la file, pas illimité.
  La campagne du 13/12 (64/64 rejets) est passée par l'ordre de grandeur, pas par une
  comptabilité exacte.
- Correctif : stocker le nb de caractères dans `Pending` ; décompter **dans l'ouvrier** au moment
  où un item annulé est écarté (4 sites : spillover l.222-239, drain l.244-265, take l.267-280,
  fenêtre l.286-314) ; le client ne décompte plus sur le chemin timeout.
- Test : unit — worker bloqué (gate), file 1, budget 100 : item A (60 chars) timeout 50 ms pendant
  que le worker traite un lot long → un nouvel item B (60 chars) doit être REFUSÉ (60 + 60 > 100)
  et `queuedChars` doit revenir à 0 après vidange. Effort M. Risque de régression : faible (décompte
  déplacé, sémantique identique hors timeout).

**C-A2 (P1) — `close()` ferme la session ONNX sous le worker en pleine inférence si `join(10 s)` expire : arrêt non propre, possible crash natif.**
- Preuve : `close()` l.513-526 — `worker.join(10_000)` puis `closeable.close()` **sans vérifier**
  que l'ouvrier est sorti ; un lot long mesuré (64 × 512 sparse = 60,09 s) dépasse le join.
  `OnnxEmbeddingEngine.close()` l.652-656 ferme `OrtSession` (refcount natif) pendant qu'un
  `session.run` concurrent peut encore s'exécuter.
- Impact : le contrat E6 « bascule douce SIGTERM, 0×5xx » (10-protocoles-scalabilite §2, non
  exécuté) suppose un drain propre ; ici un SIGTERM pendant un lot long peut produire un
  `OrtException` ou un crash natif (hs_err) au lieu du drain. **Deuxième défaut du même contrat
  (trouvé en contre-revue) :** `quarkus.shutdown.timeout` (défaut Quarkus 30 s) est inférieur au
  lot pire cas mesuré (60,09 s) — même avec un `close()` correct, Quarkus force l'arrêt à 30 s
  et les requêtes en vol meurent. Le drain E6 exige de configurer `quarkus.shutdown.timeout`
  ≥ lot pire cas + marge (ex. 90 s) ET le correctif ci-dessous.
- Correctif : `join()` sans timeout (ou avec le budget de shutdown Quarkus), puis fermer le
  délégué seulement après `workerAlive == false` ; documenter la borne d'arrêt (= durée du lot
  courant, jusqu'à ~60-90 s).
- Test : unit — moteur lent 5 s + `closedAfterWorker` flag ; `close()` doit revenir APRÈS la fin
  du lot et la fermeture du délégué. Effort M. Risque : change la latence d'arrêt (borne à
  documenter) — décision Thomas (question Q5).

**C-A3 (P3) — Admission par caractères non atomique (check-then-act).**
- Preuve : l.159 `if (queuedChars.get() > queueCharLimit)` puis `addAndGet`/`offer` — N threads
  concurrents peuvent tous passer sous la limite puis enfileur ensemble (dépassement transitoire
  ~N × taille).
- Correctif : admission par `accumulateAndGet` + rollback si dépassement (fusionné avec C-A1).
- Test : inclus dans le test C-A1 (vérifie le refus au-delà du budget sous concurrence).

**C-A4 (P3) — Course de fermeture : un `submit` qui a passé le check `running` peut enfileur APRÈS le drain final → item jamais complété (client attend 60 s puis 503 `wait_timeout` au lieu de `shutting_down`).**
- Preuve : `submit` l.154 (check) vs `runLoop` l.333-342 (drain final) — fenêtre de course réelle,
  étroite.
- Correctif : re-check `running` après `offer` ; si fermé, retirer l'item de la file et lever
  `SHUTTING_DOWN`.
- Test : difficile à rendre déterministe en unit → test par boucle (1000 itérations d'un close +
  submit concurrent, assert qu'aucun ne reste bloqué > 1 s). Effort S. Risque nul.

**C-A5 (P3) — `dynamicRetryAfter()` divise par `maxBatch` (64) même pour la file ColBERT (plafond 16) : Retry-After sous-estimé pour les lots multivector.**
- Preuve : l.469-474 — `maxBatch` en dur, alors que la tête du rejet est connue dans `submit`.
- Correctif : passer la tête, diviser par `maxBatchFor(head)`.
- Test : unit — SlowEngine + file de têtes colbert → retryAfter ≥ plancher attendu par tête.
  Effort S.

**C-A6 (P3) — Défensif : si le moteur renvoie moins de vecteurs que de textes, le découpage `subList` produit des résultats faux ou des erreurs partielles.**
- Preuve : `completeDense` l.397-410 (`from += n` sans contrôle de taille globale).
- Correctif : vérifier `result.vectors().size() == allTexts.size()` avant de slicer, échouer le
  lot entier sinon (jamais de tranches mal alignées).
- Test : unit — moteur qui tronque sa sortie → toutes les futures du lot échouent proprement.

**C-A7 (P3, doc) — `inference-slots > 1` avec batching désactivé ⇒ `tokenizer.encode` concurrents**
sur le même `HuggingFaceTokenizer` (DJL non thread-safe) ; la config par défaut (slots=1)
sérialise par le sémaphore. À documenter (« ne pas monter inference-slots sans batching »),
pas de code.

### 2.2 Mémoire

**C-B1 (P1, MESURE) — L'attribution des 8,69-9,11 Go de commit privé au repos n'est toujours pas faite.**
- Preuve : `data/audit-process.txt` (13/12 15:51) : **WS 4,72 Go / private 9,11 Go / virtuel
  15,1 Go** après préchauffe ; `nmt-summary.txt` et `gc-heap-info.txt` : **jcmd refusé par le
  sandbox** (« Accès refusé ») → aucune ventilation JVM vs natif.
- Argument statique (déjà solide) : la JVM est bornée par config à heap 1 Go + metaspace 256 Mo +
  direct 512 Mo ≈ **1,8 Go max** ; le reste (≈ 7,3 Go) est natif — **l'arène ORT**. Hypothèse n°1
  (à prouver par mesure) : le **warmup** (l.249-262, lot 64 dont 32 × ~512 tokens) force ORT à
  réserver son arène pire cas dès le démarrage ; la stratégie d'extension d'arène par défaut
  (doublement, `kNextPowerOfTwo`) amplifie le commit. L'ancien 1,24 Go (agent-24) a probablement
  été mesuré sans warmup et sans lot 64×512 — cohérent avec « non reproduit ».
- Action (pas de code sans mesure) : protocole du plan Flash (démarrage instrumenté : WS/private/
  virtuel toutes les 2-5 s + courbe après warmup + après un lot 64×512), puis **variante compilée
  warmup réduit** (lot 1 texte court) et re-mesure au repos et en 1re requête. Levier potentiel :
  −6-7 Go de commit au repos et cold start plus court, au prix d'une première requête longue plus
  lente (à mesurer). Décision Thomas (question Q2) — aucun commit sans chiffres avant/après.

**C-B2 (P3, dette assumée) — `sparse.max-entries=2048` est un plafond mort en config par défaut** : la borne réelle est `max-tokens=512` (≤ 512 ids distincts par texte après troncature). Déjà honnêtement documenté (README l.253-254, securite-agent §2). Aucun code.

**C-B3 (P3, dette assumée) — `.part-<uuid>` laissés sur disque après échec de téléchargement** (`ModelDownloader` l.104-119, documenté au README l.188). Optionnel : purge des `.part-*` anciens au démarrage. Hors Top 10.

### 2.3 Correction / API

**C-C1 (P3, dette connue) — Message 400 « … for encoding_format null » quand le champ est absent.**
- Preuve : `EmbeddingsResource` l.87-88 (interpolation de `request.encodingFormat()` qui vaut
  `null`). Mesuré au smoke v0.2.2.
- Correctif : `request.encodingFormat() == null ? "float" : …` + test unit (lot 65 → message exact).

**C-C2 (P2) — `input` accepte des scalaires Number/Boolean et les stringifie : un tableau de token IDs OpenAI `[1,2,3]` produit 3 embeddings du texte « 1 », « 2 », « 3 » — résultat faux SILENCIEUX.**
- Preuve : `EmbeddingsRequest.texts()` l.44-48 (`o instanceof Number || o instanceof Boolean` →
  `String.valueOf(o)`) ; le test `embeddingsAcceptScalarEntries` (EmbeddingsResourceTest l.49-57)
  **codifie** ce comportement. En API OpenAI, une liste plate d'entiers est un token array ; un
  client qui en envoie reçoit ici des vecteurs de « 1 », « 2 », « 3 » — jamais une erreur. Violation
  du principe maison « jamais de résultat muet faux » (README l.260) ET **contradiction avec le
  README lui-même** (l.427-428 : « input validation (no blank entries, no token arrays, …) » — le
  tableau plat d'entiers n'est PAS rejeté, il est stringifié).
- Correctif : rejeter Number/Boolean avec 400 explicite (remplacer le test existant par le 400).
  C'est un changement de contrat → décision Thomas (question Q1).
- Test : `{"input":[42,true]}` → 400 `invalid_request_error`. Effort S.

**C-C3 (P2) — Troncature silencieuse possible : le pré-découpage à `maxTokens × 8` caractères ne pose PAS `truncated=true`.**
- Preuve : `tokenizeChunk` l.336-338 (`text.substring(0, maxTokens * 8)`) précède la tokenisation ;
  le drapeau n'est posé que si `ids.length > maxTokens` (l.342-346). Pour un texte dont la coupe à
  4 096 caractères tokenise ≤ 512 (ex. 16 384 caractères répétitifs — max-chars l'autorise), le
  texte servi est tronqué mais `usage.truncated=false`. Le README promet l'inverse (l.260-261 :
  « never silent »).
- Correctif : poser `truncated[i]=true` dès que le pré-découpage s'applique (une ligne) ; extraire
  le seuil en constante testable.
- Test : la logique est privée et le CI n'a pas de modèle → test de non-régression par **mesure**
  (smoke réel : 16 384 × « a » → `usage.truncated=true`) + test unit si on extrait la décision en
  méthode package-private. Effort S/M.

**C-C4 (P3) — `/v1/models` : `created` = maintenant à chaque appel** (l.158). OpenAI renvoie un
timestamp stable ; certains clients mettent en cache. Correctif : timestamp du démarrage. Effort S.

**C-C5 (P3) — Mappers d'erreurs incomplets** : 405/415/404 et les échecs de désérialisation JSON
retournent le format Quarkus par défaut, pas `{"error":{…}}` (seulement `BadRequestException`,
`InferenceBusyException`, `IllegalStateException` sont mappés, `ErrorMappers` l.24-47). Les SDK
OpenAI parsent `error.message`. Correctif : mapper `WebApplicationException` → 400/404/405/415
génériques OpenAI-shaped. Effort M.

**C-C6 (P3) — `ErrorMappers.badRequest` renvoie `e.getMessage()` tel quel** : l'écho d'un
`encoding_format` invalide peut faire des Mo (securite-agent §1.2) — tronquer à ~64 caractères.
Effort S (avec C-C1).

### 2.4 MCP

**C-D1 (P2, mesure) — 20 reranks concurrents peuvent saturer le pool worker Vert.x (20 threads) et le CPU.**
- Preuve : `rerank` (EmbeddingMcpTools l.159-199) — MaxSim ~5,4 G MACs mono-thread + inférence
  ColBERT 21 textes ; exécution sur thread worker (doc 2.1.x). Borné en mémoire (32 MiB d'arène
  par chunk + ~44 Mo heap/appel) mais pas en concurrence.
- Action : exécuter le protocole securite-agent §3.5 (concurrence 1/5/10/20, témoin `embed`
  pendant la saturation) → si dégradation mesurée : sémaphore dédié (2-4) ou `@RunOnVirtualThread`.
  Décision Thomas (question Q6) pour la valeur du sémaphore.

**C-D2 (P3) — `rerank` accepte des documents blank** (`d == null || d.length() > maxChars` seulement,
l.170) alors que la query blank est refusée → doc vide = vecteur `<s>` seul, score MaxSim sans sens.
Correctif : rejeter les docs blank. Effort S.

**C-D3 (P3) — `top_k=0` → liste vide** (l.189, `Math.max(0, top_k)`) : sûr mais sémantique douteuse ;
documenter (top_k=0 = aucun résultat). Effort S (doc).

**C-D4 (P3, dette connue) — bump `quarkus-mcp-server` 2.1.0 → 2.1.1** (CVE-2026-149279, inapplicable
ici mais gratuit) : une ligne pom + 98/98 + THIRD-PARTY-NOTICES. Effort S.

### 2.5 Modèle

**C-E1 (P2) — Un fichier de modèle corrompu (ou un `.part` incomplet déplacé) REFUSE le démarrage pour toujours : aucune purge, aucune instruction de réparation.**
- Preuve : `OnnxEmbeddingEngine.load` l.163-176 — `download` seulement si absent ; si présent mais
  SHA faux → exception sans action. `ModelDownloader` l.116-120 : si le fichier existe, le `.part`
  est jeté SANS revérification (la vérification se fait en amont, mais l'échec n'offre aucune issue).
- Impact produit Chine : liens flaky → premier téléchargement tronqué proprement (EOF) → fichier
  final corrompu → boucle « démarrage refusé » sans remède documenté. PLAN-PRODUCTION §5.2.2 le
  prévoyait (« message d'erreur avec instruction de purge du cache ») — toujours non fait.
- Correctif (décision Thomas, question Q3) : au refus d'intégrité d'un fichier **en cache** (pas
  fraîchement téléchargé), proposer la purge automatique (supprimer le fichier fautif +
  re-télécharger + re-vérifier SHA avant chargement — fail-closed conservé) ; a minima le message
  avec la commande de purge exacte.
- Test : unit — fichier corrompu + `allow-unpinned=false` → le code de purge est appelé (mock) ;
  intégration : modèle bidon corrompu → après purge+re-téléchargement simulé, le chargement aboutit.

**C-E2 (P3, vérifié OK) — Allowlist repo/fichier/révision/base-url solide** (ModelConfig l.23-78,
tests dédiés). Rien à faire.

### 2.6 Performance

**C-F1 (mesure faite le 13/12, dette close) — Écart 12-09 vs 13-12 :** le contrôle uber-jar S1
(147,1-154,6 ms ≈ quarkus-app 133,7-153,9) **exclut le packaging** ; restent flags non consignés +
état machine. Le S2/S3 uber-jar est optionnel. Plus rien à faire avant le lancement.

**C-F2 (P3, doc) — `max-batch=64` inatteignable pour les documents longs** (503 `wait_timeout`
5/5 mesuré ; lot utile ≈ 8-16 sur ce CPU) : écrit dans les release notes v0.2.2 ; ajouter une ligne
README dans la section Performance. Effort S (doc).

**C-F3 (P3) — warmup 50 insuffisant pour la première passe S1** (rep1 153,9 vs 133,7/135,8) :
déjà déclaré dans le rapport ; publier toujours la pire passe (règle tenue). Aucun code.

### 2.7 Tests

**C-G1 (P2) — Aucun test automatisé du chemin MCP.** Les 98 tests ne couvrent pas les 5 outils
(seulement un smoke manuel 14/14 le 13/12, non rejouable en CI).
- Correctif SANS nouvelle dépendance : les outils sont des fonctions pures accessibles via HTTP
  JSON-RPC sur `/mcp` (Streamable HTTP) avec le moteur hash (embed/similarity fonctionnent ;
  sparse/colbert/rerank → erreurs explicites testables ; bornes et messages vérifiables).
  Un `QuarkusTest` + rest-assured suffit (initialize + tools/list + tools/call). Effort M.
- Test : 8-10 assertions (liste des 5 outils, embed OK, similarity OK, rerank 21 docs → erreur,
  blank → erreur, top_k=-1 → pas de crash).

**C-G2 (P3) — Pas de test HTTP du mapper 503 `wait_timeout`/`shutting_down`** (seul `queue_full`
char-limit est couvert, MetricsQuarkusTest l.84-94). Acceptable (chemins non déterministes en
QuarkusTest hash) ; couvert par les tests unit du moteur. Note seulement.

**C-G3 (P3) — `usage.truncated=true` n'est pas testé en CI** (exige le vrai modèle) : couvert par le
smoke réel (27/27). C-C3 doit s'y ajouter.

### 2.8 Sécurité

**C-H1 (vérifié, rien à faire)** — Filtres de jeton (REST + MCP + metrics, root-paths suivis,
temps constant), fail-closed d'exposition, allowlists modèle, CORS fermée, headers, bornes de
corps — tous testés. CVE au 13/12 : toutes couvertes par les épinglages (securite-agent §6).

**C-H2 (P3) — `hf-mirror.com` non autorisé** : un utilisateur chinois ne peut PAS télécharger
l'int8 (HuggingFace-only) sans VPN. Décision Thomas (question Q4) : autoriser ce tiers (nouveau
risque de chaîne d'approvisionnement, atténué par les SHA-256 épinglés) ou documenter
« int8 indisponible en Chine ».

**C-H3 (P3) — Hygiène** : `LOG.errorf("MCP tool … failed: %s", e.getMessage())` sans l'exception
(l.71, 96, 127, 153, 196 de EmbeddingMcpTools) → stacktrace perdue au diagnostic. Effort S.

### 2.9 Observabilité

**C-I1 (P2, à vérifier au scrape) — Conflit possible `jvm_gc_pause_seconds` dupliqué dans /q/metrics.**
- Le test `metricsShape` (MetricsQuarkusTest l.25-40) prouve la présence de familles, pas
  l'absence de doublons. Vérification Flash (5 min) : `curl /q/metrics | grep -c '# TYPE jvm_gc_pause_seconds'`
  et contrôle qu'aucune famille n'est émise deux fois → si doublon : un `MeterFilter` deny du
  doublon (aucune dépendance nouvelle) + test.
- Impact : un scrape Prometheus rejeté (familles dupliquées) rend l'observabilité inopérante.

**C-I2 (P3) — Sémantique du détecteur de stall pendant un lot long** : le heartbeat ne bouge qu'en
FIN de lot (`lastBatchEndNanos`, l.376/395/422) → pendant un lot de 60 s avec file non vide,
`healthz`/`ready` répondent `degraded` bien que le worker travaille. Pour la bascule nginx c'est
plausiblement le comportement SOUHAITÉ (éjecter l'instance saturée) — mais c'est un faux positif
de « stall » sémantiquement. Action : trancher par la mesure E6 (le protocole non exécuté) et
documenter ; pas de code avant décision.

**C-I3 (P3) — `jingembed.metrics.rss-refresh-seconds` non validé (0 → busy-loop powershell ;
`waitFor` sans timeout dans le sampler).** Effort S.

**C-I4 (P3, dette connue) — Logs console en français** pour un produit China-first
(PLAN-PRODUCTION §5.2.8). Chantier de traduction à planifier, hors Top 10.

### 2.10 Packaging / CI

**C-J1 (P2) — `nginx.conf` (référence validée en CI) n'exempte PAS `/v1/ready` du rate limiting**,
contrairement à `nginx.fleet.conf` (l.171) et `nginx-expose.conf` (l.101). Sous flood, la sonde de
bascule reçoit 503 nginx (sans Retry-After) → lecture d'un faux « degraded » ou éjection max_fails
d'une instance saine. Correctif : aligner nginx.conf + étendre `nginx-e2e` (pendant le flood,
`/v1/ready` doit répondre 200). Effort S/M.

**C-J2 (P3) — `release.yml` sans `timeout-minutes`** (job pendu = 6 h de runner). Effort S.

**C-J3 (P3, dette connue) — `jing-embed.service` : `Documentation=https://github.com/jing-embed/jing-embed` = 404**
(le repo est `thomas-jing-embed/jing-embed`). Effort S.

**C-J4 (P3, dette connue) — Dockerfile : base non épinglée par digest (F13), HEALTHCHECK
start-period 600 s arbitraire (commenté).** Hors Top 10.

**C-J5 (P3) — `scripts/push-public.ps1` périmé** (repo déjà public, tag v0.2.0 obsolète ; commentaire
« pousse master » faux). Archiver ou supprimer — question Thomas (question Q8).

**C-J6 (P3) — Signature des artefacts (cosign/minisign)** : les `.sha256` protègent la corruption,
pas la compromission du compte (PLAN-PRODUCTION §2.8). Après lancement, décision Thomas.

**C-J7 (P3, doc) — `nginx.fleet.conf` définit `limit_req_zone … zone=jingembed` au niveau http :**
collé à côté de `nginx.conf` dans conf.d → « duplicate zone » au démarrage nginx. Une ligne de
garde dans le commentaire suffit.

---

## 3. Verdict d'ensemble

- **Aucun P0.** Le binaire v0.2.2 est cohérent, borné, testé (98/98) et mesuré (S1/S2/S3, têtes,
  bornes mémoire/file, smoke MCP 14/14, TEI même jour).
- **Deux P1** : C-A2 (arrêt propre — contrat E6) et C-B1 (attribution mémoire — fait public ouvert).
- **Huit P2** : C-A1, C-C2, C-C3, C-D1, C-E1, C-G1, C-I1, C-J1.
- **Le reste est P3**, pour l'essentiel de la dette déjà documentée (MCP 2.1.1, sparse 2048 mort,
  logs FR, cosign, Dockerfile digest).
- Les optimisations « spéculatives » (threads ORT, arène, pooling) ne sont PAS dans le backlog :
  aucune mesure ne les justifie avant l'attribution mémoire C-B1.

*Prochaine étape : 01-backlog.md.*
