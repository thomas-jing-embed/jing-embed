package io.jingembed.embedding;

import java.nio.file.Path;
import java.util.List;
import java.util.Locale;
import java.util.Optional;
import java.util.Set;

import jakarta.annotation.PostConstruct;
import jakarta.annotation.PreDestroy;
import jakarta.enterprise.context.ApplicationScoped;
import jakarta.inject.Inject;

import org.eclipse.microprofile.config.inject.ConfigProperty;
import org.jboss.logging.Logger;

import io.jingembed.metrics.JingMetrics;
import io.jingembed.model.ModelConfig;

/**
 * Sélecteur du moteur actif selon {@code jingembed.engine} :
 * {@code onnx} (défaut, bge-m3 téléchargé au premier démarrage) ou {@code hash} (placeholder).
 * En mode onnx, un modèle indisponible fait ÉCHOUER le démarrage — pas de repli silencieux
 * vers un moteur sans valeur sémantique. La configuration est validée au démarrage.
 */
@ApplicationScoped
public class DelegatingEmbeddingEngine implements MultiHeadEmbeddingEngine {

    private static final Logger LOG = Logger.getLogger(DelegatingEmbeddingEngine.class);

    @ConfigProperty(name = "jingembed.engine", defaultValue = "onnx")
    String engineName;

    // Dimension du moteur hash uniquement : la dimension ONNX est dérivée du modèle.
    @ConfigProperty(name = "jingembed.dim", defaultValue = "512")
    int dim;

    @ConfigProperty(name = "jingembed.model.repo", defaultValue = "gpahal/bge-m3-onnx-int8")
    String modelRepo;

    @ConfigProperty(name = "jingembed.model.file", defaultValue = "model_quantized.onnx")
    String modelFile;

    @ConfigProperty(name = "jingembed.model.extra-files", defaultValue = "tokenizer.json,sentencepiece.bpe.model")
    String extraFiles;

    @ConfigProperty(name = "jingembed.model.base-url", defaultValue = "https://huggingface.co")
    String baseUrl;

    // Commit SHA épinglé du repo par défaut (gpahal/bge-m3-onnx-int8, vérifié 2026-12-08 via
    // l'API HF) : reproductible, immunisé contre les tags mouvants main/master. Changer de
    // repo exige de mettre à jour ce SHA (sinon 404 → erreur explicite, pas de repli).
    @ConfigProperty(name = "jingembed.model.revision", defaultValue = "2b34e84df040034d4b9eabb62383a87c18955822")
    String modelRevision;

    @ConfigProperty(name = "jingembed.model.dir")
    Optional<String> modelDir;

    @ConfigProperty(name = "jingembed.max-tokens", defaultValue = "512")
    int maxTokens;

    @ConfigProperty(name = "jingembed.max-batch", defaultValue = "64")
    int maxBatch;

    @ConfigProperty(name = "jingembed.inference-slots", defaultValue = "1")
    int inferenceSlots;

    @ConfigProperty(name = "jingembed.execution-provider", defaultValue = "cpu")
    String executionProvider;

    @ConfigProperty(name = "jingembed.cuda.device-id", defaultValue = "0")
    int cudaDeviceId;

    @ConfigProperty(name = "jingembed.model.allow-unpinned", defaultValue = "false")
    boolean allowUnpinned;

    @ConfigProperty(name = "jingembed.model.expected-sha256", defaultValue = "")
    String expectedSha256;

    @ConfigProperty(name = "jingembed.batching.enabled", defaultValue = "true")
    boolean batchingEnabled;

    @ConfigProperty(name = "jingembed.batching.window-ms", defaultValue = "2")
    int batchingWindowMs;

    @ConfigProperty(name = "jingembed.batching.queue-size", defaultValue = "256")
    int batchingQueueSize;

    @ConfigProperty(name = "jingembed.batching.wait-ms", defaultValue = "60000")
    int batchingWaitMs;

    // Borne mémoire de la file en CARACTÈRES (défaut 2^25 = 33 554 432 ≈ 64 MiB de chaînes) :
    // le pire cas 256 requêtes × 64 textes × 16 k chars a été mesuré à 4,4 Go de commit
    // (2026-12-07) — cette borne le divise par 8 avant même l'admission.
    @ConfigProperty(name = "jingembed.batching.queue-char-limit", defaultValue = "33554432")
    long batchingQueueCharLimit;

    // v0.3 — têtes supplémentaires : plafond de lot ColBERT (mémoire d'arène bornée :
    // 512×1024×4 o = 2 MiB/doc → 16 docs = 32 MiB d'arène de sortie, calcul spec v0.3 §3.3)
    // et plafond d'entrées d'un vecteur sparse (charge JSON bornée).
    @ConfigProperty(name = "jingembed.colbert.max-batch", defaultValue = "16")
    int colbertMaxBatch;

    @ConfigProperty(name = "jingembed.sparse.max-entries", defaultValue = "2048")
    int sparseMaxEntries;

