package io.jingembed.embedding;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertSame;

import java.util.List;

import org.junit.jupiter.api.Test;

/** C2 (2026-12-19) : les vecteurs colbert tout-zéro (artefact EOS de l'export int8) sont filtrés. */
class OnnxEmbeddingEngineDropZeroTest {

    @Test
    void dropsAllZeroVectorsKeepsOthers() {
        float[] zero = new float[1024];
        float[] one = new float[1024];
        one[0] = 1f;
        List<float[]> out = OnnxEmbeddingEngine.dropZeroVectors(List.of(one, zero, one));
        assertEquals(2, out.size());
        assertSame(one, out.get(0));
        assertSame(one, out.get(1));
    }

    @Test
    void keepsEverythingWhenNoZero() {
        float[] a = { 0f, 1f };
        float[] b = { 1f, 0f };
        List<float[]> out = OnnxEmbeddingEngine.dropZeroVectors(List.of(a, b));
        assertEquals(2, out.size());
        assertSame(a, out.get(0));
        assertSame(b, out.get(1));
    }
}
