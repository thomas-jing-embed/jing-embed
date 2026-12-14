package io.jingembed.api;

import java.util.ArrayList;
import java.util.List;

import jakarta.ws.rs.BadRequestException;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import com.fasterxml.jackson.annotation.JsonProperty;

import io.jingembed.embedding.OutputHeads;

/**
 * Requête compatible avec l'API OpenAI {@code /v1/embeddings} :
 * {@code input} accepte une chaîne ou une liste de chaînes, {@code model} est ignoré
 * (un seul moteur local à la fois). Les entrées nulles, vides et non scalaires sont
 * refusées explicitement (les tableaux de tokens OpenAI ne sont pas gérés).
 *
 * <p>v0.3 : {@code encoding_format} ∈ {@code float} (défaut, v0.2 inchangé) |
 * {@code sparse} | {@code multivector} (ColBERT) — extension du bouton OpenAI
 * ({@code float}/{@code base64}) vers les têtes bge-m3.</p>
 */
@JsonIgnoreProperties(ignoreUnknown = true)
public record EmbeddingsRequest(Object input, String model,
                                @JsonProperty("encoding_format") String encodingFormat) {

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

    /** Longueur maximale de l'écho d'une valeur invalide dans un message 400 (C-C6). */
    private static final int ECHO_MAX_CHARS = 64;

    /** Tronque l'écho d'un champ invalide : borne la taille du message quelle que soit l'entrée. */
    private static String echo(String value) {
        return value.length() <= ECHO_MAX_CHARS
                ? value
                : value.substring(0, ECHO_MAX_CHARS) + "…(tronqué)";
    }

    /** Tête de sortie demandée : {@code float} (défaut) → dense, {@code sparse}, {@code multivector} → ColBERT. */
    public OutputHeads outputHead() {
        if (encodingFormat == null || encodingFormat.isBlank() || "float".equalsIgnoreCase(encodingFormat)) {
            return OutputHeads.DENSE;
        }
        if ("sparse".equalsIgnoreCase(encodingFormat)) {
            return OutputHeads.SPARSE;
        }
        if ("multivector".equalsIgnoreCase(encodingFormat)) {
            return OutputHeads.COLBERT;
        }
        throw new BadRequestException("Unknown encoding_format '" + echo(encodingFormat)
                + "' — accepted values: float, sparse, multivector");
    }
}
