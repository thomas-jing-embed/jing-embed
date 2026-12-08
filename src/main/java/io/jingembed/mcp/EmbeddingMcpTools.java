package io.jingembed.mcp;

import java.util.List;
import java.util.Map;

import jakarta.inject.Inject;

import com.fasterxml.jackson.databind.ObjectMapper;

import org.eclipse.microprofile.config.inject.ConfigProperty;
import org.jboss.logging.Logger;

import io.jingembed.embedding.EmbeddingBatch;
import io.jingembed.embedding.EmbeddingEngine;
import io.jingembed.embedding.InferenceBusyException;
import io.jingembed.embedding.Vectors;
import io.quarkiverse.mcp.server.Tool;

/**
 * Outils MCP exposés sur {@code /mcp} (Streamable HTTP).
 * Classe auto-enregistrée comme bean CDI par l'extension.
 */
public class EmbeddingMcpTools {

    private static final Logger LOG = Logger.getLogger(EmbeddingMcpTools.class);

    private static final ObjectMapper MAPPER = new ObjectMapper();

    @Inject
    EmbeddingEngine engine;

    @ConfigProperty(name = "jingembed.max-chars", defaultValue = "16384")
    int maxChars;

    @Tool(description = "Compute the embedding vector of a text with the local engine. No data leaves the machine.")
    public String embed(String text) {
        if (text == null || text.isBlank()) {
            return json(Map.of("error", "text must not be blank"));
        }
        if (text.length() > maxChars) {
            return json(Map.of("error", "text too long (max " + maxChars + " characters)"));
        }
        try {
            return json(Map.of(
                    "model", engine.name(),
                    "dimension", engine.dimension(),
                    "embedding", engine.embed(text)));
        } catch (InferenceBusyException e) {
            // La sémantique 503 n'est plus perdue côté MCP (agent-33 §5.2.6) : cause + délai de retry.
            LOG.warnf("MCP tool embed overloaded (%s): %s", e.reason(), e.getMessage());
            return json(Map.of("error", "overloaded",
                    "cause", e.reason().name().toLowerCase(),
                    "retryAfterSeconds", e.retryAfterSeconds()));
        } catch (Exception e) {
            // Message générique côté client (aligné ErrorMappers : les détails restent au log).
            LOG.errorf("MCP tool embed failed: %s", e.getMessage());
            return json(Map.of("error", "internal error"));
        }
    }

    @Tool(description = "Cosine similarity between two texts (0..1), computed locally.")
    public String similarity(String a, String b) {
        if (a == null || a.isBlank() || b == null || b.isBlank()) {
            return json(Map.of("error", "both texts must be non-blank"));
        }
        if (a.length() > maxChars || b.length() > maxChars) {
            return json(Map.of("error", "text too long (max " + maxChars + " characters)"));
        }
        try {
            // Un seul passage d'inférence pour les deux textes (batching interne).
            EmbeddingBatch batch = engine.embedBatch(List.of(a, b));
            double score = Vectors.cosine(batch.vectors().get(0), batch.vectors().get(1));
            return json(Map.of("similarity", score, "model", engine.name()));
        } catch (InferenceBusyException e) {
            LOG.warnf("MCP tool similarity overloaded (%s): %s", e.reason(), e.getMessage());
            return json(Map.of("error", "overloaded",
                    "cause", e.reason().name().toLowerCase(),
                    "retryAfterSeconds", e.retryAfterSeconds()));
        } catch (Exception e) {
            // Message générique côté client (aligné ErrorMappers : les détails restent au log).
            LOG.errorf("MCP tool similarity failed: %s", e.getMessage());
            return json(Map.of("error", "internal error"));
        }
    }

    private static String json(Object value) {
        try {
            return MAPPER.writeValueAsString(value);
        } catch (Exception e) {
            // Ne peut pas échouer pour ces structures simples ; garde-fou absolu.
            return "{\"error\":\"serialization failed\"}";
        }
    }
}
