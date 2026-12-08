package io.jingembed.embedding;

import java.nio.FloatBuffer;
import java.util.Arrays;
import java.util.List;

/**
 * Opérations pures de mise en lots, testables sans modèle ni runtime natif.
 */
public final class BatchMath {

    private BatchMath() {
    }

    /** Remplit une matrice {@code n × maxLen} à partir de séquences, en complétant avec {@code padValue}. */
    public static long[][] pad(List<long[]> seqs, int maxLen, long padValue) {
        long[][] matrix = new long[seqs.size()][maxLen];
        for (int i = 0; i < seqs.size(); i++) {
            long[] seq = seqs.get(i);
            int n = Math.min(seq.length, maxLen);
            System.arraycopy(seq, 0, matrix[i], 0, n);
            if (n < maxLen) {
                Arrays.fill(matrix[i], n, maxLen, padValue);
            }
        }
        return matrix;
    }

    /**
     * Lit {@code n} vecteurs de dimension {@code dim} dans un buffer plat
     * {@code [n, dim]} (sortie déjà poolée, ex. {@code dense_vecs}).
     */
    public static float[][] readPooledRows(FloatBuffer buf, int n, int dim) {
        require(buf, (long) n * dim);
        float[][] out = new float[n][dim];
        for (int i = 0; i < n; i++) {
            int base = i * dim;
            for (int j = 0; j < dim; j++) {
                out[i][j] = buf.get(base + j);
            }
        }
        return out;
    }

    /**
     * Lit le vecteur CLS (premier token) de chaque ligne d'un buffer plat
     * {@code [n, seq, dim]} (sortie « états cachés » des exports bruts).
     */
    public static float[][] readClsRows(FloatBuffer buf, int n, int seq, int dim) {
        require(buf, (long) n * seq * dim);
        float[][] out = new float[n][dim];
        for (int i = 0; i < n; i++) {
            int base = i * seq * dim;
            for (int j = 0; j < dim; j++) {
                out[i][j] = buf.get(base + j);
            }
        }
        return out;
    }

    private static void require(FloatBuffer buf, long expected) {
        if (buf.remaining() < expected) {
            throw new IllegalStateException("Model output too small (" + buf.remaining()
                    + " values < " + expected + " expected) — incompatible model?");
        }
    }
}
