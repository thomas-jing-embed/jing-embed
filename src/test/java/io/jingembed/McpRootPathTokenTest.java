package io.jingembed;

import static io.restassured.RestAssured.given;
import static org.hamcrest.Matchers.not;

import java.util.Map;

import org.junit.jupiter.api.Test;

import io.quarkus.test.junit.QuarkusTest;
import io.quarkus.test.junit.QuarkusTestProfile;
import io.quarkus.test.junit.TestProfile;

/**
 * Le piège P2 du rescan 2026-12-08 (§1.4) : le filtre de jeton MCP suit le root-path CONFIGURÉ —
 * un root-path personnalisé ne doit JAMAIS faire sortir les routes MCP du périmètre du jeton.
 */
@QuarkusTest
@TestProfile(McpRootPathTokenTest.Profile.class)
class McpRootPathTokenTest {

    public static class Profile implements QuarkusTestProfile {
        @Override
        public Map<String, String> getConfigOverrides() {
            return Map.of(
                    "jingembed.allow-remote", "true",
                    "jingembed.api-token", "shared-secret-test-1234",
                    "quarkus.mcp.server.http.root-path", "api");
        }
    }

    @Test
    void cheminMCPPersonnaliseResteProtege() {
        // Routes MCP déplacées sous /api : toujours 401 sans jeton (jamais de perte silencieuse).
        given().when().get("/api").then().statusCode(401);
        given().when().get("/api/sse").then().statusCode(401);
        // Avec le jeton, le filtre laisse passer (le statut vient alors de la couche MCP).
        given().header("Authorization", "Bearer shared-secret-test-1234")
                .when().get("/api").then().statusCode(not(401));
        // Le chemin par défaut n'existe plus : 404, pas de fuite vers une route sans jeton.
        given().when().get("/mcp").then().statusCode(404);
    }
}
