package io.jingembed;

import static io.restassured.RestAssured.given;
import static org.hamcrest.Matchers.equalTo;
import static org.hamcrest.Matchers.nullValue;

import org.junit.jupiter.api.Test;

import io.quarkus.test.junit.QuarkusTest;

/**
 * Verrouille les deux protections d'origine annoncées au README §Security, mesurées en sonde
 * réelle le 2026-12-20 (rapport 08-rapport-mesures) et jusqu'ici sans test automatisé
 * (2026-12-21) :
 * <ul>
 * <li>CORS liste fermée locale : origine autorisée → ACAO en écho ; origine étrangère → 403,
 *     jamais d'Access-Control-Allow-Origin ;</li>
 * <li>DNS-rebinding MCP : un {@code Origin} présent et non-local sur {@code /mcp} → 403
 *     « Invalid origin » (protection intégrée de quarkus-mcp-server-http, activée par défaut).</li>
 * </ul>
 */
@QuarkusTest
public class CorsAndOriginQuarkusTest {

    @Test
    void preflightOrigineLocaleAutorisee() {
        given()
                .header("Origin", "http://localhost:5173")
                .header("Access-Control-Request-Method", "POST")
                .when().options("/v1/embeddings")
                .then()
                .statusCode(200)
                .header("Access-Control-Allow-Origin", equalTo("http://localhost:5173"));
    }

    @Test
    void preflightOrigineEtrangereRefusee() {
        given()
                .header("Origin", "http://evil.example")
                .header("Access-Control-Request-Method", "POST")
                .when().options("/v1/embeddings")
                .then()
                .statusCode(403)
                .header("Access-Control-Allow-Origin", nullValue());
    }

    @Test
    void mcpOriginEtranger403() {
        // POST initialize avec Origin hostile → 403 « Invalid origin », aucune session.
        given()
                .header("Origin", "https://evil.example")
                .header("Accept", "application/json, text/event-stream")
                .header("MCP-Protocol-Version", "2025-06-18")
                .contentType("application/json")
                .body("{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"initialize\",\"params\":{"
                        + "\"protocolVersion\":\"2025-06-18\",\"capabilities\":{},"
                        + "\"clientInfo\":{\"name\":\"jing-embed-test\",\"version\":\"1.0\"}}}")
                .when().post("/mcp")
                .then()
                .statusCode(403);
    }

    @Test
    void mcpOriginLocalPasse() {
        // Origin localhost (liste CORS) → pas de 403 DNS-rebinding (le statut vient de la couche MCP).
        given()
                .header("Origin", "http://localhost:5173")
                .header("Accept", "application/json, text/event-stream")
                .header("MCP-Protocol-Version", "2025-06-18")
                .contentType("application/json")
                .body("{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"initialize\",\"params\":{"
                        + "\"protocolVersion\":\"2025-06-18\",\"capabilities\":{},"
                        + "\"clientInfo\":{\"name\":\"jing-embed-test\",\"version\":\"1.0\"}}}")
                .when().post("/mcp")
                .then()
                .statusCode(org.hamcrest.Matchers.not(403));
    }

    @Test
    void mcpSansOriginPasse() {
        // Sans Origin (curl/SDK non-navigateur) → pas de 403 (la protection ne vise que le navigateur).
        given()
                .header("Accept", "application/json, text/event-stream")
                .header("MCP-Protocol-Version", "2025-06-18")
                .contentType("application/json")
                .body("{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"initialize\",\"params\":{"
                        + "\"protocolVersion\":\"2025-06-18\",\"capabilities\":{},"
                        + "\"clientInfo\":{\"name\":\"jing-embed-test\",\"version\":\"1.0\"}}}")
                .when().post("/mcp")
                .then()
                .statusCode(org.hamcrest.Matchers.not(403));
    }
}
