package io.jingembed.metrics;

import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicInteger;

import jakarta.enterprise.context.ApplicationScoped;
import jakarta.inject.Inject;

import io.jingembed.embedding.EngineHealthSnapshot;
import io.micrometer.core.instrument.Counter;
import io.micrometer.core.instrument.DistributionSummary;
import io.micrometer.core.instrument.Gauge;
import io.micrometer.core.instrument.MeterRegistry;
import io.micrometer.core.instrument.Timer;

/**
 * Mètres Prometheus custom de Jing-Embed (préfixe jingembed_, unités SI dans le nom).
 *
 * <p>Tous les mètres (y compris compteurs/timers) sont enregistrés par {@link #bind} — le tag
 * commun {@code engine} s'applique ainsi uniformément (Micrometer ne pose commonTags que sur
 * les mètres enregistrés APRÈS). Avant bind(), les méthodes sont des no-op (jamais de NPE :
 * le worker démarre en même temps que le moteur, bind() suit dans la même init()).</p>
 */
@ApplicationScoped
public class JingMetrics implements BatchingMetrics {

    private final MeterRegistry registry;
    private final AtomicInteger batchInFlight = new AtomicInteger();
    private final Map<String, Counter> overloadedByReason = new ConcurrentHashMap<>();
    private final Map<String, Counter> batchesByOutcome = new ConcurrentHashMap<>();
    private volatile Counter texts;
    private volatile Counter tokens;
    private volatile Timer queueWait;
    private volatile Timer requestWait;
    private volatile Timer inference;
    private volatile DistributionSummary batchSize;
    private volatile long epochOffsetNanos;
    private volatile boolean bound;

    @Inject
    public JingMetrics(MeterRegistry registry) {
        this.registry = registry;
    }

    /**
     * Appelé UNE fois depuis DelegatingEmbeddingEngine.init(), après construction du moteur :
     * enregistre TOUS les mètres avec le tag commun engine (une 2ᵉ pose de commonTags dupliquerait
     * la clé → garde idempotente).
     */
    public void bind(EngineHealthSnapshot snapshot, int queueCapacity, long queueCharLimit, String engine) {
        if (bound) {
            return;
        }
        bound = true;
        registry.config().commonTags("engine", engine);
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
        if (!bound) {
            return;
        }
        overloadedByReason.computeIfAbsent(reason, r -> Counter.builder("jingembed_overloaded_total")
                .description("Rejections generating an HTTP 503, by cause")
                .tag("reason", r).register(registry)).increment();
    }

    @Override
    public void queueWait(long nanos) {
        if (!bound) {
            return;
        }
        queueWait.record(nanos, TimeUnit.NANOSECONDS);
    }

    @Override
    public void requestWait(long nanos) {
        if (!bound) {
            return;
        }
        requestWait.record(nanos, TimeUnit.NANOSECONDS);
    }

    @Override
    public void batchInFlight(int texts) {
        if (bound) {
            batchInFlight.set(texts);
        }
    }

    @Override
    public void batch(int texts, int tokens, long inferenceNanos, boolean ok) {
        if (!bound) {
            return;
        }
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
