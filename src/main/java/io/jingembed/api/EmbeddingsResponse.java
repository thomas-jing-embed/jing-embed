package io.jingembed.api;

import java.util.List;
import java.util.Map;

/** Réponse compatible avec l'API OpenAI {@code /v1/embeddings}. */
public record EmbeddingsResponse(
        String object,
        List<Data> data,
        String model,
        Map<String, Integer> usage) {

    public record Data(String object, int index, float[] embedding) {
    }
}
