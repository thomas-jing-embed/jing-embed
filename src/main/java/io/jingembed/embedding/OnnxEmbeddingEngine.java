package io.jingembed.embedding;

import java.nio.FloatBuffer;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.Semaphore;
import java.util.concurrent.TimeUnit;

import org.jboss.logging.Logger;

import ai.djl.huggingface.tokenizers.Encoding;
import ai.djl.huggingface.tokenizers.HuggingFaceTokenizer;
import ai.onnxruntime.NodeInfo;
import ai.onnxruntime.OnnxTensor;
import ai.onnxruntime.OrtEnvironment;
import ai.onnxruntime.OrtProvider;
import ai.onnxruntime.OrtSession;
import ai.onnxruntime.TensorInfo;
import io.jingembed.model.ModelConfig;
import io.jingembed.model.ModelDownloader;

/**
 * Moteur d'embeddings ONNX en CPU (bge-m3 et dérivés XLM-RoBERTa) via ONNX Runtime.
 * Pooling dense bge-m3 : CLS + normalisation L2. Noms d'inputs/sorties découverts
 * dynamiquement (compatible export officiel fp32 et export int8 FlagEmbedding :
 * dense_vecs / sparse_vecs / colbert_vecs).
 *
 * <p>Concurrence : un sémaphore borne le nombre d'inférences simultanées (le
 * parallélisme vient du batching, pas de runs concurrents qui se disputent les
 * cœurs) ; au-delà, {@link InferenceBusyException} (HTTP 503).</p>
 */
public final class OnnxEmbeddingEngine implements EmbeddingEngine, AutoCloseable {

    private static final Logger LOG = Logger.getLogger(OnnxEmbeddingEngine.class);

    private final OrtEnvironment env;
    private final OrtSession session;
    private final HuggingFaceTokenizer tokenizer;
    private final String modelName;
    private final int dim;
    private final int maxTokens;
    private final int maxBatch;
    private final Semaphore inferenceSlots;
    private final String inputIdsName;
    private final String attentionMaskName;
    private final String outputName;

    private OnnxEmbeddingEngine(OrtEnvironment env, OrtSession session, HuggingFaceTokenizer tokenizer,
                                String modelName, int dim, int maxTokens, int maxBatch, int inferenceSlots,
                                String inputIdsName, String attentionMaskName, String outputName) {
        this.env = env;
        this.session = session;
        this.tokenizer = tokenizer;
        this.modelName = modelName;
        this.dim = dim;
        this.maxTokens = maxTokens;
        this.maxBatch = maxBatch;
        this.inferenceSlots = new Semaphore(inferenceSlots);
        this.inputIdsName = inputIdsName;
        this.attentionMaskName = attentionMaskName;
        this.outputName = outputName;
    }

