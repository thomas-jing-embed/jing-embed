package io.jingembed.model;

import java.io.InputStream;
import java.net.URI;
import java.nio.file.Files;
import java.nio.file.Path;
import java.security.MessageDigest;
import java.util.HashMap;
import java.util.Map;
import java.util.regex.Pattern;

import org.jboss.logging.Logger;

/**
 * Garde-fous de la configuration de modèle : validation des chemins (anti path
 * traversal), de l'URL du hub (anti SSRF/MITM), et vérification d'intégrité
 * SHA-256 des fichiers téléchargés (anti empoisonnement du modèle).
 */
public final class ModelConfig {

    private static final Logger LOG = Logger.getLogger(ModelConfig.class);

    private static final Pattern SAFE_REPO = Pattern.compile("[A-Za-z0-9._-]+/[A-Za-z0-9._-]+");
    private static final Pattern SAFE_FILE = Pattern.compile("[A-Za-z0-9._/-]+");
    private static final Pattern SHA_PAIR = Pattern.compile("[A-Za-z0-9._/-]+=[0-9a-fA-F]{64}");
    private static final Pattern SAFE_REVISION = Pattern.compile("[0-9a-fA-F]{40}");

    private ModelConfig() {
    }

    /** Refuse tout repo qui n'est pas de la forme {@code propriétaire/nom}. */
    public static String requireSafeRepo(String repo) {
        if (repo == null || repo.contains("..") || !SAFE_REPO.matcher(repo).matches()) {
            throw new IllegalStateException("jingembed.model.repo non valide : '" + repo + "'");
        }
        return repo;
    }

    /** Refuse les chemins qui sortent du répertoire modèle (.., \, absolu). */
    public static String requireSafeFile(String file, String what) {
        if (file == null || file.isBlank() || file.contains("..") || file.contains("\\")
                || file.startsWith("/") || !SAFE_FILE.matcher(file).matches()) {
            throw new IllegalStateException(what + " non valide : '" + file + "'");
        }
        return file;
    }

    /** Révision : commit SHA de 40 hexadécimaux, ou vide (main/master, dev local uniquement). */
    public static String requireSafeRevision(String revision) {
        if (revision == null || revision.isBlank()) {
            return "";
        }
        if (!SAFE_REVISION.matcher(revision).matches()) {
            throw new IllegalStateException("jingembed.model.revision non valide : '" + revision
                    + "' (attendu : 40 caractères hexadécimaux, ou vide pour main/master en dev)");
        }
        return revision;
    }

    /**
     * Le hub doit être en HTTPS et hébergé par un hôte connu ; seul un hôte
     * loopback (dev local) peut utiliser un autre schéma.
     */
    public static void requireValidBaseUrl(String baseUrl) {
        URI uri = URI.create(baseUrl);
        String scheme = uri.getScheme() == null ? "" : uri.getScheme().toLowerCase();
        String host = uri.getHost() == null ? "" : uri.getHost().toLowerCase();
        boolean loopback = host.equals("localhost") || host.equals("127.0.0.1") || host.equals("::1");
        if (loopback) {
            return;
        }
        boolean allowedHost = host.equals("huggingface.co") || host.endsWith(".huggingface.co")
                || host.equals("modelscope.cn") || host.endsWith(".modelscope.cn");
        if (!"https".equals(scheme) || !allowedHost) {
            throw new IllegalStateException("jingembed.model.base-url non autorisé : '" + baseUrl
                    + "' — https obligatoire, hôte limité à huggingface.co / modelscope.cn (ou localhost pour le dev)");
        }
    }

    /** Parse {@code fichier=sha256,fichier=sha256} en map fichier → empreinte (minuscules). */
    public static Map<String, String> parseExpectedSha256(String spec) {
        Map<String, String> out = new HashMap<>();
        if (spec == null || spec.isBlank()) {
            return out;
        }
        for (String pair : spec.split(",")) {
            String p = pair.trim();
            if (p.isEmpty()) {
                continue;
            }
            if (!SHA_PAIR.matcher(p).matches()) {
                throw new IllegalStateException(
                        "jingembed.model.expected-sha256 mal formé près de : '" + p + "' (attendu : fichier=64hex)");
            }
            String[] kv = p.split("=", 2);
            out.put(kv[0], kv[1].toLowerCase());
        }
        return out;
    }

    /**
     * Vérifie l'intégrité SHA-256 d'un fichier si son empreinte est épinglée.
     * Renvoie {@code true} si vérifiée, {@code false} si aucune empreinte n'est
     * épinglée pour ce fichier (l'appelant décide d'avertir).
     */
    public static boolean verifyFileIntegrity(Path file, String relativeName, Map<String, String> expected)
            throws Exception {
        String expectedSha = expected.get(relativeName);
        if (expectedSha == null) {
            return false;
        }
        MessageDigest md = MessageDigest.getInstance("SHA-256");
        try (InputStream in = Files.newInputStream(file)) {
            byte[] buf = new byte[1 << 16];
            int n;
            while ((n = in.read(buf)) > 0) {
                md.update(buf, 0, n);
            }
        }
        StringBuilder hex = new StringBuilder(64);
        for (byte b : md.digest()) {
            hex.append(String.format("%02x", b));
        }
        if (!hex.toString().equals(expectedSha)) {
            String abs = file.toAbsolutePath().toString();
            throw new IllegalStateException("Integrity violation for " + relativeName + " (" + abs
                    + "): fingerprint " + hex + " ≠ " + expectedSha
                    + " — the cached file is corrupted or does not match the pinned model. "
                    + "Delete it and restart so it is downloaded again and its pinned SHA-256 verified: "
                    + "Windows: del \"" + abs + "\" ; Linux/macOS: rm \"" + abs + "\". "
                    + "If you switched models intentionally, update jingembed.model.expected-sha256; "
                    + "otherwise, DO NOT RUN this file.");
        }
        LOG.infof("Integrity verified (pinned SHA-256): %s", relativeName);
        return true;
    }
}
