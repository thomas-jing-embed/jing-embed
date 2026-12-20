package io.jingembed.embedding;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.util.List;

import org.junit.jupiter.api.Test;

/** Couverture du chemin usage.truncated (réserve n°1 du vérificateur adverse, 2026-12-20). */
class HeadBatchTest {

    @Test
    void anyTruncatedTrueWhenOneEntryTruncated() {
        HeadBatch batch = new HeadBatch(OutputHeads.COLBERT, List.of(), List.of(),
                List.of(), new int[]{4, 14, 512}, new boolean[]{false, false, true});
        assertTrue(batch.anyTruncated());
    }

    @Test
    void anyTruncatedFalseWhenNone() {
        HeadBatch batch = new HeadBatch(OutputHeads.DENSE, List.of(new float[1024]), List.of(),
                List.of(), new int[]{7}, new boolean[]{false});
        assertFalse(batch.anyTruncated());
    }

    @Test
    void compatibilityConstructorProducesNoTruncation() {
        HeadBatch batch = new HeadBatch(OutputHeads.SPARSE, List.of(), List.of(), List.of(),
                new int[]{3, 5});
        assertFalse(batch.anyTruncated());
        assertEquals(2, batch.tokenCounts().length);
    }
}
