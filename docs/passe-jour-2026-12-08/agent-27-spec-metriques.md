# Spécification d'instrumentation « métriques & santé » — Jing-Embed (鲸维)

> **Agent :** `agent-27` « SPÉCIFICATEUR MÉTRIQUES » — axe scalabilité. **Rôle :** spécifier EXACTEMENT ce que le lead codera (aucun code source modifié par moi, aucun correctif appliqué — tout est proposé).
> **Date :** 2026-12-08 (mesures 12:38–12:42 Europe/Paris). **Machine :** AMD Ryzen 5 7520U (8 cœurs), 16 Go RAM, Windows 11 **fr-FR**, JDK 25.0.3 Temurin.
> **Méthode :** lecture du code actuel (toutes les classes citées avec numéros de ligne vérifiés ce jour), mesures terrain sur cette machine (coûts des sondes mémoire, localisation des compteurs, sémantique du MXBean), croisement avec `docs/audit-nuit-2026-12-07/audit-flotte.md` §3–§4 (vérifié bytecode par agent-17).
> **Données brutes :** `data/agent-27-rss-windows.json` + artefacts `data/probe-memory.java/.out.txt/.err.txt`.
> **Ce que je n'ai PAS fait :** aucune campagne serveur/bench (le protocole `.bench-lock` est réservé aux expérimentateurs ; une instance concurrente PID 19844 tournait à 12:43 — toutes mes mesures la précèdent, je n'y ai pas touché).

---

## 0. Synthèse des décisions (pour le lead pressé)

| # | Décision | Verdict / coût |
|---|---|---|
| D1 | `quarkus-micrometer` + `quarkus-micrometer-registry-prometheus` + `quarkus-smallrye-health` (versions gérées par quarkus-bom 3.40.1.2 — micrometer **1.17.1** vérifié dans le BOM local) | ~2-3 Mo de binaire, pur JVM |
| D2 | `/q/metrics` (Prometheus), `/q/health/live` + `/q/health/ready` (SmallRye), `/v1/healthz` enrichie JSON — **trois** portes de santé, conditions exactes §2 | 200/503 uniformes |
| D3 | Jauges custom branchées sur `DynamicBatchingEngine` (source unique de vérité) via une interface `EngineHealthSnapshot` — **pas de registre global statique** | coût par requête < 1 µs mesuré |
| D4 | **Jauge mémoire** : `committed` = MXBean `getCommittedVirtualMemorySize()` (**340 ns**/appel mesuré, zéro dépendance, = Private Bytes sur Windows vérifié) ; **RSS** = Linux `/proc/self/status` VmRSS (par scrape), Windows = fil de fond `powershell.exe Get-Process` toutes les 60 s (**895 ms**/spawn mesuré — jamais à chaque scrape) | < 0,1 % CPU |
| D5 | **typeperf est un piège sur Windows non-anglais** (noms localisés, mesuré fr-FR : « Plage de travail - Privée », pas « Working Set - Private » ni « Jeu de travail ») → exclu de la phase 1 au profit de `Get-Process` (immunisé à la localisation) | évite une jauge cassée |
| D6 | `/q/metrics` protégé par le même jeton Bearer que REST/MCP (nouveau `@RouteFilter(900)`), santé toujours exemptée | aligné sur le modèle existant |
| D7 | La race `queue.add` de l'audit-flotte est **DÉJÀ corrigée** (patron « spillover », plus aucun `ArrayBlockingQueue.add`, try/catch Throwable autour de tout le corps de `runLoop`) — l'instrumentation reste exigée pour le mode de panne restant : **worker vivant mais coincé** (blocage natif ORT), invisible d'un simple `workerAlive` → heartbeat obligatoire | §1.3 |
| D8 | Coût attendu : **< 0,5 %** hors scrape/sampler Windows ; porte de validation D2-E5 : **écart < 3 %** sur débit ET p99, 3 runs avant/après, mêmes commandes | §8 |

---

## 1. État des lieux vérifié dans le code (2026-12-08)

### 1.1 Aucune métrique, santé statique

- `pom.xml` (l. 58–100) : **aucune** dépendance micrometer, prometheus ni smallrye-health → pas de `/q/metrics`, pas de `/q/health`. Confirmé (audit-flotte §4.1 le constatait déjà).
- `EmbeddingsResource.java` : `/v1/healthz` (l. 106–111) renvoie la chaîne littérale `"ok"` ; `/v1/health` (l. 96–104) renvoie des métadonnées statiques. **Aucun des deux ne sonde le moteur, la file ou le worker.**
- Un worker mort laisse donc un serveur qui répond 503 en boucle avec healthz « ok » — la faille documentée par audit-flotte §3.1 reste **vraie** aujourd'hui.
- L'extension MCP embarque `MicrometerMcpMetrics` (gauge `mcp.server.connections.active` + timers) mais elle est **inactive** : `quarkus.mcp.server.metrics.enabled=false` par défaut et Micrometer absent (audit-flotte §4.1, vérifié au bytecode 2026-12-07).

### 1.2 Ce que l'instrumentation peut brancher directement

