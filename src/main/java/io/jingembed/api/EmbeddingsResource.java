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
import jakarta.ws.rs.core.Response;

import org.eclipse.microprofile.config.inject.ConfigProperty;
import org.jboss.logging.Logger;

import io.jingembed.embedding.ColbertVector;
import io.jingembed.embedding.DelegatingEmbeddingEngine;
import io.jingembed.embedding.EmbeddingBatch;
import io.jingembed.embedding.EmbeddingEngine;
import io.jingembed.embedding.EngineHealthSnapshot;
import io.jingembed.embedding.HeadBatch;
import io.jingembed.embedding.MultiHeadEmbeddingEngine;
import io.jingembed.embedding.OutputHeads;
import io.jingembed.embedding.SparseVector;
import io.jingembed.metrics.HealthEvaluator;
import io.quarkus.runtime.StartupEvent;
import io.smallrye.common.annotation.RunOnVirtualThread;

@Path("/v1")
public class EmbeddingsResource {

    private static final Logger LOG = Logger.getLogger(EmbeddingsResource.class);

    /** C-C4 : timestamp du modèle, stable d'un appel à l'autre (OpenAI : created ≠ maintenant). */
    private final long modelCreated = System.currentTimeMillis() / 1000;

    @Inject
    EmbeddingEngine engine;

    @ConfigProperty(name = "jingembed.max-batch", defaultValue = "64")
    int maxBatch;

    // v0.3 : plafond de lot de la tête ColBERT (mémoire d'arène bornée — spec v0.3 §3.3).
    @ConfigProperty(name = "jingembed.colbert.max-batch", defaultValue = "16")
    int colbertMaxBatch;

    @ConfigProperty(name = "jingembed.max-chars", defaultValue = "16384")
    int maxChars;

    @Inject
    DelegatingEmbeddingEngine delegating;

    @ConfigProperty(name = "jingembed.health.queue-fraction", defaultValue = "0.9")
    double healthQueueFraction;

    @ConfigProperty(name = "jingembed.health.stall-seconds", defaultValue = "30")
    long healthStallSeconds;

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
        OutputHeads head = request.outputHead();
        int headMaxBatch = head == OutputHeads.COLBERT ? colbertMaxBatch : maxBatch;
        if (texts.size() > headMaxBatch) {
            String key = head == OutputHeads.COLBERT ? "jingembed.colbert.max-batch" : "jingembed.max-batch";
            throw new BadRequestException("Too many entries (" + texts.size()
                    + ") — maximum is " + headMaxBatch + " for encoding_format "
                    + (request.encodingFormat() == null ? "float" : request.encodingFormat()) + " (" + key + ")");
        }
        for (String text : texts) {
            if (text.length() > maxChars) {
                throw new BadRequestException("Entry too long (" + text.length()
                        + " characters) — maximum is " + maxChars + " (jingembed.max-chars)");
            }
        }

        if (head == OutputHeads.DENSE) {
            EmbeddingBatch batch = engine.embedBatch(texts);
            List<EmbeddingsResponse.Data> data = new ArrayList<>(texts.size());
            int tokens = 0;
            for (int i = 0; i < texts.size(); i++) {
                data.add(EmbeddingsResponse.Data.dense(i, batch.vectors().get(i)));
                tokens += batch.tokenCounts()[i];
            }
            // usage.truncated : vrai si AU MOINS un texte a été tronqué à max-tokens —
            // le défaut silencieux d'agent-26 est corrigé ici (jamais de troncature muette).
            return new EmbeddingsResponse("list", data, engine.name(),
                    Map.of("prompt_tokens", tokens, "total_tokens", tokens,
                            "truncated", batch.anyTruncated()));
        }
        // Têtes sparse/colbert (v0.3) : jamais de repli silencieux vers le dense — le moteur
        // doit déclarer la tête disponible, sinon 400 explicite nommant les sorties réelles.
        if (!(engine instanceof MultiHeadEmbeddingEngine multi)) {
            throw new BadRequestException("encoding_format " + request.encodingFormat()
                    + " is not supported by this engine (available: float)");
        }
        if (!multi.availableHeads().contains(head)) {
            throw new BadRequestException("encoding_format " + request.encodingFormat()
                    + " is not available in this model — available heads: "
                    + multi.availableHeads()
                    + " — model outputs: " + multi.modelOutputNames()
                    + " (a head is served only when the graph exposes dense_vecs / sparse_vecs / colbert_vecs)");
        }
        HeadBatch batch = multi.embedHeads(texts, head);
        List<EmbeddingsResponse.Data> data = new ArrayList<>(texts.size());
        int tokens = 0;
        for (int i = 0; i < texts.size(); i++) {
            switch (head) {
                case SPARSE -> {
                    SparseVector sv = batch.sparse().get(i);
                    List<EmbeddingsResponse.SparseEntry> entries = new ArrayList<>(sv.size());
                    for (int k = 0; k < sv.size(); k++) {
                        entries.add(new EmbeddingsResponse.SparseEntry(sv.indices()[k], sv.values()[k]));
                    }
                    data.add(EmbeddingsResponse.Data.sparse(i, entries));
                }
                case COLBERT -> {
                    ColbertVector cv = batch.colbert().get(i);
                    data.add(EmbeddingsResponse.Data.colbert(i, cv.tokenVectors(), cv.tokens()));
                }
                default -> throw new IllegalStateException("Unreachable head " + head);
            }
            tokens += batch.tokenCounts()[i];
        }
        return new EmbeddingsResponse("list", data, engine.name(),
                Map.of("prompt_tokens", tokens, "total_tokens", tokens,
                        "truncated", batch.anyTruncated()));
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
                        "created", modelCreated,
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
    @Produces(MediaType.APPLICATION_JSON)
    public Response healthz() {
        return healthBody(delegating.health());
    }

    @GET
    @Path("/ready")
    @Produces(MediaType.APPLICATION_JSON)
    public Response ready() {
        return healthBody(delegating.health());
    }

    /**
     * Corps partagé healthz/ready (spec agent-27 §2.2) : 200 + « ok » si toutes les conditions
     * tiennent, 503 + « degraded » sinon — le corps JSON complet est renvoyé dans les deux cas.
     */
    private Response healthBody(EngineHealthSnapshot s) {
        boolean ok = HealthEvaluator.ready(s, healthQueueFraction, healthStallSeconds);
        Map<String, Object> body = Map.of(
                "status", ok ? "ok" : "degraded",
                "workerAlive", s.workerAlive(),
                "queueDepth", s.queueDepth(),
                "queueCapacity", s.queueCapacity(),
                "queuedChars", s.queuedChars(),
                "queueCharLimit", s.queueCharLimit(),
                "lastBatchAgeMs", s.lastBatchAgeNanos() / 1_000_000L,
                "uptimeSeconds", (System.nanoTime() - s.startedNanos()) / 1_000_000_000L);
        return Response.status(ok ? 200 : 503).entity(body).build();
    }
}
