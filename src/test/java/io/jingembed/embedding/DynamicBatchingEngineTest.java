package io.jingembed.embedding;

import static org.junit.jupiter.api.Assertions.assertArrayEquals;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertNull;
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

    /** Moteur lent multi-têtes : ~1,2 s par lot, pour tester le Retry-After par tête (C-A5). */
    static final class SlowMultiHeadEngine implements MultiHeadEmbeddingEngine {
        final HashEmbeddingEngine inner = new HashEmbeddingEngine(8);

        private void sleep() {
            try {
                Thread.sleep(1200);
            } catch (InterruptedException e) {
                Thread.currentThread().interrupt();
                throw new IllegalStateException(e);
            }
        }

        @Override
        public EmbeddingBatch embedBatch(List<String> texts) {
            sleep();
            return inner.embedBatch(texts);
        }

        @Override
        public HeadBatch embedHeads(List<String> texts, OutputHeads head) {
            sleep();
            EmbeddingBatch dense = inner.embedBatch(texts);
            if (head == OutputHeads.DENSE) {
                return new HeadBatch(head, dense.vectors(), List.of(), List.of(), dense.tokenCounts());
            }
            if (head == OutputHeads.SPARSE) {
                List<SparseVector> sparse = new CopyOnWriteArrayList<>();
                for (int i = 0; i < texts.size(); i++) {
                    sparse.add(new SparseVector(new int[]{1}, new float[]{1f}));
                }
                return new HeadBatch(head, List.of(), sparse, List.of(), dense.tokenCounts());
            }
            List<ColbertVector> colbert = new CopyOnWriteArrayList<>();
            for (int i = 0; i < texts.size(); i++) {
                colbert.add(new ColbertVector(new float[][]{{1f, 0f, 0f, 0f, 0f, 0f, 0f, 0f}}));
            }
            return new HeadBatch(head, List.of(), List.of(), colbert, dense.tokenCounts());
        }

        @Override
        public java.util.Set<OutputHeads> availableHeads() {
            return java.util.Set.of(OutputHeads.DENSE, OutputHeads.SPARSE, OutputHeads.COLBERT);
        }

        @Override
        public java.util.Set<String> modelOutputNames() {
            return java.util.Set.of("dense_vecs", "sparse_vecs", "colbert_vecs");
        }

        @Override
        public String name() {
            return "slow-mh";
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
    void retryAfterColbertUsesTheColbertBatchCap() throws Exception {
        // C-A5 : le Retry-After d'un rejet doit diviser par le plafond de LA tête rejetée
        // (ici ColBERT = 1 texte/lot), jamais par maxBatch dense (64) — sinon il retombe
        // au plancher 7 s alors que la file ColBERT demande ~30 lots.
        // File 30 / 36 soumissions : queuedTexts est incrémenté après l'offer, donc le
        // compteur vu par le rejet peut retarder de quelques unités — large marge.
        SlowMultiHeadEngine slow = new SlowMultiHeadEngine();
        DynamicBatchingEngine engine = new DynamicBatchingEngine(slow, 64, 1, 5, 30, 30_000, 1_000_000,
                io.jingembed.metrics.BatchingMetrics.NOOP);
        try {
            // Charge l'EMA du temps de service (~1,2 s → ≈ 1,04 s).
            engine.embedHeads(List.of("warm"), OutputHeads.COLBERT);

            int n = 36; // 1 en vol + 30 en file (capacité 30) + rejets attendus
            CountDownLatch start = new CountDownLatch(1);
            CountDownLatch rejected = new CountDownLatch(1);
            java.util.concurrent.atomic.AtomicReference<InferenceBusyException> captured =
                    new java.util.concurrent.atomic.AtomicReference<>();
            List<Thread> threads = new java.util.ArrayList<>();
            for (int i = 0; i < n; i++) {
                final String t = "colbert-" + i;
                Thread th = Thread.ofVirtual().start(() -> {
                    try {
                        start.await();
                        engine.embedHeads(List.of(t), OutputHeads.COLBERT);
                    } catch (InferenceBusyException e) {
                        if (e.reason() == InferenceBusyException.Reason.QUEUE_FULL
                                && captured.compareAndSet(null, e)) {
                            rejected.countDown();
                        }
                    } catch (Throwable ignored) {
                        // fermeture ultérieure du moteur : sans intérêt pour ce test
                    }
                });
                threads.add(th);
            }
            start.countDown();
            assertTrue(rejected.await(5, TimeUnit.SECONDS), "au moins un rejet QUEUE_FULL attendu");
            InferenceBusyException busy = captured.get();
            // File ~30 + en vol 1 ; plafond ColBERT = 1 → ~30 lots × 1,04 s ≈ 30 s (plafonné 60).
            // Le dénominateur dense (64) donnerait 7 s : le test les distingue.
            assertTrue(busy.retryAfterSeconds() >= 15 && busy.retryAfterSeconds() <= 60,
                    "Retry-After par tête ColBERT attendu ≥ 15, reçu : " + busy.retryAfterSeconds());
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

    // ---- v0.3 : groupement par tête ----

    /** Moteur multi-têtes de test : chaque appel enregistre (tête, textes) et s'auto-vérifie
     *  que ses textes appartiennent bien à sa tête — un lot mixte serait détecté. */
    static final class MultiHeadRecorder implements MultiHeadEmbeddingEngine {

        record Call(OutputHeads head, List<String> texts) {
        }

        final List<Call> calls = new CopyOnWriteArrayList<>();
        final HashEmbeddingEngine inner = new HashEmbeddingEngine(8);

        private void verify(OutputHeads head, List<String> texts) {
            String prefix = switch (head) {
                case DENSE -> "dense-";
                case SPARSE -> "sparse-";
                case COLBERT -> "colbert-";
            };
            for (String t : texts) {
                if (!t.startsWith(prefix)) {
                    throw new AssertionError("lot MIXTE : tête " + head + " a reçu « " + t + " »");
                }
            }
        }

        @Override
        public EmbeddingBatch embedBatch(List<String> texts) {
            verify(OutputHeads.DENSE, texts);
            calls.add(new Call(OutputHeads.DENSE, texts));
            return inner.embedBatch(texts);
        }

        @Override
        public HeadBatch embedHeads(List<String> texts, OutputHeads head) {
            verify(head, texts);
            calls.add(new Call(head, texts));
            EmbeddingBatch dense = inner.embedBatch(texts);
            return switch (head) {
                case DENSE -> new HeadBatch(head, dense.vectors(), java.util.List.of(), java.util.List.of(), dense.tokenCounts());
                case SPARSE -> {
                    java.util.List<SparseVector> sparse = new java.util.ArrayList<>(texts.size());
                    for (int i = 0; i < texts.size(); i++) {
                        sparse.add(new SparseVector(new int[]{i + 1}, new float[]{0.5f}));
                    }
                    yield new HeadBatch(head, java.util.List.of(), sparse, java.util.List.of(), dense.tokenCounts());
                }
                case COLBERT -> {
                    java.util.List<ColbertVector> colbert = new java.util.ArrayList<>(texts.size());
                    for (int i = 0; i < texts.size(); i++) {
                        colbert.add(new ColbertVector(new float[][]{{0.25f, 0.5f, 0.75f, 1f, 0, 0, 0, 0}}));
                    }
                    yield new HeadBatch(head, java.util.List.of(), java.util.List.of(), colbert, dense.tokenCounts());
                }
            };
        }

        @Override
        public java.util.Set<OutputHeads> availableHeads() {
            return java.util.Set.of(OutputHeads.DENSE, OutputHeads.SPARSE, OutputHeads.COLBERT);
        }

        @Override
        public java.util.Set<String> modelOutputNames() {
            return java.util.Set.of("dense_vecs", "sparse_vecs", "colbert_vecs");
        }

        @Override
        public String name() {
            return "mh-rec";
        }

        @Override
        public int dimension() {
            return 8;
        }
    }

    @Test
    void multiHeadRequestsAreNeverMixedAndAllServed() throws Exception {
        MultiHeadRecorder rec = new MultiHeadRecorder();
        int dense = 6;
        int sparse = 5;
        int colbert = 3;
        int total = dense + sparse + colbert;
        try (DynamicBatchingEngine engine = new DynamicBatchingEngine(rec, 8, 2, 64, 5_000, 1_000_000)) {
            java.util.concurrent.ExecutorService pool = java.util.concurrent.Executors.newFixedThreadPool(8);
            List<java.util.concurrent.Future<Object>> futures = new java.util.ArrayList<>();
            try {
                for (int i = 0; i < dense; i++) {
                    int j = i;
                    futures.add(pool.submit(() -> engine.embedBatch(List.of("dense-" + j))));
                }
                for (int i = 0; i < sparse; i++) {
                    int j = i;
                    futures.add(pool.submit(() -> engine.embedHeads(List.of("sparse-" + j), OutputHeads.SPARSE)));
                }
                for (int i = 0; i < colbert; i++) {
                    int j = i;
                    futures.add(pool.submit(() -> engine.embedHeads(List.of("colbert-" + j), OutputHeads.COLBERT)));
                }
                for (java.util.concurrent.Future<Object> f : futures) {
                    Object result = f.get(10, TimeUnit.SECONDS);
                    assertNotNull(result);
                    if (result instanceof EmbeddingBatch b) {
                        assertEquals(1, b.vectors().size());
                    } else if (result instanceof HeadBatch hb) {
                        assertEquals(1, hb.size());
                    } else {
                        throw new AssertionError("type inattendu : " + result.getClass());
                    }
                }
            } finally {
                pool.shutdown();
            }
        }
        // Toutes les requêtes servies, sans aucun lot mixte (l'auto-vérification du recorder
        // aurait levé une AssertionError propagée aux futures) et sans perte.
        int served = 0;
        for (MultiHeadRecorder.Call c : rec.calls) {
            served += c.texts().size();
        }
        assertEquals(total, served, "chaque texte doit être servi exactement une fois");
        assertTrue(rec.calls.size() >= 3, "les trois têtes doivent produire des lots séparés (reçu : "
                + rec.calls.size() + " appels)");
    }

    @Test
    void oversizedSingleHeadRequestIsProcessedWhole() throws Exception {
        // Une requête seule plus grosse que le plafond de sa tête part ENTIÈRE (le moteur
        // ONNX découpe en interne) — jamais de famine en spillover.
        MultiHeadRecorder rec = new MultiHeadRecorder();
        try (DynamicBatchingEngine engine = new DynamicBatchingEngine(rec, 4, 2, 16, 5_000, 1_000_000)) {
            List<String> many = new java.util.ArrayList<>();
            for (int i = 0; i < 10; i++) {
                many.add("colbert-" + i);
            }
            HeadBatch hb = engine.embedHeads(many, OutputHeads.COLBERT);
            assertEquals(10, hb.size());
            assertEquals(1, rec.calls.size());
            assertEquals(10, rec.calls.get(0).texts().size());
        }
    }

    // ---- C-A6 : résultat moteur trop court => lot entier en erreur, jamais de tranches mal alignées ----

    /** Moteur qui renvoie n−1 vecteurs : le résultat ne correspond pas au lot soumis. */
    static final class ShortResultEngine implements EmbeddingEngine {
        final HashEmbeddingEngine inner = new HashEmbeddingEngine(8);

        @Override
        public EmbeddingBatch embedBatch(List<String> texts) {
            EmbeddingBatch full = inner.embedBatch(texts);
            int n = full.vectors().size() - 1;
            return new EmbeddingBatch(full.vectors().subList(0, n),
                    java.util.Arrays.copyOf(full.tokenCounts(), n),
                    java.util.Arrays.copyOf(full.truncated(), n));
        }

        @Override
        public String name() {
            return "short";
        }

        @Override
        public int dimension() {
            return 8;
        }
    }

    /** Moteur multi-têtes qui renvoie n−1 entrées pour la tête demandée. */
    static final class ShortResultMultiHeadEngine implements MultiHeadEmbeddingEngine {
        @Override
        public EmbeddingBatch embedBatch(List<String> texts) {
            return new HashEmbeddingEngine(8).embedBatch(texts);
        }

        @Override
        public HeadBatch embedHeads(List<String> texts, OutputHeads head) {
            int n = texts.size() - 1;
            List<float[]> dense = new java.util.ArrayList<>();
            List<SparseVector> sparse = new java.util.ArrayList<>();
            List<ColbertVector> colbert = new java.util.ArrayList<>();
            for (int i = 0; i < n; i++) {
                switch (head) {
                    case DENSE -> dense.add(new float[]{1f, 0f, 0f, 0f, 0f, 0f, 0f, 0f});
                    case SPARSE -> sparse.add(new SparseVector(new int[]{1}, new float[]{1f}));
                    case COLBERT -> colbert.add(new ColbertVector(new float[][]{{1f, 0f, 0f, 0f, 0f, 0f, 0f, 0f}}));
                }
            }
            return new HeadBatch(head, dense, sparse, colbert, new int[n], new boolean[n]);
        }

        @Override
        public java.util.Set<OutputHeads> availableHeads() {
            return java.util.Set.of(OutputHeads.DENSE, OutputHeads.SPARSE, OutputHeads.COLBERT);
        }

        @Override
        public java.util.Set<String> modelOutputNames() {
            return java.util.Set.of("dense_vecs", "sparse_vecs", "colbert_vecs");
        }

        @Override
        public String name() {
            return "short-mh";
        }

        @Override
        public int dimension() {
            return 8;
        }
    }

    @Test
    void denseResultSizeMismatchFailsTheWholeBatchCleanly() {
        // C-A6 : n−1 vecteurs pour 2 textes → erreur explicite, jamais de subList silencieuse.
        try (DynamicBatchingEngine engine = new DynamicBatchingEngine(
                new ShortResultEngine(), 8, 2, 8, 5_000, 1_000_000)) {
            IllegalStateException err = assertThrows(IllegalStateException.class,
                    () -> engine.embedBatch(List.of("a", "b")));
            assertEquals("engine result size mismatch", err.getMessage());
        }
    }

    /** Moteur de test « ONNX-like » : un lot en cours n'échoue PAS sur l'interrupt de close(). */
    static final class IgnoreInterruptEngine implements EmbeddingEngine {
        final HashEmbeddingEngine inner = new HashEmbeddingEngine(8);

        @Override
        public EmbeddingBatch embedBatch(List<String> texts) {
            boolean interrupted = Thread.interrupted();
            try {
                return inner.embedBatch(texts);
            } finally {
                if (interrupted) {
                    Thread.currentThread().interrupt();
                }
            }
        }

        @Override
        public String name() {
            return "ignore-interrupt";
        }

        @Override
        public int dimension() {
            return 8;
        }
    }

    /** Moteur dont le PREMIER lot reste bloqué sur un gate (simule un lot long en cours). */
    static final class BlockingFirstEngine implements EmbeddingEngine {
        final HashEmbeddingEngine inner = new HashEmbeddingEngine(8);
        final CountDownLatch entered = new CountDownLatch(1);
        final CountDownLatch gate = new CountDownLatch(1);
        final java.util.concurrent.atomic.AtomicBoolean first =
                new java.util.concurrent.atomic.AtomicBoolean(true);

        @Override
        public EmbeddingBatch embedBatch(List<String> texts) {
            if (first.compareAndSet(true, false)) {
                entered.countDown();
                try {
                    gate.await();
                } catch (InterruptedException e) {
                    Thread.currentThread().interrupt();
                    throw new IllegalStateException(e);
                }
            }
            return inner.embedBatch(texts);
        }

        @Override
        public String name() {
            return "blocking-first";
        }

        @Override
        public int dimension() {
            return 8;
        }
    }

    private static void awaitDrain(DynamicBatchingEngine engine) throws InterruptedException {
        long deadline = System.nanoTime() + TimeUnit.SECONDS.toNanos(5);
        while (System.nanoTime() < deadline) {
            if (engine.queuedChars() == 0 && engine.queueDepth() == 0) {
                return;
            }
            Thread.sleep(10);
        }
        assertEquals(0, engine.queuedChars(), "queuedChars après vidange");
        assertEquals(0, engine.queueDepth(), "queueDepth après vidange");
    }

    /**
     * Moteur « ONNX-like » lent et insensible aux interrupts : un {@code session.run} natif
     * n'est pas interrompu par {@code Thread.interrupt()} ; il rend la main à sa fin.
     * 11,5 s > 10 s pour dépasser l'ancien {@code join(10_000)} de {@code close()}.
     */
    static final class SlowNonInterruptibleEngine implements EmbeddingEngine, AutoCloseable {
        final HashEmbeddingEngine inner = new HashEmbeddingEngine(8);
        final CountDownLatch entered = new CountDownLatch(1);
        final java.util.concurrent.atomic.AtomicBoolean closed =
                new java.util.concurrent.atomic.AtomicBoolean(false);
        final java.util.concurrent.atomic.AtomicBoolean batchFinished =
                new java.util.concurrent.atomic.AtomicBoolean(false);
        final long workMillis;

        SlowNonInterruptibleEngine(long workMillis) {
            this.workMillis = workMillis;
        }

        @Override
        public EmbeddingBatch embedBatch(List<String> texts) {
            entered.countDown();
            long deadline = System.nanoTime() + TimeUnit.MILLISECONDS.toNanos(workMillis);
            while (System.nanoTime() < deadline) {
                try {
                    Thread.sleep(Math.max(1, TimeUnit.NANOSECONDS.toMillis(deadline - System.nanoTime())));
                } catch (InterruptedException ignored) {
                    // Comme un run natif : l'interrupt ne coupe pas l'inférence en cours.
                    long remaining = deadline - System.nanoTime();
                    if (remaining <= 0) {
                        break;
                    }
                }
            }
            EmbeddingBatch batch = inner.embedBatch(texts);
            batchFinished.set(true);
            return batch;
        }

        @Override
        public void close() {
            closed.set(true);
        }

        @Override
        public String name() {
            return "slow-noninterruptible";
        }

        @Override
        public int dimension() {
            return 8;
        }
    }

    // ---- C-A1 + C-A3 : comptabilité exacte de la file en caractères ----

    @Test
    void timedOutItemStillCountsAgainstTheCharBudget() throws Exception {
        // C-A1 : item A (60 chars) entre en file puis expire côté client pendant un lot long.
        // Le texte mort compte ENCORE (il occupe la file) : B (60 chars) doit être REFUSÉ
        // (60 + 60 > budget 100) tant que l'ouvrier n'a pas écarté A.
        BlockingFirstEngine rec = new BlockingFirstEngine();
        DynamicBatchingEngine engine = new DynamicBatchingEngine(rec, 8, 5, 8, 100, 100);
        try {
            CompletableFuture<EmbeddingBatch> longBatch = CompletableFuture.supplyAsync(
                    () -> engine.embedBatch(List.of("L")));
            assertTrue(rec.entered.await(5, TimeUnit.SECONDS), "le worker doit être dans le lot long");

            InferenceBusyException timeout = assertThrows(InferenceBusyException.class,
                    () -> engine.embedBatch(List.of("a".repeat(60))));
            assertEquals(InferenceBusyException.Reason.WAIT_TIMEOUT, timeout.reason());

            assertEquals(60, engine.queuedChars(), "le texte mort doit rester compté dans la file");
            InferenceBusyException refused = assertThrows(InferenceBusyException.class,
                    () -> engine.embedBatch(List.of("b".repeat(60))));
            assertEquals(InferenceBusyException.Reason.QUEUE_FULL, refused.reason(),
                    "60 + 60 > 100 : l'admission doit être refusée tant que A est en file");

            // Vidange par l'ouvrier : A (annulé) est écarté, compteur et file reviennent à 0.
            rec.gate.countDown();
            awaitDrain(engine);
            assertEquals(0, engine.queuedChars());
            assertEquals(0, engine.queueDepth());
            assertNotNull(longBatch);
        } finally {
            rec.gate.countDown();
            engine.close();
        }
    }

    @Test
    void workerDrainLeavesQueuedCharsAndQueueDepthAtZero() throws Exception {
        // C-A1 (invariant) : après passage des lots, file vide ⇒ compteur 0 (aucun double décompte).
        RecordingEngine rec = new RecordingEngine();
        rec.gate.countDown();
        try (DynamicBatchingEngine engine = new DynamicBatchingEngine(rec, 8, 2, 8, 5_000, 1_000)) {
            engine.embedBatch(List.of("x".repeat(30)));
            engine.embedBatch(List.of("y".repeat(40)));
            awaitDrain(engine);
        }
    }

    @Test
    void concurrentAdmissionsNeverExceedTheCharBudget() throws Exception {
        // C-A3 : 16 admissions concurrentes de 100 chars avec budget 1000 (lot long en cours)
        // → au plus 10 admises, le reste refusé char-limit ; total admis ≤ 1000 chars.
        BlockingFirstEngine rec = new BlockingFirstEngine();
        DynamicBatchingEngine engine = new DynamicBatchingEngine(rec, 8, 5, 64, 100, 1000);
        try {
            CompletableFuture<EmbeddingBatch> longBatch = CompletableFuture.supplyAsync(
                    () -> engine.embedBatch(List.of("L")));
            assertTrue(rec.entered.await(5, TimeUnit.SECONDS), "le worker doit être dans le lot long");

            int threads = 16;
            CountDownLatch start = new CountDownLatch(1);
            CountDownLatch done = new CountDownLatch(threads);
            java.util.concurrent.atomic.AtomicInteger charLimited =
                    new java.util.concurrent.atomic.AtomicInteger();
            java.util.concurrent.atomic.AtomicInteger admitted =
                    new java.util.concurrent.atomic.AtomicInteger();
            for (int i = 0; i < threads; i++) {
                Thread.ofVirtual().start(() -> {
                    try {
                        start.await();
                        engine.embedBatch(List.of("x".repeat(100)));
                        admitted.incrementAndGet();
                    } catch (InferenceBusyException e) {
                        if (e.reason() == InferenceBusyException.Reason.QUEUE_FULL) {
                            charLimited.incrementAndGet();
                        } else {
                            admitted.incrementAndGet(); // WAIT_TIMEOUT : admise puis expirée
                        }
                    } catch (Throwable ignored) {
                        // fermeture ultérieure
                    } finally {
                        done.countDown();
                    }
                });
            }
            start.countDown();
            assertTrue(done.await(5, TimeUnit.SECONDS));
            assertTrue(charLimited.get() >= 6,
                    "au moins 6 refus char-limit attendus, reçu : " + charLimited.get());
            assertTrue(admitted.get() <= 10,
                    "admis ≤ 10 × 100 chars = 1000, reçu : " + admitted.get());
            assertTrue(engine.queuedChars() <= 1000,
                    "compteur ≤ budget, reçu : " + engine.queuedChars());

            rec.gate.countDown();
            awaitDrain(engine);
            assertNotNull(longBatch);
        } finally {
            rec.gate.countDown();
            engine.close();
        }
    }

    @Test
    void closeWaitsForTheWorkerBeforeClosingTheDelegate() throws Exception {
        // C-A2 : l'ancien close() attendait join(10 s) puis fermait le délégué SOUS le worker.
        // Ici le lot dure 11,5 s et ignore l'interrupt : close() doit attendre la fin réelle
        // du lot (join sans timeout), laisser la requête aboutir, et ne fermer le délégué
        // qu'après le retour du worker.
        SlowNonInterruptibleEngine delegate = new SlowNonInterruptibleEngine(11_500);
        DynamicBatchingEngine engine = new DynamicBatchingEngine(delegate, 8, 2, 8, 60_000, 1_000_000);
        CompletableFuture<EmbeddingBatch> inFlight =
                CompletableFuture.supplyAsync(() -> engine.embedBatch(List.of("a")));
        assertTrue(delegate.entered.await(5, TimeUnit.SECONDS), "le worker doit avoir commencé le lot");

        long start = System.nanoTime();
        engine.close();
        long elapsedMs = TimeUnit.NANOSECONDS.toMillis(System.nanoTime() - start);

        assertTrue(elapsedMs >= 11_000,
                "close() a rendu la main avant la fin du lot (" + elapsedMs + " ms) — session fermée sous le worker");
        assertTrue(delegate.batchFinished.get(),
                "le worker n'avait pas fini son lot quand close() a rendu la main");
        assertTrue(delegate.closed.get(), "le délégué doit être fermé par close()");
        EmbeddingBatch batch = inFlight.get(5, TimeUnit.SECONDS);
        assertEquals(1, batch.vectors().size(), "le lot en cours doit aboutir (succès)");
    }

    @Test
    void closeSubmitRaceNeverLeavesAClientHanging() throws Exception {
        // C-A4 : 500 courses close/submit. Un submit qui passe le check « running » puis enfile
        // APRÈS le drain final ne doit jamais attendre le wait-ms (60 s) : le re-check après
        // offer le rejette en SHUTTING_DOWN. Toute issue autre que succès / SHUTTING_DOWN /
        // WAIT_TIMEOUT, ou tout blocage > 2 s, fait échouer le test.
        for (int iter = 0; iter < 500; iter++) {
            final int it = iter;
            IgnoreInterruptEngine rec = new IgnoreInterruptEngine();
            DynamicBatchingEngine engine = new DynamicBatchingEngine(rec, 8, 2, 8, 60_000, 1_000_000);
            final DynamicBatchingEngine eng = engine;
            java.util.concurrent.atomic.AtomicReference<Throwable> failure =
                    new java.util.concurrent.atomic.AtomicReference<>();
            CountDownLatch done = new CountDownLatch(4);
            for (int k = 0; k < 4; k++) {
                final String t = "t" + k;
                Thread.ofVirtual().start(() -> {
                    try {
                        eng.embedBatch(List.of(t));
                    } catch (InferenceBusyException e) {
                        if (e.reason() != InferenceBusyException.Reason.SHUTTING_DOWN
                                && e.reason() != InferenceBusyException.Reason.WAIT_TIMEOUT) {
                            failure.compareAndSet(null, new AssertionError("cause inattendue : " + e.reason()));
                        }
                    } catch (Throwable th) {
                        failure.compareAndSet(null, th);
                    } finally {
                        done.countDown();
                    }
                });
            }
            engine.close();
            assertTrue(done.await(2, TimeUnit.SECONDS),
                    "itération " + iter + " : un submit est resté bloqué > 2 s (course close/submit)");
            assertNull(failure.get(), () -> "itération " + it + " : " + failure.get());
        }
    }

    @Test
    void headsResultSizeMismatchFailsTheWholeBatchCleanly() {
        try (DynamicBatchingEngine engine = new DynamicBatchingEngine(
                new ShortResultMultiHeadEngine(), 8, 2, 8, 5_000, 1_000_000)) {
            IllegalStateException err = assertThrows(IllegalStateException.class,
                    () -> engine.embedHeads(List.of("a", "b"), OutputHeads.SPARSE));
            assertEquals("engine result size mismatch", err.getMessage());
        }
    }
}
