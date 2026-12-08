# Re-scan sécurité Jing-Embed — passe jour 2026-12-08 (agent-32)

**Axe** : sécurité. **Date** : 2026-12-08 (jour). **Machine** : AMD Ryzen 5 7520U (8 threads), 16 Go RAM,
Windows 10 Home, JDK 25.0.3, Node 24.14.0. **Build audité** : `target/quarkus-app/` produit par
`mvn package` du 2026-12-08 (commit `4fd52eb` intégré, 48/48 tests verts avant cette passe).

**Méthode** : relecture ligne à ligne des filtres et de la config + décompilation (`javap`) des
routes de l'extension `quarkus-mcp-server-http` 2.1.0 + tests HTTP réels contre le serveur
(2 configurations : défaut sans jeton, `allow-remote=true` avec jeton — moteur `hash`, port 8848,
verrou `.bench-lock` pris/rendu en try/finally) + inventaire SBOM local (133 jars) croisé avec les
advisories du jour (Maven Central metadata, GitHub Advisory API, trackers Debian/NVD).

**Avertissement charge machine** : machine chargée en journée (~2× plus lente que l'audit de nuit,
signalé par agent-25) — les mesures de cette passe ne valent que pour l'état des filtres
(statuts HTTP), pas pour la performance.

---

## Synthèse : failles ordonnées

| # | Sévérité | Faille | État / correctif |
|---|----------|--------|------------------|
| 1 | **P1** | Netty 4.1.139 embarqué : deux OOB-read dans `netty-buffer` corrigés en 4.1.140 (GHSA-m77g-r4c7-3w77, GHSA-rx4g-qxm6-238r, détails non publics au jour du scan) + CVE-2026-93579 (injection CR/LF/NUL dans les headers HTTP/2, corrigée en 4.1.140). **h2c mesuré ACTIF** (préface HTTP/2 → SETTINGS reçu) : la pile vulnérable est atteignable en exposition directe → remonter à 4.1.142.Final par override du BOM | Correctif §6.1 |
| 2 | **P1** | `allow-remote=true` accepté **sans TLS** : le jeton partagé circule en clair sur le réseau (sniffable), aucun contrôle dans StartupChecks | Correctif §6.2 |
| 3 | **P2** | `quarkus.mcp.server.http.root-path` personnalisé (≠ `mcp`) → les routes MCP sortent du préfixe codé en dur `/mcp` de McpTokenFilter → **perte silencieuse de la protection jeton** alors que StartupChecks croit l'exposition protégée | Correctif §6.3 |
| 4 | **P2** | `jingembed.model.revision` : aucune validation de format (contrairement à repo/file/base-url) — concaténation brute dans l'URL HF/ModelScope ; injection de `?`/`&`/`#` possible (query redirigée, troncature), fail-fast absent | Correctif §6.4 |
| 5 | **P2** | nginx.conf de référence : `auth_basic` commenté + `listen 80` sans TLS — copié tel quel sur un hôte public = API exposée sans authentification | Correctif §6.5 |
| 6 | **P2** | Release CI : artefacts **non signés** (`.sha256` non signé, pas de provenance SLSA/sigstore/cosign, pas de clé hors CI) — un compte GitHub/runner compromis publie un binaire malveillant indétectable | Correctif §6.6 |
| 7 | **P2** | ORT 1.32.0 = dernière version publiée (Maven Central, 13/11/2026) mais le scan tiers ReversingLabs signale un zlib vulnérable embarqué (CVE-2026-85091, gz_vacate, CVSS 8.3) ; le correctif « 1.33 » **n'existe pas encore** en stable ; ma mesure locale ne trouve **aucune** chaîne zlib dans la DLL win-x64 ni dans la .so linux-x64 → non corroboré/non atteignable (détail §4.2) ; surveiller 1.33 | Veille §4.2 |
| 8 | **P3** | Hygiène : pas de longueur minimale du jeton ; `MessageDigest.isEqual` révèle la longueur (ns, non mesurable via HTTP — mesuré §2.3 : écarts < 1 %) ; préflight CORS /mcp → 401 (asymétrie avec REST, §2.2) ; actions CI épinglées mais 3 majeures en retard ; Dockerfile à base non épinglée par digest ; DJL tokenizers 0.40.0 → 0.41.0 dispo ; **`.bench-lock` non ignoré par git** (untracked au 08/12 — à ajouter au .gitignore avant le push) | §7, §6.7 |

