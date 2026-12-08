package io.jingembed.api;

import java.util.ArrayList;
import java.util.List;

import jakarta.ws.rs.BadRequestException;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;

/**
 * Requête compatible avec l'API OpenAI {@code /v1/embeddings} :
 * {@code input} accepte une chaîne ou une liste de chaînes, {@code model} est ignoré
 * (un seul moteur local à la fois). Les entrées nulles, vides et non scalaires sont
 * refusées explicitement (les tableaux de tokens OpenAI ne sont pas gérés).
 */
@JsonIgnoreProperties(ignoreUnknown = true)
public record EmbeddingsRequest(Object input, String model) {

    /** Normalise le champ {@code input} en liste de textes non nuls. */
    public List<String> texts() {
        if (input == null) {
            throw new BadRequestException("'input' is required (a string or a list of strings)");
        }
        if (input instanceof String s) {
            if (s.isEmpty()) {
                throw new BadRequestException("'input' must not be an empty string");
            }
            return List.of(s);
        }
        if (input instanceof List<?> list) {
            List<String> out = new ArrayList<>(list.size());
            for (Object o : list) {
                if (o == null) {
                    throw new BadRequestException("'input' contains a null entry");
                }
                if (!(o instanceof String || o instanceof Number || o instanceof Boolean)) {
                    throw new BadRequestException(
                            "'input' entries must be strings (OpenAI token arrays are not supported)");
                }
                String s = String.valueOf(o);
                if (s.isEmpty()) {
                    throw new BadRequestException("'input' contains an empty entry");
                }
                out.add(s);
            }
            return out;
        }
        throw new BadRequestException("'input' must be a string or a list of strings");
    }
}
