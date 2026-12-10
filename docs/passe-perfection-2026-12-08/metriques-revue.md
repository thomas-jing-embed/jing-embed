# Revue métriques & santé — passe perfection 2026-12-08 (agent « metriques-revue »)

> **Rôle :** re-vérifier la spec agent-27 (`docs/passe-jour-2026-12-08/agent-27-spec-metriques.md`) contre le HEAD réel, et produire le paquet d'implémentation le plus précis possible pour le lead (qui applique juste après).
> **Méthode :** lecture statique uniquement (read/grep + pwsh léger pour compter/lister). Aucun serveur, aucun build Maven, `.bench-lock` intouché, aucun fichier hors `docs/passe-perfection-2026-12-08/` écrit, aucun code source modifié. Chaque numéro de ligne ci-dessous a été relu aujourd'hui (2026-12-08, ~23:50, HEAD = `da17fa5`, branche `main` ; arbre source = identique à `historique-prive`).
> **Précis de ce qui est VRAIMENT important :** la spec est globalement exacte (≈95 % des références OK) ; **trois corrections majeures** : (1) le `MetricsTokenFilter` ne doit PAS coder `/q/metrics` en dur (piège P2 du rescan, §M1.2) ; (2) le test T11 de la spec est **infaisable tel quel** avec le moteur hash (§M2.5) ; (3) découverte collatérale : **le bump Netty 4.1.142 du pom est INOPÉRANT** — le build de 22:41 embarque toujours Netty 4.1.139 (P1 toujours ouvert, §M1.3).

---

## 0. Synthèse des verdicts (pour le lead pressé)

| # | Verdict | Détail |
|---|---|---|
| M1 | ✅ Spec vérifiée ligne à ligne — 2 références périmées (McpTokenFilter refondu après la rédaction ; ±1 ligne dans DelegatingEmbeddingEngine) | §M1.1 |
| M1-bis | 🔴 **Netty 4.1.142 inopérant** : `<netty.version>` ne surcharge rien (BOM = versions littérales), le quarkus-app construit à 22:41 (après le commit du « fix ») embarque 14 jars netty **4.1.139.Final** | §M1.3 |
| M2 | ✅ Paquet d'implémentation complet : 13 classes + 7 fichiers modifiés, code exact prêt à coller, catalogue des 18 mètres avec HELP | §M2 |
| M2-bis | ⚠️ **Décision à prendre** : wrapper le moteur hash dans `DynamicBatchingEngine` (recommandé) ou non — T11 dépend de ce choix | §M2.5 |
| M3 | ✅ `/v1/ready` spécifié : même corps ET mêmes conditions que healthz enrichie (200/503), exempté du jeton, code exact | §M3 |
| M4 | ✅ BOM local vérifié (micrometer 1.17.1, smallrye-health 4.3.0, les 3 extensions 3.40.1.2) ; noms de config confirmés (BOM + doc générée 3.34/3.40 + extraction du quarkus-config-model.json MCP 2.1.0) ; jars micrometer 1.17.1 **absents** du repo local → liste des binders donnée en version voisine 1.16.5, preuve exécutable = T8 | §M4 |
| M5 | ✅ 12 risques résiduels, chacun avec le test qui tranche (T5-T16) + 3 risques nouveaux découverts (interface de management, NaN du sampler, fenêtre de démarrage workerAlive) | §M5 |

---

## M1. Vérification ligne à ligne de la spec agent-27 contre le HEAD réel

### M1.1 Table des références « fichier l. N » (toutes relues aujourd'hui)