**Ce qui est VERROUILLÉ et vérifié** (pas une faille) : couverture du jeton sur REST et MCP en
`allow-remote=true` (§3, §4), comparaison en temps constant par contenu, épinglage SHA-256 des
modèles + intégrité vérifiée par défaut, exposition réseau refusée par défaut (StartupChecks),
Brotli4J 1.24.0 = version corrigée de CVE-2026-111497, jackson-databind 2.21.8 = version corrigée
de CVE-2026-110879, Quarkus 3.40.1.2 = dernier micro LTS, actions CI épinglées par SHA (3/3 signés).

---

## 1. McpTokenFilter (`@RouteFilter(900)`) — couverture et contournements

### 1.1 Ce que dit le code (src/main/java/io/jingembed/mcp/McpTokenFilter.java)

- `@RouteFilter(900)` : les valeurs élevées s'exécutent d'abord → le filtre précède les routes MCP
  de l'extension (routes Vert.x, hors JAX-RS). Priorité négative impossible (« priority must be
  positive », contourné le 2026-12-08).
- Condition d'activation : `allowRemote && !token.isBlank() && rc.normalizedPath().startsWith("/mcp")`.
- Sinon `rc.next()` (le filtre laisse tout passer en mode local).
- La réponse 401 est un JSON OpenAI-compatible (`invalid_api_key`).

### 1.2 Routes réellement enregistrées par l'extension (preuve par décompilation)

`javap -v -classpath .m2repo/io/quarkiverse/mcp/quarkus-mcp-server-http-deployment/2.1.0/quarkus-mcp-server-http-deployment-2.1.0.jar io.quarkiverse.mcp.server.http.deployment.HttpMcpServerProcessor`

→ `registerEndpoints()` enregistre, via `RouteBuildItem.newFrameworkRoute(...)` (sans `order()`
explicite = ordre framework par défaut, inférieur à 900) :
- `mcpPath` (Streamable HTTP, toutes méthodes) — défaut **`/mcp`** ;
- `mcpPath + "/messages/:id"` (BootstrapMethods : `\u0001/messages/:id`) — POST de messages ;
- `ssePath` = `rootPath + "sse"` ou `rootPath + "/sse"` (BootstrapMethods : `\u0001sse`, `\u0001/sse`)
  — défaut **`/mcp/sse`** (SSE legacy) ;
- une route d'échec (`asFailureRoute`) sur `mcpPath`.

**Conclusion statique** : les 3 chemins dérivent tous de `root-path` (défaut `mcp`) → avec la
config par défaut, `/mcp/sse`, le DELETE de session (`DELETE /mcp`), l'OPTIONS et le GET du
handshake sont tous sous le préfixe `/mcp` → **couverts par le filtre**. Le filtre ne filtre pas
par méthode HTTP → DELETE et OPTIONS sont vérifiés comme GET/POST.

### 1.3 Vérification réelle (data/securite-rescan-probes-B.json, campagne 20:50, serveur hash + `-Djingembed.allow-remote=true -Djingembed.api-token=agent32-probe-token-0123456789abcdef`, PID 27624, tué en finally)

| Test (méthode, chemin, jeton) | Statut | Preuve |
|---|---|---|
| GET /mcp sans jeton | **401** | filtre d'abord ✅ |
| GET /mcp avec jeton | 405 (couche MCP : GET exige le contexte SSE) | le filtre laisse passer ✅ |
| POST /mcp initialize sans jeton | **401** ✅ | |
| POST /mcp initialize avec jeton | 200 + `mcp-session-id` | handshake OK ✅ |
| **DELETE /mcp avec le vrai sessionId, sans jeton** | **401** ✅ | **le DELETE de session est couvert** |
| DELETE /mcp (vrai sid) avec jeton | 200 | session supprimée ✅ |
| DELETE sans session / session bidon (avec jeton) | 404 | couche MCP, pas 401 ✅ |
| **GET /mcp/sse sans jeton** | **401** ✅ | **le SSE legacy est couvert** |
| GET /mcp/sse avec jeton | 200 `event: endpoint` | ✅ |
| OPTIONS /mcp sans jeton | **401** ✅ (avec jeton : 405 + `Allow: GET, POST, DELETE`) | OPTIONS couvert |
| HEAD /mcp sans jeton | **401** ✅ | |
| `/mcp/../v1/models`, `/mcp%2F..%2Fv1%2Fmodels`, `/%6dcp`, `/mcp//` sans jeton | **401** (normalisation/décodage → retombe sur les filtres) | pas de bypass ✅ |
| `/MCP` (casse) sans jeton | 404 | route inexistante, pas de bypass ✅ |
| `/mcpx`, `/mcp2`, `/mcpfoo` sans jeton | 401 | faux positifs du préfixe (inoffensifs) |

