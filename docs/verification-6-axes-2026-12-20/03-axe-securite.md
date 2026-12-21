# Axe 3 — Sécurité : re-vérification point par point du README §Security

**Agent** : secu (équipe Champion). **Date** : 2026-12-20 (soir, ~23:15 CET). **Périmètre** : README.md L461-485, src/main/java, src/test, application.properties, pom.xml + BOM local, .github/workflows/release.yml, docs/passe-jour-2026-12-08/securite-rescan.md, docs/deploy/*, décompilation du jar local quarkus-mcp-server-http 2.1.1, re-scan OSV + GitHub API (web, datés §7).
**Contrainte de session** : pas de build Maven ni de serveur → `dependency:tree` NON exécutable ; les versions du classpath sont établies statiquement (pom + quarkus-bom-3.40.1.2.pom du repo local + SBOM du rescan 2026-12-08 qui, lui, a vérifié le classpath réel). Tout verdict qui dépend du runtime seul est marqué PROUVÉ-CODE.

Référence de menace : failles classiques + IA offensive « Fable 5.2 » = Claude Fable 5.2 (vérifiée 2026-12-07) — aucune classe d'attaques nouvelle constatée au 2026-12-20.

---

## 1. Verdict exécutif

- **0 P0 confirmé, 0 claim contredit.** Les 10 claims de la section Security sont vrais : 7 PROUVÉS (code + test automatisé), le reste PROUVÉ-CODE avec test manquant signalé. Aucun résultat négatif à publier sous forme de réfutation.
- **Statut zlib CVE-2026-85091 (2026-12-20)** : re-scan OSV ce soir (3 POST `/v1/query` + 1 GET advisory) → **aucune vulnérabilité connue rattachée à onnxruntime 1.32.0** en Maven (nom court ET coordonnées complètes) ni en PyPI (corps `{}` à chaque fois). La CVE est réelle dans OSV mais portée par le package **zlib** uniquement (1.2.11–1.3.2, CWE-787, CVSS 4.0 AV:N/AC:H, corrigée par commit madler/zlib `df84af25` post-1.3.2) ; le rescan du 08/12 n'avait trouvé aucune chaîne zlib dans les natives win/linux. **Non corroboré par OSV → veille maintenue** (re-scan à la sortie d'ORT 1.33), pas de blocage.
- **La protection DNS-rebinding MCP annoncée existe réellement** — mais elle vit dans la dépendance `quarkus-mcp-server-http` 2.1.1 (décompilée ce soir : 403 « Invalid origin » si `Origin` présent et non-local, défaut `dns-rebinding-check.enabled=true`), pas dans notre code, et **aucun test automatisé** ne la verrouille.
- **Points forts** : token REST+MCP+métriques testés (401/200/exemptions/chemins personnalisés), refus de démarrage sans empreinte SHA testé, 503 causaux testés (7/15/120/dynamique/par-tête), CI saine (3 actions épinglées SHA, permissions par job, 12/12 assets re-vérifiés via API GitHub ce soir).
- **Faiblesses** : 12 claims/points sans test automatisé (liste §4) ; backlog inchangé et re-daté (§5) — cosign/minisign absent, Dockerfile sans digest, mappers 405/415/404 non OpenAI-shaped, logs FR, duplicate-zone nginx.
- **Écart documentaire (pas une contrefaçon)** : le README dit « queue_full (7 s) » alors que la valeur est **dynamique [7,60] s** depuis 2026-12-09 (7 s = plancher). Correction proposée §6.

## 2. Méthode

- Lecture ligne à ligne : StartupChecks, ApiTokenFilter, McpTokenFilter, MetricsTokenFilter, TokenCheck, ErrorMappers, EmbeddingsResource/Request, ModelConfig, ModelDownloader, DynamicBatchingEngine, OnnxEmbeddingEngine, EmbeddingMcpTools, JingMetrics ; application.properties ; pom.xml.
- BOM : `.m2repo/io/quarkus/platform/quarkus-bom/3.40.1.2/quarkus-bom-3.40.1.2.pom` (versions épinglées lues directement).
- Décompilation (`javap -p -c`) du jar local `quarkus-mcp-server-http-2.1.1.jar` : `HttpMcpServerRecorder`, `HttpMcpServerRecorder$1`, `McpHttpServerRuntimeConfig$Http` (annotations `@WithDefault` visibles au bytecode).
- Tests relus un par un : StartupChecksTest, ApiTokenTest, McpRootPathTokenTest, MetricsQuarkusTest, ModelConfigTest, ModelDownloaderTest, ExecutionProviderTests, EmbeddingsResourceTest, McpToolsQuarkusTest, H2cProbeTest, TokenCheckTest, DynamicBatchingEngineTest (partie T503).
- Web (daté §7) : API OSV, API GitHub releases/latest.

## 3. Tableau claim par claim

### 3.1 Pins SHA-256 obligatoires — **PROUVÉ** (une branche sans test : l'échappatoire)

| Élément | Preuve |
|---|---|
| Parse `fichier=sha256` strict (64 hex) | `ModelConfig.parseExpectedSha256` L81-99 ; config par défaut épingle les 3 fichiers int8 : `application.properties` L78 |
| Vérification SHA-256 d'un fichier épinglé | `ModelConfig.verifyFileIntegrity` L106-136 : mismatch → `IllegalStateException` « Integrity violation » + chemin absolu + commande de purge |
| **Fichier sans empreinte → démarrage refusé** | `OnnxEmbeddingEngine.load` L157-176 : `verifyFileIntegrity` false + `!allowUnpinned` → exception « Aucune empreinte SHA-256 épinglée pour … refus de charger un unverified model » ; opt-in `DelegatingEmbeddingEngine` L74-75,206 |
| Échappatoire `allow-unpinned=true` | `OnnxEmbeddingEngine` L174 : WARN puis chargement accepté (opt-out déconseillé, conforme au README L465-466) |
| **Tests** | `ModelConfigTest.integrityVerification` (épinglé OK / non épinglé → false / altéré → exception) ; **`ExecutionProviderTests.modeleSansEmpreinteRefuseParDefaut` L33-48** (fichier présent non épinglé, allowUnpinned=false → exception « Aucune empreinte SHA-256 ») |
| Manque | **Aucun test de la branche `allowUnpinned=true`** (acceptation avec WARN) |

### 3.2 Pas d'exposition réseau silencieuse — **PROUVÉ**

- `StartupChecks.check` L38-56 : hors loopback sans `allow-remote` → refus ; `allow-remote=true` sans jeton (ou jeton blanc) → refus « Bare exposure is refused by design » ; acceptation → WARN TLS en clair (L53-55).
- Tests : `StartupChecksTest` (4 tests : loopback accepté, exposition nue refusée, allow-remote sans jeton refusé, avec jeton accepté). Mesure réelle 2026-12-08 : 0.0.0.0 + allow-remote sans jeton → exit 1, aucune fenêtre d'exposition (`StartupChecksTest` javadoc L11-14).

### 3.3 Token REST + MCP, santé exemptée, /q/metrics protégée — **PROUVÉ**

| Élément | Preuve |
|---|---|
| REST exige `Authorization: Bearer` | `ApiTokenFilter` L30-49 ; exemptions strictes `/v1/health`, `/v1/healthz`, `/v1/ready` (L30) ; 401 JSON `invalid_api_key` |
| Comparaison temps constant | `TokenCheck` L13-18 (`MessageDigest.isEqual`) ; fuite de longueur mesurée < 1 % (rescan 08/12 §2.3) |
| MCP exige le jeton | `McpTokenFilter` `@RouteFilter(900)` (précède les routes Vert.x de l'extension), préfixe dérivé du **root-path configuré** (L30-36), jamais codé en dur — piège P2 du 08/12 corrigé |
| `/q/metrics` protégée | `MetricsTokenFilter` : suit `quarkus.micrometer.export.prometheus.path` configuré ; `/q/health*` hors périmètre (sondes) |
| Tests | `ApiTokenTest` (sansJeton401, avecJeton200, santeExemptee, readyExempte, mcpSansJeton401, mcpAvecJetonPasseLeFiltre) ; `McpRootPathTokenTest` (root-path `api` → `/api`, `/api/sse` 401, `/mcp` 404) ; `MetricsQuarkusTest.MetricsToken` (401/200 + health ouverte) et `MetricsPathCustom` (chemin `/metrics` personnalisé protégé) ; `TokenCheckTest` (6 cas) |
| Campagne réelle | rescan 08/12 §1.3 : 40 cas HTTP — DELETE de session, GET /mcp/sse, OPTIONS, HEAD, encodages (`/mcp%2F..%2F…`) tous 401 sans jeton |
| Note | « MCP SDKs support custom headers » (README L470) = propriété documentaire des SDK MCP, non testée ici |

### 3.4 CORS liste fermée ; DNS-rebinding MCP — **PROUVÉ-CODE** (aucun test automatisé des deux)

- **CORS** : `application.properties` L19-20 — `quarkus.http.cors.enabled=true`, origines = `http://localhost:5173, http://127.0.0.1:5173, http://localhost:3000, http://127.0.0.1:3000`. **Jamais `*`** (commentaire L18 l'interdit). Mesuré en réel le 08/12 (préflight OPTIONS avec Origin autorisé → 200). **Aucun test automatisé** (grep `cors|Access-Control` dans src/test = 0).
- **DNS-rebinding MCP (validation Origin)** — preuve par décompilation de `quarkus-mcp-server-http` 2.1.1 (jar local) :
  - `McpHttpServerRuntimeConfig$Http.dnsRebindingCheckEnabled()` : `@WithDefault("true")` → **actif par défaut**, notre config ne le désactive pas ;
  - `HttpMcpServerRecorder$1.handle()` (handler de l'endpoint MCP) : si le header `Origin` est **présent** et que `isLocalhost(origin)` est faux → **HTTP 403** status message « Invalid origin » + log « Non-localhost origin rejected » ; si `Origin` absent → la requête passe (SDK/curl non-navigateur) ;
  - `isLocalhost()` : parse URI (URI invalide → rejet), scheme http/https obligatoire, host ∈ `{localhost, 127.0.0.1, [::1], ::1}` (LOCAL_HOSTNAMES) ;
  - l'extension **exige** en plus le CORS activé (`checkCorsConfig` : « Cross-Origin Resource Sharing (CORS) filter must be enabled for Streamable HTTP MCP server endpoints ») — satisfait par notre config.
  - **Aucun test automatisé propre au projet** (grep `Origin` dans src/test = 0) ; le rescan 08/12 n'a pas sondé ce point non plus.

### 3.5 HTTP durci : path traversal, nosniff, no-store, 4 MB, caps, gzip, erreurs OpenAI

| Claim README | Verdict | Preuve | Test |
|---|---|---|---|
| Anti path traversal | **PROUVÉ** | `ModelConfig.requireSafeRepo/File/Revision` (regex strictes, refus `..`/`\`/absolu/`&`/`?`/`#`) ; `OnnxEmbeddingEngine` L159-162 (résolution confinée au répertoire modèle) ; allowlist base-url https + HF/ModelScope (L64-78, anti SSRF) | `ModelConfigTest` (repo/file/revision/baseUrl : 4 tests) |
| `nosniff` + `no-store` | PROUVÉ-CODE | `application.properties` L23-24 (`quarkus.http.header."X-Content-Type-Options".value=nosniff`, `Cache-Control: no-store`) | **aucun test** |
| Body limit 4 MB | PROUVÉ-CODE | `application.properties` L7 (`quarkus.http.limits.max-body-size=4m`) | **aucun test du 413** |
| max-batch 64, max-chars 16K | **PROUVÉ** | `EmbeddingsResource` L45-53, L86-98 (400 nommant la clé) | `EmbeddingsResourceTest.oversizedBatchIsRejected` (65→400, message exact), `oversizedTextIsRejected` (16 385→400) |
| ColBERT cap 16 (17→400) | **PROUVÉ** | `EmbeddingsResource` L49-50, L86-92 | `EmbeddingsResourceTest.colbertBatchCapIs16` (17→400, message exact) |
| Sparse cap per text | PROUVÉ-CODE | `OnnxEmbeddingEngine` L585 (`keep = min(sparseMaxEntries, agg.size())`), défaut 2048 (`application.properties` L74) | **aucun test du plafond** (2048 seulement passé en paramètre dans ExecutionProviderTests) |
| Rerank ≤ 20 docs | **PROUVÉ** | `EmbeddingMcpTools` L40, L166-169 | `McpToolsQuarkusTest.rerankRefuseAuDelaDeVingtDocuments` (21→« too many documents ») |
| gzip | PROUVÉ-CODE | `application.properties` L8 (`quarkus.http.enable-compression=true`) | **aucun test** (pas d'assert `Content-Encoding`) |
| Erreurs OpenAI-shaped sans fuite technique | **PROUVÉ** (400/401/503 testés ; 500 code-only) | `ErrorMappers` : 400 `invalid_request_error/invalid_input` (message = validation, jamais d'exception) ; 503 `server_error/overloaded` + champ additif `cause` ; 500 générique « internal error » avec détails **au log serveur uniquement** (L43-47) ; 401 `invalid_api_key` ; écho 400 borné à 64 chars (`EmbeddingsRequest.echo` L61-68) | 400 : `EmbeddingsResourceTest` (type/message/code assertés, écho tronqué) ; 401 : `ApiTokenTest` ; 503 : `MetricsQuarkusTest.CharLimit` (code overloaded + cause) ; **500 non testé** |

### 3.6 « No telemetry, user texts never logged » — **PROUVÉ-CODE** (audit statique ; aucun test possible en unitaire pur)

- Inventaire des **28 sites de log** de src/main/java : aucun ne journalise un texte utilisateur — uniquement noms de fichiers modèles, counts (`tok.counts()`), dimensions, durées, noms de sorties ONNX, raisons d'exception (`"server busy, retry shortly"`, `"server shutting down"`), tailles en Mo. Les seuls logs DEBUG (`OnnxEmbeddingEngine` L617, L641) portent sur des comptages de chunks et seq/maxLen.
- **Aucune requête sortante hors téléchargement de modèle** : l'unique `HttpClient` du binaire est celui de `ModelDownloader` L48, borné par `ModelConfig.requireValidBaseUrl` (https + huggingface.co/modelscope.cn uniquement). Pas de client de télémétrie.
- **Aucun test automatisé** : à verrouiller par une sonde de logs (démarrage avec textes de test → grep console) et par revue périodique.

### 3.7 503 + Retry-After causales — **PROUVÉ** (avec écart documentaire README)

| Cause | Valeur | Preuve code | Test |
|---|---|---|---|
| `queue_full` | **dynamique** `max(7, min(60, round(ceil(work/maxBatchFor(head)) × EMA(0,2) du temps de lot)))` | `DynamicBatchingEngine` L511-516 (depuis 04d9105, 2026-12-09) ; utilisé aussi pour le dépassement du budget chars (L171-175) | `DynamicBatchingEngineTest` : `retryAfterDynamiqueEstimeLaVidange` (7<R≤60), `retryAfterColbertUsesTheColbertBatchCap`, L150/L422 (=7) ; `MetricsQuarkusTest.CharLimit` : header `Retry-After: 7` + `error.cause=queue_full` |
| `wait_timeout` | 15 s | `DynamicBatchingEngine` L199, L203 | `DynamicBatchingEngineTest` L159-166 |
| `shutting_down` | 120 s | `DynamicBatchingEngine` L168, L190, L368 | `DynamicBatchingEngineTest` L390-402 |
| `slots_full` | 1 s | `OnnxEmbeddingEngine` L417, L420 (batching désactivé) | **aucun test** |
| Header + champ additif | `ErrorMappers` L30-41 : `Retry-After` + `error.cause` | | `MetricsQuarkusTest.CharLimit` (header + cause) |

- **Écart documentaire** : README L474 écrit « queue_full (7 s) » — c'est le **plancher** de la formule dynamique, pas la valeur fixe. Le README omet la dynamique [7,60] s (le corps de release v0.2.3 la mentionne, lui). Correction proposée §6.
- **Discriminateur nginx** : « 503 sans Retry-After = rate-limiter nginx » est une propriété de `ngx_http_limit_req_module` (aucun `Retry-After` émis) — documentée, **non assertée en CI** (le job nginx-e2e compte 200/503 mais ne vérifie pas l'absence de `Retry-After` sur les 503 du proxy).

### 3.8 Dépendances (pom.xml) — **PROUVÉ statique** (dependency:tree non exécutable sans build : dit statiquement, comme exigé)

- **Jackson 2.21.8** : `quarkus-bom-3.40.1.2.pom` local épingle `jackson-databind` **2.21.8** (L203-204 du BOM) ; le pom projet ne surélève rien → le classpath reçoit 2.21.8 (version corrigée de CVE-2026-110879, rescan 08/12 §4.1 ; classpath réel vérifié à l'époque par SBOM de 133 jars).
- **Netty** : le BOM Quarkus 3.40.1.2 épingle netty **4.1.139.Final** (L2066-2071 du BOM — le piège) ; le pom projet : `<netty.version>4.1.142.Final</netty.version>` (L52) **et `netty-bom` importé AVANT `quarkus-bom`** (L64-77, ordre correct, commentaire L59-63 documente la correction) → 4.1.142 effectif (corrige OOB-read netty-buffer 4.1.140 + CVE-2026-93579 CR/LF/NUL HTTP/2 ; surface h2c verrouillée par `H2cProbeTest`). La mission évoquait « Netty 4.1.139 » : la réalité du dépôt est meilleure — 4.1.142 via l'ordre de BOM corrigé.
- **zlib ORT CVE-2026-85091** : re-scan OSV daté du 2026-12-20 (§7) — **aucune vulnérabilité rattachée à onnxruntime 1.32.0** (Maven nom court, Maven coordonnées complètes `com.microsoft.onnxruntime:onnxruntime`, PyPI : trois réponses 200 `{}`). L'advisory CVE-2026-85091 (GET) est réelle mais ne référence que le package zlib (1.2.11–1.3.2), pas ORT. Corrobore le rescan 08/12 §4.2 (aucune chaîne zlib dans les natives win/linux ; chemin gzprintf non atteignable depuis l'inférence). **Statut : non corroboré par OSV, veille maintenue (re-scan à la sortie d'ORT 1.33).**

### 3.9 CI `release.yml` + release v0.2.3 — **PROUVÉ**

- **Jobs** : `build-test`, `build-gpu`, `nginx-e2e` (needs build-test), `release` (si tag `v*`) — lus en entier (.github/workflows/release.yml, 240 lignes).
- **Permissions minimales** : déclarées par job — `contents: read` sur build-test/build-gpu/nginx-e2e ; `contents: write` uniquement sur release (requis pour publier). Aucun secret dans le workflow.
- **Actions épinglées par SHA** (pas de tag flottant) : `actions/checkout@11d5960a…` (v4), `actions/setup-java@b6effb05…` (v5), `softprops/action-gh-release@3bb12739…` (v2). Runners épinglés (ubuntu-24.04, windows-2025, macos-15) ; `fail-fast: false` ; smoke app-image ; `versions:set` aligné au tag.
- **Réserves** : pas de bloc `permissions:` au niveau workflow (le défaut du repo s'appliquerait à un futur job sans bloc — à blinder par `permissions: read-all` racine) ; pas de `id-token: write` ni provenance SLSA (lié au backlog cosign).
- **Release v0.2.3 = 12/12 assets** — vérifié via `GET https://api.github.com/repos/thomas-jing-embed/jing-embed/releases/latest` le 2026-12-20 ~22:30 CET : tag `v0.2.3`, 12 assets (3 app-images + 3 fat-jars + 6 `.sha256`), chaque asset portant un digest sha256 renseigné ; publiée 2026-12-15, assets macOS ré-uploadés 2026-12-19 (cohérent avec les 21 relances documentées en mémoire).

### 3.10 Backlog sécurité connu — re-confirmé et daté 2026-12-20

| Item | Constat 2026-12-20 | Verdict |
|---|---|---|
| cosign/minisign des assets | `release.yml` : les `.sha256` sont générés dans le même job que la publication, non signés ; aucune provenance (`id-token` absent). Compromission du runner = binaire malveillant indétectable. | **ABSENT, confirmé** (P2 avant la prochaine release) |
| Dockerfile digest | `docs/deploy/Dockerfile` L21 : `FROM eclipse-temurin:21-jre-noble` **sans digest** ; le commentaire L19-20 le reconnaît (« à épingler au premier build vérifié »). | **Confirmé** (P2) |
| Mappers 405/415/404 | `ErrorMappers` ne mappe que `BadRequestException`(400), `InferenceBusyException`(503), `IllegalStateException`(500). Méthode non supportée → 405 RESTEasy par défaut, content-type non JSON → 415, route inconnue → 404 : corps non OpenAI-shaped, non testés. | **Confirmé** (P2) |
| Logs FR→EN | Messages utilisateur en français : `ModelConfig` L34/41/43/54, `ModelDownloader` L128, `OnnxEmbeddingEngine` L168-172/215/231, `DelegatingEmbeddingEngine` L234. Le release body v0.2.3 l'admet (« Logs are still French »). | **Confirmé** (P3) |
| Conflit tags Prometheus `jvm_gc_pause_seconds` | **Non reproduit au scrape du 2026-12-14** : T17 = 0 ligne ; T18 = UNE seule famille à 4 tags `{action,cause,engine,gc}` (le tag `engine` vient du `commonTags` de `JingMetrics.bind` L57), 0 doublon ; contre-revue 06 L111 : « inexistant → rien à corriger ». Le code actuel n'enregistre plus ce timer (grep = 0). | **Rétrogradé P3 veille** (re-confirmer au prochain scrape réel ; la mention dans 08-message-nouvelle-discussion.md reste prudente) |
| duplicate-zone | Les 3 confs nginx utilisent la même `zone=jingembed` : `nginx.conf` L19, `nginx-expose.conf` L31, `nginx.fleet.conf` L45 → inclusion simultanée de deux fichiers = nginx refuse de démarrer. | **Confirmé** (P3) |
| .part cleanup | Documenté README L190-191 (« every failed attempt leaves a .part file behind »). Code : `ModelDownloader` L112-125 — `.part-<uuid>` supprimé/déplacé atomiquement en cas de succès, **laissé sur disque en cas d'échec de copie** (accumulation possible de plusieurs `.part` après échecs répétés). **Jugé ACCEPTABLE pour v0.2.3** : fichiers résiduels dans le cache local, jamais chargés ni servis (le moteur ne charge que le fichier final vérifié SHA-256) ; à corriger en P3 (purge des `*.part-*` au démarrage). | **Acceptable, backlog P3** |

## 4. Tests existants vs claims non couverts

**Tests automatisés de sécurité existants** (suite 131/131 au commit 8383716) : StartupChecksTest (4) · ApiTokenTest (6) · McpRootPathTokenTest (1 méthode, 5 assertions) · MetricsQuarkusTest.MetricsToken/MetricsPathCustom/CharLimit (6) · TokenCheckTest (6) · ModelConfigTest (6) · ModelDownloaderTest (5) · ExecutionProviderTests (3, dont refus sans empreinte et fail-fast CUDA) · EmbeddingsResourceTest (validation 400 ×9, caps, écho tronqué) · McpToolsQuarkusTest (10, dont rerank >20 refusé) · H2cProbeTest (1) · DynamicBatchingEngineTest T503.x (7/15/120/dynamique/par-tête).

**Claims/points SANS test automatisé (backlog de tests)** :

1. CORS : origines autorisées/refusées (préflight) — mesure manuelle 08/12 uniquement.
2. DNS-rebinding MCP : `Origin: https://evil.example` → 403 « Invalid origin » (code dans la dépendance).
3. En-têtes `X-Content-Type-Options: nosniff` et `Cache-Control: no-store` réellement servis.
4. Body > 4 MB → 413.
5. gzip : `Content-Encoding: gzip` présent.
6. Plafond sparse `sparse.max-entries=2048` (troncature effective).
7. Branche `allow-unpinned=true` (acceptation avec WARN).
8. 500 générique « internal error » sans fuite technique (exception forcée).
9. `slots_full` → 503 Retry-After 1 s (batching désactivé).
10. Discriminateur « 503 sans Retry-After = nginx » (assert dans nginx-e2e).
11. « No telemetry / textes jamais loggés » (sonde de logs, aucun test possible en unitaire pur).
12. 405 (mauvaise méthode) / 415 (mauvais content-type) : statut ET corps (actuellement non OpenAI-shaped).

## 5. Backlog sécurité priorisé (daté 2026-12-20)

- **P1** : aucun.
- **P2** :
  1. cosign/minisign des assets + provenance SLSA (`id-token: write`, attestation) — avant la prochaine release (C-J6 du 08/12 toujours ouvert) ;
  2. mappers OpenAI-shaped 405/415/404 + tests correspondants ;
  3. digest de la base du `docs/deploy/Dockerfile` au premier build vérifié.
- **P3** :
  4. compléter les 12 tests manquants (§4) — priorité : DNS-rebinding, CORS, 413, 405/415 ;
  5. logs FR→EN (Q7 du 14/12) ;
  6. `duplicate-zone` nginx (renommer les zones par fichier de conf) ;
  7. purge des `.part-*` au démarrage ;
  8. longueur minimale du jeton (≥ 16) dans `StartupChecks` (hygiène 6.7 du 08/12 toujours ouverte — le code n'accepte que « non blanc ») ;
  9. asymétrie préflight `/mcp` → 401 vs REST 200 (rescan 08/12 §2.2) ;
  10. veille : ORT 1.33 (zlib), bump DJL 0.41.0, re-scrape `jvm_gc_pause_seconds` ;
  11. `permissions: read-all` au niveau racine du workflow release.yml (défense en profondeur).

## 6. Corrections proposées (diff exact)

**1. README.md L473-475** — refléter le Retry-After dynamique :

```diff
 - **Overload is explicit**: HTTP 503 carries a causal `Retry-After` and an additive
 -  `error.cause` field — `queue_full` (7 s), `wait_timeout` (15 s), `shutting_down` (120 s),
 -  `slots_full` (1 s). A 503 **with** `Retry-After` = the server is saturated (cause in the
 + **Overload is explicit**: HTTP 503 carries a causal `Retry-After` and an additive
 +  `error.cause` field — `queue_full` (**7-60 s, dynamic since 2026-12-09**: drain estimate,
 +  floor 7 s), `wait_timeout` (15 s), `shutting_down` (120 s),
 +  `slots_full` (1 s). A 503 **with** `Retry-After` = the server is saturated (cause in the
```

**2. StartupChecks.java L48-52** — longueur minimale du jeton (hygiène 6.7 du 08/12) :

```diff
 -        if (apiToken.filter(t -> !t.isBlank()).isEmpty()) {
 -            throw new IllegalStateException("jingembed.allow-remote=true requires jingembed.api-token "
 -                    + "(shared token — REST and MCP will require Authorization: Bearer <token>, "
 -                    + "health exempt). Bare exposure is refused by design.");
 +        if (apiToken.filter(t -> t != null && !t.isBlank() && t.length() >= 16).isEmpty()) {
 +            throw new IllegalStateException("jingembed.allow-remote=true requires jingembed.api-token "
 +                    + "(shared token of at least 16 characters — REST and MCP will require "
 +                    + "Authorization: Bearer <token>, health exempt). Bare exposure is refused by design.");
```

(et ajouter le cas `token.length() < 16` à `StartupChecksTest.allowRemoteSansJetonRefuse`.)

**3. .github/workflows/release.yml L1-7** — défaut racine verrouillé :

```diff
 name: build
+
+permissions: read-all
 
 on:
```

(les blocs `permissions` par job restent inchangés ; `release` garde `contents: write`.)

**4. Tests à ajouter** (nouveaux fichiers suggérés) :
- `SecurityHeadersQuarkusTest` : nosniff/no-store présents sur /v1/models, gzip sur /v1/embeddings, 413 sur corps > 4 Mo, 405 (PUT /v1/embeddings) et 415 (content-type text/plain) avec corps OpenAI-shaped une fois les mappers 405/415 ajoutés ;
- `CorsAndOriginQuarkusTest` : OPTIONS avec Origin local → ACAO ; Origin étranger → pas d'ACAO ; POST /mcp avec `Origin: https://evil.example` → 403 « Invalid origin », avec `Origin: http://localhost:5173` → pas 403, sans Origin → pas 403 ;
- `ExecutionProviderTests` : ajouter la branche `allowUnpinned=true` (chargement accepté avec WARN) ;
- nginx-e2e : asserter l'absence de `Retry-After` sur les 503 du proxy (discriminateur).

## 7. Scans web datés (2026-12-20, ~22:30-22:45 CET)

- **OSV API** (`https://api.osv.dev`), 2026-12-20 ~22:40 CET :
  - `POST /v1/query` `{"version":"1.32.0","package":{"name":"onnxruntime","ecosystem":"Maven"}}` → HTTP 200, corps `{}` (aucune vulnérabilité) ;
  - `POST /v1/query` `{"version":"1.32.0","package":{"name":"com.microsoft.onnxruntime:onnxruntime","ecosystem":"Maven"}}` → HTTP 200, corps `{}` ;
  - `POST /v1/query` `{"version":"1.32.0","package":{"name":"onnxruntime","ecosystem":"PyPI"}}` → HTTP 200, corps `{}` ;
  - `GET /v1/vulns/CVE-2026-85091` → HTTP 200 : zlib 1.2.11–1.3.2, heap buffer overflow via stale gzwrite pointer (CWE-787), CVSS 4.0 `AV:N/AC:H/AT:N/PR:N/UI:N/VC:N/VI:H/VA:H`, fix = commit madler/zlib `df84af25dc1942490e1d1c899a07619152a46148` (post-1.3.2), published 2026-09-03, modified 2026-12-11. **L'advisory ne référence pas onnxruntime.**
  - Conclusion : OSV ne rattache **aucune** vulnérabilité (dont la CVE zlib) à onnxruntime 1.32.0 au 2026-12-20. À re-scanner à la sortie d'ORT 1.33 (ou si l'advisory évolue).
- **GitHub API** (`https://api.github.com/repos/thomas-jing-embed/jing-embed/releases/latest`), 2026-12-20 ~22:30 CET : tag `v0.2.3`, `published_at` 2026-12-15, **12 assets** (jing-embed-{windows-x64,macos-arm64,linux-x64}.zip ×3, jing-embed-jar-{…}.zip ×3, + 6 `.sha256`), chaque asset avec digest sha256 renseigné. 12/12 ✅.
