package io.jingembed.embedding;

import java.util.List;
import java.util.Objects;

/**
 * Résultat multi-têtes d'un lot. Selon la tête demandée, UN SEUL des champs est
 * peuplé — le moteur n'élague que la sortie demandée (jamais l'union, cf. l'élagage
 * du 2026-12-07 et ses ~128 MiB d'arène par lot de 64 mesurés).
 */
public record HeadBatch(OutputHeads head, List<float[]> dense, List<SparseVector> sparse,
                        List<ColbertVector> colbert, int[] tokenCounts) {

    public HeadBatch {
        Objects.requireNonNull(head, "head");
        dense = List.copyOf(Objects.requireNonNull(dense, "dense"));
        sparse = List.copyOf(Objects.requireNonNull(sparse, "sparse"));
        colbert = List.copyOf(Objects.requireNonNull(colbert, "colbert"));
        tokenCounts = Objects.requireNonNull(tokenCounts, "tokenCounts").clone();
    }

    /** Nombre d'entrées du lot (selon la tête). */
    public int size() {
        return switch (head) {
            case DENSE -> dense.size();
            case SPARSE -> sparse.size();
            case COLBERT -> colbert.size();
        };
    }
}
