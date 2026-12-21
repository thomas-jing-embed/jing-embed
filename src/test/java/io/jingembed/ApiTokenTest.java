package io.jingembed;

import static io.restassured.RestAssured.given;
import static org.hamcrest.Matchers.containsString;

import java.util.Map;

import org.junit.jupiter.api.Test;

import io.quarkus.test.junit.QuarkusTest;
import io.quarkus.test.junit.QuarkusTestProfile;
import io.quarkus.test.junit.TestProfile;

/**
 * Verrouille le garde-fou d'exposition : dès jingembed.allow-remote=true, les endpoints
 * REST exigent Authorization: Bearer <token> (jingembed.api-token), santé exemptée.
 */
@QuarkusTest
@TestProfile(ApiTokenTest.Profile.class)
class ApiTokenTest {

    public static class Profile implements QuarkusTestProfile {
        @Override
        public Map<String, String> getConfigOverrides() {
            return Map.of(
                    "jingembed.allow-remote", "true",
                    "jingembed.api-token", "shared-secret-test-1234");
        }
    }

    @Test
    void sansJeton401() {
        given()
                .body("{\"input\":\"bonjour\"}")
                .contentType("application/json")
                .when().post("/v1/embeddings")
                .then().statusCode(401)
                .body(containsString("invalid_api_key"));
    }

    @Test
    void avecJeton200() {
        given()
                .header("Authorization", "Bearer shared-secret-test-1234")
                .body("{\"input\":\"bonjour\"}")
                .contentType("application/json")
                .when().post("/v1/embeddings")
                .then().statusCode(200);
    }

    @Test
    void santeExemptee() {
        given().when().get("/v1/healthz").then().statusCode(200);
    }

    @Test
    void readyExempte() {
        // /v1/ready est une sonde comme healthz : exemptée du jeton (bascule nginx sans auth).
        given().when().get("/v1/ready").then().statusCode(200);
    }

    @Test
    void mcpSansJeton401() {
        given().when().get("/mcp").then().statusCode(401);
    }

    @Test
    void mcpAvecJetonPasseLeFiltre() {
        // Avec le jeton, le filtre laisse passer : le code de statut vient de la couche MCP
        // (405/400/etc.), jamais 401.
        given()
                .header("Authorization", "Bearer shared-secret-test-1234")
                .when().get("/mcp")
                .then().statusCode(org.hamcrest.Matchers.not(401));
    }
}
