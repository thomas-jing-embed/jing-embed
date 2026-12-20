package io.jingembed.embedding;

import java.nio.FloatBuffer;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.EnumMap;
import java.util.LinkedHashSet;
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
 * <p>v0.3 : le moteur sert plusieurs têtes ({@link MultiHeadEmbeddingEngine}), en
 * n'élaguant QUE la sortie demandée — jamais l'union (le retour à l'union coûterait
 * ~128 MiB d'arène par lot de 64, mesuré 2026-12-07).</p>
 *
 * <p>Concurrence : un sémaphore borne le nombre d'inférences simultanées (le
 * parallélisme vient du batching, pas de runs concurrents qui se disputent les
 * cœurs) ; au-delà, {@link InferenceBusyException} (HTTP 503).</p>
 */
public final class OnnxEmbeddingEngine implements MultiHeadEmbeddingEngine, AutoCloseable {

    private static final Logger LOG = Logger.getLogger(OnnxEmbeddingEngine.class);

    private final OrtEnvironment env;
    private final OrtSession session;
    private final HuggingFaceTokenizer tokenizer;
    private final String modelName;
    private final int dim;
    private final int maxTokens;
    private final int maxBatch;
    private final int colbertMaxBatch;
    private final int sparseMaxEntries;
    private final Semaphore inferenceSlots;
    private final String inputIdsName;
    private final String attentionMaskName;
    private final String outputName;
    private final Map<OutputHeads, String> headOutputs;

    private OnnxEmbeddingEngine(OrtEnvironment env, OrtSession session, HuggingFaceTokenizer tokenizer,
                                String modelName, int dim, int maxTokens, int maxBatch, int colbertMaxBatch,
                                int sparseMaxEntries, int inferenceSlots,
                                String inputIdsName, String attentionMaskName, String outputName,
                                Map<OutputHeads, String> headOutputs) {
        this.env = env;
        this.session = session;
        this.tokenizer = tokenizer;
        this.modelName = modelName;
        this.dim = dim;
        this.maxTokens = maxTokens;
        this.maxBatch = maxBatch;
        this.colbertMaxBatch = colbertMaxBatch;
        this.sparseMaxEntries = sparseMaxEntries;
        this.inferenceSlots = new Semaphore(inferenceSlots);
        this.inputIdsName = inputIdsName;
        this.attentionMaskName = attentionMaskName;
        this.outputName = outputName;
        this.headOutputs = headOutputs;
    }

    /** Charge (télécharge si besoin) le modèle, vérifie son intégrité, prépare et chauffe la session. */
    public static OnnxEmbeddingEngine load(Path modelDir, String repo, String modelFile,
                                           String extraFiles, String baseUrl,
                                           int maxTokens, int maxBatch, int colbertMaxBatch,
                                           int sparseMaxEntries, int inferenceSlots,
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

        java.util.LinkedHashSet<String> files = new LinkedHashSet<>();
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

        // IMPORTANT (bug mesuré 2026-12-12) : par défaut DJL tronque à maxLength=512 AVANT
        // qu'on puisse mesurer la longueur réelle — impossible de signaler la troncature.
        // On désactive la troncature interne et on tronque nous-mêmes (flag usage.truncated).
        HuggingFaceTokenizer tokenizer = HuggingFaceTokenizer.newInstance(tokenizerPath,
                Map.of("truncation", "false"));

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

        // v0.3 : découverte des têtes supplémentaires RÉELLEMENT présentes (jamais présumées).
        Map<OutputHeads, String> heads = new EnumMap<>(OutputHeads.class);
        heads.put(OutputHeads.DENSE, output);
        String sparse = findName(session.getOutputNames(), "sparse_vecs");
        if (sparse != null) {
            heads.put(OutputHeads.SPARSE, sparse);
        }
        String colbert = findName(session.getOutputNames(), "colbert_vecs");
        if (colbert != null) {
            heads.put(OutputHeads.COLBERT, colbert);
        }
        LOG.infof("Available heads: %s", heads.keySet());

        int dim = inferDim(session, output);
        // Nom canonique : repo + fichier — deux configs différentes ne peuvent pas porter le même id.
        String modelName = repo + "/" + modelFile;
        LOG.infof("ONNX session created: %s — inputs [%s, %s], output %s [.., %d], batches ≤ %d (colbert ≤ %d), %d inference slot(s)",
                modelName, inputIds, mask, output, dim, maxBatch, colbertMaxBatch, inferenceSlots);

        OnnxEmbeddingEngine engine = new OnnxEmbeddingEngine(env, session, tokenizer, modelName, dim, maxTokens,
                maxBatch, colbertMaxBatch, sparseMaxEntries, inferenceSlots, inputIds, mask, output, heads);
        engine.warmup();
        return engine;
    }

