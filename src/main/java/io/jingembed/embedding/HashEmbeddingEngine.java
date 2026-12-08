package io.jingembed.embedding;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.util.ArrayList;
import java.util.List;

/**
 * Moteur placeholder : vecteurs déterministes par hachage de tokens (sign hashing).
 * Zéro dépendance native, qualité sémantique nulle — sert uniquement aux tests et au
 * smoke test sans télécharger de modèle. Instancié par {@link DelegatingEmbeddingEngine}.
 */
public final class HashEmbeddingEngine implements EmbeddingEngine {

    private static final ThreadLocal<MessageDigest> SHA256 = ThreadLocal.withInitial(() -> {
        try {
            return MessageDigest.getInstance("SHA-256");
        } catch (NoSuchAlgorithmException e) {
            throw new IllegalStateException("SHA-256 unavailable on this JVM", e);
        }
    });

    private final int dim;

    public HashEmbeddingEngine(int dim) {
        this.dim = dim;
    }

    @Override
    public String name() {
        return "hash-" + dim;
    }

    @Override
    public int dimension() {
        return dim;
    }

    @Override
    public EmbeddingBatch embedBatch(List<String> texts) {
        List<float[]> vectors = new ArrayList<>(texts.size());
        int[] counts = new int[texts.size()];
        for (int i = 0; i < texts.size(); i++) {
            String text = texts.get(i) == null ? "" : texts.get(i);
            vectors.add(embedOne(text));
            counts[i] = text.isBlank() ? 0 : text.split("\\s+").length;
        }
        return new EmbeddingBatch(vectors, counts);
    }

    private float[] embedOne(String text) {
        float[] v = new float[dim];
        if (text == null || text.isBlank()) {
            return v;
        }
        MessageDigest digest = SHA256.get();
        digest.reset();
        for (String token : text.toLowerCase().split("[^\\p{L}\\p{N}]+")) {
            if (token.isEmpty()) {
                continue;
            }
            long h = hash(digest, token);
            int idx = (int) Math.floorMod(h, dim);
            float sign = ((h >>> 32) & 1L) == 0L ? 1f : -1f;
            v[idx] += sign;
        }
        return Vectors.l2Normalize(v);
    }

    private static long hash(MessageDigest digest, String token) {
        byte[] d = digest.digest(token.getBytes(StandardCharsets.UTF_8));
        long h = 0L;
        for (int i = 0; i < 8; i++) {
            h = (h << 8) | (d[i] & 0xFFL);
        }
        return h;
    }
}
