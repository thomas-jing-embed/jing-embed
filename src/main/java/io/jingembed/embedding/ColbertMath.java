package io.jingembed.embedding;

/**
 * Math pures du rerank ColBERT et du produit scalaire sparse — testables sans modèle
 * ni runtime natif.
 *
 * <p>Sources datées : MaxSim = Khattab &amp; Zaharia, <i>ColBERT: Efficient and Effective
 * Passage Search via Contextualized Late Interaction over BERT</i>, SIGIR 2020
 * (arXiv:2004.12832) ; l'asymétrie (la somme porte sur les tokens de la REQUÊTE) est
 * celle du papier. RRF k=60 : Cormack, Clarke &amp; Büttcher, SIGIR 2009.</p>
 */
public final class ColbertMath {

    private ColbertMath() {
    }

    /**
     * MaxSim(q, d) = Σ_{i=1..|q|} max_{j=1..|d|} (q_i · d_j).
     * Vecteurs supposés L2-normalisés par token (le produit scalaire vaut alors le cosinus).
     */
    public static double maxSim(float[][] queryTokens, float[][] docTokens) {
        double total = 0;
        for (float[] q : queryTokens) {
            double best = Double.NEGATIVE_INFINITY;
            for (float[] d : docTokens) {
                double dot = 0;
                for (int k = 0; k < q.length; k++) {
                    dot += (double) q[k] * d[k];
                }
                if (dot > best) {
                    best = dot;
                }
            }
            total += best;
        }
        return total;
    }

    /**
     * Produit scalaire de deux vecteurs sparse : somme des produits des poids partagés
     * (parcours en peigne sur les index triés croissants — O(|a| + |b|)).
     */
    public static double sparseDot(SparseVector a, SparseVector b) {
        int i = 0;
        int j = 0;
        double sum = 0;
        while (i < a.indices().length && j < b.indices().length) {
            int ai = a.indices()[i];
            int bj = b.indices()[j];
            if (ai == bj) {
                sum += (double) a.values()[i] * b.values()[j];
                i++;
                j++;
            } else if (ai < bj) {
                i++;
            } else {
                j++;
            }
        }
        return sum;
    }
}