**Réponse à la question « en-têtes MCP requis avant le filtre ? »** : non — le 401 arrive AVANT
tout traitement des en-têtes du handshake (`Accept: text/event-stream`, `Mcp-Session-Id`) ; aucun
contournement par en-têtes. Le seul pré-requis MCP observé (GET /mcp → 405 sans contexte SSE) se
situe APRÈS le filtre, dans la couche MCP.

### 1.4 Lacunes du filtre

- **L3 (P2)** : le préfixe `/mcp` est codé en dur alors que le root-path est configurable
  (`quarkus.mcp.server.http.root-path`, commenté dans application.properties ligne 84).
  `root-path=api` → routes `/api`, `/api/messages/:id`, `/api/sse` → **aucun 401**, en
  `allow-remote=true` avec jeton configuré. Perte silencieuse : aucun log ni échec de démarrage.
- L4 (P3) : faux positifs du préfixe — `/mcpXYZ` exige un jeton (route inexistante de toute façon) ;
  `/MCP` (casse) non couvert mais route inexistante (Vert.x est case-sensitive) → 404. Inoffensif.
- L5 (P3) : `normalizedPath()` décode/normalise avant le test → les tentatives `/mcp%2F..%2Fv1%2Fmodels`
  retombent sur `/v1/models` (couvert par le filtre REST) — vérifié en réel, pas de bypass.
- L6 (note) : aucun en-tête MCP n'est exigé avant le filtre (le filtre s'exécute avant toute
  validation de la couche MCP : « Accept: text/event-stream », « Mcp-Session-Id » sont traités
  après le 401) → pas de contournement par en-têtes du handshake — vérifié en réel.

---

## 2. ApiTokenFilter (JAX-RS) — timing et chemins non couverts

### 2.1 Code (src/main/java/io/jingembed/api/ApiTokenFilter.java)

- `ContainerRequestFilter` JAX-RS → couvre **uniquement** les routes JAX-RS (`/v1/*`).
- Exemptions : `Set.of("/v1/health", "/v1/healthz")` en **égalité stricte** sur `getUriInfo().getPath()`.
- Comparaison `MessageDigest.isEqual` (temps constant par contenu).

### 2.2 Chemins non couverts (inventaire, vérifié en réel)

- **Routes Vert.x hors JAX-RS** : `/mcp*` (couvert par McpTokenFilter, §1) et `/q/health`, `/q/dev`,
  `/metrics` → **404 en prod** (vérifié en réel : pas de smallrye-health ni micrometer dans le
  classpath — SBOM). Aucune route servie échappant aux deux filtres.
- **Encodage de chemin** : `/v1%2Fmodels` et `/v1%2Fhealth` → **404** (Vert.x ne décode pas `%2F`
  pour le matching JAX-RS) → pas de bypass ; la santé reste 200 en clair (exemptée par design).
- **OPTIONS préflight CORS** : comportement **asymétrique** mesuré —
  - OPTIONS `/v1/embeddings` (Origin autorisé, sans jeton) → **200** avec
    `Access-Control-Allow-Headers: authorization,content-type` : le CORS handler Vert.x répond
    AVANT le filtre JAX-RS → un client navigateur peut utiliser REST avec jeton (pas de bug) ;
  - OPTIONS `/mcp` (Origin autorisé, sans jeton) → **401** : le filtre MCP (priorité 900) précède
    le CORS handler → préflight MCP bloqué sans jeton. Impact faible (le MCP se consomme via SDK,
    pas depuis un navigateur) mais incohérence à corriger (P3, §6.7).

### 2.3 Timing

`MessageDigest.isEqual` : temps constant par octet comparé (XOR), **mais** retour anticipé sur
différence de longueur → la longueur du jeton est théoriquement mesurable (≈ ns/octet, inaudible
derrière le bruit HTTP). **Mesure réelle** (data/securite-rescan-timing.json, 20:51, loopback,
3 × 2000 GET /v1/models avec jeton faux, séquentiel) :

