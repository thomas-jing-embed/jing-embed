package io.jingembed.mcp;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.Map;

import jakarta.inject.Inject;

import com.fasterxml.jackson.databind.ObjectMapper;

import org.eclipse.microprofile.config.inject.ConfigProperty;
import org.jboss.logging.Logger;

import io.jingembed.embedding.ColbertMath;
import io.jingembed.embedding.ColbertVector;
import io.jingembed.embedding.EmbeddingBatch;
import io.jingembed.embedding.EmbeddingEngine;
import io.jingembed.embedding.HeadBatch;
import io.jingembed.embedding.InferenceBusyException;
import io.jingembed.embedding.MultiHeadEmbeddingEngine;
import io.jingembed.embedding.OutputHeads;
import io.jingembed.embedding.SparseVector;
import io.jingembed.embedding.Vectors;
import io.quarkiverse.mcp.server.Tool;

/**
 * Outils MCP exposés sur {@code /mcp} (Streamable HTTP).
 * Classe auto-enregistrée comme bean CDI par l'extension.
 *
 * <p>v0.3 : {@code embed_sparse}, {@code similarity_sparse} (produit scalaire des poids
 * partagés — score NON borné, contrairement au cosinus dense) et {@code rerank}
 * (MaxSim ColBERT, documents ≤ {@value #RERANK_MAX_DOCS}).</p>
 */
public class EmbeddingMcpTools {

    private static final Logger LOG = Logger.getLogger(EmbeddingMcpTools.class);

    /** Plafond de documents du rerank (coût MaxSim borné — spec v0.3 §6.3). */
    static final int RERANK_MAX_DOCS = 20;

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

    @Tool(description = "Sparse lexical weights of a text (bge-m3 sparse head): vocabulary-index → weight pairs, ascending, non-negative. Requires a 3-head model.")
    public String embed_sparse(String text) {
        if (text == null || text.isBlank()) {
            return json(Map.of("error", "text must not be blank"));
        }
        if (text.length() > maxChars) {
            return json(Map.of("error", "text too long (max " + maxChars + " characters)"));
        }
        MultiHeadEmbeddingEngine multi = multiHead();
        if (multi == null) {
            return json(Map.of("error", "sparse head unavailable in this engine (available: float)"));
        }
        try {
            HeadBatch batch = multi.embedHeads(List.of(text), OutputHeads.SPARSE);
            SparseVector sv = batch.sparse().get(0);
            List<Map<String, Object>> entries = new ArrayList<>(sv.size());
            for (int i = 0; i < sv.size(); i++) {
                entries.add(Map.of("index", sv.indices()[i], "value", sv.values()[i]));
            }
            return json(Map.of("model", engine.name(), "sparse", entries));
        } catch (InferenceBusyException e) {
            return overloaded(e);
        } catch (IllegalArgumentException e) {
            // Tête absente du modèle : erreur explicite, jamais de repli dense silencieux.
            return json(Map.of("error", "sparse head unavailable: " + e.getMessage()));
        } catch (Exception e) {
            LOG.errorf("MCP tool embed_sparse failed: %s", e.getMessage());
            return json(Map.of("error", "internal error"));
        }
    }

    @Tool(description = "Sparse dot product between two texts (shared lexical weights, UNBOUNDED — not a cosine). Requires a 3-head model.")
    public String similarity_sparse(String a, String b) {
        if (a == null || a.isBlank() || b == null || b.isBlank()) {
            return json(Map.of("error", "both texts must be non-blank"));
        }
        if (a.length() > maxChars || b.length() > maxChars) {
            return json(Map.of("error", "text too long (max " + maxChars + " characters)"));
        }
        MultiHeadEmbeddingEngine multi = multiHead();
        if (multi == null) {
            return json(Map.of("error", "sparse head unavailable in this engine (available: float)"));
        }
        try {
            HeadBatch batch = multi.embedHeads(List.of(a, b), OutputHeads.SPARSE);
            double score = ColbertMath.sparseDot(batch.sparse().get(0), batch.sparse().get(1));
            return json(Map.of("similarity_sparse", score, "model", engine.name()));
        } catch (InferenceBusyException e) {
            return overloaded(e);
        } catch (IllegalArgumentException e) {
            return json(Map.of("error", "sparse head unavailable: " + e.getMessage()));
        } catch (Exception e) {
            LOG.errorf("MCP tool similarity_sparse failed: %s", e.getMessage());
            return json(Map.of("error", "internal error"));
        }
    }

    @Tool(description = "ColBERT MaxSim rerank of documents against a query (late interaction, top_k optional). Requires a 3-head model. Max 20 documents.")
    public String rerank(String query, List<String> documents, Integer top_k) {
        if (query == null || query.isBlank()) {
            return json(Map.of("error", "query must not be blank"));
        }
        if (documents == null || documents.isEmpty()) {
            return json(Map.of("error", "documents must not be empty"));
        }
        if (documents.size() > RERANK_MAX_DOCS) {
            return json(Map.of("error", "too many documents (" + documents.size()
                    + ") — maximum is " + RERANK_MAX_DOCS));
        }
        if (query.length() > maxChars || documents.stream().anyMatch(d -> d == null || d.length() > maxChars)) {
            return json(Map.of("error", "text too long (max " + maxChars + " characters)"));
        }
        MultiHeadEmbeddingEngine multi = multiHead();
        if (multi == null) {
            return json(Map.of("error", "colbert head unavailable in this engine (available: float)"));
        }
        try {
            List<String> all = new ArrayList<>(documents.size() + 1);
            all.add(query);
            all.addAll(documents);
            HeadBatch batch = multi.embedHeads(all, OutputHeads.COLBERT);
            ColbertVector q = batch.colbert().get(0);
            List<Map<String, Object>> scores = new ArrayList<>(documents.size());
            for (int i = 0; i < documents.size(); i++) {
                double s = ColbertMath.maxSim(q.tokenVectors(), batch.colbert().get(i + 1).tokenVectors());
                scores.add(Map.of("index", i, "score", s));
            }
            scores.sort(Comparator.comparingDouble((Map<String, Object> m) -> (Double) m.get("score")).reversed());
            int k = top_k == null ? scores.size() : Math.max(0, top_k);
            return json(Map.of("scores", scores.subList(0, Math.min(k, scores.size())), "model", engine.name()));
        } catch (InferenceBusyException e) {
            return overloaded(e);
        } catch (IllegalArgumentException e) {
            return json(Map.of("error", "colbert head unavailable: " + e.getMessage()));
        } catch (Exception e) {
            LOG.errorf("MCP tool rerank failed: %s", e.getMessage());
            return json(Map.of("error", "internal error"));
        }
    }

    private MultiHeadEmbeddingEngine multiHead() {
        if (!(engine instanceof MultiHeadEmbeddingEngine multi)) {
            return null;
        }
        return multi;
    }

    private static String overloaded(InferenceBusyException e) {
        return json(Map.of("error", "overloaded",
                "cause", e.reason().name().toLowerCase(),
                "retryAfterSeconds", e.retryAfterSeconds()));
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
