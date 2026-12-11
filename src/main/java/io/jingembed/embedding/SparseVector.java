package io.jingembed.embedding;

import java.util.Objects;

/**
 * Vecteur sparse (poids lexicaux bge-m3) : couples index de vocabulaire → poids,
 * index strictement croissants, poids ReLU ≥ 0. Profondément immuable.
 */
public record SparseVector(int[] indices, float[] values) {

    public SparseVector {
        Objects.requireNonNull(indices, "indices");
        Objects.requireNonNull(values, "values");
        if (indices.length != values.length) {
            throw new IllegalArgumentException("indices/values size mismatch: " + indices.length
                    + " vs " + values.length);
        }
        indices = indices.clone();
        values = values.clone();
        int previous = -1;
        for (int i = 0; i < indices.length; i++) {
            if (indices[i] <= previous) {
                throw new IllegalArgumentException("indices must be strictly increasing (at " + i
                        + ": " + indices[i] + " after " + previous + ")");
            }
            previous = indices[i];
            if (!(values[i] >= 0)) {
                throw new IllegalArgumentException("values must be ≥ 0 (at " + i + ": " + values[i] + ")");
            }
        }
    }

    public int size() {
        return indices.length;
    }
}
