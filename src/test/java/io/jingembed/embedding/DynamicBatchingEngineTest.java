package io.jingembed.embedding;

import static org.junit.jupiter.api.Assertions.assertArrayEquals;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.util.List;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.CopyOnWriteArrayList;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.ExecutionException;
import java.util.concurrent.TimeUnit;

import org.junit.jupiter.api.Test;

import io.jingembed.metrics.JingMetrics;
import io.micrometer.core.instrument.simple.SimpleMeterRegistry;

/**
 * Tests du dynamic batching, sans modèle ni runtime natif : le moteur sous-jacent
 * est un enregistreur qui renvoie les vecteurs déterministes de {@link HashEmbeddingEngine}.
 */
class DynamicBatchingEngineTest {

    /** Moteur de test : enregistre la taille de chaque lot reçu ; un gate permet de bloquer l'inférence. */
    static final class RecordingEngine implements EmbeddingEngine {

        final HashEmbeddingEngine inner = new HashEmbeddingEngine(8);
        final List<Integer> batchSizes = new CopyOnWriteArrayList<>();
        final CountDownLatch gate = new CountDownLatch(1);
        final CountDownLatch entered = new CountDownLatch(1);
        volatile boolean fail = false;

        @Override
        public EmbeddingBatch embedBatch(List<String> texts) {
            entered.countDown();
            try {
                gate.await();
            } catch (InterruptedException e) {
                Thread.currentThread().interrupt();
                throw new IllegalStateException("interrupted");
            }
            if (fail) {
                throw new IllegalStateException("boom");
            }
            batchSizes.add(texts.size());
            return inner.embedBatch(texts);
        }

        @Override
        public String name() {
            return "rec";
        }

        @Override
        public int dimension() {
            return 8;
        }
    }

    private static float[] reference(String text) {
        return new HashEmbeddingEngine(8).embed(text);
    }

    @Test
    void singleRequestPassesThrough() {
        RecordingEngine rec = new RecordingEngine();
        rec.gate.countDown();
        try (DynamicBatchingEngine engine = new DynamicBatchingEngine(rec, 8, 2, 8, 5_000, 1_000_000)) {
            EmbeddingBatch batch = engine.embedBatch(List.of("hello"));
            assertEquals(1, batch.vectors().size());
            assertArrayEquals(reference("hello"), batch.vectors().get(0));
            assertEquals(List.of(1), rec.batchSizes);
        }
    }

    @Test
    void concurrentRequestsAreMergedAndServedInOrder() throws Exception {
        RecordingEngine rec = new RecordingEngine();
        rec.gate.countDown();
        try (DynamicBatchingEngine engine = new DynamicBatchingEngine(rec, 64, 20, 256, 10_000, 1_000_000)) {
            int n = 8;
            CountDownLatch start = new CountDownLatch(1);
            CountDownLatch done = new CountDownLatch(n);
            CopyOnWriteArrayList<Throwable> failures = new CopyOnWriteArrayList<>();
            for (int i = 0; i < n; i++) {
                final String text = "texte-" + i;
                Thread.ofVirtual().start(() -> {
                    try {
                        start.await();
                        EmbeddingBatch batch = engine.embedBatch(List.of(text));
                        if (!java.util.Arrays.equals(reference(text), batch.vectors().get(0))) {
                            failures.add(new AssertionError("vecteur incorrect pour " + text));
                        }
                        if (batch.tokenCounts()[0] != 1) {
                            failures.add(new AssertionError("compte de tokens incorrect pour " + text));
                        }
                    } catch (Throwable t) {
                        failures.add(t);
                    } finally {
                        done.countDown();
                    }
                });
            }
            start.countDown();
            assertTrue(done.await(15, TimeUnit.SECONDS), "toutes les requêtes doivent finir");
            assertTrue(failures.isEmpty(), () -> "échecs : " + failures);
            int total = rec.batchSizes.stream().mapToInt(Integer::intValue).sum();
            assertEquals(n, total, "tous les textes doivent être servis exactement une fois");
            assertTrue(rec.batchSizes.stream().anyMatch(s -> s > 1),
                    "au moins un lot mutualisé — tailles reçues : " + rec.batchSizes);
        }
    }

