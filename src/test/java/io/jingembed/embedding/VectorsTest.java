package io.jingembed.embedding;

import static org.junit.jupiter.api.Assertions.assertArrayEquals;
import static org.junit.jupiter.api.Assertions.assertEquals;

import org.junit.jupiter.api.Test;

public class VectorsTest {

    @Test
    void l2NormalizeUnit() {
        float[] v = Vectors.l2Normalize(new float[]{3f, 4f});
        assertEquals(1f, v[0] * v[0] + v[1] * v[1], 1e-6);
        assertEquals(0.6f, v[0], 1e-6);
        assertEquals(0.8f, v[1], 1e-6);
    }

    @Test
    void l2NormalizeZeroStaysZero() {
        float[] v = Vectors.l2Normalize(new float[]{0f, 0f, 0f});
        assertArrayEquals(new float[]{0f, 0f, 0f}, v);
    }

    @Test
    void cosineBasics() {
        assertEquals(1d, Vectors.cosine(new float[]{1f, 0f}, new float[]{1f, 0f}), 1e-9);
        assertEquals(0d, Vectors.cosine(new float[]{1f, 0f}, new float[]{0f, 1f}), 1e-9);
        assertEquals(0.70710678d, Vectors.cosine(new float[]{1f, 0f}, new float[]{1f, 1f}), 1e-6);
    }

    @Test
    void hashEngineDeterministicAndNormalized() {
        HashEmbeddingEngine engine = new HashEmbeddingEngine(512);
        float[] a = engine.embed("DeepSeek 鲸");
        float[] b = engine.embed("DeepSeek 鲸");
        assertArrayEquals(a, b);
        double norm = 0;
        for (float x : a) {
            norm += (double) x * x;
        }
        assertEquals(1d, norm, 1e-6);
        assertEquals(512, a.length);
    }
}
