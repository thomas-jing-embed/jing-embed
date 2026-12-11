package io.jingembed.embedding;

/**
 * Têtes de sortie de bge-m3 exposées par l'API (paramètre {@code encoding_format}, v0.3).
 * {@link #DENSE} est la sortie v0.2 inchangée ; {@link #SPARSE} et {@link #COLBERT}
 * sont les deux têtes ajoutées pour la recherche hybride.
 */
public enum OutputHeads {

    /** Dense : un vecteur de dimension complète par texte (défaut, compatible v0.2). */
    DENSE,

    /** Sparse : poids lexicaux par token de vocabulaire (BM25-like), ReLU ≥ 0. */
    SPARSE,

    /** ColBERT : un vecteur par token réel — late interaction (rerank MaxSim). */
    COLBERT
}