| Réf. spec (agent-27) | Fichier | Numéro ACTUEL (HEAD `da17fa5`) | Verdict |
|---|---|---|---|
| §1.1 « pom.xml (l. 58–100) aucune dépendance micrometer » | pom.xml | l. 61–103 (bloc `<dependencies>`), aucune micrometer ✅ | OK, dérive +3 (propriété netty l. 35–37 ajoutée par 4a46b14) |
| §1.1 « /v1/health (l. 96–104) » | EmbeddingsResource.java | l. 96–104 | ✅ exact |
| §1.1 « /v1/healthz (l. 106–111) renvoie `"ok"` » | EmbeddingsResource.java | l. 106–111 | ✅ exact |
| §1.1 « MicrometerMcpMetrics inactive, metrics.enabled=false » | quarkus-mcp-server-core 2.1.0 | classe `MicrometerMcpMetrics` présente dans le jar ; `quarkus.mcp.server.metrics.enabled` défaut `false` (quarkus-config-model.json, cf. §M4) | ✅ confirmé |
| §1.2 « queue (l. 46) » | DynamicBatchingEngine.java | l. 46 | ✅ exact |
| §1.2 « queuedChars (l. 48) » | DynamicBatchingEngine.java | l. 48 | ✅ exact |
| §1.2 « queueCharLimit (l. 47) » | DynamicBatchingEngine.java | l. 47 | ✅ exact |
| §1.2 « worker (l. 49), running (l. 50) » | DynamicBatchingEngine.java | l. 49, l. 50 | ✅ exact |
| §1.2 « runLoop (l. 126–186), execute (l. 210–244) » | DynamicBatchingEngine.java | runLoop l. 125–208, execute l. 210–244 | ✅ (bornes un peu larges dans la spec, sans conséquence) |
| §1.2 « 503 : l. 97, 103, 106 + l. 194 + l. 205 » | DynamicBatchingEngine.java | l. 97 (admission), l. 103 (timeout), l. 106 (interrupted), l. 194 (worker-error), l. 205 (shutdown) | ✅ exact |
| §1.3 « runLoop (l. 125–208) » | DynamicBatchingEngine.java | l. 125–208 | ✅ exact |
| §1.3 « spillover (l. 129–130, 144, 181) » | DynamicBatchingEngine.java | déclaration l. 130 (commentaire l. 129), `spillover.add` l. 144 et l. 181 | ✅ exact |
| §1.3 « catch (Throwable) (l. 189–197) » | DynamicBatchingEngine.java | l. 189–197 | ✅ exact |
| §1.3 « close() (l. 248–267) » | DynamicBatchingEngine.java | l. 248–267 | ✅ exact |
| §1.3 « @PreDestroy dans DelegatingEmbeddingEngine (l. 168–178) » | DelegatingEmbeddingEngine.java | **l. 169–179** | ⚠️ dérive +1 (l. 139 `requireSafeRevision` ajoutée par 4a46b14) |
| §1.4 « ApiTokenFilter exempte (l. 32) » | ApiTokenFilter.java | l. 32 (`HEALTH_PATHS`) | ✅ exact |
| §1.4 « McpTokenFilter (@RouteFilter(900), l. 32–33) » | McpTokenFilter.java | **l. 42** (`@RouteFilter(900)`), filtre l. 43–60, `isMcpPath` l. 34–37 | ⚠️ **périmé** : filtre refondu à 21:01 (4a46b14, fix P2 du rescan §6.3 — root-path injecté). La spec le lisait en version codée en dur `/mcp`. |
| §1.4 « StartupChecks impose le jeton dès allow-remote=true » | StartupChecks.java | l. 43–47 (+ message TLS ajouté l. 48–50) | ✅ exact |
| §1.4 « src/test/resources/application.properties force engine=hash » | src/test/resources/application.properties | l. 2 | ✅ exact |
| §2.4 « validations dans init() (l. 97–128) » | DelegatingEmbeddingEngine.java | validations l. 98–139 (bloc numérique l. 98–128 + garde-fous sécurité l. 129–139) | ⚠️ dérive +1, étendue |
| §4.2(a) « record Pending (l. 53–57) » | DynamicBatchingEngine.java | l. 53–57 | ✅ exact |
| §4.2(c) « future.get (l. 100), rejets l. 94–97, l. 103, l. 106 » | DynamicBatchingEngine.java | l. 100, l. 94–98, l. 103, l. 106 | ✅ exact |
| §4.2(d) « polls l. 142, 153, 173 ; l. 194 ; l. 205 » | DynamicBatchingEngine.java | l. 142, l. 153, l. 173 ; l. 194 ; l. 205 | ✅ exact |
| §4.2(e) « delegate.embedBatch (l. 224) » | DynamicBatchingEngine.java | l. 224 (⚠️ il n'y a PAS de `finally` existant dans `execute()` — la spec proposait d'y mettre heartbeat « dans un finally » ; voir code exact §M2.3.1 qui l'implémente sur les deux chemins de sortie) | ✅ ancrage exact |
| §4.2(g) « close() l. 248–267 » | DynamicBatchingEngine.java | l. 248–267 | ✅ exact |
| §4.2 « constructeur DynamicBatchingEngine (l. 154–157) » | DelegatingEmbeddingEngine.java | **l. 155–158** | ⚠️ dérive +1 |
| §4.2 « healthz (l. 106–111) » | EmbeddingsResource.java | l. 106–111 | ✅ exact |
| §3.1 « BOM l. 4784/4804/5940 ; micrometer-core l. 1834–1836 » | .m2repo/io/quarkus/platform/quarkus-bom/3.40.1.2/quarkus-bom-3.40.1.2.pom | l. 4784, l. 4804, l. 5940, l. 1834–1836 | ✅ exact (versions §M4) |
| §9 T2 « DBEtest l. 133–147 et l. 205–221 » | src/test/java/io/jingembed/embedding/DynamicBatchingEngineTest.java | l. 132–147 (`queueOverflowRejectsFast`, méthode à 133) ; l. 204–221 (`charLimitRejetteLesTextesTropLongs`, méthode à 205) | ✅ (±1 sur l'attache) |
| §9 T13 « EmbeddingsResourceTest l. 144–147 » | src/test/java/io/jingembed/EmbeddingsResourceTest.java | l. 143–147 (test `healthz`, méthode à 144) | ✅ |
| §9 T12 « ApiTokenTest.Profile » | src/test/java/io/jingembed/ApiTokenTest.java | l. 22–29 | ✅ |

### M1.2 Ce qui a changé depuis la rédaction de la spec (12:38–12:42 → HEAD 23:42)

| Commit | Heure | Impact sur la spec |
|---|---|---|
| `4a46b14` fix rescan sécurité | 21:01 | **McpTokenFilter refondu** (root-path injecté) → §1.4 périmé (voir ci-dessus). `DelegatingEmbeddingEngine` +1 ligne (`requireSafeRevision`, l. 139) → dérives +1. `StartupChecks` : avertissement TLS (l. 48–50). `pom.xml` : +3 lignes (propriété netty). |
| `07b87cc` / `d9f4e2a` / `d220599` / `da17fa5` | 21:32→23:42 | Docs, CI, warmup ONNX — **aucun fichier Java cité par la spec modifié** (`git diff historique-prive..main` = 0 fichier Java source ; les 2 commits de `main` sont le squash de publication). |
| `adc7ce3` logs EN / `4fd52eb` révisions épinglées | 12:16 | Antérieurs à la spec — sans impact sur ses numéros de ligne. |

**Conséquence n°1 (cohérence sécurité, mission) :** la spec §4.1 propose `MetricsTokenFilter` avec `rc.normalizedPath().startsWith("/q/metrics")` codé en dur. C'est **exactement le piège P2 du rescan §1.4** (perte silencieuse de la protection jeton si le chemin est configuré différemment) — et la correction §6.3 du rescan a été appliquée à McpTokenFilter **après** la rédaction de la spec. Le `MetricsTokenFilter` ci-dessous (§M2.2.10) injecte `quarkus.micrometer.export.prometheus.path` et construit le préfixe dynamiquement, comme le McpTokenFilter actuel. **Ne pas coller la version en dur de la spec.**

### M1.3 Découverte collatérale (hors périmètre métriques, mais bloquante pour la publication) : le bump Netty est inopérant

Preuves statiques (aucune spéculation) :
1. `pom.xml` l. 35–37 : seule trace du « fix » = commentaire + propriété `<netty.version>4.1.142.Final</netty.version>`. Aucune `<dependency>` ni `<dependencyManagement>` netty dans le pom.
2. `.m2repo/.../quarkus-bom-3.40.1.2.pom` : **44 occurrences** de la version littérale `4.1.139.Final` (ex. netty-buffer l. 2004–2006) et **zéro** référence `${netty.version}` dans tout le BOM → la propriété du pom ne surcharge rien (Maven ne résout une propriété que si le BOM l'utilise).
3. `target/quarkus-app/` construit le 2026-12-08 **22:41:09** (donc APRÈS le commit du fix 21:01) : `lib/main/io.netty.netty-buffer-4.1.139.Final.jar` + 13 autres jars netty 4.1.139, et `quarkus-app-dependencies.txt` liste `io.netty:netty-*::jar:4.1.139.Final`.
4. Conclusion : **le P1 du rescan §6.1 (Netty 4.1.142) n'est PAS appliqué dans l'artefact construit.** Correctif pour le lead : importer `io.netty:netty-bom:4.1.142.Final` (scope import) **avant** quarkus-bom dans `<dependencyManagement>`, ou déclarer explicitement les artefacts netty concernés à 4.1.142.Final, puis `mvn dependency:tree -Dincludes=io.netty` pour vérifier. (À faire hors de la passe métriques — signalé ici car la mission M1 demandait de noter le « Netty bump ».)

---

## M2. Paquet d'implémentation (code exact prêt à coller)

### M2.0 Arborescence des fichiers

**À créer (13 classes) :**
```
src/main/java/io/jingembed/embedding/EngineHealthSnapshot.java
src/main/java/io/jingembed/api/TokenCheck.java
src/main/java/io/jingembed/metrics/BatchingMetrics.java
src/main/java/io/jingembed/metrics/HealthEvaluator.java      ← ajout par rapport à la spec (évite 3 copies des conditions)
src/main/java/io/jingembed/metrics/JingMetrics.java
src/main/java/io/jingembed/metrics/ProcessMemoryProbe.java
src/main/java/io/jingembed/metrics/CommittedMemoryProbe.java
src/main/java/io/jingembed/metrics/LinuxRssProbe.java
src/main/java/io/jingembed/metrics/WindowsRssProbe.java
src/main/java/io/jingembed/metrics/MemoryGauges.java
src/main/java/io/jingembed/metrics/MetricsTokenFilter.java
src/main/java/io/jingembed/metrics/WorkerLivenessCheck.java
src/main/java/io/jingembed/metrics/WorkerReadinessCheck.java
```
**À modifier (7 fichiers) :** `DynamicBatchingEngine.java`, `DelegatingEmbeddingEngine.java`, `EmbeddingsResource.java`, `ApiTokenFilter.java`, `McpTokenFilter.java` (refactor TokenCheck, comportement identique), `pom.xml`, `src/main/resources/application.properties`.

**À créer en test (T1–T13) :** `JingMetricsTest`, `HealthSnapshotTest`, `LinuxRssProbeTest`, `WindowsRssProbeTest`, `HealthChecksMappingTest`, `TokenCheckTest`, `MetricsQuarkusTest` (+ profils), extensions `DynamicBatchingEngineTest`/`ApiTokenTest`/`EmbeddingsResourceTest`.

### M2.1 `EngineHealthSnapshot` (package `io.jingembed.embedding`)

```java
package io.jingembed.embedding;

/**
 * Vue lecture seule de la santé du moteur actif — implémentée par DynamicBatchingEngine
 * (source unique de vérité, aucun état dupliqué). NO_QUEUE couvre hash / batching désactivé :
 * capacity==0 rend les conditions « file pleine » inoffensives (piège spec agent-27 §2.3).
 */
public interface EngineHealthSnapshot {

    int queueDepth();
    int queueCapacity();
    long queuedChars();
    long queueCharLimit();
    boolean workerAlive();
    long lastBatchAgeNanos();
    long startedNanos();

    EngineHealthSnapshot NO_QUEUE = new NoQueue();

    final class NoQueue implements EngineHealthSnapshot {
        private final long started = System.nanoTime();

        @Override public int queueDepth() { return 0; }
        @Override public int queueCapacity() { return 0; }
        @Override public long queuedChars() { return 0; }
        @Override public long queueCharLimit() { return 0; }
        @Override public boolean workerAlive() { return true; }
        @Override public long lastBatchAgeNanos() { return 0; }
        @Override public long startedNanos() { return started; }
    }
}
```

### M2.2 `BatchingMetrics` (package `io.jingembed.metrics`)

Écart assumé avec la spec §4.1 : `batch(...)` prend un booléen `ok` (le compteur `jingembed_batches_total{outcome=ok|error}` de la spec §5.2 l'exige — la signature de la spec n'avait pas de paramètre outcome : incohérence interne de la spec, corrigée ici). `workerAlive(...)`/`heartbeat()` sont des **crochets de notification** (no-op dans JingMetrics — les jauges d'état lisent le snapshot).

```java
package io.jingembed.metrics;

/**
 * API d'enregistrement appelée par DynamicBatchingEngine (chemin chaud : coût ~1 µs/requête).
 * NOOP : zéro coût pour les tests unitaires purs et pour tout usage sans instrumentation.
 */
public interface BatchingMetrics {

    void overloaded(String reason);
    void queueWait(long nanos);
    void requestWait(long nanos);
    void batchInFlight(int texts);
    void batch(int texts, int tokens, long inferenceNanos, boolean ok);
    void workerAlive(boolean alive);
    void heartbeat();

    BatchingMetrics NOOP = new BatchingMetrics() {
        @Override public void overloaded(String reason) { }
        @Override public void queueWait(long nanos) { }
        @Override public void requestWait(long nanos) { }
        @Override public void batchInFlight(int texts) { }
        @Override public void batch(int texts, int tokens, long inferenceNanos, boolean ok) { }
        @Override public void workerAlive(boolean alive) { }
        @Override public void heartbeat() { }
    };
}
```

### M2.3 `JingMetrics` (package `io.jingembed.metrics`, `@ApplicationScoped`)

Suivi fidèle de la spec : tag commun `engine` via `registry.config().commonTags(...)` (conséquence assumée et cosmétique : TOUTES les séries du registre — y compris `http_server_requests_seconds` et les binders JVM — portent `engine=…` ; si le lead préfère des tags par mètre, remplacer `commonTags` par `Tags.of("engine", engine)` passé à chaque builder — le reste est identique). **`bind()` doit être appelé exactement UNE fois** (une 2ᵉ pose de commonTags duplique la clé).

```java
package io.jingembed.metrics;

import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicInteger;

import io.jingembed.embedding.EngineHealthSnapshot;
import io.micrometer.core.instrument.Counter;
import io.micrometer.core.instrument.DistributionSummary;
import io.micrometer.core.instrument.Gauge;
import io.micrometer.core.instrument.MeterRegistry;
import io.micrometer.core.instrument.Timer;
import jakarta.enterprise.context.ApplicationScoped;
import jakarta.inject.Inject;

/**
 * Mètres Prometheus custom de Jing-Embed (préfixe jingembed_, unités SI dans le nom).
 * Les jauges d'état du worker lisent TOUJOURS le snapshot injecté par bind() (source unique
 * de vérité) — workerAlive()/heartbeat() sont des crochets no-op, jamais une seconde source.
 */
@ApplicationScoped
public class JingMetrics implements BatchingMetrics {

    private final MeterRegistry registry;
    private final AtomicInteger batchInFlight = new AtomicInteger();
    private final Map<String, Counter> overloadedByReason = new ConcurrentHashMap<>();
    private final Map<String, Counter> batchesByOutcome = new ConcurrentHashMap<>();
    private final Counter texts;
    private final Counter tokens;
    private final Timer queueWait;
    private final Timer requestWait;
    private final Timer inference;
    private final DistributionSummary batchSize;
    private volatile long epochOffsetNanos;

    @Inject
    JingMetrics(MeterRegistry registry) {
        this.registry = registry;
        this.texts = Counter.builder("jingembed_texts_total")
                .description("Texts successfully embedded by the worker (REST and MCP combined)")
                .register(registry);
        this.tokens = Counter.builder("jingembed_tokens_total")
                .description("Tokens actually consumed by the model (REST and MCP combined)")
                .register(registry);
        this.queueWait = Timer.builder("jingembed_queue_wait_seconds")
                .description("Time a request spent in the batching queue before the worker picked it up")
                .register(registry);
        this.requestWait = Timer.builder("jingembed_request_wait_seconds")
                .description("Full engine-side wait per request: queue + inference (HTTP layer excluded)")
                .register(registry);
        this.inference = Timer.builder("jingembed_inference_duration_seconds")
                .description("ONNX inference duration per batch (pure model time)")
                .register(registry);
        this.batchSize = DistributionSummary.builder("jingembed_batch_size")
                .description("Number of texts per executed batch")
                .register(registry);
    }

    /** Appelé UNE fois depuis DelegatingEmbeddingEngine.init(), après construction du moteur. */
    public void bind(EngineHealthSnapshot snapshot, int queueCapacity, long queueCharLimit, String engine) {
        registry.config().commonTags("engine", engine);
        Gauge.builder("jingembed_queue_depth", snapshot, s -> (double) s.queueDepth())
                .description("Requests currently waiting in the batching queue")
                .strongReference(true).register(registry);
        Gauge.builder("jingembed_queue_capacity", () -> (double) queueCapacity)
                .description("Configured batching queue capacity (0 when batching is disabled)")
                .register(registry);
        Gauge.builder("jingembed_queue_chars", snapshot, s -> (double) s.queuedChars())
                .description("Characters currently waiting in the batching queue")
                .strongReference(true).register(registry);
        Gauge.builder("jingembed_queue_char_limit", () -> (double) queueCharLimit)
                .description("Configured queue character budget (0 when batching is disabled)")
                .register(registry);
        Gauge.builder("jingembed_worker_alive", snapshot, s -> s.workerAlive() ? 1.0 : 0.0)
                .description("Whether the batching worker thread is alive (1) or dead (0)")
                .strongReference(true).register(registry);
        Gauge.builder("jingembed_worker_heartbeat_age_seconds", snapshot,
                        s -> s.lastBatchAgeNanos() / 1_000_000_000.0)
                .description("Seconds since the worker finished its last batch (stall detector)")
                .strongReference(true).register(registry);
        Gauge.builder("jingembed_batch_size_current", batchInFlight, AtomicInteger::doubleValue)
                .description("Number of texts in the batch currently being inferred")
                .strongReference(true).register(registry);
        epochOffsetNanos = System.currentTimeMillis() * 1_000_000L - snapshot.startedNanos();
        Gauge.builder("jingembed_start_time_epoch_seconds", snapshot,
                        s -> (s.startedNanos() + epochOffsetNanos) / 1_000_000_000.0)
                .description("Process start time in Unix epoch seconds (uptime = now - this)")
                .strongReference(true).register(registry);
    }

    @Override
    public void overloaded(String reason) {
        overloadedByReason.computeIfAbsent(reason, r -> Counter.builder("jingembed_overloaded_total")
                .description("Rejections generating an HTTP 503, by cause")
                .tag("reason", r).register(registry)).increment();
    }

    @Override
    public void queueWait(long nanos) {
        queueWait.record(nanos, TimeUnit.NANOSECONDS);
    }

    @Override
    public void requestWait(long nanos) {
        requestWait.record(nanos, TimeUnit.NANOSECONDS);
    }

    @Override
    public void batchInFlight(int texts) {
        batchInFlight.set(texts);
    }

    @Override
    public void batch(int texts, int tokens, long inferenceNanos, boolean ok) {
        if (ok) {
            this.texts.increment(texts);
            this.tokens.increment(tokens);
        }
        inference.record(inferenceNanos, TimeUnit.NANOSECONDS);
        batchSize.record(texts);
        batchesByOutcome.computeIfAbsent(ok ? "ok" : "error", o -> Counter.builder("jingembed_batches_total")
                .description("Batch attempts executed by the worker, by outcome")
                .tag("outcome", o).register(registry)).increment();
        batchInFlight.set(0);
    }

    /** Crochets no-op : les jauges workerAlive/heartbeat lisent le snapshot (source unique). */
    @Override
    public void workerAlive(boolean alive) {
    }

    @Override
    public void heartbeat() {
    }
}
```

### M2.4 `HealthEvaluator` (package `io.jingembed.metrics`) — ajout recommandé

Une seule copie des conditions, partagée par `/v1/healthz`, `/v1/ready` et `WorkerReadinessCheck` (sinon 3 implémentations qui dériveront).

```java
package io.jingembed.metrics;

import io.jingembed.embedding.EngineHealthSnapshot;

/** Conditions de readiness partagées (spec agent-27 §2.1, garde capacity==0/charLimit==0 du §2.3 inclus). */
public final class HealthEvaluator {

    private HealthEvaluator() {
    }

    public static boolean queueOk(EngineHealthSnapshot s, double fraction) {
        long capacity = s.queueCapacity();
        return capacity == 0 || s.queueDepth() < fraction * capacity;
    }

    public static boolean charsOk(EngineHealthSnapshot s, double fraction) {
        long limit = s.queueCharLimit();
        return limit == 0 || s.queuedChars() < fraction * limit;
    }

    public static boolean stallOk(EngineHealthSnapshot s, long stallSeconds) {
        return s.queueDepth() == 0 || s.lastBatchAgeNanos() < stallSeconds * 1_000_000_000L;
    }

    public static boolean ready(EngineHealthSnapshot s, double fraction, long stallSeconds) {
        return s.workerAlive() && queueOk(s, fraction) && charsOk(s, fraction) && stallOk(s, stallSeconds);
    }
}
```

### M2.5 `TokenCheck` (package `io.jingembed.api`) — refactor commun des 3 filtres

```java
package io.jingembed.api;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;

/** Comparaison Bearer en temps constant (MessageDigest.isEqual) — partagée par les 3 filtres de jeton. */
public final class TokenCheck {

    private TokenCheck() {
    }

    /** {@code header} = valeur brute de « Authorization » ; préfixe Bearer exigé, temps constant par contenu. */
    public static boolean authorized(String header, String token) {
        return header != null && header.startsWith("Bearer ")
                && MessageDigest.isEqual(
                        header.substring("Bearer ".length()).getBytes(StandardCharsets.UTF_8),
                        token.getBytes(StandardCharsets.UTF_8));
    }
}
```

### M2.6 Sondes mémoire

```java
package io.jingembed.metrics;

import java.util.OptionalLong;

/** Sonde mémoire du processus : commit (bytes) et RSS (vide = indisponible). */
public interface ProcessMemoryProbe {
    long committedBytes();
    OptionalLong rssBytes();
}
```

```java
package io.jingembed.metrics;

import java.lang.management.ManagementFactory;
import java.util.Optional;
import java.util.OptionalLong;

/**
 * Commit via com.sun.management.OperatingSystemMXBean.getCommittedVirtualMemorySize()
 * (Windows = Private Bytes, mesuré 2026-12-08 à 340 ns/appel). Garde instanceof : JVM non-HotSpot
 * → bean absent → la jauge committed n'est PAS enregistrée (jamais de -1 poubelle).
 */
final class CommittedMemoryProbe implements ProcessMemoryProbe {

    private final Optional<com.sun.management.OperatingSystemMXBean> bean;

    CommittedMemoryProbe() {
        var os = ManagementFactory.getOperatingSystemMXBean();
        bean = os instanceof com.sun.management.OperatingSystemMXBean ext ? Optional.of(ext) : Optional.empty();
    }

    boolean available() {
        return bean.isPresent();
    }

    @Override
    public long committedBytes() {
        return bean.map(com.sun.management.OperatingSystemMXBean::getCommittedVirtualMemorySize).orElse(-1L);
    }

    @Override
    public OptionalLong rssBytes() {
        return OptionalLong.empty();
    }
}
```

```java
package io.jingembed.metrics;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.OptionalLong;

/** RSS Linux : lit /proc/self/status à CHAQUE scrape (lecture kernel ~µs) et parse VmRSS (kB → bytes). */
final class LinuxRssProbe implements ProcessMemoryProbe {

    static final Path PROC_STATUS = Path.of("/proc/self/status");

    @Override
    public long committedBytes() {
        return -1;
    }

    @Override
    public OptionalLong rssBytes() {
        try {
            for (String line : Files.readAllLines(PROC_STATUS)) {
                if (line.startsWith("VmRSS:")) {
                    String[] parts = line.trim().split("\\s+");
                    if (parts.length >= 2) {
                        return OptionalLong.of(Long.parseLong(parts[1]) * 1024);
                    }
                }
            }
            return OptionalLong.empty();
        } catch (IOException | NumberFormatException e) {
            return OptionalLong.empty();
        }
    }
}
```

```java
package io.jingembed.metrics;

import java.util.OptionalLong;
import java.util.stream.Collectors;

import org.jboss.logging.Logger;

/**
 * Échantillonneur RSS Windows : thread daemon qui lance « powershell.exe Get-Process » toutes les
 * jingembed.metrics.rss-refresh-seconds (défaut 60 s) et met la valeur en cache (volatile).
 * Immunisé à la localisation (pas de chemins typeperf) ; échec → cache invalidé (la jauge renvoie
 * NaN, jamais de fausse valeur) + log UNE fois par changement d'état. Testable par Sampler injecté.
 */
final class WindowsRssProbe implements ProcessMemoryProbe {

    private static final Logger LOG = Logger.getLogger(WindowsRssProbe.class);

    @FunctionalInterface
    interface Sampler {
        OptionalLong sample(long pid);
    }

    private static OptionalLong realSample(long pid) {
        try {
            Process p = new ProcessBuilder("powershell.exe", "-NoProfile", "-NonInteractive",
                    "-Command", "(Get-Process -Id " + pid + ").WorkingSet64")
                    .redirectErrorStream(true).start();
            try (var in = p.inputReader()) {
                String out = in.lines().collect(Collectors.joining());
                p.waitFor();
                return OptionalLong.of(Long.parseLong(out.trim()));
            }
        } catch (Exception e) {
            return OptionalLong.empty();
        }
    }

    private final long pid = ProcessHandle.current().pid();
    private final long refreshSeconds;
    private final Sampler sampler;
    private final Thread thread;
    private volatile long cached = -1;
    private volatile boolean lastStateOk = true;

    WindowsRssProbe(long refreshSeconds) {
        this(refreshSeconds, WindowsRssProbe::realSample);
    }

    WindowsRssProbe(long refreshSeconds, Sampler sampler) {
        this.refreshSeconds = refreshSeconds;
        this.sampler = sampler;
        this.thread = Thread.ofPlatform().daemon().name("jing-embed-rss-sampler").start(this::loop);
    }

    private void loop() {
        try {
            while (!Thread.currentThread().isInterrupted()) {
                OptionalLong value = sampler.sample(pid);
                boolean ok = value.isPresent();
                if (ok != lastStateOk) {
                    LOG.infof("Windows RSS sampler %s (PID %d)",
                            ok ? "healthy: " + value.getAsLong() + " bytes" : "FAILED — gauge returns NaN until a sample succeeds",
                            pid);
                    lastStateOk = ok;
                }
                cached = ok ? value.getAsLong() : -1;
                Thread.sleep(refreshSeconds * 1000);
            }
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
        }
    }

    /** Appelé par MemoryGauges @PreDestroy. */
    void stop() {
        thread.interrupt();
    }

    @Override
    public long committedBytes() {
        return -1;
    }

    @Override
    public OptionalLong rssBytes() {
        long v = cached;
        return v < 0 ? OptionalLong.empty() : OptionalLong.of(v);
    }
}
```

```java
package io.jingembed.metrics;

import io.micrometer.core.instrument.Gauge;
import io.micrometer.core.instrument.MeterRegistry;
import jakarta.annotation.PreDestroy;
import jakarta.enterprise.context.ApplicationScoped;
import jakarta.inject.Inject;

import org.eclipse.microprofile.config.inject.ConfigProperty;

/**
 * Jauges mémoire : jingembed_memory_committed_bytes (toujours, MXBean ~340 ns) et
 * jingembed_memory_rss_bytes. RSS : Linux = /proc par scrape (enregistrée si la 1re lecture
 * réussit) ; Windows = sampler 60 s (enregistrée d'emblée, renvoie NaN tant que le cache est vide).
 */
@ApplicationScoped
public class MemoryGauges {

    private final CommittedMemoryProbe committed;
    private final ProcessMemoryProbe rss;
    private final WindowsRssProbe windows; // null hors Windows

    @Inject
    MemoryGauges(MeterRegistry registry,
                 @ConfigProperty(name = "jingembed.metrics.rss-refresh-seconds", defaultValue = "60") long rssRefreshSeconds) {
        this.committed = new CommittedMemoryProbe();
        this.rss = pick(committed, rssRefreshSeconds);
        this.windows = rss instanceof WindowsRssProbe w ? w : null;

        if (committed.available()) {
            Gauge.builder("jingembed_memory_committed_bytes", committed, ProcessMemoryProbe::committedBytes)
                    .description("Committed virtual memory of the process (Windows: Private Bytes; Linux: indicative)")
                    .strongReference(true).register(registry);
        }
        if (windows != null || rss.rssBytes().isPresent()) {
            Gauge.builder("jingembed_memory_rss_bytes", rss, p -> p.rssBytes().orElse(Double.NaN))
                    .description("Resident set size (Linux: /proc/self/status per scrape; Windows: 60s background sample)")
                    .strongReference(true).register(registry);
        }
    }

    private static ProcessMemoryProbe pick(CommittedMemoryProbe committed, long refreshSeconds) {
        String os = System.getProperty("os.name", "").toLowerCase();
        if (os.contains("win")) {
            return new WindowsRssProbe(refreshSeconds);
        }
        if (os.contains("linux")) {
            return new LinuxRssProbe();
        }
        return committed; // OS inconnu : RSS indisponible, commit seul
    }

    @PreDestroy
    void stop() {
        if (windows != null) {
            windows.stop();
        }
    }
}
```

### M2.7 `MetricsTokenFilter` (package `io.jingembed.metrics`) — chemin DYNAMIQUE (anti-P2)

```java
package io.jingembed.metrics;

import java.util.Optional;

import jakarta.enterprise.context.ApplicationScoped;

import org.eclipse.microprofile.config.inject.ConfigProperty;

import io.jingembed.api.TokenCheck;
import io.quarkus.vertx.web.RouteFilter;
import io.vertx.ext.web.RoutingContext;

/**
 * Jeton partagé sur /q/metrics dès exposition réseau (allow-remote=true).
 * MÊME piège que McpTokenFilter (rescan 2026-12-08 §1.4/P2) : ne JAMAIS coder le chemin en dur —
 * il dérive de quarkus.micrometer.export.prometheus.path (configurable). /q/health* reste ouvert
 * (sondes). 401 JSON identique aux autres filtres (TokenCheck). ATTENTION : ce filtre ne couvre
 * PAS l'interface de management (quarkus.management.enabled) — voir §M5, risque R8.
 */
@ApplicationScoped
public class MetricsTokenFilter {

    @ConfigProperty(name = "jingembed.api-token")
    Optional<String> apiToken;

    @ConfigProperty(name = "jingembed.allow-remote", defaultValue = "false")
    boolean allowRemote;

    @ConfigProperty(name = "quarkus.micrometer.export.prometheus.path", defaultValue = "/q/metrics")
    String metricsPath;

    private boolean isMetricsPath(String path) {
        String p = "/" + metricsPath.replaceAll("^/+|/+$", "");
        return path.equals(p) || path.startsWith(p + "/");
    }

    @RouteFilter(900)
    void filter(RoutingContext rc) {
        String token = apiToken.orElse("");
        if (!allowRemote || token.isBlank() || !isMetricsPath(rc.normalizedPath())) {
            rc.next();
            return;
        }
        if (TokenCheck.authorized(rc.request().getHeader("Authorization"), token)) {
            rc.next();
        } else {
            rc.response().setStatusCode(401).putHeader("content-type", "application/json")
                    .end("{\"error\":{\"message\":\"Unauthorized: Authorization: Bearer <token> header required (jingembed.api-token)\",\"type\":\"invalid_request_error\",\"code\":\"invalid_api_key\"}}");
        }
    }
}
```

### M2.8 Checks SmallRye Health

```java
package io.jingembed.metrics;

import jakarta.enterprise.context.ApplicationScoped;
import jakarta.inject.Inject;

import org.eclipse.microprofile.health.HealthCheck;
import org.eclipse.microprofile.health.HealthCheckResponse;
import org.eclipse.microprofile.health.Liveness;

import io.jingembed.embedding.DelegatingEmbeddingEngine;
import io.jingembed.embedding.EngineHealthSnapshot;

/**
 * Liveness MINIMALE (k8s, spec §2.1) : UP ⟺ worker vivant. Une file pleine n'est PAS une raison
 * de redémarrer (le restart tuerait le travail en vol) — la saturation relève de la readiness.
 */
@Liveness
@ApplicationScoped
public class WorkerLivenessCheck implements HealthCheck {

    @Inject
    DelegatingEmbeddingEngine engine;

    @Override
    public HealthCheckResponse call() {
        EngineHealthSnapshot s = engine.health();
        return HealthCheckResponse.builder()
                .name("worker-liveness")
                .status(s.workerAlive())
                .withData("workerAlive", s.workerAlive())
                .withData("queueDepth", s.queueDepth())
                .withData("queueCapacity", s.queueCapacity())
                .withData("queuedChars", s.queuedChars())
                .withData("lastBatchAgeMs", s.lastBatchAgeNanos() / 1_000_000L)
                .build();
    }
}
```

```java
package io.jingembed.metrics;

import jakarta.enterprise.context.ApplicationScoped;
import jakarta.inject.Inject;

import org.eclipse.microprofile.config.inject.ConfigProperty;
import org.eclipse.microprofile.health.HealthCheck;
import org.eclipse.microprofile.health.HealthCheckResponse;
import org.eclipse.microprofile.health.Readiness;

import io.jingembed.embedding.DelegatingEmbeddingEngine;
import io.jingembed.embedding.EngineHealthSnapshot;

/** Readiness (k8s / bascule nginx) : UP ⟺ alive && queueOk && charsOk && stallOk (garde capacity==0 inclus, §2.3). */
@Readiness
@ApplicationScoped
public class WorkerReadinessCheck implements HealthCheck {

    @Inject
    DelegatingEmbeddingEngine engine;

    @ConfigProperty(name = "jingembed.health.queue-fraction", defaultValue = "0.9")
    double queueFraction;

    @ConfigProperty(name = "jingembed.health.stall-seconds", defaultValue = "30")
    long stallSeconds;

    @Override
    public HealthCheckResponse call() {
        EngineHealthSnapshot s = engine.health();
        boolean up = HealthEvaluator.ready(s, queueFraction, stallSeconds);
        return HealthCheckResponse.builder()
                .name("worker-readiness")
                .status(up)
                .withData("workerAlive", s.workerAlive())
                .withData("queueDepth", s.queueDepth())
                .withData("queueCapacity", s.queueCapacity())
                .withData("queuedChars", s.queuedChars())
                .withData("lastBatchAgeMs", s.lastBatchAgeNanos() / 1_000_000L)
                .build();
    }
}
```

### M2.9 Modifications des fichiers existants (code exact, avec ancres actuelles)

#### M2.9.1 `DynamicBatchingEngine.java`

**Ancre A — déclaration de classe (l. 38) :**
```java
public final class DynamicBatchingEngine implements EmbeddingEngine, AutoCloseable {
```
→
```java
public final class DynamicBatchingEngine implements EmbeddingEngine, EngineHealthSnapshot, AutoCloseable {
```

**Ancre B — champs (après l. 50 `private volatile boolean running = true;`), ajouter :**
```java
    private final int queueCapacity;
    private final long startedNanos;
    private volatile long lastBatchEndNanos;
    private volatile boolean workerAlive;
    private final BatchingMetrics metrics;
```

**Ancre C — record Pending (l. 53–57), remplacer par :**
```java
    /** Une requête en attente : ses textes + l'instant d'encodage (jauge d'attente) + la future à compléter. */
    private record Pending(List<String> texts, long enqueuedNanos, CompletableFuture<EmbeddingBatch> future) {
        Pending {
            texts = List.copyOf(texts);
        }
    }
```

**Ancre D — constructeur (l. 59–68), remplacer par (l'ancien délègue avec NOOP → les 7 tests existants compilent sans changement) :**
```java
    public DynamicBatchingEngine(EmbeddingEngine delegate, int maxBatch, long windowMillis,
                                 int queueCapacity, long waitMillis, long queueCharLimit) {
        this(delegate, maxBatch, windowMillis, queueCapacity, waitMillis, queueCharLimit, BatchingMetrics.NOOP);
    }

    public DynamicBatchingEngine(EmbeddingEngine delegate, int maxBatch, long windowMillis,
                                 int queueCapacity, long waitMillis, long queueCharLimit, BatchingMetrics metrics) {
        this.delegate = delegate;
        this.maxBatch = maxBatch;
        this.windowNanos = TimeUnit.MILLISECONDS.toNanos(windowMillis);
        this.waitNanos = TimeUnit.MILLISECONDS.toNanos(waitMillis);
        this.queue = new ArrayBlockingQueue<>(queueCapacity);
        this.queueCapacity = queueCapacity;
        this.queueCharLimit = queueCharLimit;
        this.metrics = metrics;
        this.startedNanos = System.nanoTime();
        this.lastBatchEndNanos = startedNanos;
        this.worker = Thread.ofPlatform().daemon().name("jing-embed-batcher").start(this::runLoop);
    }
```

**Ancre E — `embedBatch` (l. 82–112), remplacer le corps par (sémantique de rejet IDENTIQUE, causes séparées pour le compteur) :**
```java
    @Override
    public EmbeddingBatch embedBatch(List<String> texts) {
        long chars = 0;
        for (String t : texts) {
            if (t != null) {
                chars += t.length();
            }
        }
        long enqueuedNanos = System.nanoTime();
        CompletableFuture<EmbeddingBatch> future = new CompletableFuture<>();
        queuedChars.addAndGet(chars);
        // Admission sous budget en CARACTÈRES (borne de la mémoire en file : le pire cas
        // 64 × 16 k chars par requête a été mesuré à 4,4 Go de commit — 2026-12-07) puis
        // sous capacité de la file ; sinon 503 immédiat (jamais d'exception de file pleine).
        // Mêmes rejets qu'avant — seule la cause comptée (reason) diffère.
        if (!running) {
            queuedChars.addAndGet(-chars);
            metrics.overloaded("not-running");
            throw new InferenceBusyException("server busy, retry shortly");
        }
        if (queuedChars.get() > queueCharLimit) {
            queuedChars.addAndGet(-chars);
            metrics.overloaded("char-limit");
            throw new InferenceBusyException("server busy, retry shortly");
        }
        if (!queue.offer(new Pending(texts, enqueuedNanos, future))) {
            queuedChars.addAndGet(-chars);
            metrics.overloaded("queue-full");
            throw new InferenceBusyException("server busy, retry shortly");
        }
        boolean admitted = true;
        try {
            return future.get(waitNanos, TimeUnit.NANOSECONDS);
        } catch (TimeoutException e) {
            metrics.overloaded("timeout");
            future.cancel(false); // l'ouvrier jettera cet item à l'exécution
            throw new InferenceBusyException("server busy, retry shortly");
        } catch (InterruptedException e) {
            metrics.overloaded("interrupted");
            Thread.currentThread().interrupt();
            throw new InferenceBusyException("server busy, retry shortly");
        } catch (ExecutionException e) {
            throw unwrap(e);
        } finally {
            if (admitted) {
                metrics.requestWait(System.nanoTime() - enqueuedNanos);
            }
            queuedChars.addAndGet(-chars);
        }
    }
```

**Ancre F — `runLoop` :**
- après l. 130 (`List<Pending> spillover = new ArrayList<>();`), insérer :
```java
        workerAlive = true;
        metrics.workerAlive(true);
```
- dans la boucle de vidange, à l. 147–148 (avant `batch.add(p)`), insérer :
```java
                    metrics.queueWait(System.nanoTime() - p.enqueuedNanos);
```
- après `p = queue.take();` (l. 153), insérer :
```java
                    metrics.queueWait(System.nanoTime() - p.enqueuedNanos);
```
- dans la fenêtre, après le `if (p == null) break;` (l. 177–179), insérer :
```java
                    metrics.queueWait(System.nanoTime() - p.enqueuedNanos);
```
- début du catch (l. 189), insérer en 1re ligne :
```java
            metrics.overloaded("worker-error");
```
- après la fermeture du `while` (l. 198), insérer :
```java
        workerAlive = false;
        metrics.workerAlive(false);
```
- dans le drain d'arrêt, à l. 204 (`if (!x.future.isDone()) {`), ajouter avant le `completeExceptionally` :
```java
                metrics.overloaded("shutdown");
```

**Ancre G — `execute()` (l. 210–244), remplacer par (heartbeat sur les deux chemins de sortie ; pas de `finally` enveloppant — comportement identique, diff plus sûr) :**
```java
    private void execute(List<Pending> batch) {
        List<Pending> active = new ArrayList<>(batch.size());
        List<String> allTexts = new ArrayList<>();
        for (Pending p : batch) {
            if (!p.future.isCancelled()) {
                active.add(p);
                allTexts.addAll(p.texts);
            }
        }
        if (active.isEmpty()) {
            return;
        }
        metrics.batchInFlight(allTexts.size());
        long inferenceStart = System.nanoTime();
        EmbeddingBatch result;
        try {
            result = delegate.embedBatch(allTexts);
        } catch (Throwable t) {
            metrics.overloaded("worker-error");
            metrics.batch(allTexts.size(), 0, System.nanoTime() - inferenceStart, false);
            lastBatchEndNanos = System.nanoTime();
            metrics.heartbeat();
            for (Pending p : active) {
                p.future.completeExceptionally(t);
            }
            return;
        }
        int tokens = 0;
        for (int c : result.tokenCounts()) {
            tokens += c;
        }
        metrics.batch(allTexts.size(), tokens, System.nanoTime() - inferenceStart, true);
        lastBatchEndNanos = System.nanoTime();
        metrics.heartbeat();
        int from = 0;
        for (Pending p : active) {
            int n = p.texts.size();
            try {
                EmbeddingBatch slice = new EmbeddingBatch(
                        result.vectors().subList(from, from + n),
                        Arrays.copyOfRange(result.tokenCounts(), from, from + n));
                p.future.complete(slice);
            } catch (Throwable t) {
                p.future.completeExceptionally(t);
            }
            from += n;
        }
    }
```

**Ancre H — implémentation `EngineHealthSnapshot` (insérer avant `close()`, l. 246) :**
```java
    @Override
    public int queueDepth() {
        return queue.size();
    }

    @Override
    public int queueCapacity() {
        return queueCapacity;
    }

    @Override
    public long queuedChars() {
        return queuedChars.get();
    }

    @Override
    public long queueCharLimit() {
        return queueCharLimit;
    }

    @Override
    public boolean workerAlive() {
        return workerAlive;
    }

    @Override
    public long lastBatchAgeNanos() {
        return System.nanoTime() - lastBatchEndNanos;
    }

    @Override
    public long startedNanos() {
        return startedNanos;
    }
```
(Import à ajouter : `io.jingembed.metrics.BatchingMetrics;`. `close()` reste inchangé — `workerAlive=false` est posé par la sortie de boucle, comme prévu par la spec §4.2(g).)

#### M2.9.2 `DelegatingEmbeddingEngine.java`

**Imports à ajouter :** `java.util.Locale`, `jakarta.inject.Inject`, `io.jingembed.metrics.JingMetrics`.

**Ancre A — après l. 92 (`batchingQueueCharLimit`), ajouter :**
```java
    @ConfigProperty(name = "jingembed.health.queue-fraction", defaultValue = "0.9")
    double healthQueueFraction;

    @ConfigProperty(name = "jingembed.health.stall-seconds", defaultValue = "30")
    long healthStallSeconds;
```

**Ancre B — après l. 94 (`private EmbeddingEngine delegate;`), ajouter :**
```java
    @Inject
    JingMetrics metrics;
```

**Ancre C — dans `init()`, après la validation `dim` (l. 126–128), insérer :**
```java
        if (!(healthQueueFraction > 0 && healthQueueFraction < 1)) {
            throw new IllegalStateException("jingembed.health.queue-fraction must be in (0,1) (current value: "
                    + healthQueueFraction + ")");
        }
        if (healthStallSeconds < 1) {
            throw new IllegalStateException("jingembed.health.stall-seconds must be ≥ 1 (current value: "
                    + healthStallSeconds + ")");
        }
```

**Ancre D — chemin hash (l. 141–146) :** après `delegate = new HashEmbeddingEngine(dim);` (et voir §M2.5 pour la variante wrapper) :
```java
            delegate = new HashEmbeddingEngine(dim);
            metrics.bind(EngineHealthSnapshot.NO_QUEUE, 0, 0, engineName.toLowerCase(Locale.ROOT));
```

**Ancre E — chemin onnx (l. 155–158), remplacer le ternaire par :**
```java
            if (batchingEnabled) {
                DynamicBatchingEngine dyn = new DynamicBatchingEngine(onnx, maxBatch, batchingWindowMs,
                        batchingQueueSize, batchingWaitMs, batchingQueueCharLimit, metrics);
                delegate = dyn;
                metrics.bind(dyn, batchingQueueSize, batchingQueueCharLimit, engineName.toLowerCase(Locale.ROOT));
            } else {
                delegate = onnx;
                metrics.bind(EngineHealthSnapshot.NO_QUEUE, 0, 0, engineName.toLowerCase(Locale.ROOT));
            }
```

**Ancre F — nouvelle méthode publique (insérer avant `name()`, l. 195) :**
```java
    /** Snapshot santé du moteur actif : l'état réel si le batching tourne, « sans file » sinon (hash/batching-off). */
    public EngineHealthSnapshot health() {
        return delegate instanceof EngineHealthSnapshot snapshot ? snapshot : EngineHealthSnapshot.NO_QUEUE;
    }
```

#### M2.9.3 `EmbeddingsResource.java`

**Imports à ajouter :** `jakarta.ws.rs.core.Response`, `io.jingembed.embedding.DelegatingEmbeddingEngine`, `io.jingembed.embedding.EngineHealthSnapshot`, `io.jingembed.metrics.HealthEvaluator`.

**Ancre A — après l. 37 (champ `maxChars`), ajouter :**
```java
    @Inject
    DelegatingEmbeddingEngine delegating;

    @ConfigProperty(name = "jingembed.health.queue-fraction", defaultValue = "0.9")
    double healthQueueFraction;

    @ConfigProperty(name = "jingembed.health.stall-seconds", defaultValue = "30")
    long healthStallSeconds;
```

**Ancre B — remplacer `healthz()` (l. 106–111) par :**
```java
    @GET
    @Path("/healthz")
    @Produces(MediaType.APPLICATION_JSON)
    public Response healthz() {
        return healthBody(delegating.health());
    }

    @GET
    @Path("/ready")
    @Produces(MediaType.APPLICATION_JSON)
    public Response ready() {
        return healthBody(delegating.health());
    }

    /** Corps partagé healthz/ready (spec agent-27 §2.2) : 200+« ok » si toutes les conditions tiennent, 503+« degraded » sinon. */
    private Response healthBody(EngineHealthSnapshot s) {
        boolean ok = HealthEvaluator.ready(s, healthQueueFraction, healthStallSeconds);
        Map<String, Object> body = Map.of(
                "status", ok ? "ok" : "degraded",
                "workerAlive", s.workerAlive(),
                "queueDepth", s.queueDepth(),
                "queueCapacity", s.queueCapacity(),
                "queuedChars", s.queuedChars(),
                "queueCharLimit", s.queueCharLimit(),
                "lastBatchAgeMs", s.lastBatchAgeNanos() / 1_000_000L,
                "uptimeSeconds", (System.nanoTime() - s.startedNanos()) / 1_000_000_000L);
        return Response.status(ok ? 200 : 503).entity(body).build();
    }
```

#### M2.9.4 `ApiTokenFilter.java`

**l. 32**, remplacer par (exemption de `/v1/ready` — égalité stricte, comportement vérifié par le rescan §2.1) :
```java
    private static final Set<String> HEALTH_PATHS = Set.of("/v1/health", "/v1/healthz", "/v1/ready");
```
**l. 40–46**, remplacer la comparaison inline par :
```java
        String header = ctx.getHeaderString("Authorization");
        // Comparaison en temps constant (TokenCheck → MessageDigest.isEqual) : pas de timing attack
        // sur le jeton partagé en accès direct.
        boolean ok = TokenCheck.authorized(header, token);
```
(Imports : supprimer `java.nio.charset.StandardCharsets` et `java.security.MessageDigest` si plus utilisés.)

#### M2.9.5 `McpTokenFilter.java` (refactor R7, comportement identique)

**l. 49–53**, remplacer par :
```java
        String header = rc.request().getHeader("Authorization");
        boolean ok = TokenCheck.authorized(header, token);
```
(Import à ajouter : `io.jingembed.api.TokenCheck` ; supprimer `StandardCharsets`/`MessageDigest` si plus utilisés. **Ne pas toucher au reste** — le root-path dynamique déjà en place est le modèle exact de MetricsTokenFilter.)

#### M2.9.6 `pom.xml` — insérer après la dépendance `quarkus-mcp-server-http` (l. 80), avant le commentaire « Moteur ONNX » (l. 81) :

```xml
    <!-- Observabilité (spec agent-27, 2026-12-08) : /q/metrics Prometheus + jauges custom +
         /q/health/live|ready SmallRye. Versions gérées par quarkus-bom 3.40.1.2 (micrometer 1.17.1). -->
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

#### M2.9.7 `src/main/resources/application.properties` — coller à la fin (après l. 88) :

```properties

# ---- Observabilité (spec agent-27, 2026-12-08) ----
quarkus.micrometer.enabled=true
quarkus.micrometer.export.prometheus.enabled=true
# Chemin du scrape Prometheus (défaut Quarkus, écrit pour être explicite). Protégé par le jeton
# dès allow-remote=true (MetricsTokenFilter — le filtre suit CE chemin, ne pas le changer sans
# relire le filtre). NE PAS activer quarkus.management.enabled : /q/metrics partirait alors sur
# l'interface de management (0.0.0.0:9000 par défaut), HORS du filtre de jeton.
quarkus.micrometer.export.prometheus.path=/q/metrics
quarkus.micrometer.binder.jvm.enabled=true             # heap/GC/threads/buffers directs + process_uptime_seconds
quarkus.micrometer.binder.http-server.enabled=true     # http_server_requests_seconds{uri,method,status,outcome}
quarkus.mcp.server.metrics.enabled=true                # mcp.server.connections.active + timers MCP (fuite de sessions)

jingembed.health.queue-fraction=0.9
jingembed.health.stall-seconds=30
jingembed.metrics.rss-refresh-seconds=60               # Windows uniquement : intervalle du sampler RSS de fond
```

### M2.10 Catalogue exact des mètres (nom Prometheus / type Micrometer / tags / HELP)

Tous avec tag commun `engine={onnx|hash}` (commonTags) ; `reason`/`outcome` où indiqué. Les timers/`DistributionSummary` sortent en `summary` (`_count`/`_sum`/`_max`), conforme à l'extrait §7.3 de la spec.

| # | Nom Prometheus | Type Micrometer | Tags | HELP (description) |
|---|---|---|---|---|
| 1 | `jingembed_queue_depth` | Gauge (snapshot, strong) | engine | Requests currently waiting in the batching queue |
| 2 | `jingembed_queue_capacity` | Gauge (constante) | engine | Configured batching queue capacity (0 when batching is disabled) |
| 3 | `jingembed_queue_chars` | Gauge (snapshot, strong) | engine | Characters currently waiting in the batching queue |
| 4 | `jingembed_queue_char_limit` | Gauge (constante) | engine | Configured queue character budget (0 when batching is disabled) |
| 5 | `jingembed_worker_alive` | Gauge (snapshot, strong) | engine | Whether the batching worker thread is alive (1) or dead (0) |
| 6 | `jingembed_worker_heartbeat_age_seconds` | Gauge (snapshot, strong) | engine | Seconds since the worker finished its last batch (stall detector) |
| 7 | `jingembed_batch_size_current` | Gauge (AtomicInteger, strong) | engine | Number of texts in the batch currently being inferred |
| 8 | `jingembed_start_time_epoch_seconds` | Gauge (snapshot, strong) | engine | Process start time in Unix epoch seconds (uptime = now - this) |
| 9 | `jingembed_memory_committed_bytes` | Gauge (probe, strong) | engine | Committed virtual memory of the process (Windows: Private Bytes; Linux: indicative) |
| 10 | `jingembed_memory_rss_bytes` | Gauge (probe, strong) | engine | Resident set size (Linux: /proc/self/status per scrape; Windows: 60s background sample) |
| 11 | `jingembed_overloaded_total` | Counter | engine, reason ∈ {char-limit, queue-full, not-running, timeout, interrupted, worker-error, shutdown} | Rejections generating an HTTP 503, by cause |
| 12 | `jingembed_texts_total` | Counter | engine | Texts successfully embedded by the worker (REST and MCP combined) |
| 13 | `jingembed_tokens_total` | Counter | engine | Tokens actually consumed by the model (REST and MCP combined) |
| 14 | `jingembed_batches_total` | Counter | engine, outcome ∈ {ok, error} | Batch attempts executed by the worker, by outcome |
| 15 | `jingembed_queue_wait_seconds` | Timer | engine | Time a request spent in the batching queue before the worker picked it up |
| 16 | `jingembed_request_wait_seconds` | Timer | engine | Full engine-side wait per request: queue + inference (HTTP layer excluded) |
| 17 | `jingembed_inference_duration_seconds` | Timer | engine | ONNX inference duration per batch (pure model time) |
| 18 | `jingembed_batch_size` | DistributionSummary | engine | Number of texts per executed batch |

Binder JVM (activé) : `jvm_memory_used_bytes{area=heap|nonheap}`, `jvm_buffer_memory_used_bytes{id=direct|mapped}`, `jvm_gc_*`, `jvm_threads_*`, `process_uptime_seconds` — à PROUVER par T8 (la spec le cite comme couvert ; jars 1.17.1 absents du repo local, §M4). Binder HTTP : `http_server_requests_seconds{uri,method,status,outcome}`. Extension MCP : `mcp.server.connections.active` + timers.

**Écarts assumés vs spec (signalés au lead) :** (a) `batch(...)` gagne un paramètre `boolean ok` (exigé par `jingembed_batches_total{outcome=…}` de la spec elle-même) ; (b) `texts_total`/`tokens_total` incrémentés seulement si `ok` (sinon « embedded » mentirait) ; (c) heartbeat posé sur les deux chemins de sortie de `execute()` plutôt qu'un `finally` enveloppant (comportement identique) ; (d) `HealthEvaluator` ajouté (3 consommateurs des mêmes conditions).

### M2.11 DÉCISION REQUISE avant de coder — T11 de la spec est infaisable tel quel (et T3/T9/T14 en dépendent)

**Constats vérifiés :** avec `jingembed.engine=hash` (forcé par `src/test/resources/application.properties`), `DelegatingEmbeddingEngine.init()` (l. 141–146) crée `HashEmbeddingEngine` **sans** `DynamicBatchingEngine`. Donc en QuarkusTest hash : pas de file, pas de char-limit → le scénario T11 (« queue-char-limit=10 → texte de 100 chars → 503 reason=char-limit ») **ne peut pas produire de 503** ; et T9 attend `queueCapacity=0` (vrai aujourd'hui) mais T14 (chaos worker coincé) est alors impossible en CI sans modèle.

**Option A (recommandée) — wrapper le hash dans DynamicBatchingEngine quand `batching.enabled=true`.** Une ligne dans `init()` (l. 141–146) :
```java
        if ("hash".equalsIgnoreCase(engineName)) {
            validateProviderForEngine(engineName, executionProvider);
            delegate = batchingEnabled
                    ? new DynamicBatchingEngine(new HashEmbeddingEngine(dim), maxBatch, batchingWindowMs,
                            batchingQueueSize, batchingWaitMs, batchingQueueCharLimit, metrics)
                    : new HashEmbeddingEngine(dim);
            metrics.bind(delegate instanceof EngineHealthSnapshot s ? s : EngineHealthSnapshot.NO_QUEUE,
                    batchingEnabled ? batchingQueueSize : 0,
                    batchingEnabled ? batchingQueueCharLimit : 0,
                    engineName.toLowerCase(Locale.ROOT));
            LOG.warnf(...); // inchangé
            return;
        }
```
Conséquences (toutes vérifiées statiquement) : T11 devient faisable tel quel ; T14 chaos devient CI-able ; les QuarkusTests existants passent (le batching préserve les résultats par requête — `execute()` découpe ; moteur hash ~instantané ; file 256/wait 60 s absorbent tout). **MAIS :** T9 change (`queueCapacity` = 256, pas 0) — le test du piège §2.3 devient : profil `jingembed.batching.enabled=false` → healthz 200, `queueCapacity=0`, `status=ok` ; T3 (`HealthSnapshotTest`) teste alors NO_QUEUE via le chemin batching-off (inchangé) ET le snapshot réel hash via le nouveau wrapper.

**Option B — zéro déviation (garder hash sans file).** Alors : T11 doit être remplacé par une extension UNITAIRE du test existant `charLimitRejetteLesTextesTropLongs` (DynamicBatchingEngineTest l. 204–221) construisant le moteur avec `new JingMetrics(new SimpleMeterRegistry())` et assertant `reason="char-limit" = 1` (déterministe, aucune course) ; T14 reste manuel (protocole `.bench-lock`). T9/T3 inchangés.

**Recommandation : option A** (testabilité du chaos + vrai chemin en CI, coût : 2 tests ajustés). Décision lead.

---

## M3. `/v1/ready` — spécification exacte (demande agent-28, E5)

| Question | Réponse |
|---|---|
| Même corps que healthz ? | **Oui** — les 8 champs identiques (`status`, `workerAlive`, `queueDepth`, `queueCapacity`, `queuedChars`, `queueCharLimit`, `lastBatchAgeMs`, `uptimeSeconds`), `Content-Type: application/json` |
| Mêmes conditions que la readiness ? | **Oui** — `workerAlive && queueOk && charsOk && stallOk` (avec le garde `capacity==0`/`charLimit==0`). C'est strictement plus utile que « file ≥ 90 % » seul : un worker coincé (vivant mais muet) sort aussi l'instance du tourniquet. |
| 200/503 ? | 200 + `"status":"ok"` ; **503** + `"status":"degraded"` sinon (corps JSON complet dans les deux cas). Le 503 est exactement le signal que nginx OSS compte dans `max_fails` via `proxy_next_upstream … http_503 non_idempotent` (mécanique mesurée par agent-28 §5.5) et que tout superviseur externe/k8s peut sonder. |
| Exemption du jeton ? | **Oui** — ajouté au `Set` d'ApiTokenFilter (égalité stricte, même mécanisme que healthz, vérifié par le rescan §2.1). `/q/health*` reste ouvert (filtre MetricsTokenFilter ne couvre que le chemin Prometheus). |

Code : méthode `ready()` dans `EmbeddingsResource` + `healthBody(...)` partagé (§M2.9.3) ; `ApiTokenFilter` l. 32 → `Set.of("/v1/health", "/v1/healthz", "/v1/ready")` (§M2.9.4).

**nginx** (`docs/deploy/nginx.fleet.conf` à recopier depuis `docs/passe-jour-2026-12-08/nginx.fleet.conf`, l. 160–166 servent de modèle) :
```nginx
    location = /v1/ready {
        proxy_pass http://jingembed_rest;
    }
```
à insérer à côté des deux autres `location = /v1/health*` (exempté du rate limiting, sans retentative — même logique que healthz). Nota honnête : nginx OSS n'a pas de check actif — `/v1/ready` sert aux sondes externes et aux tests E2 ; la bascule « saturée » réelle en nginx passe par les 503 sur le TRAFIC réel (mesuré agent-28 §5.5), ce qui reste vrai avec ou sans `/v1/ready`.

**Tests à mettre à jour :** `EmbeddingsResourceTest.healthz` (l. 143–147) → assertions JSON (§M5, T13) + nouveau test `ready` ; `ApiTokenTest` : `santeExemptee` inchangé + nouveau `readyExempte` (200 sans jeton).

---

## M4. Défauts Quarkus cités par agent-27 (§3.2 / R1) — vérifiés dans le BOM local

### M4.1 Versions gérées par `quarkus-bom-3.40.1.2` (fichier relu aujourd'hui)

| Artifact | Version gérée | Ligne BOM | Statut |
|---|---|---|---|
| `io.quarkus:quarkus-micrometer` | **3.40.1.2** | 4784–4785 | ✅ comme la spec |
| `io.quarkus:quarkus-micrometer-registry-prometheus` | **3.40.1.2** | 4804–4805 | ✅ |
| `io.quarkus:quarkus-smallrye-health` | **3.40.1.2** | 5940–5941 | ✅ |
| `io.micrometer:micrometer-core` | **1.17.1** | 1834–1836 | ✅ |
| `io.micrometer:micrometer-registry-prometheus` | **1.17.1** | 1958–1962 | ✅ (non cité par la spec, ajouté) |
| `io.smallrye:smallrye-health` (+ `-api`, `-provided-checks`) | **4.3.0** | 6935–6949 | ✅ (non cité par la spec, ajouté) |

→ Aucune version à écrire dans le pom : tout vient du BOM (D1 de la spec confirmé).

### M4.2 Noms de config exacts

| Propriété | Source de la vérification | Verdict |
|---|---|---|
| `quarkus.micrometer.binder.jvm.enabled` | [IBM — Quarkus 3.40.x Metrics Feature Configuration](https://www.ibm.com/docs/en/quarkus/3.40.x?topic=reference-metrics-feature-configuration) + doc générée Quarkus 3.34 (`quarkus-micrometer.adoc`) | ✅ existe, booléen |
| `quarkus.micrometer.binder.http-server.enabled` | mêmes sources | ✅ existe |
| `quarkus.micrometer.export.prometheus.path` (défaut `/q/metrics`) | [doc Quarkus 3.20](https://es.quarkus.io/version/3.20/guides/telemetry-micrometer/) : défaut = `${quarkus.http.root-path}/${quarkus.http.non-application-root-path}/metrics` = **`/q/metrics`** | ✅ défaut confirmé |
| `quarkus.micrometer.enabled` / `quarkus.micrometer.export.prometheus.enabled` | [Stack Overflow](https://stackoverflow.com/questions/79667251/unable-to-view-camel-quarkus-metrics-in-docker-container/79693697) + doc 3.20 | ✅ |
| `quarkus.mcp.server.metrics.enabled` | **Extraction directe** de `META-INF/quarkus-config-doc/quarkus-config-model.json` dans `.m2repo/io/quarkiverse/mcp/quarkus-mcp-server-core/2.1.0/…jar` : property `quarkus.mcp.server.metrics.enabled`, type boolean, RUN_TIME, **défaut `false`**, source `McpServerRuntimeConfig.metricsEnabled` | ✅ confirmé (≠ doc externe) |

### M4.3 Classes de binder — limite statique honnête

Les jars **1.17.1 n'existent nulle part sur cette machine** (ni `.m2repo` workspace, ni `C:\Users\thoma\.m2` qui ne contient que micrometer-core 1.14.5 et 1.16.5 d'autres projets) → pas de `javap`/`unzip -l` sur la version exacte. Liste indicative lue dans **micrometer-core 1.16.5** (famille voisine, à confirmer par T8 sur 1.17.1) : `JvmMemoryMetrics`, `JvmGcMetrics`, `JvmThreadMetrics`, `JvmInfoMetrics`, `JvmCompilationMetrics`, `JvmHeapPressureMetrics`, `ClassLoaderMetrics`, `ExecutorServiceMetrics`, `JvmThreadDeadlockMetrics`, `FileDescriptorMetrics` (à vérifier), + `UptimeMetrics` porté par le binder JVM de Quarkus (source de `process_uptime_seconds`). **Le binder HTTP vit dans l'extension Quarkus (jar absent du repo local) — T8 est la preuve, pas la doc** (exactement le R1 de la spec). NB : `MicrometerMcpMetrics` est bien présent dans `quarkus-mcp-server-core-2.1.0.jar` (vérifié par `jar tf`).

---

## M5. Risques résiduels — ce que je n'ai PAS pu vérifier statiquement, et le test qui tranche

| # | Risque | Preuve statique | Test qui tranche |
|---|---|---|---|
| R1 | Défauts Quarkus réels (binder JVM/HTTP présents dans le scrape, `process_uptime_seconds`, format summary) — jars 1.17.1 absents du repo local | §M4.3 | **T8** (MetricsQuarkusTest.metricsShape) + premier `mvn package` |
| R2 | Coût du binder HTTP (seule ligne du budget capable de dépasser) | — | **T16 / porte D2-E5** (< 3 % sinon `quarkus.micrometer.binder.http-server.enabled=false`) |
| R3 | Sampler Windows : spawn 895 ms/60 s (mesuré par agent-27 sous sandbox ; hors sandbox ±) | — | **T15** (bench 10 min, pas de pic p99 périodique à 60 s) |
| R4 | Sémantique de `getCommittedVirtualMemorySize()` sur Linux (VMSize vs RSS — jamais mesuré, machine Windows) | — | **E5** (machine Linux) |
| R5 | Suivi du commit pour la mémoire native ORT (preuve indirecte sur buffers directs seulement) | — | **E5** (allocation + lecture de jauge sous charge) |
| R6 | Contrat `/v1/healthz` changé (`ok` → JSON) | code §M2.9.3 | **T13** (EmbeddingsResourceTest + ApiTokenTest mis à jour) |
| R7 | Deux `@RouteFilter(900)` (Mcp + Metrics) — ordre entre eux non défini, mais préfixes disjoints (`mcpRootPath` vs `metricsPath`) donc sans conséquence ; cas pathologique uniquement si un root-path MCP recouvre le chemin metrics (config absurde) | McpTokenFilter l. 34–37, MetricsTokenFilter §M2.7 | **T12** (401 sur chaque chemin, 200 sondes) + T12bis (voir R9) |
| R8 | **NOUVEAU — interface de management** : `quarkus.management.enabled=true` (build-time) déplace `/q/metrics` ET `/q/health` sur un serveur séparé `0.0.0.0:9000` → hors du RouteFilter principal ET exposé toutes interfaces ([doc management interface](https://quarkus.io/guides/management-interface-reference/)) | doc Quarkus | Aucun test — **interdire/commenter dans application.properties** (fait au §M2.9.7) ; le défaut `false` est sûr |
| R9 | **NOUVEAU — chemin Prometheus personnalisé** : si `quarkus.micrometer.export.prometheus.path` change, un filtre codé en dur `/q/metrics` perdrait la protection (piège P2 MCP transposé) | rescan §1.4 | **T12bis (nouveau)** : profil allow-remote + `quarkus.micrometer.export.prometheus.path=/metrics` → `/metrics` 401 sans jeton, 200 avec |
| R10 | **NOUVEAU — NaN du sampler en échec** : une Gauge enregistrée ne peut pas « disparaître » — en échec le supplier renvoie `Double.NaN` (rendu `NaN` dans le texte Prometheus ; à traiter comme « absent » côté dashboard) | code §M2.6 | **T5** (WindowsRssProbeTest : valeur parsée, échec → cache invalidé + log unique) |
| R11 | **NOUVEAU — fenêtre de démarrage `workerAlive`** : `workerAlive` part à `false` et ne passe `true` qu'au 1er tour de `runLoop` → healthz/ready peuvent répondre 503 pendant ~µs au boot (onxx). Négligeable ; si le lead veut l'éviter, initialiser le champ à `true` (déviation de la spec) | code §M2.9.1 | — (constaté au boot ; non testé) |
| R12 | **Hors périmètre métriques mais bloquant — Netty 4.1.139 toujours embarqué** malgré `<netty.version>` (§M1.3) | jars du build 22:41 | `mvn dependency:tree -Dincludes=io.netty` (lead) + re-build |

---

## Blocages / questions pour le lead

1. **Décision T11 (§M2.11) :** wrapper le moteur hash dans `DynamicBatchingEngine` (option A, recommandée) ou garder hash sans file (option B) ? A implique T3/T9 ajustés (donnés) ; B implique T11 transformé en test unitaire (donné).
2. **Netty (§M1.3) :** le fix P1 est inopérant dans l'artefact construit (preuve statique faite). Hors de mon périmètre d'écriture — à corriger par le lead (netty-bom avant quarkus-bom, ou dépendances explicites) et vérifier par `dependency:tree`.
3. **`workerAlive` au démarrage (§M5 R11) :** suivre la spec (false → true au 1er tour) ou initialiser true ? Recommandation : suivre la spec (fenêtre sub-ms, sémantique « le worker a tourné » plus stricte).
4. **commonTags vs tags par mètre (§M2.3) :** je suis la spec (commonTags) — toutes les séries du registre portent `engine=…` (y compris `jvm_*`/`http_server_*`). Cosmétique ; alternative fournie.
5. **`jingembed_texts_total`/`tokens_total` seulement si `ok` (§M2.10 écart b) :** à valider (sinon les textes « comptés » incluent les lots échoués).
6. **Q1 de la spec reste ouverte :** qui scrape en palier 1 (aucun Prometheus déployé) — décision Thomas (curl manuel + healthz enrichie + stub_status en attendant).

## Fichiers produits (cette passe)

- `docs/passe-perfection-2026-12-08/metriques-revue.md` — ce rapport (M1–M5).
- `docs/passe-perfection-2026-12-08/data/metriques-revue-verifications.json` — preuves machine (BOM, netty, config MCP, binders 1.16.5).
