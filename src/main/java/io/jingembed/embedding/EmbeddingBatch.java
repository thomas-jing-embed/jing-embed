package io.jingembed.embedding;

import java.util.ArrayList;
import java.util.List;
import java.util.Objects;

/**
 * Résultat d'un lot d'embeddings : vecteurs normalisés + tokens consommés par entrée
 * + drapeau de troncature par entrée (un texte plus long que {@code max-tokens} est
 * tronqué par le moteur — le client doit pouvoir le SAVOIR, plus jamais en silence).
 * Profondément immuable : les tableaux sont clonés à la construction.
 */
public record EmbeddingBatch(List<float[]> vectors, int[] tokenCounts, boolean[] truncated) {

    /** Constructeur de compatibilité : aucune entrée tronquée. */
    public EmbeddingBatch(List<float[]> vectors, int[] tokenCounts) {
        this(vectors, tokenCounts, new boolean[tokenCounts.length]);
    }

    /** Copie défensive complète + invariant structurel (mêmes tailles partout). */
    public EmbeddingBatch {
        Objects.requireNonNull(vectors, "vectors");
        if (vectors.size() != tokenCounts.length || tokenCounts.length != truncated.length) {
            throw new IllegalArgumentException("Inconsistent size: " + vectors.size()
                    + " vectors, " + tokenCounts.length + " token counts, "
                    + truncated.length + " truncation flags");
        }
        List<float[]> copied = new ArrayList<>(vectors.size());
        for (float[] v : vectors) {
            copied.add(Objects.requireNonNull(v, "null vector").clone());
        }
        vectors = List.copyOf(copied);
        tokenCounts = tokenCounts.clone();
        truncated = truncated.clone();
    }

    /** Vrai si au moins une entrée du lot a été tronquée. */
    public boolean anyTruncated() {
        for (boolean t : truncated) {
            if (t) {
                return true;
            }
        }
        return false;
    }
}