    /** Charge (télécharge si besoin) le modèle, vérifie son intégrité, prépare et chauffe la session. */
    public static OnnxEmbeddingEngine load(Path modelDir, String repo, String modelFile,
                                           String extraFiles, String baseUrl,
                                           int maxTokens, int maxBatch, int inferenceSlots,
                                           String expectedSha256Spec,
                                           String executionProvider, int cudaDeviceId,
                                           boolean allowUnpinned, String revision) throws Exception {
        // 1) Fail-fast AVANT tout téléchargement : une configuration impossible doit échouer
        //    sans toucher au réseau ni au disque — et rester testable en unit sans modèle.
        OrtEnvironment env;
        try {
            env = OrtEnvironment.getEnvironment();
        } catch (UnsatisfiedLinkError e) {
            throw new IllegalStateException(
                    "ONNX Runtime native library unreadable: check the architecture and system runtimes "
                            + "(MSVC on Windows) and the artifact (onnxruntime, or the Maven "
                            + "Maven \"gpu\"). Cause : " + e.getMessage(), e);
        }
        OrtSession.SessionOptions options = new OrtSession.SessionOptions();
        options.setOptimizationLevel(OrtSession.SessionOptions.OptLevel.ALL_OPT);
        int cores = Runtime.getRuntime().availableProcessors();
        // Le parallélisme vient du batching : un run à la fois avec (cœurs - 1),
        // un cœur laissé à Vert.x / au tokenizer / au GC.
        options.setIntraOpNumThreads(Math.max(1, cores - 1));
        options.setInterOpNumThreads(1);
        if ("cuda".equalsIgnoreCase(executionProvider)) {
            // Fail-fast, jamais de repli silencieux vers CPU (règle du projet) : si CUDA est
            // demandé mais indisponible, le démarrage échoue avec la raison exacte.
            boolean cudaAvailable;
            try {
                cudaAvailable = OrtEnvironment.getAvailableProviders().contains(OrtProvider.CUDA);
            } catch (UnsatisfiedLinkError e) {
                throw new IllegalStateException(
                        "CUDA requested but the provider native failed to load: " + e.getMessage()
                                + " — vérifiez l'artefact (profil Maven \"gpu\"), l'architecture et le "
                                + "CUDA 13 runtime (cudart/cublas/curand) + cuDNN 9 installed.", e);
            }
            if (!cudaAvailable) {
                throw new IllegalStateException(
                        "jingembed.execution-provider=cuda but CUDA is unavailable. Available providers: "
                                + OrtEnvironment.getAvailableProviders()
                                + " — cuda requires the Maven \"gpu\" profile (onnxruntime_gpu 1.32.0, "
                                + "Windows/Linux x64 only), an NVIDIA Turing GPU (CC ≥ 7.5), "
                                + "driver ≥ R580 AND the CUDA 13 runtime (cudart/cublas/curand) + cuDNN 9 "
                                + "installed separately from the binary (requirements verified against the GPU jar's DT_NEEDED, "
                                + "2026-12-06). Switch back to jingembed.execution-provider=cpu.");
            }
            try {
                options.addCUDA(cudaDeviceId);
            } catch (Exception e) {
                throw new IllegalStateException("CUDA demandé (device " + cudaDeviceId
                        + ") mais l'initialisation du provider a échoué : " + e.getMessage(), e);
            }
            // Le pool intra-op est un héritage CPU : sur GPU, une seule inférence à la fois,
            // le CUDA EP parallélise en interne. Tout réglage GPU reste À MESURER.
            options.setIntraOpNumThreads(1);
            LOG.infof("CUDA execution provider requested (device %d) — performance gain not yet measured", cudaDeviceId);
        }

        Path repoDir = modelDir.resolve(repo.replace('/', '-')).normalize();
        Files.createDirectories(repoDir);
        ModelDownloader downloader = new ModelDownloader(baseUrl, repo, revision);

        java.util.LinkedHashSet<String> files = new java.util.LinkedHashSet<>();
        files.add(modelFile);
        for (String f : extraFiles.split(",")) {
            String name = f.trim();
            if (!name.isEmpty()) {
                files.add(name);
            }
        }
        files.add("tokenizer.json");

        Map<String, String> expected = ModelConfig.parseExpectedSha256(expectedSha256Spec);
        for (String f : files) {
            Path p = repoDir.resolve(f).normalize();
            if (!p.startsWith(repoDir)) {
                throw new IllegalStateException("Path outside the model directory: " + f);
            }
            if (!Files.exists(p)) {
                downloader.download(f, p);
            }
            if (!ModelConfig.verifyFileIntegrity(p, f, expected)) {
                if (!allowUnpinned) {
                    throw new IllegalStateException(
                            "Aucune empreinte SHA-256 épinglée pour " + f + " — refus de charger un "
                                    + "unverified model. Pin it in jingembed.model.expected-sha256 "
                                    + "(file=sha256, comma-separated), or explicitly accept "
                                    + "the risk with jingembed.model.allow-unpinned=true.");
                }
                LOG.warnf("No SHA-256 fingerprint pinned for %s — loading accepted via jingembed.model.allow-unpinned", f);
            }
        }
        Path tokenizerPath = repoDir.resolve("tokenizer.json");

        Path modelPath = repoDir.resolve(modelFile).normalize();
        OrtSession session;
        try {
            session = env.createSession(modelPath.toString(), options);
        } catch (Exception e) {
            if ("cuda".equalsIgnoreCase(executionProvider)) {
                throw new IllegalStateException("CUDA session failed: " + e.getMessage()
                        + " — vérifiez le pilote NVIDIA ≥ R580, le runtime CUDA 13 (cudart/cublas/curand) "
                        + "+ cuDNN 9 installés, et que jingembed.cuda.device-id=" + cudaDeviceId
                        + " exists (Turing GPU CC ≥ 7.5 minimum).", e);
            }
            throw e;
        }

        HuggingFaceTokenizer tokenizer = HuggingFaceTokenizer.newInstance(tokenizerPath);

        String inputIds = requireName(session.getInputNames(), "input_ids", "inputs");
        String mask = requireName(session.getInputNames(), "attention_mask", "inputs");
        // Les exports FlagEmbedding (bge-m3) exposent dense_vecs / sparse_vecs / colbert_vecs ;
        // les exports Optimum « bruts » exposent sentence_embedding (mean-pooling) ou
        // last_hidden_state. On préfère le dense poolé FlagEmbedding, puis sentence_embedding.
        String output = findName(session.getOutputNames(), "dense_vecs");
        if (output == null) {
            output = findName(session.getOutputNames(), "sentence_embedding");
        }
        if (output == null) {
            output = findName(session.getOutputNames(), "last_hidden_state");
        }
        if (output == null) {
            output = session.getOutputNames().iterator().next();
        }
        if (findName(session.getOutputNames(), "dense_vecs") == null) {
            LOG.warnf("Modèle sans sortie dense_vecs (espace FlagEmbedding) — sortie dense utilisée : %s. "
                    + "ATTENTION : l'espace d'embedding DIFFÈRE de l'int8 par défaut (cos ≈ 0,98, mesuré "
                    + "2026-12-08) — ne jamais mélanger les deux espaces dans un même index.", output);
        }
        LOG.infof("Model outputs: %s — dense output in use: %s", session.getOutputNames(), output);

        int dim = inferDim(session, output);
        // Nom canonique : repo + fichier — deux configs différentes ne peuvent pas porter le même id.
        String modelName = repo + "/" + modelFile;
        LOG.infof("ONNX session created: %s — inputs [%s, %s], output %s [.., %d], batches ≤ %d, %d inference slot(s)",
                modelName, inputIds, mask, output, dim, maxBatch, inferenceSlots);

        OnnxEmbeddingEngine engine = new OnnxEmbeddingEngine(env, session, tokenizer, modelName, dim, maxTokens,
                maxBatch, inferenceSlots, inputIds, mask, output);
        engine.warmup();
        return engine;
    }

