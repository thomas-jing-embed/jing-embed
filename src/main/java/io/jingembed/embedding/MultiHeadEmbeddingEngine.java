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

    /**
     * Noms de sorties RÉELS du graphe (diagnostic du 400 « tête absente », C3 2026-12-19) :
     * des exports tiers exposent dense/sparse/colbert sous d'autres noms que
     * dense_vecs/sparse_vecs/colbert_vecs — le message d'erreur doit lister la vérité du graphe.
     * ABSTRAITE volontairement (pas de default) : les wrappers (batching, délégation) doivent
     * la déléguer explicitement — une méthode default serait héritée par le proxy CDI et
     * masquerait l'absence de délégation (mesuré 2026-12-20, « model outputs: [] »).
     */
    Set<String> modelOutputNames();

    /** Calcule la tête demandée pour un lot ; erreur explicite si la tête est absente du modèle. */
    HeadBatch embedHeads(List<String> texts, OutputHeads head);
}