`DynamicBatchingEngine.java` concentre déjà tout l'état pertinent :
- file : `queue` (`ArrayBlockingQueue<Pending>`, l. 46) → `queue.size()` ;
- caractères en file : `queuedChars` (`AtomicLong`, l. 48) ;
- capacité / borne : `queueCapacity` (champ implicite) et `queueCharLimit` (l. 47) ;
- vivacité : `worker` (Thread, l. 49), `running` (volatile, l. 50) ;
- taille du lot courant : `batch`/`texts` dans `runLoop` (l. 126–186) et `allTexts` dans `execute` (l. 210–244) ;
- 503 : tous les rejets passent par `InferenceBusyException` aux sites l. 97, 103, 106 (admission/timeout/interruption) + l. 194 (erreur d'inférence propagée) + l. 205 (arrêt).

### 1.3 La race « worker mort » de l'audit-flotte est déjà fermée — mais l'instrumentation reste obligatoire

Lecture ligne à ligne de `runLoop` (l. 125–208) :
1. **Plus aucun `queue.add`** : le report des requêtes trop grosses passe par une liste `spillover` (l. 129–130, 144, 181) — `ArrayBlockingQueue.add` (qui levait `IllegalStateException` et tuait le worker, audit-flotte §3.1) a disparu.
2. **Tout le corps de la boucle est sous `catch (Throwable)`** (l. 189–197) avec libération du lot et continuation.
3. L'arrêt propre existe (`close()`, l. 248–267 ; `@PreDestroy` dans `DelegatingEmbeddingEngine` l. 168–178).

**Ce qui reste possible et NON détectable aujourd'hui :**
- **Worker vivant mais coincé** : blocage natif ORT (deadlock/attente I/O dans `session.run`) — le thread est vivant, `running=true`, la file se remplit, chaque requête finit en 503 (timeout `wait-ms`) ; healthz dit « ok ». **Un flag `workerAlive` seul ne voit rien.** Il faut un **heartbeat horodaté** (dernier lot terminé) + la profondeur de file.
- `Error` jeté entre deux instructions (hors try improbable mais pas impossible), régression future, ou arrêt brutal (kill) — couverts par les mêmes jauges + liveness.

**Conclusion :** l'audit-flotte demandait « try/catch + workerAlive » (§3.2.3) — le try/catch est déjà là ; la spécification ci-dessous fournit le reste (heartbeat + file + char-limit) et la sonde dédiée.

### 1.4 Points d'appui existants pour l'authentification

- `ApiTokenFilter` (JAX-RS) exempte `/v1/health` et `/v1/healthz` (l. 32) ; il ne voit PAS les routes non-applicatives (`/q/*`).
- `McpTokenFilter` (`@RouteFilter(900)`, l. 32–33) prouve le patron pour les routes Vert.x : priorité **positive élevée**, contrôle du chemin `normalizedPath()`, comparaison en temps constant `MessageDigest.isEqual`. **C'est exactement le modèle à dupliquer pour `/q/metrics`.** (`/q/health*` reste ouvert : ce sont des sondes.)
- `StartupChecks` impose le jeton dès `allow-remote=true` — le filtre `/q/metrics` doit suivre la même règle (no-op en loopback sans jeton, comme les deux filtres existants).
- `src/test/resources/application.properties` force `jingembed.engine=hash` → **tous les tests d'intégration proposés tournent sans modèle** (ni téléchargement, ni ORT).

---

## 2. Architecture santé : trois portes, conditions exactes

### 2.1 Endpoints et sémantique

| Endpoint | Fourni par | Rôle | 200 si… | 503 si… |
|---|---|---|---|---|
| `/v1/healthz` | code existant enrichi | sonde scriptée/nginx, corps JSON détaillé | `workerAlive && queueOk && charsOk && stallOk` | sinon (corps `status: "degraded"` inclus) |
| `/q/health/live` | SmallRye `@Liveness` | **redémarrer** si mort (k8s liveness) | `workerAlive` | worker mort — **uniquement** (une file pleine n'est PAS une raison de redémarrer : le restart tuerait le travail en vol et ne résout rien) |
| `/q/health/ready` | SmallRye `@Readiness` | **retirer du LB** si saturé (k8s readiness ; seule bascule « saturée » possible en nginx OSS, audit-flotte §1.5) | `workerAlive && queueOk && charsOk && stallOk` | sinon |

avec :
- `queueOk`  = `queueDepth < 0.9 × queueCapacity` **ou** `queueCapacity == 0` (voir piège §2.3) ;
- `charsOk`  = `queuedChars < 0.9 × queueCharLimit` **ou** `queueCharLimit == 0` ;
- `stallOk`  = `queueDepth == 0` **ou** `lastBatchAgeNanos < stallSeconds × 10⁹` — attrape le worker **coincé** (vivant mais muet) dès qu'il y a du travail en attente, sans jamais pénaliser un serveur inactif (file vide = âge infini autorisé).

**Liveness volontairement minimale :** seule la mort du worker est incurable autrement que par redémarrage. Le choix diffère d'une vision naïve « liveness = tout va bien » — c'est le standard k8s et il est cohérent avec l'arrêt propre déjà en place.

### 2.2 Corps exact de `/v1/healthz` (JSON, Content-Type `application/json`)

```json
{
  "status": "ok",
  "workerAlive": true,
  "queueDepth": 3,
  "queueCapacity": 256,
  "queuedChars": 1287,
  "queueCharLimit": 33554432,
  "lastBatchAgeMs": 214,
  "uptimeSeconds": 3600
}
```
- 200 + `"status":"ok"` quand toutes les conditions tiennent ; **503** + `"status":"degraded"` sinon (le corps JSON complet est renvoyé dans les deux cas — c'est lui qui dit pourquoi).
- `/v1/health` (métadonnées statiques) reste inchangé.
- Réponses SmallRye (format MicroProfile Health 4 imposé) :
```json
{"status":"UP","checks":[{"name":"worker-liveness","status":"UP","data":{"workerAlive":true,"queueDepth":0,"queueCapacity":256,"queuedChars":0,"lastBatchAgeMs":0}}]}
```

### 2.3 Piège à spécifier explicitement (sinon bug garanti)

`queueCapacity == 0` (moteur hash OU `jingembed.batching.enabled=false` : pas de `DynamicBatchingEngine`) rend la condition naïve `depth < 0.9×0` fausse pour `depth==0` → readiness DOWN permanent. La condition écrite ci-dessus (`… || queueCapacity == 0`) est **obligatoire**. Test dédié prévu (§9, T9).

### 2.4 Seuils configurables

```properties
jingembed.health.queue-fraction=0.9   # fraction de capacité/char-limit déclenchant la dégradation
jingembed.health.stall-seconds=30     # worker muet avec file non vide au-delà → degraded
```
Validés au démarrage (`0 < fraction < 1`, `stall ≥ 1`) dans `init()` de `DelegatingEmbeddingEngine`, à côté des validations existantes (l. 97–128).

---

## 3. pom.xml et configuration (à appliquer — proposé, non appliqué)

### 3.1 Dépendances (versions via quarkus-bom 3.40.1.2, aucune à écrire)

```xml
<!-- Observabilité : /q/metrics Prometheus + jauges custom + /q/health SmallRye (spec agent-27, 2026-12-08) -->
<dependency>
  <groupId>io.quarkus</groupId>
  <artifactId>quarkus-micrometer</artifactId>
</dependency>
<dependency>
  <groupId>io.quarkus</groupId>
  <artifactId>quarkus-micrometer-registry-prometheus</artifactId>
</dependency>
<dependency>
  <groupId>io.quarkus</groupId>
  <artifactId>quarkus-smallrye-health</artifactId>
</dependency>
```
Vérifié : `quarkus-micrometer`, `quarkus-micrometer-registry-prometheus` et `quarkus-smallrye-health` sont dans le BOM 3.40.1.2 (`.m2repo`, l. 4784/4804/5940) ; `micrometer-core` géré en **1.17.1** (l. 1834–1836). Petit rappel : `mvn` sous DSH exige la recette `MAVEN_OPTS` + `-Dmaven.repo.local` (mémoire projet).

### 3.2 Bloc `application.properties` (ajout)

```properties
# ---- Observabilité (spec agent-27, 2026-12-08) ----
quarkus.micrometer.enabled=true
quarkus.micrometer.export.prometheus.enabled=true
quarkus.micrometer.export.prometheus.path=/q/metrics   # défaut Quarkus, écrit pour être explicite
quarkus.micrometer.binder.jvm.enabled=true             # heap/GC/threads/buffers directs + process_uptime_seconds
quarkus.micrometer.binder.http-server.enabled=true     # http_server_requests_seconds{uri,method,status,outcome}
quarkus.mcp.server.metrics.enabled=true                # mcp.server.connections.active + timers MCP (fuite de sessions par instance)

jingembed.health.queue-fraction=0.9
jingembed.health.stall-seconds=30
jingembed.metrics.rss-refresh-seconds=60               # Windows uniquement : intervalle du sampler RSS de fond
```

Notes pour le lead :
- `process_uptime_seconds` (binder JVM, fourni par `micrometer-core` `JvmMetrics`) **couvre l'exigence « uptime »** — ne PAS ajouter de jauge uptime custom (duplication) ; je spécifie en plus une gauge `jingembed_start_time_epoch_seconds` (pattern Prometheus standard pour calculer l'uptime côté dashboard, coût nul).
- L'HTTP binder taggue `uri` par gabarit (`/v1/embeddings`, `/mcp`…) — cardinalité bornée, pas de tag par texte.
- Les défauts Quarkus cités (`binder.jvm.enabled=true`, `binder.http-server.enabled=true`, chemin `/q/metrics`) sont **à confirmer par le test d'intégration** (§9, T2/T3), pas par la doc — si un binder est absent du scrape, l'ajouter explicitement.
- `quarkus.mcp.server.metrics.enabled` : nom vérifié par agent-17 (audit-flotte §4.1).

---

## 4. Classes à créer / modifier (noms, responsabilités, points d'insertion)

Package `io.jingembed.metrics` (nouveau) + modifications ciblées. **Aucune dépendance lourde, aucun natif.**

### 4.1 Nouvelles classes

| Classe | Type | Responsabilité |
|---|---|---|
| `JingMetrics` | `@ApplicationScoped`, implémente `BatchingMetrics` | Possède le `MeterRegistry` (injecté), crée/lit tous les mètres custom ; méthode `bind(EngineHealthSnapshot, int capacity, long charLimit)` qui enregistre les jauges avec des suppliers pointant sur le snapshot ; tag commun `engine={onnx|hash}` posé via `registry.config().commonTags(...)` |
| `BatchingMetrics` | interface | API d'enregistrement appelée par le worker : `overloaded(String reason)`, `queueWait(long nanos)`, `requestWait(long nanos)`, `batch(int texts, int tokens, long inferenceNanos)`, `workerAlive(boolean)`, `heartbeat()` ; constante `BatchingMetrics.NOOP` (tests unitaires purs, coût zéro) |
| `EngineHealthSnapshot` | interface (package `io.jingembed.embedding`) | Lecture seule : `queueDepth()`, `queueCapacity()`, `queuedChars()`, `queueCharLimit()`, `workerAlive()`, `lastBatchAgeNanos()`, `startedNanos()` — implémentée par `DynamicBatchingEngine`, **source unique de vérité** (pas d'état dupliqué) |
| `ProcessMemoryProbe` | interface | `long committedBytes()` ; `OptionalLong rssBytes()` (vide = indisponible) |
| `CommittedMemoryProbe` | classe | `com.sun.management.OperatingSystemMXBean.getCommittedVirtualMemorySize()` avec garde `instanceof` (autre JVM → `-1`, jauge absente) — **340 ns/appel mesuré** |
| `LinuxRssProbe` | classe | lit `/proc/self/status`, parse `VmRSS` (kB) — appelé **à chaque scrape** (lecture fichier kernel ~µs ; à confirmer sur machine Linux en E5) |
| `WindowsRssProbe` | classe | thread daemon : toutes les `jingembed.metrics.rss-refresh-seconds` (défaut 60 s), lance `powershell.exe -NoProfile -NonInteractive -Command "(Get-Process -Id <pid>).WorkingSet64"`, parse, met en cache `volatile long` ; échec → cache invalidé + log UNE fois par changement d'état (pas de spam) ; `@PreDestroy` arrête le thread. **Jamais à chaque scrape** (895 ms/spawn mesuré) |
| `MemoryGauges` | `@ApplicationScoped` | Sélectionne l'implémentation selon `os.name`, enregistre `jingembed_memory_committed_bytes` + `jingembed_memory_rss_bytes` (RSS enregistré seulement si le fournisseur réussit — sinon métrique absente, pas de valeur poubelle), gère le cycle de vie du sampler Windows |
| `MetricsTokenFilter` | `@ApplicationScoped`, `@RouteFilter(900)` | Même contrôle Bearer que `McpTokenFilter`, mais sur `rc.normalizedPath().startsWith("/q/metrics")` ; no-op hors `allow-remote`/jeton vide ; 401 JSON identique |
| `TokenCheck` | utilitaire (`io.jingembed.api`) | `static boolean authorized(String header, String token)` — extrait la comparaison `MessageDigest.isEqual` (3ᵉ copie évitée) ; refactor proposé de `ApiTokenFilter`/`McpTokenFilter` pour l'utiliser (comportement identique) |
| `WorkerLivenessCheck` | `@Liveness`, `@ApplicationScoped`, `implements HealthCheck` | UP ⟺ `workerAlive` (rien d'autre — §2.1) |
| `WorkerReadinessCheck` | `@Readiness`, `@ApplicationScoped`, `implements HealthCheck` | UP ⟺ conditions complètes §2.1 (avec le garde `capacity==0`/`charLimit==0` §2.3) |

### 4.2 Modifications (proposées, NON appliquées par moi)

| Fichier | Modification |
|---|---|
| `DynamicBatchingEngine.java` | (a) champ `long enqueuedNanos` ajouté au record `Pending` (l. 53–57) ; (b) constructeur surchargé prenant `BatchingMetrics` (l'ancien constructeur délègue avec `NOOP` — **les 7 tests existants compilent sans changement**) ; (c) `embedBatch()` : `metrics.requestWait(...)` autour de `future.get(...)` (l. 100), rejets l. 94–97 → `metrics.overloaded("char-limit"|"queue-full"|"not-running")`, l. 103 → `"timeout"`, l. 106 → `"interrupted"` ; (d) `runLoop()` : `metrics.workerAlive(true)` au premier tour, `queueWait` enregistré à chaque poll (l. 142, 153, 173 : `now - enqueuedNanos`), l. 194 → `metrics.overloaded("worker-error")`, l. 205 → `metrics.overloaded("shutdown")`, `metrics.workerAlive(false)` en sortie de boucle ; (e) `execute()` : `metrics.batch(...)` + `metrics.heartbeat()` dans un `finally` (l. 224), compteurs `texts`/`tokens`, jauge `batch_size_current` (aller-retour avant/après `delegate.embedBatch`) ; (f) implémenter `EngineHealthSnapshot` (lectures pures des champs existants + `lastBatchEndNanos` initialisé au démarrage) ; (g) `close()` : ne PAS dupliquer — `workerAlive(false)` posé par la sortie de boucle |
| `DelegatingEmbeddingEngine.java` | (a) `@Inject JingMetrics` ; (b) passer `metrics` au constructeur du `DynamicBatchingEngine` (l. 154–157) ; (c) après construction : `metrics.bind(snapshot, batchingQueueSize, batchingQueueCharLimit)` ; (d) nouvelle méthode publique `EngineHealthSnapshot health()` — délègue si `delegate instanceof EngineHealthSnapshot`, sinon snapshot « sans file » (depth 0, capacity 0, chars 0, charLimit 0, workerAlive=true, age 0) — **c'est le chemin hash/batching-off, et c'est lui qui exige le garde §2.3** ; (e) validation des nouveaux seuils dans `init()` |
| `EmbeddingsResource.java` | `healthz()` (l. 106–111) remplacée par le corps JSON §2.2, via `@Inject DelegatingEmbeddingEngine` + `@ConfigProperty` des seuils ; `@Produces(MediaType.APPLICATION_JSON)` ; statut 200/503 via `Response`. (Le chemin `@RunOnVirtualThread` ne s'applique pas aux GET simples.) |
| `application.properties` | bloc §3.2 |
| `pom.xml` | dépendances §3.1 |

**Tag policy :** un seul tag commun `engine` (2 valeurs). Le nom de modèle complet (« gpahal/bge-m3-onnx-int8/model_quantized.onnx ») reste dans `/v1/models` et `/v1/health` — le mettre en label Prometheus (avec un `/` dedans) n'apporte rien au dashboard et complique les alertes. Divergence assumée avec le « {model, engine} » d'audit-flotte, justifiée ici.

---

## 5. Catalogue exact des métriques (nom Prometheus, type, unité, tags, coût)

Préfixe commun `jingembed_`. Convention : points → underscores ; unités SI (bytes, seconds) dans le nom. Tags : `engine` partout ; `reason`/`outcome` où indiqué.

### 5.1 Jauges

| Nom Prometheus | Valeur | Coût |
|---|---|---|
| `jingembed_queue_depth` | `queue.size()` (requêtes en file) | lecture atomique, ~0 |
| `jingembed_queue_capacity` | config `batching.queue-size` | 0 (constante) |
| `jingembed_queue_chars` | `queuedChars.get()` | lecture atomique, ~0 |
| `jingembed_queue_char_limit` | config `batching.queue-char-limit` | 0 (constante) |
| `jingembed_worker_alive` | 1/0 (posée au début/sortie de `runLoop`) | 0 (écriture volatile) |
| `jingembed_worker_heartbeat_age_seconds` | `(now − lastBatchEndNanos)/10⁹` | 1 `nanoTime` (37 ns) par scrape |
| `jingembed_batch_size_current` | textes dans l'inférence en cours (aller-retour autour de `delegate.embedBatch`) | 0 (variable) |
| `jingembed_memory_committed_bytes` | MXBean (Windows = Private Bytes, **vérifié**) | **340 ns**/lecture, par scrape |
| `jingembed_memory_rss_bytes` | Linux : `/proc/self/status` VmRSS par scrape ; Windows : cache du sampler de fond (60 s) | Linux ~µs ; Windows 0 au scrape |
| `jingembed_start_time_epoch_seconds` | heure de démarrage (uptime = `time() − start_time`) | 0 |

Binder JVM (activé par D2) : `jvm_memory_used_bytes{area=heap|nonheap}`, `jvm_buffer_memory_used_bytes{id=direct|mapped}`, `jvm_gc_*`, `jvm_threads_*`, **`process_uptime_seconds`** (l'exigence « uptime » — pas de doublon custom).

### 5.2 Compteurs

| Nom Prometheus | Incrémenté où | Tags |
|---|---|---|
| `jingembed_overloaded_total` | tous les rejets 503 générés par le worker : admission (`char-limit`, `queue-full`, `not-running`), timeout (`timeout`), interruption (`interrupted`), erreur d'inférence propagée (`worker-error`), arrêt (`shutdown`) | `reason` (7 valeurs, cardinalité bornée) |
| `jingembed_texts_total` | `execute()` : `allTexts.size()` | — |
| `jingembed_tokens_total` | `execute()` : somme des `tokenCounts()` (vrai nombre consommé par le modèle — couvre REST ET MCP, les deux passent par le moteur) | — |
| `jingembed_batches_total` | `execute()` : tentatives de lots | `outcome={ok,error}` |

`http_server_requests_seconds_count{status="503",…}` (binder HTTP) couvre le **total** des 503 côté client — ne pas recréer de compteur 503 générique. `jingembed_overloaded_total` en est la ventilation par cause, c'est son utilité.

### 5.3 Timers / distribution

| Nom Prometheus | Mesure | Coût par événement |
|---|---|---|
| `jingembed_queue_wait_seconds` | attente réelle en file : `poll() − enqueuedNanos` | ~2×37 ns + enregistrement lock-free (~200 ns) |
| `jingembed_request_wait_seconds` | `future.get()` complet (file + inférence, hors HTTP) — la jauge demandée par audit-flotte (« depuis waitNanos ») | ~400 ns |
| `jingembed_inference_duration_seconds` | `delegate.embedBatch` (le coût ORN pur par lot) | ~200 ns |
| `jingembed_batch_size` (DistributionSummary) | taille des lots exécutés | ~200 ns |

+ `http_server_requests_seconds` (binder) = latence de bout en bout ; + `mcp.server.*` (extension MCP activée par config, incl. `mcp.server.connections.active` — le garde-fou de fuite de sessions par instance, R4 d'audit-flotte).

**Coût total par requête :** ~1 µs (2 timers + 2 lectures) sur un chemin de 100 ms à 12 s → **< 0,001 %**. Par lot : ~1–2 µs. Vérifié au niveau des primitives mesurées (JSON) : `AtomicLong` 17 ns, `nanoTime` 37 ns.

---

## 6. La jauge RSS — le point dur (évaluation terrain, pas d'opinion)

### 6.1 Le problème

ORT gère sa mémoire native hors JVM (arènes malloc, tenseurs) : **invisible** de Micrometer/JMX (`MemoryMXBean` ne voit que le tas ; `jvm_buffer_memory_used_bytes` ne voit que les buffers directs Java). Or le RSS par instance est LA jauge de dimensionnement de flotte (audit-flotte §4.2, §6.2.5) et le `commit` est LA jauge d'alarme pagefile (pire cas mesuré 4,4 Go de commit, 2026-12-07).

### 6.2 Ce que j'ai mesuré aujourd'hui (Windows 11 fr-FR — tout est dans le JSON brut)

1. **Le MXBean `getCommittedVirtualMemorySize()` = Private Bytes = commit** — preuve : sonde JVM (PID 12964) avec 512 MiB de buffers directs touchés → delta commit **513,8 MiB** ; en parallèle `Get-Process` : `PrivateMemorySize64 = 915 378 176 B` vs MXBean `914 612 224 B` (écart **0,08 %**) ; compteur « Octets privés » identique. Le Working Set (RSS), lui, était à 658 Mo (**~30 % plus bas**). → **le MXBean suit la croissance native**, à 340 ns/appel, zéro dépendance. C'est la jauge d'alarme idéale.
2. **Windows localisé brise typeperf** : `typeperf -q "Process(*)"` → « L'objet spécifié n'a pas été trouvé » (nom anglais inexistant en fr-FR). Le vrai nom est `\Processus(<instance>)\Plage de travail - Privée` — et la traduction intuitive « Jeu de travail - Privé » **n'existe pas** (échec mesuré). Les noms varient par locale ET par version de Windows → **chemins codés en dur = jauge cassée par construction**. `Get-Process` (cmdlet) est immunisé : il n'utilise pas de chemins de compteurs.
3. **Coûts** (indisposables à chaque scrape Prometheus 15 s) : typeperf **1 875 ms**/appel, Get-Counter **1 023 ms**/appel, spawn `powershell.exe Get-Process` **895 ms**/appel (spawn `cmd.exe` seul : 48 ms — le coût est le démarrage de PowerShell, pas la lecture). → **fil de fond espacé obligatoire**, valeur mise en cache ; la jauge au scrape lit un volatile (coût ~0).

### 6.3 Tableau des options (fiabilité, coût, dépendance)

| Option | RSS exact ? | Coût mesuré | Dépendance | Verdict |
|---|---|---|---|---|
| MXBean `committed` | non (commit, pas WS) | **340 ns** | 0 (JDK) | ✅ **garde-fou commit**, toujours actif |
| `/proc/self/status` VmRSS (Linux) | oui | ~µs (lecture kernel — à re-mesurer sur Linux en E5) | 0 | ✅ **RSS Linux**, à chaque scrape |
| `powershell.exe Get-Process` (Windows, fil de fond 60 s) | oui (`WorkingSet64`) | **895 ms**/60 s = 1,5 % de mur d'un cœur, CPU réel faible (init) | binaire OS garanti | ✅ **RSS Windows phase 1** (recommandé) |
| `typeperf` (Windows, fil de fond) | oui | 1 875 ms/60 s | binaire OS garanti | ❌ phase 1 : **noms localisés** (piège mesuré), 2× plus lent |
| FFM (`GetProcessMemoryInfo` via `java.lang.foreign`) | oui | ~µs (non mesuré — estimé) | 0 mais **exige `maven.compiler.release=25`** + `--enable-native-access` (jpackage/CI) | ⭐ **phase 2 « excellence »** (après jour J), risques : surface native ajoutée (projet sécurité), flag JVM, à mesurer |
| JNA | oui | ~µs | **~2 Mo + lib native** (dépendance lourde, exclue par la consigne) | ❌ |

### 6.4 Décision (2 phases)

- **Phase 1 (avant jour J, à coder maintenant) :** `jingembed_memory_committed_bytes` = MXBean (cross-platform, 340 ns) + `jingembed_memory_rss_bytes` = Linux `/proc` (par scrape) / Windows sampler de fond `Get-Process` (60 s, défaut configurable `jingembed.metrics.rss-refresh-seconds`). Échec du sampler → métrique RSS **absente** (jamais de valeur poubelle) + log une fois par changement d'état. C'est zéro-dépendance, ça couvre les deux besoins (alarme commit + dimensionnement RSS), et c'est robuste à la localisation.
- **Phase 2 (après le lancement) :** remplacement du sampler Windows par FFM — RSS pur-JVM ~µs, sans spawn. Condition d'entrée : mesure comparative + décision explicite (la surface native est un vrai sujet pour un projet qui se veut durci — ne pas l'ajouter la veille du jour J).
- **Fallback documenté** pour les deux phases : RSS absent (ex. runner CI contraint) → les dashboards utilisent `committed` seul ; jamais de faux 0.

---

## 7. Exposition et sécurité

### 7.1 `/q/metrics` sous jeton

`MetricsTokenFilter` (`@RouteFilter(900)`, patron `McpTokenFilter` §1.4) : en `allow-remote=true` avec jeton, `/q/metrics*` exige `Authorization: Bearer` (comparaison temps constant via `TokenCheck`), 401 JSON sinon ; **no-op en loopback par défaut** (cohérent avec le modèle existant : santé exemptée partout, `/v1/health*` et `/q/health*` restent ouvertes — ce sont des sondes).

Prometheus scrape avec jeton (à documenter dans README) :
```yaml
scrape_configs:
  - job_name: jing-embed
    metrics_path: /q/metrics
    authorization: { credentials: A-REMPLACER }
    static_configs: [ { targets: ["127.0.0.1:8848"] } ]
```

### 7.2 nginx (palier 1)

- `stub_status` sur le LB (zone + `location /nginx_status` + `allow 127.0.0.1; deny all;`) — plan de charge ET distinction 503 rate-limit vs serveur (déclencheurs STRATEGIE §6, enfin observables). La santé **par instance** reste en port direct (audit-flotte §1.5 : un LB n'en voit qu'une).
- Rappels d'audit-flotte à intégrer au même moment : `proxy_buffering off` + `proxy_read_timeout 3600s` sur `/mcp` (SSE), jamais `hash $http_mcp_session_id`.

### 7.3 Format du scrape (extrait réel attendu — texte Prometheus 0.0.4)

```
# HELP jingembed_queue_depth Requests currently waiting in the batching queue
# TYPE jingembed_queue_depth gauge
jingembed_queue_depth{engine="onnx"} 3.0
# HELP jingembed_overloaded_total Rejections generating an HTTP 503, by cause
# TYPE jingembed_overloaded_total counter
jingembed_overloaded_total{engine="onnx",reason="char-limit"} 12.0
jingembed_overloaded_total{engine="onnx",reason="queue-full"} 0.0
# HELP jingembed_memory_rss_bytes Resident set size of the process (Linux: /proc/self/status; Windows: 60s background sample)
# TYPE jingembed_memory_rss_bytes gauge
jingembed_memory_rss_bytes{engine="onnx"} 1.33E9
# HELP jingembed_inference_duration_seconds ONNX inference duration per batch
# TYPE jingembed_inference_duration_seconds summary
jingembed_inference_duration_seconds_count{engine="onnx"} 482.0
jingembed_inference_duration_seconds_sum{engine="onnx"} 91.4
```
(Le `# HELP` de chaque mètre est à fournir au moment de l'enregistrement — je les ai écrits pour les 12 mètres custom dans le catalogue §5 ; le lead n'a qu'à les recopier.)

---

## 8. Budget de coût : exigence < 3 %, chiffres et porte de validation

### 8.1 Coût attendu (chiffré sur mesures du jour, pas sur promesses)

| Poste | Coût mesuré/estimé |
|---|---|
| Par requête (2 timers, lectures atomiques) | **< 1 µs** (primitives : nanoTime 37 ns, AtomicLong 17 ns) — sur un chemin ≥ 100 ms : < 0,001 % |
| Par lot (timer + summary + heartbeat + 2 compteurs) | ~1–2 µs sur des lots de 10–100 ms : < 0,02 % |
| Jauge commit au scrape | 340 ns × 1 lecture / 15 s |
| RSS Linux au scrape | lecture `/proc/self/status` ~5–20 µs / 15 s (à re-mesurer Linux) |
| RSS Windows (fil de fond) | spawn 895 ms / 60 s = 1,5 % de mur d'un cœur, CPU réel faible — risque principal : **perturbation de la queue de latence** si le spawn tombe pendant une inférence (~1 lot/min concerné) |
| Binder JVM + HTTP | coût Micrometer standard (histogrammes sur chemins chauds) — c'est la principale inconnue, d'où la porte |

**Total attendu : < 0,5 %** hors porte ; la seule ligne à surveiller réellement est le binder HTTP (interception de chaque requête) et le sampler Windows.

### 8.2 Porte de validation D2-E5 (obligatoire avant toute publication de chiffres)

1. **Avant instrumentation :** 3 runs `node scripts/bench.js --open-loop --rate 9 --warmup 50 --requests 512 --json` (mêmes commande/machine) → médiane débit + p99.
2. **Après instrumentation :** mêmes 3 runs, **avec** un scrape `/q/metrics` toutes les 15 s pendant chaque run + sampler Windows actif (60 s).
3. **Critère : écart < 3 % sur le débit médian ET sur p99**, sinon désactiver au cas par cas (d'abord le sampler Windows → 120 s, puis le binder HTTP) et re-mesurer. Chiffres datés dans README.
4. Test de non-interférence du sampler : run de 10 min à taux constant, regarder si le p99 présente un pic périodique à 60 s (corrélation avec le log du sampler).

---

## 9. Plan de test

### 9.1 Unitaires (surefire, sans modèle — moteur hash/enregistreur existant)

| # | Test | Vérifie |
|---|---|---|
| T1 | `JingMetricsTest` (SimpleMeterRegistry) | noms/types/tags exacts du §5 ; `overloaded(reason)` incrémente le bon tag ; `workerAlive(true/false)` pose 1/0 ; bind() enregistre les jauges avec les suppliers |
| T2 | `DynamicBatchingEngineTest` (extensions) | `queue-full`/`char-limit`/`timeout` comptés avec le bon `reason` (réutiliser les scénarios existants l. 133–147 et l. 205–221) ; `workerAlive` 1→0 après `close()` ; `queueDepth`/`queuedChars` de la snapshot reflètent la file réelle ; `heartbeat` rafraîchi après chaque lot (gate du RecordingEngine pour contrôler le timing) |
| T3 | `HealthSnapshotTest` | snapshot « sans file » du hash : `queueCapacity==0`, `workerAlive=true` |
| T4 | `LinuxRssProbeTest` | parse de VmRSS sur un extrait réel de `/proc/self/status` (fixture) + cas malformé → vide |
| T5 | `WindowsRssProbeTest` | injection d'un faux lanceur de processus : valeur parsée, échec → cache invalidé + log unique ; `@PreDestroy` arrête le thread |
| T6 | `HealthChecksMappingTest` | table exhaustive des états (alive×queue×chars×age, y compris **capacity==0** — le piège §2.3) → UP/DOWN attendus |
| T7 | `TokenCheckTest` | comparaison temps constant, préfixe Bearer, header absent |

### 9.2 Intégration (QuarkusTest, engine=hash déjà forcé par `src/test/resources`)

| # | Test | Vérifie |
|---|---|---|
| T8 | `MetricsQuarkusTest.metricsShape` | `GET /q/metrics` 200 ; corps contient `jingembed_queue_depth`, `jingembed_worker_alive`, `jingembed_overloaded_total{engine="hash",reason=…}`, `process_uptime_seconds`, `jvm_memory_used_bytes`, `http_server_requests_seconds_count{uri="/v1/embeddings"}` après une requête |
| T9 | `healthzEnrichie` | `/v1/healthz` 200, corps JSON avec les 8 champs §2.2, `queueCapacity=0` (hash) **et status ok** — c'est le test du piège §2.3 |
| T10 | `smallryeHealth` | `/q/health/live` et `/q/health/ready` 200 + `{"status":"UP"}` |
| T11 | `overloadedCounterDeterministe` | profil test avec `jingembed.batching.queue-char-limit=10` → un texte de 100 chars → 503 certain ; `/q/metrics` montre `reason="char-limit"` = 1 (scénario déterministe, pas de course) |
| T12 | `metricsSousJeton` (profil allow-remote, comme `ApiTokenTest.Profile`) | `/q/metrics` sans jeton → 401 ; avec jeton → 200 ; `/q/health/live` reste 200 sans jeton |
| T13 | `ApiTokenTest` + `EmbeddingsResourceTest` **mis à jour** | `healthz` attend désormais le JSON (et non `"ok"` — l. 144–147) ; `santeExemptee` inchangé + assertion `/q/health/live` exempté |

### 9.3 Chaos & non-régression (manuel, protocole `.bench-lock`)

| # | Test | Vérifie |
|---|---|---|
| T14 | **Worker coincé** (le mode de panne restant, §1.3) : RecordingEngine avec gate fermé + flood → liveness reste UP, **readiness passe DOWN** (file ≥ 90 % ET/OU stall), healthz 503 « degraded » avec `workerAlive:true` — prouve la séparation liveness/readiness et l'utilité du heartbeat |
| T15 | Sampler Windows actif pendant un bench 10 min → pas de pic périodique de p99 à 60 s (§8.2.4) |
| T16 | Porte D2-E5 complète (§8.2) → écart < 3 % |

### 9.4 CI

- Tous les tests 9.1–9.2 tournent dans surefire (job existant) — **aucun nouveau job requis**.
- Job `nginx-e2e` existant : ajouter l'assertion `stub_status` 200 + exempté du rate-limit (avec E2, lead).
- Pas de test du sampler Windows en CI Linux (T5 couvre la logique par injection).

---

## 10. Impacts documentation (proposés, NON appliqués — règle du passe)

- `README.md` : ligne 72 (table Configuration) → + `jingembed.health.queue-fraction`, `jingembed.health.stall-seconds`, `jingembed.metrics.rss-refresh-seconds` ; lignes 227–228 (section endpoints) → healthz JSON + `/q/metrics` + `/q/health/live|ready` ; exemple curl l. 201 → montrer la réponse JSON ; note ligne 316 (« health endpoints exempt ») reste vraie mais à préciser « `/q/metrics` exige le jeton, la santé non ».
- `docs/guide/partie-10` (et 12 si mention) : paliers observables (déclencheurs STRATEGIE §6), les 3 portes de santé, la jauge RSS/commit comme base du re-dimensionnement E7.
- `docs/STRATEGIE.md` §6 : remplacer « inobservables » par le mapping jauge→déclencheur de palier.
- README_ZH : mêmes ajouts en chinois (mandarin), cohérent avec la stratégie Chine-first.

---

## 11. Risques & questions ouvertes (franc)

- **R1 — Défauts Quarkus non vérifiés par exécution :** je n'ai pas construit avec les 3 extensions (spec seulement). Le premier build tranchera (`binder.jvm`/`binder.http-server` par défaut, chemin `/q/metrics`, format de `jingembed_batch_size` summary) — le test T8 est la preuve, pas la doc. **Ne pas fusionner sans build + tests verts.**
- **R2 — Binder HTTP :** c'est la seule ligne du budget qui peut réellement dépasser ; si la porte D2-E5 échoue de > 3 %, premier coupable à désactiver (`quarkus.micrometer.binder.http-server.enabled=false`) — on perd `http_server_requests_seconds` mais on garde tout le custom.
- **R3 — Sampler Windows :** 895 ms de spawn toutes les 60 s. Mesuré sous sandbox DSH (le vrai coût hors sandbox peut différer ±). La valeur RSS est donc échantillonnée, pas continue — à documenter (HELP le dit). Phase 2 FFM élimine le risque.
- **R4 — `getCommittedVirtualMemorySize()` sur Linux :** sémantique différente (VMSize/RSS selon implémentation OpenJDK) — **non mesuré ici** (machine Windows) ; le RSS Linux vient de `/proc` (fiable), le commit Linux reste indicatif jusqu'à la vérification E5.
- **R5 — ORT natif :** preuve directe du suivi de commit faite sur buffers directs (mécanisme OS identique pour malloc) — confirmation finale sur serveur réel sous charge (E5 : allocation + lecture de jauge pendant bench).
- **R6 — Changement de contrat `/v1/healthz` :** le corps passe de `ok` à JSON. Pré-lancement, écosystème interne : acceptable ; tout consommateur externe éventuel doit être prévenu dans le changelog du jour J (et `curl` du README mis à jour).
- **R7 — Deux `@RouteFilter(900)` :** `McpTokenFilter` et `MetricsTokenFilter` à la même priorité sur des chemins disjoints — comportement attendu déterministe ; si l'ordre s'avérait indéfini, fusionner les deux dans UN filtre `TokenRouteFilter` couvrant `/mcp` ET `/q/metrics` (le refactor `TokenCheck` le prépare).
- **Q1 — Qui scrape en palier 1 ?** Aucun Prometheus n'est déployé ; la valeur immédiate = curl manuel + healthz enrichie + nginx stub_status. Le déploiement Prometheus (ou VictoriaMetrics, léger) est un livrable palier 1 à décider avec Thomas — sinon l'instrumentation dort.
- **Q2 — `jingembed.health.queue-fraction=0.9` :** seuil arbitraire raisonnable ; le recalibrer après E3a (courbe latence/charge) si besoin — le rendre configurable est déjà prévu, ne pas le changer avant d'avoir des données.

---

## Annexe A — Commandes exactes exécutées (reproductibilité)

Toutes exécutées via pwsh (DSH sandbox, workspace `C:\Users\thoma\Projets\DeepSeekHarness\AppliDeFolie`), 2026-12-08 12:38–12:42 +01:00, **avant** le démarrage de l'instance concurrente PID 19844 (12:43:15) :

1. `typeperf -q "Process(*)"` → échec localisation (JSON §counter_localization).
2. `(Get-Counter -ListSet Processus).PathsWithInstances` → 28 chemins localisés listés.
3. `Get-Counter "\Processus(powershell)\Plage de travail - Privée"` → 18 497 536 B (validité du nom exact).
4. Coûts : `Measure-Command` sur typeperf (×3), Get-Counter (×10), spawn `powershell.exe -NoProfile -NonInteractive -Command "(Get-Process -Id …).WorkingSet64"` (×5), spawn `cmd.exe /c echo ok` (×5) → JSON §sampling_costs.
5. Sonde JVM : `Start-Process java -ArgumentList '-Xmx256m','-XX:MaxDirectMemorySize=1g','docs\passe-jour-2026-12-08\data\probe-memory.java'` + échantillons `Get-Process`/`Get-Counter` pendant l'exécution → JSON §probe_run_2_ok. (Premier essai sans `MaxDirectMemorySize` → OOM direct 256 MiB, JSON §probe_run_1_oom.)
6. Vérification finale : aucun java laissé par moi (try/finally Stop-Process ; la sonde sort seule avec `DONE`).

## Annexe B — Artefacts

- `docs/passe-jour-2026-12-08/agent-27-spec-metriques.md` — ce document.
- `docs/passe-jour-2026-12-08/data/agent-27-rss-windows.json` — mesures consolidées.
- `docs/passe-jour-2026-12-08/data/probe-memory.java` / `probe-memory-out.txt` / `probe-memory-err.txt` — sonde et sorties brutes.
