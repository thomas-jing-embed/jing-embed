package io.jingembed.embedding;

import java.util.Objects;

/**
 * Vecteurs ColBERT d'un texte : un vecteur par token RÉEL (jamais de padding),
 * dans l'ordre des tokens. Chaque vecteur est normalisé L2 (idempotent si le graphe
 * le fait déjà — l'export FlagEmbedding normalise par token). C2 (2026-12-19) : les
 * vecteurs tout-zéro (artefact d'export, ex. EOS nul de l'int8) sont retirés en amont.
 */
public record ColbertVector(float[][] tokenVectors) {

    public ColbertVector {
        Objects.requireNonNull(tokenVectors, "tokenVectors");
        if (tokenVectors.length == 0) {
            throw new IllegalArgumentException("tokenVectors must not be empty");
        }
        float[][] copy = new float[tokenVectors.length][];
        for (int i = 0; i < tokenVectors.length; i++) {
            copy[i] = Objects.requireNonNull(tokenVectors[i], "null token vector").clone();
        }
        tokenVectors = copy;
    }

    public int tokens() {
        return tokenVectors.length;
    }
}
