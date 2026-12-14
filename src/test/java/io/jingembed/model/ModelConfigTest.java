package io.jingembed.model;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.security.MessageDigest;
import java.util.Map;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;

public class ModelConfigTest {

    @Test
    void repoValidation() {
        assertEquals("BAAI/bge-m3", ModelConfig.requireSafeRepo("BAAI/bge-m3"));
        assertThrows(IllegalStateException.class, () -> ModelConfig.requireSafeRepo("../evil"));
        assertThrows(IllegalStateException.class, () -> ModelConfig.requireSafeRepo("a/b/c"));
        assertThrows(IllegalStateException.class, () -> ModelConfig.requireSafeRepo("a\\b"));
    }

    @Test
    void fileValidation() {
        assertEquals("onnx/model.onnx", ModelConfig.requireSafeFile("onnx/model.onnx", "fichier"));
        assertThrows(IllegalStateException.class, () -> ModelConfig.requireSafeFile("../../etc/passwd", "fichier"));
        assertThrows(IllegalStateException.class, () -> ModelConfig.requireSafeFile("..\\x", "fichier"));
        assertThrows(IllegalStateException.class, () -> ModelConfig.requireSafeFile("/absolu", "fichier"));
        assertThrows(IllegalStateException.class, () -> ModelConfig.requireSafeFile("", "fichier"));
    }

    @Test
    void revisionValidation() {
        // 40 hexadécimaux (SHA épinglé) ou vide (main/master, dev local uniquement).
        assertEquals("2b34e84df040034d4b9eabb62383a87c18955822",
                ModelConfig.requireSafeRevision("2b34e84df040034d4b9eabb62383a87c18955822"));
        assertEquals("", ModelConfig.requireSafeRevision(""));
        assertEquals("", ModelConfig.requireSafeRevision(null));
        // Injection / path traversal / fragments / formes courtes : refus (P2 rescan 2026-12-08).
        assertThrows(IllegalStateException.class, () -> ModelConfig.requireSafeRevision("../../evil"));
        assertThrows(IllegalStateException.class, () -> ModelConfig.requireSafeRevision("master&evil=1"));
        assertThrows(IllegalStateException.class, () -> ModelConfig.requireSafeRevision("abc?q=1"));
        assertThrows(IllegalStateException.class, () -> ModelConfig.requireSafeRevision("abc#frag"));
        assertThrows(IllegalStateException.class, () -> ModelConfig.requireSafeRevision("short"));
        assertThrows(IllegalStateException.class, () -> ModelConfig.requireSafeRevision("Z".repeat(40)));
    }

    @Test
    void baseUrlValidation() {
        ModelConfig.requireValidBaseUrl("https://huggingface.co");
        ModelConfig.requireValidBaseUrl("https://cdn-lfs.huggingface.co");
        ModelConfig.requireValidBaseUrl("https://modelscope.cn");
        ModelConfig.requireValidBaseUrl("http://localhost:8080"); // dev local autorisé
        assertThrows(IllegalStateException.class, () -> ModelConfig.requireValidBaseUrl("http://huggingface.co"));
        assertThrows(IllegalStateException.class, () -> ModelConfig.requireValidBaseUrl("https://evil.example"));
        assertThrows(IllegalStateException.class, () -> ModelConfig.requireValidBaseUrl("https://169.254.169.254"));
    }

    @Test
    void sha256Parsing() {
        Map<String, String> m = ModelConfig.parseExpectedSha256(
                "model.onnx=" + "a".repeat(64) + ",tokenizer.json=" + "b".repeat(64));
        assertEquals("a".repeat(64), m.get("model.onnx"));
        assertEquals("b".repeat(64), m.get("tokenizer.json"));
        assertEquals(0, ModelConfig.parseExpectedSha256(null).size());
        assertEquals(0, ModelConfig.parseExpectedSha256("  ").size());
        assertThrows(IllegalStateException.class, () -> ModelConfig.parseExpectedSha256("model.onnx=abc"));
        assertThrows(IllegalStateException.class, () -> ModelConfig.parseExpectedSha256("garbage"));
    }

    @Test
    void integrityVerification(@TempDir Path dir) throws Exception {
        byte[] data = "contenu du modèle".getBytes(StandardCharsets.UTF_8);
        Path f = dir.resolve("model.bin");
        Files.write(f, data);

        String sha = sha256(data);
        // Épinglé et conforme → true
        assertTrue(ModelConfig.verifyFileIntegrity(f, "model.bin", Map.of("model.bin", sha)));
        // Non épinglé → false (l'appelant avertit)
        assertFalse(ModelConfig.verifyFileIntegrity(f, "model.bin", Map.of()));
        // Épinglé mais altéré → exception (C-E1, Q3 option b : message enrichi — chemin + purge)
        Files.write(f, "modèle corrompu".getBytes(StandardCharsets.UTF_8));
        IllegalStateException corrupt = assertThrows(IllegalStateException.class,
                () -> ModelConfig.verifyFileIntegrity(f, "model.bin", Map.of("model.bin", sha)));
        assertTrue(corrupt.getMessage().contains(f.toAbsolutePath().toString()),
                "le message doit nommer le fichier : " + corrupt.getMessage());
        assertTrue(corrupt.getMessage().contains("Delete it"), corrupt.getMessage());
        assertTrue(corrupt.getMessage().contains("del \""), "commande Windows attendue : " + corrupt.getMessage());
        assertTrue(corrupt.getMessage().contains("rm \""), "commande Linux/macOS attendue : " + corrupt.getMessage());
    }

    private static String sha256(byte[] data) throws Exception {
        MessageDigest md = MessageDigest.getInstance("SHA-256");
        StringBuilder hex = new StringBuilder(64);
        for (byte b : md.digest(data)) {
            hex.append(String.format("%02x", b));
        }
        return hex.toString();
    }
}
