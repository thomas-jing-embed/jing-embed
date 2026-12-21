package io.jingembed.embedding;

import static org.junit.jupiter.api.Assertions.assertDoesNotThrow;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.nio.file.Files;
import java.nio.file.Path;

import org.junit.jupiter.api.Assumptions;
import org.junit.jupiter.api.Test;

import ai.onnxruntime.OrtEnvironment;
import ai.onnxruntime.OrtProvider;

/**
 * Verrouille la règle « jamais de repli silencieux » du provider d'exécution :
 * demander CUDA sans CUDA disponible doit échouer AVANT tout téléchargement,
 * avec un message explicite. Fonctionne avec le jar CPU comme avec le profil
 * gpu sur une machine sans GPU NVIDIA (providers_cuda ne charge pas).
 */
class ExecutionProviderTests {

    @Test
    void hashRefuseUnProviderNonCpu() {
        IllegalStateException e = assertThrows(IllegalStateException.class,
                () -> DelegatingEmbeddingEngine.validateProviderForEngine("hash", "cuda"));
        assertTrue(e.getMessage().contains("does not make sense with jingembed.engine=hash"));
        assertDoesNotThrow(() -> DelegatingEmbeddingEngine.validateProviderForEngine("hash", "cpu"));
        assertDoesNotThrow(() -> DelegatingEmbeddingEngine.validateProviderForEngine("onnx", "cuda"));
    }

    @Test
    void modeleSansEmpreinteRefuseParDefaut() throws Exception {
        Path dir = Files.createTempDirectory("jingembed-unpinned");
        Path repoDir = dir.resolve("fake-repo");
        Files.createDirectories(repoDir);
        Files.writeString(repoDir.resolve("model.onnx"), "faux modele");
        try {
            IllegalStateException e = assertThrows(IllegalStateException.class,
                    () -> OnnxEmbeddingEngine.load(dir, "fake/repo", "model.onnx",
                            "tokenizer.json", "https://huggingface.co",
                            512, 64, 16, 2048, 1, "", "cpu", 0, false, "main"));
            assertTrue(e.getMessage().contains("Aucune empreinte SHA-256"), e.getMessage());
        } finally {
            // répertoire temporaire : rien à nettoyer
        }
    }

    @Test
    void modeleNonEpingleAccepteAvecAllowUnpinned() throws Exception {
        // 2026-12-21 (secu §4.7 du 20/12) : la branche allow-unpinned=true n'était pas testée.
        // allowUnpinned=true : le contrôle d'empreinte ne bloque PLUS (WARN) — l'échec qui suit
        // vient du chargement ORT du fichier bidon, jamais du refus d'empreinte.
        Path dir = Files.createTempDirectory("jingembed-allow-unpinned");
        Path repoDir = dir.resolve("fake-repo");
        Files.createDirectories(repoDir);
        Files.writeString(repoDir.resolve("model.onnx"), "faux modele");
        Files.writeString(repoDir.resolve("tokenizer.json"), "faux tokenizer");
        try {
            Exception e = assertThrows(Exception.class,
                    () -> OnnxEmbeddingEngine.load(dir, "fake/repo", "model.onnx",
                            "tokenizer.json", "https://huggingface.co",
                            512, 64, 16, 2048, 1, "", "cpu", 0, true, "main"));
            assertFalse(e.getMessage().contains("Aucune empreinte SHA-256"),
                    "allow-unpinned ne doit pas déclencher le refus d'empreinte : " + e.getMessage());
        } finally {
            // répertoire temporaire : rien à nettoyer
        }
    }

    @Test
    void cudaIndisponibleEchoueAvantToutTelechargement() throws Exception {
        // Sur une machine avec un vrai GPU NVIDIA + jar gpu, ce test ne peut pas vérifier
        // le fail-fast : on le saute explicitement (jamais de test qui dépend du matériel).
        Assumptions.assumeFalse(OrtEnvironment.getAvailableProviders().contains(OrtProvider.CUDA),
                "CUDA disponible : le fail-fast ne peut pas être exercé ici");
        Path dir = Files.createTempDirectory("jingembed-cuda-failfast");
        try {
            IllegalStateException e = assertThrows(IllegalStateException.class,
                    () -> OnnxEmbeddingEngine.load(dir, "aucun/repo", "model.onnx",
                            "tokenizer.json", "https://huggingface.co",
                            512, 64, 16, 2048, 1, "", "cuda", 0, false, "main"));
            assertTrue(e.getMessage().contains("CUDA is unavailable"), e.getMessage());
        } finally {
            try (var paths = Files.list(dir)) {
                // Le fail-fast doit avoir lieu AVANT toute écriture : le répertoire reste vide.
                assertTrue(paths.findAny().isEmpty(), "le fail-fast a écrit dans le répertoire modèle");
            }
        }
    }
}