    @Test
    void windowAggregatesCloseArrivals() throws Exception {
        RecordingEngine rec = new RecordingEngine();
        rec.gate.countDown();
        try (DynamicBatchingEngine engine = new DynamicBatchingEngine(rec, 64, 100, 256, 10_000, 1_000_000)) {
            // Deux requêtes à ~5 ms d'écart : la fenêtre de 100 ms doit les fondre en un seul lot.
            CompletableFuture<EmbeddingBatch> a = CompletableFuture.supplyAsync(
                    () -> engine.embedBatch(List.of("a-unique-token")));
            Thread.sleep(5);
            EmbeddingBatch b = engine.embedBatch(List.of("b-second-token"));
            EmbeddingBatch ra = a.get(10, TimeUnit.SECONDS);
            assertArrayEquals(reference("a-unique-token"), ra.vectors().get(0));
            assertArrayEquals(reference("b-second-token"), b.vectors().get(0));
            assertEquals(1, rec.batchSizes.size(),
                    "un seul lot pour deux arrivées rapprochées — tailles : " + rec.batchSizes);
            assertEquals(2, rec.batchSizes.get(0));
        }
    }

    @Test
    void queueOverflowRejectsFast() throws Exception {
        RecordingEngine rec = new RecordingEngine(); // gate fermé : le moteur reste bloqué
        try (DynamicBatchingEngine engine = new DynamicBatchingEngine(rec, 64, 5, 1, 10_000, 1_000_000)) {
            CompletableFuture<EmbeddingBatch> first = CompletableFuture.supplyAsync(
                    () -> engine.embedBatch(List.of("un")));
            assertTrue(rec.entered.await(5, TimeUnit.SECONDS), "le worker doit avoir pris la requête 1");
            CompletableFuture<EmbeddingBatch> second = CompletableFuture.supplyAsync(
                    () -> engine.embedBatch(List.of("deux")));
            Thread.sleep(50); // laisse la 2e requête entrer dans la file (capacité 1)
            InferenceBusyException busy = assertThrows(InferenceBusyException.class,
                    () -> engine.embedBatch(List.of("trois")));
            assertEquals(InferenceBusyException.Reason.QUEUE_FULL, busy.reason());
            assertEquals(7, busy.retryAfterSeconds());
            rec.gate.countDown();
            assertNotNull(first.get(10, TimeUnit.SECONDS));
            assertNotNull(second.get(10, TimeUnit.SECONDS));
        }
    }

    @Test
    void waitTimeoutRejetteApresLeBudget() {
        // T503.2 : wait-ms=100 + gate fermé → 503 causé WAIT_TIMEOUT, Retry-After 15 (le client
        // a déjà attendu : 5 s créerait une tempête de retry — spec agent-33 §5.2).
        RecordingEngine rec = new RecordingEngine(); // gate fermé : inférence jamais exécutée
        try (DynamicBatchingEngine engine = new DynamicBatchingEngine(rec, 64, 5, 8, 100, 1_000_000)) {
            InferenceBusyException busy = assertThrows(InferenceBusyException.class,
                    () -> engine.embedBatch(List.of("un")));
            assertEquals(InferenceBusyException.Reason.WAIT_TIMEOUT, busy.reason());
            assertEquals(15, busy.retryAfterSeconds());
        }
    }

    /** Moteur lent : ~1,2 s par lot, pour charger l'EMA du temps de service (calibrage Retry-After). */
    static final class SlowEngine implements EmbeddingEngine {
        final HashEmbeddingEngine inner = new HashEmbeddingEngine(8);

        @Override
        public EmbeddingBatch embedBatch(List<String> texts) {
            try {
                Thread.sleep(1200);
            } catch (InterruptedException e) {
                Thread.currentThread().interrupt();
                throw new IllegalStateException(e);
            }
            return inner.embedBatch(texts);
        }

        @Override
        public String name() {
            return "slow";
        }

        @Override
        public int dimension() {
            return 8;
        }
    }