    /** Première inférence au démarrage : amortit l'init paresseuse des kernels et du JNI.
     *  Couvre aussi le pire cas : un lot complet de maxBatch textes dont un long sur deux
     *  (préchauffe le padding et les kernels des séquences longues). */
    private void warmup() {
        long start = System.nanoTime();
        List<String> warm = new ArrayList<>(maxBatch);
        for (int i = 0; i < maxBatch; i++) {
            warm.add(i % 2 == 0 ? "Jing-Embed warmup" : "w".repeat(maxTokens * 4));
        }
        float[] w = embedBatch(warm).vectors().get(0);
        double norm = 0;
        for (float x : w) {
            norm += (double) x * x;
        }
        LOG.infof("ONNX warmup done in %.0f ms (norm %.3f, batch %d)", (System.nanoTime() - start) / 1_000_000d,
                Math.sqrt(norm), maxBatch);
    }

    private static int inferDim(OrtSession session, String outputName) {
        try {
            NodeInfo info = session.getOutputInfo().get(outputName);
            if (info != null && info.getInfo() instanceof TensorInfo ti) {
                long[] shape = ti.getShape();
                if (shape != null && shape.length == 3 && shape[2] > 0) {
                    return (int) shape[2]; // [n, seq, dim]
                }
                if (shape != null && shape.length == 2 && shape[1] > 0) {
                    return (int) shape[1]; // [n, dim] déjà poolé
                }
            }
        } catch (Exception e) {
            LOG.debugf("Dimension unreadable from metadata: %s", e.getMessage());
        }
        return 1024; // bge-m3
    }

    private static String requireName(Iterable<String> names, String token, String what) {
        String found = findName(names, token);
        if (found == null) {
            throw new IllegalStateException(
                    "No " + what + " '" + token + "' in the model (available: " + names + ")");
        }
        return found;
    }

    private static String findName(Iterable<String> names, String token) {
        for (String n : names) {
            if (n.contains(token)) {
                return n;
            }
        }
        return null;
    }

    @Override
    public String name() {
        return modelName;
    }

    @Override
    public int dimension() {
        return dim;
    }

    /**
     * Inférence par lots : découpage en paquets de {@code maxBatch}, padding à la
     * longueur du plus long texte du paquet, UNE exécution du réseau par paquet.
     * Les tokens consommés sont les longueurs réellement envoyées au modèle.
     */
    @Override
    public EmbeddingBatch embedBatch(List<String> texts) {
        if (texts.isEmpty()) {
            return new EmbeddingBatch(List.of(), new int[0]);
        }
        boolean acquired = false;
        try {
            acquired = inferenceSlots.tryAcquire(200, TimeUnit.MILLISECONDS);
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            throw new InferenceBusyException(InferenceBusyException.Reason.SLOTS_FULL, 1, "server busy, retry shortly");
        }
        if (!acquired) {
            throw new InferenceBusyException(InferenceBusyException.Reason.SLOTS_FULL, 1, "server busy, retry shortly");
        }
        try {
            return doEmbedBatch(texts);
        } finally {
            inferenceSlots.release();
        }
    }

