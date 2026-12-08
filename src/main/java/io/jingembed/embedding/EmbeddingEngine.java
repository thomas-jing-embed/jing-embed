package io.jingembed.embedding;

import java.util.List;

/**
 * Contrat d'un moteur d'embeddings local.
 * Implémentations : {@code onnx} (bge-m3, CPU, inférence par lots) et {@code hash}
 * (placeholder déterministe de test).
 *
 * <p>Convention de sévérité : les implémentations <b>tronquent</b> les textes trop
 * longs (limite de tokens) et ne rejettent jamais — les rejets restent la
 * responsabilité de la couche API (HTTP 400). Le défaut n'est pas le contrat :
 * {@link #embedBatch(List)} est la primitive, {@link #embed(String)} le confort.</p>
 */
public interface EmbeddingEngine {

    /** Nom du modèle exposé aux clients (champ {@code model}). */
    String name();

    /** Dimension des vecteurs produits. */
    int dimension();

    /**
     * Calcule les vecteurs normalisés de plusieurs textes et renvoie, pour chaque
     * entrée, le nombre de tokens réellement consommés. Les moteurs capables
     * mutualisent l'inférence en un seul passage.
     */
    EmbeddingBatch embedBatch(List<String> texts);

    /** Confort : un seul texte, via un lot de taille 1. */
    default float[] embed(String text) {
        return embedBatch(List.of(text == null ? "" : text)).vectors().get(0);
    }
}
