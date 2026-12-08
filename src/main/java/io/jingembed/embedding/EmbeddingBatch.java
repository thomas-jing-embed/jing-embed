package io.jingembed.embedding;

import java.util.ArrayList;
import java.util.List;
import java.util.Objects;

/**
 * Résultat d'un lot d'embeddings : vecteurs normalisés + tokens consommés par entrée.
 * Profondément immuable : les tableaux de vecteurs sont clonés à la construction.
 */
public record EmbeddingBatch(List<float[]> vectors, int[] tokenCounts) {

    /** Copie défensive complète + invariant structurel (autant de comptes que de vecteurs). */
    public EmbeddingBatch {
        Objects.requireNonNull(vectors, "vectors");
        if (vectors.size() != tokenCounts.length) {
            throw new IllegalArgumentException("Inconsistent size: " + vectors.size()
                    + " vectors for " + tokenCounts.length + " token counts");
        }
        List<float[]> copied = new ArrayList<>(vectors.size());
        for (float[] v : vectors) {
            copied.add(Objects.requireNonNull(v, "null vector").clone());
        }
        vectors = List.copyOf(copied);
        tokenCounts = tokenCounts.clone();
    }
}