    @ConfigProperty(name = "jingembed.health.queue-fraction", defaultValue = "0.9")
    double healthQueueFraction;

    @ConfigProperty(name = "jingembed.health.stall-seconds", defaultValue = "30")
    long healthStallSeconds;

    // C-I3 : pas du sampler RSS Windows (lu par MemoryGauges) — validé ici avec les autres
    // jusqu'à 1 s (0 ferait spawner powershell en boucle serrée).
    @ConfigProperty(name = "jingembed.metrics.rss-refresh-seconds", defaultValue = "60")
    long rssRefreshSeconds;

    private EmbeddingEngine delegate;

    @Inject
    JingMetrics metrics;

    @PostConstruct
    void init() {
        if (maxTokens < 1) {
            throw new IllegalStateException("jingembed.max-tokens must be ≥ 1 (current value: " + maxTokens + ")");
        }
        if (maxBatch < 1) {
            throw new IllegalStateException("jingembed.max-batch must be ≥ 1 (current value: " + maxBatch + ")");
        }
        if (inferenceSlots < 1) {
            throw new IllegalStateException("jingembed.inference-slots must be ≥ 1 (current value: " + inferenceSlots + ")");
        }
        if (!"cpu".equalsIgnoreCase(executionProvider) && !"cuda".equalsIgnoreCase(executionProvider)) {
            throw new IllegalStateException("Unknown jingembed.execution-provider: '" + executionProvider
                    + "' (accepted: cpu, cuda)");
        }
        if (cudaDeviceId < 0) {
            throw new IllegalStateException("jingembed.cuda.device-id must be ≥ 0 (current value: " + cudaDeviceId + ")");
        }
        if (batchingWindowMs < 0) {
            throw new IllegalStateException("jingembed.batching.window-ms must be ≥ 0 (current value: " + batchingWindowMs + ")");
        }
        if (batchingQueueSize < 1) {
            throw new IllegalStateException("jingembed.batching.queue-size must be ≥ 1 (current value: " + batchingQueueSize + ")");
        }
        if (batchingWaitMs < 1) {
            throw new IllegalStateException("jingembed.batching.wait-ms must be ≥ 1 (current value: " + batchingWaitMs + ")");
        }
        if (batchingQueueCharLimit < 1) {
            throw new IllegalStateException("jingembed.batching.queue-char-limit must be ≥ 1 (current value: " + batchingQueueCharLimit + ")");
        }
        if (colbertMaxBatch < 1) {
            throw new IllegalStateException("jingembed.colbert.max-batch must be ≥ 1 (current value: " + colbertMaxBatch + ")");
        }
        if (sparseMaxEntries < 1) {
            throw new IllegalStateException("jingembed.sparse.max-entries must be ≥ 1 (current value: " + sparseMaxEntries + ")");
        }
        if (dim < 1) {
            throw new IllegalStateException("jingembed.dim must be ≥ 1 (current value: " + dim + ")");
        }
        if (!(healthQueueFraction > 0 && healthQueueFraction < 1)) {
            throw new IllegalStateException("jingembed.health.queue-fraction must be in (0,1) (current value: "
                    + healthQueueFraction + ")");
        }
        if (healthStallSeconds < 1) {
            throw new IllegalStateException("jingembed.health.stall-seconds must be ≥ 1 (current value: "
                    + healthStallSeconds + ")");
        }
        validateRssRefreshSeconds(rssRefreshSeconds);
        // Garde-fous sécurité (anti path traversal / SSRF / MITM) — avant toute lecture de config.
        ModelConfig.requireSafeRepo(modelRepo);
        ModelConfig.requireSafeFile(modelFile, "jingembed.model.file");
        for (String f : extraFiles.split(",")) {
            String name = f.trim();
            if (!name.isEmpty()) {
                ModelConfig.requireSafeFile(name, "jingembed.model.extra-files");
            }
        }
        ModelConfig.requireValidBaseUrl(baseUrl);
        modelRevision = ModelConfig.requireSafeRevision(modelRevision);

        if ("hash".equalsIgnoreCase(engineName)) {
            validateProviderForEngine(engineName, executionProvider);
            // Option A (spec agent-27 T11, décision lead 2026-12-08) : le moteur hash passe AUSSI
            // par le dynamic batching quand batching.enabled=true — même chemin de file/503 que
            // l'ONNX, testable en CI sans modèle (healthz enrichie, overloaded_total, chaos worker).
            delegate = batchingEnabled
                    ? new DynamicBatchingEngine(new HashEmbeddingEngine(dim), maxBatch, colbertMaxBatch,
                            batchingWindowMs, batchingQueueSize, batchingWaitMs, batchingQueueCharLimit, metrics)
                    : new HashEmbeddingEngine(dim);
            metrics.bind(delegate instanceof EngineHealthSnapshot s ? s : EngineHealthSnapshot.NO_QUEUE,
                    batchingEnabled ? batchingQueueSize : 0,
                    batchingEnabled ? batchingQueueCharLimit : 0,
                    engineName.toLowerCase(Locale.ROOT));
            LOG.warnf("Jing-Embed: hash engine active (%d dims) — placeholder with no semantic value", dim);
            return;
        }
        if (!"onnx".equalsIgnoreCase(engineName)) {
            throw new IllegalStateException("Unknown jingembed.engine: '" + engineName
                    + "' (accepted: onnx, hash)");
        }
        try {
            EmbeddingEngine onnx = OnnxEmbeddingEngine.load(resolveModelDir(), modelRepo, modelFile, extraFiles, baseUrl,
                    maxTokens, maxBatch, colbertMaxBatch, sparseMaxEntries, inferenceSlots,
                    expectedSha256, executionProvider, cudaDeviceId, allowUnpinned,
                    modelRevision);
            if (batchingEnabled) {
                DynamicBatchingEngine dyn = new DynamicBatchingEngine(onnx, maxBatch, colbertMaxBatch, batchingWindowMs,
                        batchingQueueSize, batchingWaitMs, batchingQueueCharLimit, metrics);
                delegate = dyn;
                metrics.bind(dyn, batchingQueueSize, batchingQueueCharLimit, engineName.toLowerCase(Locale.ROOT));
            } else {
                delegate = onnx;
                metrics.bind(EngineHealthSnapshot.NO_QUEUE, 0, 0, engineName.toLowerCase(Locale.ROOT));
            }
            LOG.infof("Jing-Embed: ONNX engine ready (%s, %d dims, %d tokens max, lots ≤ %d, %d slot(s), dynamic batching %s)",
                    delegate.name(), delegate.dimension(), maxTokens, maxBatch, inferenceSlots,
                    batchingEnabled ? "activé (fenêtre " + batchingWindowMs + " ms, file " + batchingQueueSize + ")" : "disabled");
        } catch (Exception e) {
            throw new IllegalStateException(
                    "Could not load ONNX engine '" + modelRepo + "' : " + e.getMessage()
                            + " — vérifiez la connexion, ou démarrez avec jingembed.engine=hash (placeholder).", e);
        }
    }

