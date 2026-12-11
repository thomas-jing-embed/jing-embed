package io.jingembed.api;

import java.util.List;
import java.util.Map;

import com.fasterxml.jackson.annotation.JsonInclude;

/**
 * Réponse compatible avec l'API OpenAI {@code /v1/embeddings}.
 *
 * <p>v0.3 : selon {@code encoding_format}, chaque entrée porte soit {@code embedding}
 * (dense, v0.2 inchangé), soit {@code sparse} (liste de couples index→valeur croissants),
 * soit {@code colbert} (un vecteur par token réel) — les champs absents sont OMIS
 * (pas de nulls : le format dense reste byte-compatible v0.2).</p>
 */
public record EmbeddingsResponse(
        String object,
        List<Data> data,
        String model,
        Map<String, Integer> usage) {

    /** Une entrée de la liste {@code data} : dense OU sparse OU colbert (jamais deux à la fois). */
    @JsonInclude(JsonInclude.Include.NON_NULL)
    public record Data(
            String object,
            int index,
            float[] embedding,
            List<SparseEntry> sparse,
            float[][] colbert,
            Integer tokens) {

        public static Data dense(int index, float[] embedding) {
            return new Data("embedding", index, embedding, null, null, null);
        }

        public static Data sparse(int index, List<SparseEntry> entries) {
            return new Data("embedding", index, null, entries, null, null);
        }

        public static Data colbert(int index, float[][] vectors, int tokens) {
            return new Data("embedding", index, null, null, vectors, tokens);
        }
    }

    /** Couple index de vocabulaire → poids lexical (format TEI /embed_sparse, ordre croissant). */
    public record SparseEntry(int index, float value) {
    }
}