| Série | médiane | p99 |
|---|---|---|
| bonne longueur, mauvais contenu | 1,538 ms | 4,808 ms |
| longueur +1 | 1,529 ms | 5,048 ms |
| longueur −1 | 1,536 ms | 4,885 ms |

Écarts < 1 % entre séries → **aucune fuite exploitable au niveau HTTP** (confirmé par mesure).
Correctif d'hygiène proposé : comparer des SHA-256 (isEqual sur 32 octets, coût indépendant de la
longueur).

---

## 3. Configuration `revision` — injection ?

- `jingembed.model.revision` (défaut `2b34e84df040034d4b9eabb62383a87c18955822`, épinglé
  2026-12-08 via API HF) est concaténé **sans validation** dans
  `ModelDownloader.resolveUrl()` :
  - HF : `{base}/{repo}/resolve/{revision}/{file}` ;
  - ModelScope : `{base}/api/v1/models/{repo}/repo?Revision={revision}&FilePath={file}`.
- `ModelConfig` valide repo (`requireSafeRepo`), file (`requireSafeFile`), base-url
  (`requireValidBaseUrl`) — **aucun `requireSafeRevision`** (DelegatingEmbeddingEngine.init()
  n'appelle rien pour `modelRevision`).
- Conséquences mesurées par analyse (pas de téléchargement déclenché) :
  - `revision` contenant `&` ou `?` → sur ModelScope, la query est modifiée (`Revision=x&evil=1&FilePath=…`)
    — le fichier demandé peut changer ; sur HF, l'URL est tronquée/altérée (`#` = fragment coupé).
  - `revision` avec `..` → HF normalise le chemin (`/resolve/../../…`) → 404 ou résolution inattendue.
  - caractères non-URI (espaces, non-ASCII) → `URI.create()` lève `IllegalArgumentException` →
    démarrage échoue avec une erreur confuse.
- **Impact plafonné par deux garde-fous existants** : l'intégrité SHA-256 épinglée est vérifiée
  pour chaque fichier téléchargé (application.properties : les 3 fichiers int8 épinglés), et
  `jingembed.model.allow-unpinned=true` (qui désarme cette vérification) est un opt-in explicite
  « dev local uniquement ». Un revision malveillant ne peut donc pas empoisonner silencieusement
  le modèle dans la config par défaut.
- **Verdict P2** : pas d'exécution de code, mais fail-fast manquant et surface d'URL inattendue.
  Correctif : `requireSafeRevision()` (regex `[0-9a-fA-F]{40}` ou `[0-9a-zA-Z._/-]{1,64}` sans
  `..`/`&`/`#`/`?`, refus du vide sauf `allow-unpinned`) + URL-encodage des segments.

---

## 4. Dépendances et CVE (SBOM 133 jars — data/securite-rescan-sbom.json)

### 4.1 CVE récentes de l'écosystème : toutes corrigées dans le binaire actuel

| Composant (classpath réel) | CVE | Verdict |
|---|---|---|
| brotli4j **1.24.0** (+ native-windows-x86_64 1.24.0) | CVE-2026-111497 (« node2shell », OOB-write décodeur Brotli → RCE) | **Corrigé** : advisory officiel GHSA-x524-jrqf-vwq6 « Fixed in Brotli4j 1.24.0 » (sync Brotli 1.2.1) ; NCSC-NZ confirme 1.24.0 = version corrigée Java. Contrôle binaire local non conclusif (pas de chaîne de version en clair dans brotli.dll — 868 864 octets) → la preuve = version du jar + advisory |
| jackson-databind **2.21.8** | CVE-2026-110879 (bypass PTValidator, CVSS 9.8) | **Corrigé** : 2.21.8 = version corrigée (CIRCL/NVD : affected < 2.21.8) |
| Quarkus **3.40.1.2** | CVE-2026-111497, CVE-2026-110879, CVE-2026-107912 (bypass management interface) | **Corrigé** : 3.40.1.2 = dernier micro de la LTS 3.40 (site officiel, 09/11/2026) |
| quarkus-mcp-server-http **2.1.0** | aucune connue (mcpsafe.io « No known CVEs ») | Dernière stable 2.x (Maven Central : 3.0.0.Alpha1 = alpha) |

### 4.2 ONNX Runtime 1.32.0 et la CVE zlib (question du lead)

- **État au 2026-12-08** : Maven Central `latest = 1.32.0` (lastUpdated 2026-11-13) → **1.33 n'est
  PAS publié** (le PR de préparation #34096 « bump version to 1.33 » est encore ouvert ; builds
  `1.33.0-dev` du 12/11). Le « correctif 1.33 » annoncé par des sources web datées n'existe pas
  encore en stable.
- **La CVE** : CVE-2026-85091 / GHSA-g5fp-32jq-cfw2 — zlib 1.3.1.2–1.3.2, `memmove()` non vérifié
  dans `gz_vacate()`, déclenchable via `gzprintf()`/`gzvprintf()` après un stall d'écriture
  non-bloquante. Le scan tiers ReversingLabs la rattache à `Microsoft.ML.OnnxRuntime 1.32.0`
  (NuGet, « CVSS 8.3, exploited in the wild » — allégation non vérifiable, source opaque).
- **Mesure locale** (2026-12-08, machine Windows, commande : recherche d'octets dans les natives
  extraites du jar `.m2repo\com\microsoft\onnxruntime\onnxruntime\1.32.0\onnxruntime-1.32.0.jar`) :
  - `onnxruntime.dll` win-x64 (20 602 168 octets) : **aucune** des chaînes `gz_vacate`, `gzprintf`,
    `zlibVersion`, `1.3.2`, `1.3.1.2`, `inflateInit2_`, `deflateInit2_` ;
  - `libonnxruntime.so` linux-x64 (34 824 680 octets) : **0 occurrence de `zlib`** ; le seul
    « 1.3.2 » trouvé est `CXXABI_1.3.2` (ABI libstdc++, faux positif) ;
  → le zlib vulnérable n'est pas embarqué en clair dans les natives Windows/Linux utilisées
  (limite : symboles strippés possibles ; non testé : osx-aarch64).
- **Atteignabilité dans Jing-Embed** : le code n'appelle que l'inférence ONNX (pas de
  gzprintf/gzwrite non-bloquant) → même si un zlib vulnérable était embarqué, le chemin d'attaque
  ne serait pas atteignable par le flux d'inférence. **Verdict P2 → veille** : surveiller la sortie
  de 1.33 (migrer + re-run 48/48 + bench), pas de blocage du jour J.

### 4.3 Netty : 4.1.139 embarqué vs 4.1.142 disponible (P1 — le seul vrai sujet de cette passe)

- Classpath réel : netty-* **4.1.139.Final** (épinglé par le BOM Quarkus 3.40.1.2).
- Maven Central : 4.1.142.Final disponible (lastUpdated 2026-12-08).
- Corrections publiées après 4.1.139 :
  - **4.1.140** : GHSA-m77g-r4c7-3w77 + GHSA-rx4g-qxm6-238r (deux **OOB read dans netty-buffer**,
    advisories privés → vecteurs non publics au jour du scan) ; GHSA-6xv6-9mgg-mfvc (bypass mTLS
    par reprise de session — non applicable : pas de mTLS) ;
  - **4.1.141/142** : CVE-2026-93579 (injection CR/LF/NUL dans les **headers HTTP/2** → request
    smuggling au croisement h2→h1 ; RHSA-2026:95221), GHSA-753c-4f9w-cxwf (consommation de
    ressources dans netty-codec-http — déjà corrigée dès 4.1.138), GHSA-774v-gh38-hm4v
    (netty-codec-haproxy — présent au classpath mais inutilisé sans proxy HAProxy).
- **Non applicables** : CVE-2026-44894 (QUIC, package `netty-codec-classes-quic` absent, range
  4.2.x uniquement), CVE-2026-55831 (SPDY, corrigé dès 4.1.136), CVE-2026-55833 (HPACK, corrigé
  dès 4.1.136), CVE-2026-100656 (corrigé dès 4.1.138).
- **Atteignabilité** : les OOB-read de netty-buffer sont déclenchables par des trames réseau si le
  vecteur touche un codec utilisé (HTTP/1.1 l'est) — sans détail public, prudence = P1 sur un
  serveur dont le but est d'être exposé en réseau. La CVE-2026-93579 exige HTTP/2 : **mesuré en
  réel, h2c (HTTP/2 en clair) est ACTIF** — la préface `PRI * HTTP/2.0` reçoit un SETTINGS frame
  (`MAX_CONCURRENT_STREAMS=3, INITIAL_WINDOW_SIZE=65536`, 21 octets) en config par défaut ET avec
  jeton → la pile HTTP/2 vulnérable de Netty 4.1.139 est atteignable dès que le serveur est exposé
  directement (derrière nginx HTTP/1.1, l'attaquant parle à nginx, pas à Jing-Embed — mais
  `allow-remote=true` sans proxy expose h2c). **Correctif** :
  `<netty.version>4.1.142.Final</netty.version>` dans les properties du pom (override du BOM) +
  re-run tests 48/48 + bench — coût ~30 min, fait avant push.

### 4.4 Autres écarts mineurs (P3)

- DJL tokenizers **0.40.0** → 0.41.0 publié le 04/12/2026 (Maven Central) : à monter à la prochaine
  revue (pas de CVE connue).
- vertx-* **4.5.35** → 4.5.36 dispo (pas de CVE signalée) ; commons-compress 1.28.0, gson 2.14.0,
  parsson 1.1.9, jna 5.8.0 : pas de CVE connue au jour du scan (à suivre via Dependabot, §6).
- Pas de smallrye-health ni de micrometer dans le classpath → pas de route `/q/*` en prod
  (vérifié en réel : `/q/health`, `/q/dev`, `/metrics` → 404).
- **Git avant push** (vérifié 2026-12-08 13:15) : working tree propre hors untracked
  (`.bench-lock`, 2 fichiers d'autres agents) ; aucun secret suivi (seuls les 2 filtres + le test
  matchent `token` dans `git ls-files`) ; `.bench-lock` n'est PAS dans `.gitignore` → l'ajouter
  avant le push (risque : un futur commit l'embarquerait).

---

## 5. Supply-chain de release — état avant premier push

Fichier audité : `.github/workflows/release.yml` (+ `scripts/push-public.ps1`).

### 5.1 Ce qui est BON (vérifié, pas seulement lu)

- **Épinglage par SHA** des 3 actions (aucun tag flottant) — identités résolues via GitHub API le
  2026-12-08 :
  - `actions/checkout@11d5960a…` = v4, commit « backport fixes to releases-v4 » du 16/07/2026,
    **signé** (verification: valid) ;
  - `actions/setup-java@b6effb05…` = v5, commit signé du 31/07/2026 ;
  - `softprops/action-gh-release@3bb12739…` = **v2.6.2**, commit signé du 12/04/2026.
- **Permissions minimales** : `contents: read` partout, `contents: write` uniquement sur le job
  release (nécessaire pour créer la release) ; aucun secret dans le workflow ; les PRs de forks ne
  reçoivent qu'un `contents: read` (le pom d'un PR peut toutefois ajouter une dépendance — risque
  d'exfiltration nul faute de secrets, risque de build arbitraire : standard GitHub).
- Runners épinglés (`ubuntu-24.04`, `windows-2025`, `macos-15`) ; version interne alignée au tag
  (`versions:set`) ; smoke app-image ; SHA-256 des zips publiés avec la release.
- `push-public.ps1` : regexp d'URL stricte, refuse de re-pousser un tag existant, ne force rien.

### 5.2 Ce qui MANQUE (correctifs §6.6)

- **Majeures d'actions en retard** (épinglées mais périmées) : checkout v4 → **v7.0.1** existe ;
  setup-java v5 → **v6.3.0** existe ; action-gh-release v2.6.2 → **v3.0.5** existe. Épingler les
  SHA des dernières majeures avant le push.
- **Aucune signature des artefacts** : les `.sha256` sont générés dans le même job qui publie →
  ils ne prouvent rien contre un compromis du runner ; pas de provenance SLSA
  (`id-token: write` + `attest-build-provenance`), pas de cosign/sigstore, pas de minisign.
- Pas de branch protection exigée (tag push direct = release), pas de CodeQL, pas de Dependabot,
  pas d'OSSF-Scorecard.
- Dockerfile : base `eclipse-temurin:21-jre-noble` **non épinglée par digest** (le commentaire le
  reconnaît : « à épingler au premier build vérifié ») — à faire au premier build.
- nginx.conf : auth_basic commenté (§2.2/§6.5).

---

## 6. Correctifs proposés (jamais appliqués — règle de la passe)

### 6.1 Netty (P1)
`pom.xml` → `<properties>` : `<netty.version>4.1.142.Final</netty.version>` (override du BOM
Quarkus), puis `mvn clean package` (48/48) + bench rapide (le bump 4.1.139→4.1.142 est
compatible binaire).

### 6.2 TLS obligatoire quand `allow-remote=true` (P1)
Dans `StartupChecks.onStart()` : si `allowRemote` et que ni `quarkus.http.ssl.certificate.*` ni un
proxy TLS n'est configuré → `IllegalStateException` (« allow-remote without TLS sends the shared
token in cleartext »). Sinon, documenter explicitement « VPN/TLS requis » dans le README.

### 6.3 Couvrir le root-path MCP réel (P2)
`McpTokenFilter` : injecter `quarkus.mcp.server.http.root-path` (ConfigProperty) et construire le
préfixe depuis la valeur (`"/" + rootPath`), au lieu de `startsWith("/mcp")` codé en dur ; log WARN
si `allowRemote && token` mais root-path inattendu. Test unitaire : root-path personnalisé + 401.

### 6.4 Validation du revision (P2)
`ModelConfig.requireSafeRevision(String)` : regex `[0-9a-fA-F]{40}` (SHA) OU
`[0-9a-zA-Z._/-]{1,64}` (tags sûrs), refus de `..`, `&`, `#`, `?`, espaces, vide sauf
`allow-unpinned` ; appel depuis `DelegatingEmbeddingEngine.init()` ; + URL-encode des segments
dans `resolveUrl()` (`URLEncoder.encode(rev, UTF_8)`).

### 6.5 nginx.conf (P2)
Décommenter `auth_basic` avec un placeholder explicite et ajouter un bloc TLS (certbot) commenté +
avertissement en tête : « cette config est POUR la boucle locale ; toute exposition publique exige
auth + TLS ».

### 6.6 Signature & provenance des releases (P2)
Job release : `permissions: { contents: write, id-token: write, attestations: write }` + étape
`actions/attest-build-provenance@<SHA>` sur les zips ; à défaut, signer les `.sha256` hors CI
(minisign : clé privée jamais dans le repo). + Dependabot (pom + actions), CodeQL (java), branch
protection `main` (reviews + « tag protection »), montée des 3 actions (SHA des dernières majeures),
digest de la base Dockerfile.

### 6.7 Hygiène (P3)
Longueur minimale du jeton (≥ 16, refus des valeurs triviales) dans StartupChecks ; corriger
l'asymétrie CORS (préflight `/mcp` 401 : exempter OPTIONS du filtre MCP comme les health, ou
documenter) ; comparer `sha256(header)` vs `sha256(token)` (coût indépendant de la longueur) ;
bump DJL 0.41.0 ; ajouter `.bench-lock` au `.gitignore` ; épingler le digest de la base Dockerfile.

---

## 7. Données brutes

- `data/securite-rescan-probes-A.json` — campagne 19:48, config par défaut sans jeton (10 cas :
  routes servies, handshake MCP, SSE legacy, h2c).
- `data/securite-rescan-probes-B.json` — campagne 20:50, `allow-remote=true` + jeton (40 cas :
  401/200 par méthode et chemin, évasion d'encodage, CORS, session DELETE réel, h2c).
- `data/securite-rescan-timing.json` — mesure de timing du filtre (3 × 2000 requêtes, médianes
  1,529–1,538 ms, écarts < 1 %).
- `data/securite-rescan-sbom.json` — inventaire des 133 jars + quarkus-run.jar (couche boot/main).
- `data/securite-rescan-veille.json` — versions et CVE sourcées (URLs citées en annexe).

### Annexes — sources web consultées le 2026-12-08
- NCSC-NZ CVE-2026-111497 (Brotli) ; GHSA-x524-jrqf-vwq6 (Brotli4j 1.24.0) ; Quarkus 3.40.1.2
  (quarkus.io/blog) ; CIRCL/NVD CVE-2026-110879 (jackson 2.21.8) ; Debian #1146895/CVE-2026-85091
  (zlib gz_vacate, GHSA-g5fp-32jq-cfw2) ; netty releases 4.1.140/4.1.142 (github.com/netty/netty) ;
  RHSA-2026:95221 (CVE-2026-93579) ; Maven Central metadata (onnxruntime 1.32.0,
  quarkus-mcp-server-http 2.1.0, djl tokenizers 0.41.0, netty-codec-http 4.1.142, vertx-core
  4.5.36) ; GitHub API (tags/signatures des actions : checkout v7.0.1, setup-java v6.3.0,
  action-gh-release v3.0.5).
