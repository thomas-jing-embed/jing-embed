package io.jingembed.embedding;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.util.List;

import org.junit.jupiter.api.Test;

class HealthSnapshotTest {

    @Test
    void noQueueEstSainSansFile() {
        EngineHealthSnapshot s = EngineHealthSnapshot.NO_QUEUE;
        assertEquals(0, s.queueCapacity());
        assertEquals(0, s.queueDepth());
        assertEquals(0, s.queuedChars());
        assertEquals(0, s.queueCharLimit());
        assertTrue(s.workerAlive());
    }

    @Test
    void moteurReelExposeSonEtatApresUnLot() throws Exception {
        try (var engine = new DynamicBatchingEngine(new HashEmbeddingEngine(512), 8, 2, 64, 60_000, 1_000_000)) {
            // Un lot passe → l'ouvrier a tourné (workerAlive=true), le heartbeat est frais.
            EmbeddingBatch result = engine.embedBatch(List.of("a", "b"));
            assertEquals(2, result.vectors().size());
            assertTrue(engine.workerAlive());
            assertEquals(0, engine.queueDepth());
            assertEquals(64, engine.queueCapacity());
            assertEquals(1_000_000, engine.queueCharLimit());
            assertTrue(engine.lastBatchAgeNanos() >= 0);
            assertTrue(engine.startedNanos() > 0);
        }
    }

    @Test
    void workerMortApresClose() throws Exception {
        var engine = new DynamicBatchingEngine(new HashEmbeddingEngine(512), 8, 2, 64, 60_000, 1_000_000);
        engine.close();
        // close() joint l'ouvrier : la sortie de boucle a posé workerAlive=false.
        assertTrue(!engine.workerAlive());
    }
}