    @PreDestroy
    void destroy() {
        if (delegate instanceof AutoCloseable closeable) {
            try {
                closeable.close();
                LOG.info("Jing-Embed: engine shut down cleanly");
            } catch (Exception e) {
                LOG.warnf("Engine shutdown: %s", e.getMessage());
            }
        }
    }

    private Path resolveModelDir() {
        return modelDir.filter(s -> !s.isBlank())
                .map(Path::of)
                .orElseGet(() -> Path.of(System.getProperty("user.home"), ".jing-embed", "models"));
    }

    /** Validation pure (testable sans CDI) : cuda n'a de sens qu'avec le moteur onnx. */
    static void validateProviderForEngine(String engineName, String executionProvider) {
        if ("hash".equalsIgnoreCase(engineName) && !"cpu".equalsIgnoreCase(executionProvider)) {
            throw new IllegalStateException("jingembed.execution-provider=" + executionProvider
                    + " does not make sense with jingembed.engine=hash (engine without a model)");
        }
    }

    /** Validation pure (testable sans CDI) : un pas < 1 s ferait boucler le sampler RSS Windows. */
    static void validateRssRefreshSeconds(long seconds) {
        if (seconds < 1) {
            throw new IllegalStateException("jingembed.metrics.rss-refresh-seconds must be ≥ 1 (current value: "
                    + seconds + ")");
        }
    }

    /** Snapshot santé du moteur actif : l'état réel si le batching tourne, « sans file » sinon (hash/batching-off). */
    public EngineHealthSnapshot health() {
        return delegate instanceof EngineHealthSnapshot snapshot ? snapshot : EngineHealthSnapshot.NO_QUEUE;
    }

    @Override
    public String name() {
        return delegate.name();
    }

    @Override
    public int dimension() {
        return delegate.dimension();
    }

    @Override
    public EmbeddingBatch embedBatch(List<String> texts) {
        return delegate.embedBatch(texts);
    }

    @Override
    public Set<OutputHeads> availableHeads() {
        if (delegate instanceof MultiHeadEmbeddingEngine multi) {
            return multi.availableHeads();
        }
        return Set.of();
    }

    @Override
    public Set<String> modelOutputNames() {
        if (delegate instanceof MultiHeadEmbeddingEngine multi) {
            return multi.modelOutputNames();
        }
        return Set.of();
    }

    @Override
    public HeadBatch embedHeads(List<String> texts, OutputHeads head) {
        if (delegate instanceof MultiHeadEmbeddingEngine multi) {
            return multi.embedHeads(texts, head);
        }
        throw new IllegalArgumentException("Head " + head + " unavailable — engine without multi-head support");
    }
}
