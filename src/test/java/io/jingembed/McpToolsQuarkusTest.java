package io.jingembed;

import static io.restassured.RestAssured.given;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.junit.jupiter.api.Test;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;

import io.quarkus.test.junit.QuarkusTest;
import io.restassured.response.Response;

/**
 * C-G1 : les 5 outils MCP sont testés en CI, sans nouvelle dépendance — client JSON-RPC
 * Streamable HTTP minimal sur {@code /mcp} (protocole copié du smoke réel
 * mcp-smoke.mjs du 2026-12-13 : initialize → notifications/initialized → tools/list |
 * tools/call), moteur hash du profil de test.
 */
@QuarkusTest
public class McpToolsQuarkusTest {

    private static final ObjectMapper MAPPER = new ObjectMapper();
    private static boolean initialized;
    private static String sessionId;
    private static String protocolVersion = "2025-06-18";
    private static int nextId = 1;

    private static synchronized void ensureInitialized() {
        if (initialized) {
            return;
        }
        JsonNode init = rpc("initialize", Map.of(
                "protocolVersion", protocolVersion,
                "capabilities", Map.of(),
                "clientInfo", Map.of("name", "jing-embed-test", "version", "1.0")), nextId++);
        JsonNode result = init.path("result");
        assertTrue(result.has("serverInfo"), "initialize : serverInfo présent — " + init);
        if (result.hasNonNull("protocolVersion")) {
            protocolVersion = result.get("protocolVersion").asText();
        }
        rpc("notifications/initialized", Map.of(), null); // notification : pas de réponse attendue
        initialized = true;
    }

    private static JsonNode rpc(String method, Map<String, Object> params, Integer id) {
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("jsonrpc", "2.0");
        if (id != null) {
            body.put("id", id);
        }
        body.put("method", method);
        if (params != null) {
            body.put("params", params);
        }
        var request = given()
                .contentType("application/json")
                .header("Accept", "application/json, text/event-stream")
                .header("MCP-Protocol-Version", protocolVersion);
        if (sessionId != null) {
            request.header("Mcp-Session-Id", sessionId);
        }
        Response res = request.body(body).post("/mcp");
        String sid = res.getHeader("mcp-session-id");
        if (sid != null && !sid.isBlank()) {
            sessionId = sid;
        }
        if (id == null) {
            assertTrue(res.statusCode() == 200 || res.statusCode() == 202 || res.statusCode() == 204,
                    "notification : statut inattendu " + res.statusCode());
            return null;
        }
        assertEquals(200, res.statusCode(),
                () -> "HTTP " + res.statusCode() + " — " + res.asString());
        return parseBody(res.asString(), res.contentType());
    }

    private static JsonNode parseBody(String text, String contentType) {
        try {
            if (contentType != null && contentType.contains("text/event-stream")) {
                JsonNode last = null;
                for (String line : text.split("\\r?\\n")) {
                    if (line.startsWith("data:")) {
                        String payload = line.substring(5).trim();
                        if (!payload.isEmpty()) {
                            try {
                                last = MAPPER.readTree(payload);
                            } catch (Exception ignored) {
                                // ligne non JSON : on garde la dernière valide
                            }
                        }
                    }
                }
                assertNotNull(last, "aucun événement data: JSON dans la réponse SSE : " + text);
                return last;
            }
            return MAPPER.readTree(text);
        } catch (Exception e) {
            throw new IllegalStateException("Réponse MCP illisible : " + text, e);
        }
    }

    private static List<String> toolNames() {
        ensureInitialized();
        JsonNode resp = rpc("tools/list", Map.of(), nextId++);
        List<String> names = new ArrayList<>();
        for (JsonNode tool : resp.path("result").path("tools")) {
            names.add(tool.path("name").asText());
        }
        return names;
    }

    /** Appelle un outil ; renvoie le JSON du premier contenu texte (le résultat MCP est un String). */
    private static JsonNode callTool(String name, Map<String, Object> arguments) {
        ensureInitialized();
        JsonNode resp = rpc("tools/call", Map.of("name", name, "arguments", arguments), nextId++);
        JsonNode content = resp.path("result").path("content");
        assertTrue(content.isArray() && content.size() > 0,
                "tools/call " + name + " : contenu attendu — " + resp);
        String text = null;
        for (JsonNode c : content) {
            if ("text".equals(c.path("type").asText())) {
                text = c.path("text").asText();
                break;
            }
        }
        assertNotNull(text, "tools/call " + name + " : contenu texte attendu");
        try {
            return MAPPER.readTree(text);
        } catch (Exception e) {
            throw new IllegalStateException("Résultat d'outil illisible : " + text, e);
        }
    }