    private EmbeddingBatch doEmbedBatch(List<String> texts) {
        int n = texts.size();
        List<float[]> vectors = new ArrayList<>(n);
        int[] counts = new int[n];

        for (int from = 0; from < n; from += maxBatch) {
            int to = Math.min(n, from + maxBatch);
            List<String> chunk = texts.subList(from, to);
            int chunkSize = chunk.size();

            List<long[]> idsList = new ArrayList<>(chunkSize);
            List<long[]> maskList = new ArrayList<>(chunkSize);
            int maxLen = 0;
            for (int i = 0; i < chunkSize; i++) {
                String text = chunk.get(i);
                long[] ids;
                long[] mask;
                if (text == null || text.isBlank()) {
                    ids = new long[]{0};   // <s> seul : la requête vide reste calculable
                    mask = new long[]{1};
                } else {
                    // Borne le coût de tokenisation : on ne code jamais un texte bien
                    // plus long que ce que le modèle consommera (maxTokens tronque ensuite).
                    if (text.length() > (long) maxTokens * 8) {
                        text = text.substring(0, maxTokens * 8);
                    }
                    Encoding encoding = tokenizer.encode(text);
                    ids = encoding.getIds();
                    mask = encoding.getAttentionMask();
                    if (ids.length > maxTokens) {
                        LOG.debugf("Truncation: %d tokens -> %d (jingembed.max-tokens)", ids.length, maxTokens);
                        ids = Arrays.copyOf(ids, maxTokens);
                        mask = Arrays.copyOf(mask, maxTokens);
                    }
                }
                idsList.add(ids);
                maskList.add(mask);
                counts[from + i] = ids.length;
                maxLen = Math.max(maxLen, ids.length);
            }

            long[][] idsMatrix = BatchMath.pad(idsList, maxLen, 1L);   // 1 = pad_token_id
            long[][] maskMatrix = BatchMath.pad(maskList, maxLen, 0L);

            try (OnnxTensor idsTensor = OnnxTensor.createTensor(env, idsMatrix);
                 OnnxTensor maskTensor = OnnxTensor.createTensor(env, maskMatrix);
                 // Élagage des sorties : ne calcule QUE la sortie dense demandée —
                 // sans cela session.run calcule aussi sparse/colbert et les jette
                 // (~128 MiB d'arène par lot de 64, mesuré 2026-12-07).
                 OrtSession.Result result = session.run(
                         Map.of(inputIdsName, idsTensor, attentionMaskName, maskTensor),
                         Set.of(outputName))) {
                Object value = result.get(outputName).orElseThrow(() -> new IllegalStateException(
                        "Output '" + outputName + "' missing from the result — model outputs: "
                                + session.getOutputNames()));
                if (!(value instanceof OnnxTensor tensor)) {
                    throw new IllegalStateException("Unexpected model output: " + value.getClass());
                }
                long[] shape = tensor.getInfo().getShape();
                FloatBuffer buf = tensor.getFloatBuffer();
                float[][] rows;
                if (shape != null && shape.length == 3 && shape[0] == chunkSize && shape[2] == dim) {
                    // États cachés [n, seq, dim] : pooling CLS (premier token de chaque ligne).
                    rows = BatchMath.readClsRows(buf, chunkSize, (int) shape[1], dim);
                } else if (shape != null && shape.length == 2 && shape[0] == chunkSize && shape[1] == dim) {
                    // Vecteurs déjà poolés [n, dim] (dense_vecs des exports FlagEmbedding).
                    rows = BatchMath.readPooledRows(buf, chunkSize, dim);
                } else {
                    throw new IllegalStateException("Forme de sortie inattendue " + Arrays.toString(shape)
                            + " pour '" + outputName + "' — attendu [" + chunkSize + ", seq, " + dim
                            + "] or [" + chunkSize + ", " + dim + "]");
                }
                for (float[] row : rows) {
                    // Normalisation L2 : no-op pour dense_vecs (déjà normalisé), nécessaire pour
                    // les exports bruts last_hidden_state.
                    vectors.add(Vectors.l2Normalize(row));
                }
            } catch (IllegalStateException e) {
                throw e; // déjà contextualisé, ne pas ré-envelopper
            } catch (Exception e) {
                throw new IllegalStateException("ONNX inference failed: " + e.getMessage(), e);
            }
        }
        return new EmbeddingBatch(vectors, counts);
    }

    @Override
    public void close() throws Exception {
        // On ferme la SESSION, pas l'environnement global d'ORT (il pourrait être partagé).
        session.close();
    }
}