    @Test
    void retryAfterDynamiqueEstimeLaVidange() throws Exception {
        // E503 : un 7 s fixe faisait retenter en pleine vidange (mesuré 2026-12-09 :
        // 277 rejets à 20 req/s → 90/277 retentées OK seulement). La formule estime la
        // vidange : (file + en vol) ÷ maxBatch × temps de service récent, bornée [7, 60].
        DynamicBatchingEngine engine = new DynamicBatchingEngine(new SlowEngine(), 1, 5, 16, 30_000, 1_000_000);
        try {
            // Premier lot : charge l'EMA du temps de service (~1,2 s → EMA ≈ 1,04 s).
            engine.embedBatch(List.of("a"));
            java.util.ArrayList<CompletableFuture<Object>> futures = new java.util.ArrayList<>();
            java.util.concurrent.atomic.AtomicReference<InferenceBusyException> captured =
                    new java.util.concurrent.atomic.AtomicReference<>();
            for (int i = 0; i < 20; i++) {
                final String t = "x" + i;
                futures.add(CompletableFuture.supplyAsync(() -> {
                    try {
                        engine.embedBatch(List.of(t));
                    } catch (InferenceBusyException e) {
                        captured.compareAndSet(null, e);
                    }
                    return null;
                }));
            }
            for (CompletableFuture<Object> f : futures) {
                f.get(60, TimeUnit.SECONDS);
            }
            InferenceBusyException busy = captured.get();
            assertNotNull(busy, "au moins un rejet attendu (20 soumissions, file 16)");
            assertEquals(InferenceBusyException.Reason.QUEUE_FULL, busy.reason());
            // 16 textes × ~1,04 s/batch ≈ 17 s → nettement au-dessus du plancher 7.
            assertTrue(busy.retryAfterSeconds() > 7 && busy.retryAfterSeconds() <= 60,
                    "retryAfter dynamique attendu, reçu : " + busy.retryAfterSeconds());
        } finally {
            engine.close();
        }
    }

    @Test
    void engineErrorsPropagateToWholeBatch() throws Exception {
        RecordingEngine rec = new RecordingEngine();
        rec.fail = true;
        rec.gate.countDown();
        try (DynamicBatchingEngine engine = new DynamicBatchingEngine(rec, 64, 20, 256, 10_000, 1_000_000)) {
            int n = 3;
            CountDownLatch start = new CountDownLatch(1);
            CountDownLatch done = new CountDownLatch(n);
            CopyOnWriteArrayList<Throwable> failures = new CopyOnWriteArrayList<>();
            for (int i = 0; i < n; i++) {
                final String text = "t" + i;
                Thread.ofVirtual().start(() -> {
                    try {
                        start.await();
                        engine.embedBatch(List.of(text));
                        failures.add(new AssertionError("aurait dû échouer"));
                    } catch (IllegalStateException e) {
                        if (!"boom".equals(e.getMessage())) {
                            failures.add(e);
                        }
                    } catch (Throwable t) {
                        failures.add(t);
                    } finally {
                        done.countDown();
                    }
                });
            }
            start.countDown();
            assertTrue(done.await(15, TimeUnit.SECONDS));
            assertTrue(failures.isEmpty(), () -> "échecs : " + failures);
        }
    }

    @Test
    void closeUnblocksPendingAndRejectsNew() throws Exception {
        RecordingEngine rec = new RecordingEngine(); // gate fermé
        DynamicBatchingEngine engine = new DynamicBatchingEngine(rec, 64, 5, 1, 10_000, 1_000_000);
        try {
            CompletableFuture<EmbeddingBatch> first = CompletableFuture.supplyAsync(
                    () -> engine.embedBatch(List.of("un")));
            assertTrue(rec.entered.await(5, TimeUnit.SECONDS));
            CompletableFuture<EmbeddingBatch> second = CompletableFuture.supplyAsync(
                    () -> engine.embedBatch(List.of("deux")));
            Thread.sleep(50);
            engine.close();
            // Le lot courant est interrompu par la fermeture ; la 2e requête (en file) est débloquée
            // avec la cause SHUTTING_DOWN (T503.3, Retry-After 120 — un retry immédiat est inutile).
            assertThrows(Exception.class, () -> first.get(5, TimeUnit.SECONDS));
            ExecutionException ee = assertThrows(ExecutionException.class,
                    () -> second.get(5, TimeUnit.SECONDS));
            assertTrue(ee.getCause() instanceof InferenceBusyException busy
                    && busy.reason() == InferenceBusyException.Reason.SHUTTING_DOWN
                    && busy.retryAfterSeconds() == 120,
                    "cause attendue SHUTTING_DOWN/120, reçu : " + ee.getCause());
            // Admission après close() → SHUTTING_DOWN (T503.4), jamais QUEUE_FULL.
            InferenceBusyException afterClose = assertThrows(InferenceBusyException.class,
                    () -> engine.embedBatch(List.of("trois")));
            assertEquals(InferenceBusyException.Reason.SHUTTING_DOWN, afterClose.reason());
            assertEquals(120, afterClose.retryAfterSeconds());
        } finally {
            engine.close();
        }
    }

