package io.jingembed.api;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;

import jakarta.enterprise.event.Observes;
import jakarta.inject.Inject;
import jakarta.ws.rs.BadRequestException;
import jakarta.ws.rs.Consumes;
import jakarta.ws.rs.GET;
import jakarta.ws.rs.POST;
import jakarta.ws.rs.Path;
import jakarta.ws.rs.Produces;
import jakarta.ws.rs.core.MediaType;

import org.eclipse.microprofile.config.inject.ConfigProperty;
import org.jboss.logging.Logger;

import io.jingembed.embedding.EmbeddingBatch;
import io.jingembed.embedding.EmbeddingEngine;
import io.quarkus.runtime.StartupEvent;
import io.smallrye.common.annotation.RunOnVirtualThread;

@Path("/v1")
public class EmbeddingsResource {

    private static final Logger LOG = Logger.getLogger(EmbeddingsResource.class);

    @Inject
    EmbeddingEngine engine;

    @ConfigProperty(name = "jingembed.max-batch", defaultValue = "64")
    int maxBatch;

    @ConfigProperty(name = "jingembed.max-chars", defaultValue = "16384")
    int maxChars;

    void onStart(@Observes StartupEvent event) {
        if (maxChars < 1) {
            throw new IllegalStateException("jingembed.max-chars must be ≥ 1 (current value: " + maxChars + ")");
        }
        LOG.infof("Jing-Embed ready — engine: %s (%d dims, batches ≤ %d, %d max characters/text)",
                engine.name(), engine.dimension(), maxBatch, maxChars);
    }

    @POST
    @Path("/embeddings")
    @Consumes(MediaType.APPLICATION_JSON)
    @Produces(MediaType.APPLICATION_JSON)
    @RunOnVirtualThread
    public EmbeddingsResponse embeddings(EmbeddingsRequest request) {
        if (request == null) {
            throw new BadRequestException("'input' is required (a string or a list of strings)");
        }
        List<String> texts = request.texts();
        if (texts.isEmpty()) {
            throw new BadRequestException("'input' must contain at least one entry");
        }
        if (texts.size() > maxBatch) {
            throw new BadRequestException("Too many entries (" + texts.size()
                    + ") — maximum is " + maxBatch + " (jingembed.max-batch)");
        }
        for (String text : texts) {
            if (text.length() > maxChars) {
                throw new BadRequestException("Entry too long (" + text.length()
                        + " characters) — maximum is " + maxChars + " (jingembed.max-chars)");
            }
        }

        EmbeddingBatch batch = engine.embedBatch(texts);
        List<EmbeddingsResponse.Data> data = new ArrayList<>(texts.size());
        int tokens = 0;
        for (int i = 0; i < texts.size(); i++) {
            data.add(new EmbeddingsResponse.Data("embedding", i, batch.vectors().get(i)));
            tokens += batch.tokenCounts()[i];
        }
        return new EmbeddingsResponse("list", data, engine.name(),
                Map.of("prompt_tokens", tokens, "total_tokens", tokens));
    }

    @GET
    @Path("/models")
    @Produces(MediaType.APPLICATION_JSON)
    public Map<String, Object> models() {
        return Map.of(
                "object", "list",
                "data", List.of(Map.of(
                        "id", engine.name(),
                        "object", "model",
                        "created", System.currentTimeMillis() / 1000,
                        "owned_by", "jing-embed",
                        "type", "embedding")));
    }

    @GET
    @Path("/health")
    @Produces(MediaType.APPLICATION_JSON)
    public Map<String, Object> health() {
        return Map.of(
                "status", "ok",
                "model", engine.name(),
                "dimension", engine.dimension());
    }

    @GET
    @Path("/healthz")
    @Produces(MediaType.TEXT_PLAIN)
    public String healthz() {
        return "ok";
    }
}
