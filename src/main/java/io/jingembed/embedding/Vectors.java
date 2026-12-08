package io.jingembed.embedding;

/**
 * Utilitaires vectoriels purs (testables sans modèle ni runtime natif).
 */
public final class Vectors {

    private Vectors() {
    }

    /** Normalise L2 en place ; un vecteur nul reste nul. */
    public static float[] l2Normalize(float[] v) {
        double norm = 0;
        for (float x : v) {
            norm += (double) x * x;
        }
        norm = Math.sqrt(norm);
        if (norm > 0) {
            for (int i = 0; i < v.length; i++) {
                v[i] = (float) (v[i] / norm);
            }
        }
        return v;
    }

    /** Cosinus entre deux vecteurs, borné à [0, 1] (usage similarité). */
    public static double cosine(float[] a, float[] b) {
        double dot = 0;
        double na = 0;
        double nb = 0;
        for (int i = 0; i < a.length; i++) {
            dot += (double) a[i] * b[i];
            na += (double) a[i] * a[i];
            nb += (double) b[i] * b[i];
        }
        double denom = Math.sqrt(na) * Math.sqrt(nb);
        if (denom == 0) {
            return 0;
        }
        return Math.max(0d, Math.min(1d, dot / denom));
    }
}