    @Test
    void charLimitRejetteLesTextesTropLongs() throws Exception {
        // Le pire cas 64 × 16 k chars est mesuré à 4,4 Go de commit (2026-12-07) : la borne
        // en caractères doit refuser AVANT l'admission, sans jamais tuer l'ouvrier.
        RecordingEngine rec = new RecordingEngine();
        rec.gate.countDown(); // inférence immédiate
        try (DynamicBatchingEngine engine = new DynamicBatchingEngine(rec, 64, 5, 8, 10_000, 100)) {
            // Un texte de 60 chars passe (sous la limite de 100).
            EmbeddingBatch ok = engine.embedBatch(List.of("x".repeat(60)));
            assertNotNull(ok);
            // Un texte de 150 chars dépasse la limite → 503 immédiat, cause QUEUE_FULL (T503.1).
            InferenceBusyException busy = assertThrows(InferenceBusyException.class,
                    () -> engine.embedBatch(List.of("x".repeat(150))));
            assertEquals(InferenceBusyException.Reason.QUEUE_FULL, busy.reason());
            assertEquals(7, busy.retryAfterSeconds());
            // Après le refus, le compteur doit être revenu à zéro : un texte de 90 chars passe.
            EmbeddingBatch again = engine.embedBatch(List.of("x".repeat(90)));
            assertNotNull(again);
        }
    }

    @Test
    void charLimitEstCompteeAvecLaBonneCause() throws Exception {
        var registry = new SimpleMeterRegistry();
        var metrics = new JingMetrics(registry);
        metrics.bind(io.jingembed.embedding.EngineHealthSnapshot.NO_QUEUE, 0, 0, "hash");
        RecordingEngine rec = new RecordingEngine();
        rec.gate.countDown();
        try (DynamicBatchingEngine engine = new DynamicBatchingEngine(rec, 64, 5, 8, 10_000, 100, metrics)) {
            engine.embedBatch(List.of("x".repeat(60)));
            assertThrows(InferenceBusyException.class,
                    () -> engine.embedBatch(List.of("x".repeat(150))));
        }
        assertEquals(1.0, registry.get("jingembed_overloaded_total")
                .tag("reason", "char-limit").counter().count());
    }

    @Test
    void queueFullEstCompteeAvecLaBonneCause() throws Exception {
        var registry = new SimpleMeterRegistry();
        var metrics = new JingMetrics(registry);
        metrics.bind(io.jingembed.embedding.EngineHealthSnapshot.NO_QUEUE, 0, 0, "hash");
        RecordingEngine rec = new RecordingEngine(); // gate fermé : le worker reste bloqué
        try (DynamicBatchingEngine engine = new DynamicBatchingEngine(rec, 64, 5, 1, 10_000, 1_000_000, metrics)) {
            CompletableFuture<EmbeddingBatch> first = CompletableFuture.supplyAsync(
                    () -> engine.embedBatch(List.of("un")));
            assertTrue(rec.entered.await(5, TimeUnit.SECONDS));
            CompletableFuture<EmbeddingBatch> second = CompletableFuture.supplyAsync(
                    () -> engine.embedBatch(List.of("deux")));
            Thread.sleep(50);
            assertThrows(InferenceBusyException.class, () -> engine.embedBatch(List.of("trois")));
            rec.gate.countDown();
            assertNotNull(first.get(10, TimeUnit.SECONDS));
            assertNotNull(second.get(10, TimeUnit.SECONDS));
        }
        assertEquals(1.0, registry.get("jingembed_overloaded_total")
                .tag("reason", "queue-full").counter().count());
    }
}
