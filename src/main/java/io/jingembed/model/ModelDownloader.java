package io.jingembed.model;

import java.io.FilterInputStream;
import java.io.IOException;
import java.io.InputStream;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.file.AtomicMoveNotSupportedException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;
import java.time.Duration;
import java.util.Set;
import java.util.UUID;

import org.jboss.logging.Logger;

/**
 * Téléchargement de fichiers de modèles depuis un hub (HuggingFace par défaut,
 * ModelScope pour la Chine). Reprend en cas d'échec réseau ou d'erreur transitoire
 * du hub (3 tentatives, délai progressif), journalise la progression, et protège le
 * cache contre les téléchargements concurrents (fichier .part unique par tentative,
 * déplacement atomique, re-vérification du fichier final).
 * NB : BodyHandlers.ofFileDownload est volontairement évité (bug JDK « non-existent
 * directory » sur fichier absent) — streaming manuel via ofInputStream.
 */
public final class ModelDownloader {

    private static final Logger LOG = Logger.getLogger(ModelDownloader.class);

    private static final int MAX_ATTEMPTS = 3;
    private static final long PROGRESS_STEP = 64L * 1024 * 1024; // log tous les 64 Mo
    private static final Set<Integer> RETRYABLE_STATUS = Set.of(429, 500, 502, 503, 504);

    private final String baseUrl;
    private final String repo;
    private final String revision;
    private final HttpClient http;

    /** {@code revision} : commit SHA épinglé (reproductibilité + anti tags mouvants) ;
     *  vide = « main » (HF) / « master » (ModelScope), pour le dev local uniquement. */
    public ModelDownloader(String baseUrl, String repo, String revision) {
        this.baseUrl = baseUrl.endsWith("/") ? baseUrl.substring(0, baseUrl.length() - 1) : baseUrl;
        this.repo = repo;
        this.revision = revision == null ? "" : revision.trim();
        this.http = HttpClient.newBuilder()
                .followRedirects(HttpClient.Redirect.NORMAL)
                .connectTimeout(Duration.ofSeconds(30))
                .build();
    }

    /**
     * Construit l'URL de téléchargement selon le hub :
     * HuggingFace ({@code /{repo}/resolve/{revision}/{file}}) ou ModelScope
     * ({@code /api/v1/models/{repo}/repo?Revision={revision}&FilePath={file}}).
     */
    static String resolveUrl(String baseUrl, String repo, String file, String revision) {
        String base = baseUrl.endsWith("/") ? baseUrl.substring(0, baseUrl.length() - 1) : baseUrl;
        if (base.contains("modelscope")) {
            String rev = (revision == null || revision.isBlank()) ? "master" : revision;
            return base + "/api/v1/models/" + repo + "/repo?Revision=" + rev + "&FilePath=" + file;
        }
        String rev = (revision == null || revision.isBlank()) ? "main" : revision;
        return base + "/" + repo + "/resolve/" + rev + "/" + file;
    }

    /** Télécharge {@code file} du repo vers {@code target} (si absent), avec reprises. */
    public void download(String file, Path target) throws Exception {
        Files.createDirectories(target.getParent());
        String url = resolveUrl(baseUrl, repo, file, revision);

        Exception lastFailure = null;
        for (int attempt = 1; attempt <= MAX_ATTEMPTS; attempt++) {
            try {
                downloadOnce(url, file, target);
                return;
            } catch (RetryableException | IOException e) {
                lastFailure = e;
                if (attempt < MAX_ATTEMPTS) {
                    long waitMs = attempt * 2000L;
                    LOG.warnf("Download of %s failed (attempt %d/%d): %s — retrying in %d s",
                            file, attempt, MAX_ATTEMPTS, e.getMessage(), waitMs / 1000);
                    Thread.sleep(waitMs);
                }
            }
        }
        throw new IllegalStateException(
                "Download failed after " + MAX_ATTEMPTS + " attempts: " + url
                        + " — pinned revision: " + (revision.isBlank() ? "(none)" : revision)
                        + " (jingembed.model.revision): check it matches the chosen repository.", lastFailure);
    }

    private void downloadOnce(String url, String file, Path target) throws Exception {
        LOG.infof("Downloading %s from %s…", file, baseUrl + "/" + repo);
        HttpRequest request = HttpRequest.newBuilder(URI.create(url))
                .timeout(Duration.ofHours(2))
                .GET()
                .build();
        HttpResponse<InputStream> response = http.send(request, HttpResponse.BodyHandlers.ofInputStream());
        if (response.statusCode() != 200) {
            response.body().close();
            if (RETRYABLE_STATUS.contains(response.statusCode())) {
                throw new RetryableException("HTTP " + response.statusCode() + " : " + url);
            }
            throw new IllegalStateException(
                    "Download failed (HTTP " + response.statusCode() + ") : " + url);
        }
        // .part unique par tentative : deux instances qui démarrent en même temps
        // n'écrivent jamais le même fichier, et le move final est atomique.
        Path part = target.resolveSibling(target.getFileName() + ".part-" + UUID.randomUUID());
        try (InputStream in = response.body()) {
            Files.copy(new ProgressInputStream(in, file), part, StandardCopyOption.REPLACE_EXISTING);
        }
        if (Files.exists(target)) {
            // Une autre instance a fini entre-temps : le sien est complet, on jette le nôtre.
            Files.deleteIfExists(part);
            return;
        }
        try {
            Files.move(part, target, StandardCopyOption.REPLACE_EXISTING, StandardCopyOption.ATOMIC_MOVE);
        } catch (AtomicMoveNotSupportedException e) {
            Files.move(part, target, StandardCopyOption.REPLACE_EXISTING);
        }
        long size = Files.size(target);
        if (size == 0) {
            throw new IllegalStateException("Fichier téléchargé vide : " + url);
        }
        LOG.infof("Model ready: %s (%.0f MB)", file, size / 1048576d);
    }

    /** Erreur transitoire (réseau ou hub) : donne lieu à une nouvelle tentative. */
    private static final class RetryableException extends Exception {
        RetryableException(String message) {
            super(message);
        }
    }

    /** Flux compteur qui journalise la progression à intervalle régulier. */
    private static final class ProgressInputStream extends FilterInputStream {

        private final String file;
        private long total;
        private long nextLog = PROGRESS_STEP;

        ProgressInputStream(InputStream in, String file) {
            super(in);
            this.file = file;
        }

        @Override
        public int read() throws IOException {
            int b = super.read();
            if (b != -1) {
                count(1);
            }
            return b;
        }

        @Override
        public int read(byte[] b, int off, int len) throws IOException {
            int n = super.read(b, off, len);
            if (n > 0) {
                count(n);
            }
            return n;
        }

        private void count(long n) {
            total += n;
            if (total >= nextLog) {
                LOG.infof("Download %s: %.0f MB…", file, total / 1048576d);
                nextLog += PROGRESS_STEP;
            }
        }
    }
}
