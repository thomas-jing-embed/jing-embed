package io.jingembed.embedding;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

import org.junit.jupiter.api.Test;

/** Maths pures du rerank ColBERT et du produit scalaire sparse — cas calculés à la main. */
class ColbertMathTest {

    @Test
    void maxSimSingleToken() {
        // Requête [1,0] : max dot = 1 avec [1,0], 0 avec [0,1], 0.6 avec [0.6,0.8].
        float[][] q = {{1, 0}};
        assertEquals(1.0, ColbertMath.maxSim(q, new float[][]{{1, 0}}), 1e-9);
        assertEquals(0.0, ColbertMath.maxSim(q, new float[][]{{0, 1}}), 1e-9);
        assertEquals(0.6, ColbertMath.maxSim(q, new float[][]{{0.6f, 0.8f}}), 1e-6);
    }

    @Test
    void maxSimSumsOverQueryTokensOnly() {
        // Deux tokens de requête : la somme porte sur la requête (asymétrie du papier ColBERT).
        float[][] q = {{1, 0}, {0, 1}};
        float[][] d = {{1, 1}}; // cos 0.7071 avec chaque token (normalisés ? non — ici dot = 1 chacun)
        // max_j(q0·dj) = 1 ; max_j(q1·dj) = 1 → total 2.
        assertEquals(2.0, ColbertMath.maxSim(q, d), 1e-6);
    }

    @Test
    void sparseDotSharedWeights() {
        SparseVector a = new SparseVector(new int[]{2, 5, 9}, new float[]{0.5f, 0.25f, 1.0f});
        SparseVector b = new SparseVector(new int[]{1, 5, 7}, new float[]{0.9f, 4.0f, 0.1f});
        // Seul l'index 5 est partagé : 0.25 × 4 = 1.0.
        assertEquals(1.0, ColbertMath.sparseDot(a, b), 1e-9);
    }

    @Test
    void sparseDotDisjointIsZero() {
        SparseVector a = new SparseVector(new int[]{1}, new float[]{1.0f});
        SparseVector b = new SparseVector(new int[]{2}, new float[]{1.0f});
        assertEquals(0.0, ColbertMath.sparseDot(a, b), 1e-9);
    }

    @Test
    void sparseVectorRejectsUnsortedOrNegative() {
        assertThrows(IllegalArgumentException.class,
                () -> new SparseVector(new int[]{5, 2}, new float[]{1, 1}));
        assertThrows(IllegalArgumentException.class,
                () -> new SparseVector(new int[]{2, 5}, new float[]{-1, 1}));
        assertThrows(IllegalArgumentException.class,
                () -> new SparseVector(new int[]{2}, new float[]{1, 1}));
    }

    @Test
    void sparseVectorIsDeeplyImmutable() {
        int[] idx = {3};
        float[] val = {0.7f};
        SparseVector sv = new SparseVector(idx, val);
        idx[0] = 99;
        val[0] = -5;
        assertEquals(3, sv.indices()[0]);
        assertEquals(0.7f, sv.values()[0], 0f);
    }
}
