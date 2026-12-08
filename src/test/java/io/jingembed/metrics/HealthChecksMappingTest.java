package io.jingembed.metrics;

import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

import org.junit.jupiter.api.Test;

import io.jingembed.embedding.EngineHealthSnapshot;

/** Table exhaustive des états (alive × queue × chars × age), y compris le piège capacity==0 (spec §2.3). */
class HealthChecksMappingTest {

    private record Snapshot(int depth, int capacity, long chars, long charLimit,
                            boolean alive, long ageNanos) implements EngineHealthSnapshot {
        @Override public int queueDepth() { return depth; }
        @Override public int queueCapacity() { return capacity; }
        @Override public long queuedChars() { return chars; }
        @Override public long queueCharLimit() { return charLimit; }
        @Override public boolean workerAlive() { return alive; }
        @Override public long lastBatchAgeNanos() { return ageNanos; }
        @Override public long startedNanos() { return 0; }
    }

    private static final double F = 0.9;
    private static final long STALL = 30;

    @Test
    void fileVideToujoursSaineQuelQueSoitLage() {
        // File vide = âge infini autorisé (un serveur inactif ne doit jamais être dégradé).
        assertTrue(HealthEvaluator.ready(new Snapshot(0, 256, 0, 33_554_432, true, 10_000_000_000_000L), F, STALL));
    }

    @Test
    void workerMortDegradeMemeSansFile() {
        assertFalse(HealthEvaluator.ready(new Snapshot(0, 256, 0, 33_554_432, false, 0), F, STALL));
    }

    @Test
    void fileAuDessusDe90PourcentDegrade() {
        assertFalse(HealthEvaluator.ready(new Snapshot(231, 256, 0, 33_554_432, true, 0), F, STALL));
        assertTrue(HealthEvaluator.ready(new Snapshot(230, 256, 0, 33_554_432, true, 0), F, STALL));
    }

    @Test
    void charsAuDessusDe90PourcentDegrade() {
        assertFalse(HealthEvaluator.ready(new Snapshot(0, 256, 30_200_000, 33_554_432, true, 0), F, STALL));
        assertTrue(HealthEvaluator.ready(new Snapshot(0, 256, 30_198_000, 33_554_432, true, 0), F, STALL));
    }

    @Test
    void workerCoinceAvecFileNonVideDegrade() {
        // Worker VIVANT mais muet depuis > 30 s avec du travail en attente → degraded (heartbeat).
        assertFalse(HealthEvaluator.ready(new Snapshot(3, 256, 100, 33_554_432, true, 31_000_000_000L), F, STALL));
        assertTrue(HealthEvaluator.ready(new Snapshot(3, 256, 100, 33_554_432, true, 29_000_000_000L), F, STALL));
    }

    @Test
    void lePiegeCapacityZero() {
        // Piège spec §2.3 : capacity==0 (hash/batching off) ne doit JAMAIS rendre la readiness DOWN.
        assertTrue(HealthEvaluator.queueOk(new Snapshot(0, 0, 0, 0, true, 0), F));
        assertTrue(HealthEvaluator.charsOk(new Snapshot(0, 0, 0, 0, true, 0), F));
        assertTrue(HealthEvaluator.ready(new Snapshot(0, 0, 0, 0, true, 0), F, STALL));
    }
}