    @Test
    void toolsListContainesLesCinqOutils() {
        List<String> names = toolNames();
        assertEquals(5, names.size(), "5 outils attendus, reçu : " + names);
        for (String expected : List.of("embed", "similarity", "embed_sparse", "similarity_sparse", "rerank")) {
            assertTrue(names.contains(expected), "outil manquant : " + expected + " — " + names);
        }
    }

    @Test
    void embedRenvoieLeModeleLaDimensionEtLeVecteur() {
        JsonNode r = callTool("embed", Map.of("text", "bonjour"));
        assertFalse(r.has("error"), "embed ne doit pas renvoyer d'erreur : " + r);
        assertEquals("hash-512", r.path("model").asText());
        assertEquals(512, r.path("dimension").asInt());
        assertTrue(r.path("embedding").isArray() && r.path("embedding").size() == 512,
                "embedding[512] attendu, reçu " + r.path("embedding").size());
    }

    @Test
    void similarityEstDansZeroUn() {
        JsonNode r = callTool("similarity", Map.of("a", "bonjour", "b", "bonjour"));
        assertFalse(r.has("error"), "similarity ne doit pas renvoyer d'erreur : " + r);
        double score = r.path("similarity").asDouble(-1);
        assertTrue(score >= 0 && score <= 1, "similarity ∈ [0,1] attendu, reçu " + score);
    }

    @Test
    void embedSparseEstUneErreurExpliciteSurLeMoteurHash() {
        JsonNode r = callTool("embed_sparse", Map.of("text", "bonjour"));
        assertTrue(r.has("error"), "embed_sparse doit renvoyer une erreur explicite : " + r);
        assertTrue(r.path("error").asText().toLowerCase().contains("unavailable"),
                "erreur explicite attendue : " + r.path("error").asText());
    }

    @Test
    void similaritySparseEstUneErreurExpliciteSurLeMoteurHash() {
        JsonNode r = callTool("similarity_sparse", Map.of("a", "bonjour", "b", " salut"));
        assertTrue(r.has("error"), "similarity_sparse doit renvoyer une erreur explicite : " + r);
        assertTrue(r.path("error").asText().toLowerCase().contains("unavailable"),
                "erreur explicite attendue : " + r.path("error").asText());
    }

    @Test
    void rerankRendUneErreurExpliciteSurLeMoteurHash() {
        JsonNode r = callTool("rerank", Map.of("query", "q", "documents", List.of("a", "b"), "top_k", 2));
        assertTrue(r.has("error"), "rerank doit renvoyer une erreur explicite : " + r);
        assertTrue(r.path("error").asText().toLowerCase().contains("unavailable"),
                "erreur explicite attendue : " + r.path("error").asText());
    }

    @Test
    void rerankRefuseAuDelaDeVingtDocuments() {
        List<String> docs = new ArrayList<>();
        for (int i = 0; i < 21; i++) {
            docs.add("document " + i);
        }
        JsonNode r = callTool("rerank", Map.of("query", "question", "documents", docs, "top_k", 5));
        assertTrue(r.path("error").asText().contains("too many documents"),
                "erreur « too many documents » attendue : " + r);
    }

    @Test
    void rerankRefuseUneQueryBlanche() {
        JsonNode r = callTool("rerank", Map.of("query", "   ", "documents", List.of("a"), "top_k", 1));
        assertTrue(r.path("error").asText().contains("query must not be blank"),
                "erreur query blank attendue : " + r);
    }

    @Test
    void embedRefuseUnTexteBlanc() {
        JsonNode r = callTool("embed", Map.of("text", "   "));
        assertTrue(r.path("error").asText().contains("text must not be blank"),
                "erreur text blank attendue : " + r);
    }

    @Test
    void similarityRefuseDesTextesBlancs() {
        JsonNode r = callTool("similarity", Map.of("a", "ok", "b", " "));
        assertTrue(r.path("error").asText().contains("non-blank"),
                "erreur non-blank attendue : " + r);
    }
}
