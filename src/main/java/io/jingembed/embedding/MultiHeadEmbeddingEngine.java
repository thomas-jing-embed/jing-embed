package io.jingembed.embedding;

import java.util.List;
import java.util.Set;

/**
 * Extension d'un moteur capable de servir plusieurs têtes de bge-m3 (v0.3).
 * Le chemin dense seul (v0.2) reste strictement inchangé via {@link #embedBatch(List)}.
 */
public interface MultiHeadEmbeddingEngine extends EmbeddingEngine {

    /** Têtes réellement présentes dans le modèle chargé — jamais d'union présumée. */
    Set<OutputHeads> availableHeads();

    /** Calcule la tête demandée pour un lot ; erreur explicite si la tête est absente du modèle. */
    HeadBatch embedHeads(List<String> texts, OutputHeads head);
}