    /**
     * Première inférence au démarrage : un seul texte court (warmup minimal, Q2/C-B1).
     * Le lot complet d'origine (maxBatch textes dont un long sur deux) a été mesuré le
     * 2026-12-14 (T18) : 136-146 s de cold start, mémoire privée au repos 4,45 Go, puis
     * 8,69 Go après un lot dense 64×512 ; avec ce warmup minimal : cold start 8,7-10,7 s,
     * repos 1,24 Go, 4,45 Go après le même lot long. Détail : docs/passe-code-2026-12-14/flash/.
     */
    private void warmup() {
        long start = System.nanoTime();
        List<String> warm = List.of("Jing-Embed warmup");
        float[] w = embedBatch(warm).vectors().get(0);
        double norm = 0;
        for (float x : w) {
            norm += (double) x * x;
        }
        LOG.infof("ONNX warmup done in %.0f ms (norm %.3f, batch %d)", (System.nanoTime() - start) / 1_000_000d,
                Math.sqrt(norm), warm.size());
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

    @Override
    public Set<OutputHeads> availableHeads() {
        return Set.copyOf(headOutputs.keySet());
    }

    /** Seuil du pré-découpage (C-C3) : au-delà de 8 caractères par token autorisé, on coupe. */
    static final int PRE_TRUNC_CHARS_PER_TOKEN = 8;

    /** Résultat du pré-découpage : texte borné + drapeau honnête de troncature. */
    record PreTruncation(String text, boolean truncated) {
    }

    /**
     * Pré-découpage pur (testable sans modèle) : borne le coût de tokenisation à
     * {@code maxTokens × PRE_TRUNC_CHARS_PER_TOKEN} caractères. Le drapeau vaut vrai dès que
     * l'entrée est coupée — le texte servi est alors tronqué et {@code usage.truncated} doit le
     * dire, même si le fragment coupé tokenise ensuite en ≤ {@code maxTokens} tokens (C-C3).
     */
    static PreTruncation preTruncate(String text, int maxTokens) {
        int limit = maxTokens * PRE_TRUNC_CHARS_PER_TOKEN;
        if (text.length() > limit) {
            return new PreTruncation(text.substring(0, limit), true);
        }
        return new PreTruncation(text, false);
    }

    /** Un lot déjà tokenisé : ids/masques par texte + comptes de tokens + drapeaux de troncature. */
    private record Tokenized(List<long[]> ids, List<long[]> masks, int[] counts, boolean[] truncated) {
    }

    private Tokenized tokenizeChunk(List<String> chunk) {
        int chunkSize = chunk.size();
        List<long[]> idsList = new ArrayList<>(chunkSize);
        List<long[]> maskList = new ArrayList<>(chunkSize);
        int[] counts = new int[chunkSize];
        boolean[] truncated = new boolean[chunkSize];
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
                // C-C3 : la coupe est un signal de troncature (jamais muette).
                PreTruncation pre = preTruncate(text, maxTokens);
                text = pre.text();
                if (pre.truncated()) {
                    truncated[i] = true;
                }
                Encoding encoding = tokenizer.encode(text);
                ids = encoding.getIds();
                mask = encoding.getAttentionMask();
                if (ids.length > maxTokens) {
                    LOG.debugf("Truncation: %d tokens -> %d (jingembed.max-tokens)", ids.length, maxTokens);
                    truncated[i] = true; // signalé au client via usage.truncated — jamais en silence
                    ids = Arrays.copyOf(ids, maxTokens);
                    mask = Arrays.copyOf(mask, maxTokens);
                }
            }
            idsList.add(ids);
            maskList.add(mask);
            counts[i] = ids.length;
            maxLen = Math.max(maxLen, ids.length);
        }
        return new Tokenized(idsList, maskList, counts, truncated);
    }

    /**
     * Inférence par lots : découpage en paquets de {@code maxBatch}, padding à la
     * longueur du plus long texte du paquet, UNE exécution du réseau par paquet.
     * Les tokens consommés sont les longueurs réellement envoyées au modèle.
     */
    @Override
    public EmbeddingBatch embedBatch(List<String> texts) {
        return toDenseBatch(embedHeads(texts, OutputHeads.DENSE));
    }

    @Override
    public Set<String> modelOutputNames() {
        return new LinkedHashSet<>(session.getOutputNames());
    }

    @Override
    public HeadBatch embedHeads(List<String> texts, OutputHeads head) {
        if (texts.isEmpty()) {
            return switch (head) {
                case DENSE -> new HeadBatch(head, List.of(), List.of(), List.of(), new int[0]);
                case SPARSE -> new HeadBatch(head, List.of(), List.of(), List.of(), new int[0]);
                case COLBERT -> new HeadBatch(head, List.of(), List.of(), List.of(), new int[0]);
            };
        }
        if (!headOutputs.containsKey(head)) {
            throw new IllegalArgumentException("Head " + head + " is not available in this model — available heads: "
                    + headOutputs.keySet() + " — model outputs: " + session.getOutputNames()
                    + " (a head is served only when the graph exposes dense_vecs / sparse_vecs / colbert_vecs, "
                    + "e.g. the 3-head FlagEmbedding export)");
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
            return switch (head) {
                case DENSE -> toHeadBatch(doEmbedDense(texts), head);
                case SPARSE -> toHeadBatch(doEmbedSparse(texts), head);
                case COLBERT -> toHeadBatch(doEmbedColbert(texts), head);
            };
        } finally {
            inferenceSlots.release();
        }
    }

    private static HeadBatch toHeadBatch(Object payload, OutputHeads head) {
        if (payload instanceof EmbeddingBatch b) {
            return new HeadBatch(head, b.vectors(), List.of(), List.of(), b.tokenCounts(), b.truncated());
        }
        if (payload instanceof SparseRun r) {
            return new HeadBatch(head, List.of(), r.sparse(), List.of(), r.counts(), r.truncated());
        }
        if (payload instanceof ColbertRun r) {
            return new HeadBatch(head, List.of(), List.of(), r.colbert(), r.counts(), r.truncated());
        }
        throw new IllegalStateException("Unexpected payload " + payload.getClass());
    }

    private static EmbeddingBatch toDenseBatch(HeadBatch hb) {
        return new EmbeddingBatch(hb.dense(), hb.tokenCounts(), hb.truncated());
    }

    private record SparseRun(List<SparseVector> sparse, int[] counts, boolean[] truncated) {
    }

    private record ColbertRun(List<ColbertVector> colbert, int[] counts, boolean[] truncated) {
    }

    private EmbeddingBatch doEmbedDense(List<String> texts) {
        int n = texts.size();
        List<float[]> vectors = new ArrayList<>(n);
        int[] counts = new int[n];
        boolean[] truncatedAll = new boolean[n];
        for (int from = 0; from < n; from += maxBatch) {
            int to = Math.min(n, from + maxBatch);
            List<String> chunk = texts.subList(from, to);
            Tokenized tok = tokenizeChunk(chunk);
            System.arraycopy(tok.counts(), 0, counts, from, tok.counts().length);
            System.arraycopy(tok.truncated(), 0, truncatedAll, from, tok.truncated().length);

            long[][] idsMatrix = BatchMath.pad(tok.ids(), maxLen(tok), 1L);   // 1 = pad_token_id
            long[][] maskMatrix = BatchMath.pad(tok.masks(), maxLen(tok), 0L);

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
                if (shape != null && shape.length == 3 && shape[0] == chunk.size() && shape[2] == dim) {
                    // États cachés [n, seq, dim] : pooling CLS (premier token de chaque ligne).
                    rows = BatchMath.readClsRows(buf, chunk.size(), (int) shape[1], dim);
                } else if (shape != null && shape.length == 2 && shape[0] == chunk.size() && shape[1] == dim) {
                    // Vecteurs déjà poolés [n, dim] (dense_vecs des exports FlagEmbedding).
                    rows = BatchMath.readPooledRows(buf, chunk.size(), dim);
                } else {
                    throw new IllegalStateException("Forme de sortie inattendue " + Arrays.toString(shape)
                            + " pour '" + outputName + "' — attendu [" + chunk.size() + ", seq, " + dim
                            + "] or [" + chunk.size() + ", " + dim + "]");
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
        return new EmbeddingBatch(vectors, counts, truncatedAll);
    }

    private SparseRun doEmbedSparse(List<String> texts) {
        String out = headOutputs.get(OutputHeads.SPARSE);
        int n = texts.size();
        List<SparseVector> sparse = new ArrayList<>(n);
        int[] counts = new int[n];
        boolean[] truncatedAll = new boolean[n];
        for (int from = 0; from < n; from += maxBatch) {
            int to = Math.min(n, from + maxBatch);
            List<String> chunk = texts.subList(from, to);
            Tokenized tok = tokenizeChunk(chunk);
            System.arraycopy(tok.counts(), 0, counts, from, tok.counts().length);
            System.arraycopy(tok.truncated(), 0, truncatedAll, from, tok.truncated().length);
            int maxLen = maxLen(tok);

            long[][] idsMatrix = BatchMath.pad(tok.ids(), maxLen, 1L);
            long[][] maskMatrix = BatchMath.pad(tok.masks(), maxLen, 0L);

            try (OnnxTensor idsTensor = OnnxTensor.createTensor(env, idsMatrix);
                 OnnxTensor maskTensor = OnnxTensor.createTensor(env, maskMatrix);
                 OrtSession.Result result = session.run(
                         Map.of(inputIdsName, idsTensor, attentionMaskName, maskTensor),
                         Set.of(out))) {
                Object value = result.get(out).orElseThrow(() -> new IllegalStateException(
                        "Output '" + out + "' missing from the result — model outputs: "
                                + session.getOutputNames()));
                if (!(value instanceof OnnxTensor tensor)) {
                    throw new IllegalStateException("Unexpected sparse output: " + value.getClass());
                }
                long[] shape = tensor.getInfo().getShape();
                FloatBuffer buf = tensor.getFloatBuffer();
                // Forme MESURÉE par introspection (2026-12-11, export gpahal int8) :
                // [batch, seq, 1] — un poids lexical par position de token, à agréger par token_id.
                if (shape == null || shape.length != 3 || shape[0] != chunk.size() || shape[2] != 1) {
                    throw new IllegalStateException("Forme sparse inattendue " + Arrays.toString(shape)
                            + " pour '" + out + "' — attendu [" + chunk.size() + ", seq, 1] "
                            + "(introspection 2026-12-11)");
                }
                int seq = (int) shape[1];
                for (int i = 0; i < chunk.size(); i++) {
                    sparse.add(readSparseRow(buf, i, seq, tok.ids().get(i), tok.masks().get(i)));
                }
            } catch (IllegalStateException e) {
                throw e;
            } catch (Exception e) {
                throw new IllegalStateException("ONNX sparse inference failed: " + e.getMessage(), e);
            }
        }
        return new SparseRun(sparse, counts, truncatedAll);
    }

    /**
     * Lit la ligne sparse [seq, 1] (forme mesurée 2026-12-11) : un poids par position de
     * token RÉEL, ReLU (ceinture — le graphe le fait déjà), agrégation par token_id
     * (somme des poids des occurrences répétées), exclusion des tokens spéciaux XLM-R
     * (0=cls, 1=pad, 2=sep, 3=unk), plafond des {@code sparseMaxEntries} poids les plus
     * forts, tri par index croissant.
     */
    private SparseVector readSparseRow(FloatBuffer buf, int row, int seq, long[] ids, long[] mask) {
        java.util.HashMap<Integer, Float> agg = new java.util.HashMap<>();
        for (int t = 0; t < seq; t++) {
            if (t >= mask.length || mask[t] != 1) {
                continue;
            }
            int tokenId = (int) ids[t];
            if (tokenId <= 3) {
                continue; // tokens spéciaux XLM-R
            }
            float v = buf.get(row * seq + t);
            if (v > 0) {
                agg.merge(tokenId, v, Float::sum);
            }
        }
        int keep = Math.min(sparseMaxEntries, agg.size());
        if (keep == 0) {
            return new SparseVector(new int[0], new float[0]);
        }
        // 1) Garde les `keep` poids les plus forts (tri par valeur décroissante).
        var entries = new java.util.ArrayList<>(agg.entrySet());
        entries.sort(java.util.Map.Entry.<Integer, Float>comparingByValue().reversed());
        // 2) Tri final par index croissant (contrat de SparseVector).
        var kept = new java.util.ArrayList<>(entries.subList(0, keep));
        kept.sort(java.util.Map.Entry.comparingByKey());
        int[] indices = new int[keep];
        float[] values = new float[keep];
        for (int k = 0; k < keep; k++) {
            indices[k] = kept.get(k).getKey();
            values[k] = kept.get(k).getValue();
        }
        return new SparseVector(indices, values);
    }

    private ColbertRun doEmbedColbert(List<String> texts) {
        String out = headOutputs.get(OutputHeads.COLBERT);
        int n = texts.size();
        List<ColbertVector> colbert = new ArrayList<>(n);
        int[] counts = new int[n];
        boolean[] truncatedAll = new boolean[n];
        for (int from = 0; from < n; from += colbertMaxBatch) {
            int to = Math.min(n, from + colbertMaxBatch);
            List<String> chunk = texts.subList(from, to);
            Tokenized tok = tokenizeChunk(chunk);
            System.arraycopy(tok.counts(), 0, counts, from, tok.counts().length);
            System.arraycopy(tok.truncated(), 0, truncatedAll, from, tok.truncated().length);
            int maxLen = maxLen(tok);
            LOG.debugf("colbert chunk: counts=%s maxLen=%d (diagnostic 2026-12-19)", Arrays.toString(tok.counts()), maxLen);

            long[][] idsMatrix = BatchMath.pad(tok.ids(), maxLen, 1L);
            long[][] maskMatrix = BatchMath.pad(tok.masks(), maxLen, 0L);

            try (OnnxTensor idsTensor = OnnxTensor.createTensor(env, idsMatrix);
                 OnnxTensor maskTensor = OnnxTensor.createTensor(env, maskMatrix);
                 OrtSession.Result result = session.run(
                         Map.of(inputIdsName, idsTensor, attentionMaskName, maskTensor),
                         Set.of(out))) {
                Object value = result.get(out).orElseThrow(() -> new IllegalStateException(
                        "Output '" + out + "' missing from the result — model outputs: "
                                + session.getOutputNames()));
                if (!(value instanceof OnnxTensor tensor)) {
                    throw new IllegalStateException("Unexpected colbert output: " + value.getClass());
                }
                long[] shape = tensor.getInfo().getShape();
                FloatBuffer buf = tensor.getFloatBuffer();
                // Forme MESURÉE (axe-memoire-analyse §1.6, 2026-12-07) : [batch, seq, 1024] f32.
                if (shape == null || shape.length != 3 || shape[0] != chunk.size()) {
                    throw new IllegalStateException("Forme colbert inattendue " + Arrays.toString(shape)
                            + " pour '" + out + "' — attendu [" + chunk.size() + ", seq, " + dim + "]");
                }
                int seq = (int) shape[1];
                LOG.debugf("colbert output: seq=%d inputMaxLen=%d (diagnostic 2026-12-19 : 511 vs 512 selon l'export)",
                        seq, maxLen);
                for (int i = 0; i < chunk.size(); i++) {
                    colbert.add(readColbertRow(buf, i, seq, tok.masks().get(i)));
                }
            } catch (IllegalStateException e) {
                throw e;
            } catch (Exception e) {
                throw new IllegalStateException("ONNX colbert batch failed: " + e.getMessage(), e);
            }
        }
        return new ColbertRun(colbert, counts, truncatedAll);
    }

    /**
     * Lit les vecteurs des tokens RÉELS seulement (masque == 1), normalisés L2 par token.
     * C2 (2026-12-19) : un vecteur TOUT-ZÉRO est un artefact d'export (EOS nul dans l'export
     * int8, mesuré par sonde + logs DEBUG 2026-12-20) — il n'est PAS servi : zéro information,
     * plancher parasite dans MaxSim, et il viole le contrat « L2-normalisé » (norme 1).
     */
    private ColbertVector readColbertRow(FloatBuffer buf, int row, int seq, long[] mask) {
        List<float[]> rows = new ArrayList<>();
        for (int t = 0; t < seq; t++) {
            if (t < mask.length && mask[t] == 1) {
                int base = (row * seq + t) * dim;
                float[] v = new float[dim];
                for (int k = 0; k < dim; k++) {
                    v[k] = buf.get(base + k);
                }
                rows.add(v);
            }
        }
        rows = dropZeroVectors(rows);
        for (int i = 0; i < rows.size(); i++) {
            rows.set(i, Vectors.l2Normalize(rows.get(i)));
        }
        return new ColbertVector(rows.toArray(new float[0][]));
    }

    /**
     * Filtre les vecteurs tout-zéro (artefact d'export int8 : EOS nul — C2, 2026-12-19).
     * Exposé package-private pour le test unitaire.
     */
    static List<float[]> dropZeroVectors(List<float[]> rows) {
        List<float[]> kept = new ArrayList<>(rows.size());
        for (float[] v : rows) {
            boolean zero = true;
            for (float x : v) {
                if (x != 0f) {
                    zero = false;
                    break;
                }
            }
            if (!zero) {
                kept.add(v);
            }
        }
        return kept;
    }

    private static int maxLen(Tokenized tok) {
        int max = 0;
        for (long[] ids : tok.ids()) {
            max = Math.max(max, ids.length);
        }
        return max;
    }

    @Override
    public void close() throws Exception {
        // On ferme la SESSION, pas l'environnement global d'ORT (il pourrait être partagé).
        session.close();
    }
}
