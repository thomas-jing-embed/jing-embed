package io.jingembed.embedding;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

import org.junit.jupiter.api.Test;

/**
 * C-C3 : le pré-découpage à {@code maxTokens × 8} caractères doit être visible
 * (drapeau de troncature) et testable sans modèle ni runtime ONNX.
 */
class OnnxEmbeddingEnginePreTruncationTest {

    @Test
    void shortTextIsKeptUntouched() {
        OnnxEmbeddingEngine.PreTruncation r = OnnxEmbeddingEngine.preTruncate("bonjour", 512);
        assertEquals("bonjour", r.text());
        assertFalse(r.truncated());
    }

    @Test
    void textAtTheLimitIsNotTruncated() {
        String s = "a".repeat(512 * OnnxEmbeddingEngine.PRE_TRUNC_CHARS_PER_TOKEN);
        OnnxEmbeddingEngine.PreTruncation r = OnnxEmbeddingEngine.preTruncate(s, 512);
        assertEquals(s, r.text());
        assertEquals(s.length(), r.text().length());
        assertFalse(r.truncated(), "à la limite exacte, rien n'est coupé");
    }

    @Test
    void longerTextIsCutAndFlagged() {
        String s = "a".repeat(16384);
        OnnxEmbeddingEngine.PreTruncation r = OnnxEmbeddingEngine.preTruncate(s, 512);
        assertEquals(4096, r.text().length());
        assertEquals("a".repeat(4096), r.text());
        assertTrue(r.truncated(), "la coupe doit être signalée via usage.truncated");
    }

    @Test
    void thresholdIsEightCharactersPerToken() {
        assertEquals(8, OnnxEmbeddingEngine.PRE_TRUNC_CHARS_PER_TOKEN);
    }
}
