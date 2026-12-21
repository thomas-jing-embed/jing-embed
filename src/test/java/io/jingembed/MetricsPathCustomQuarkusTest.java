package io.jingembed;

import static io.restassured.RestAssured.given;

import java.util.Map;

import org.junit.jupiter.api.Test;

import io.quarkus.test.junit.QuarkusTest;
import io.quarkus.test.junit.QuarkusTestProfile;
import io.quarkus.test.junit.TestProfile;

/**
 * Le filtre suit le chemin CONFIGURÉ de l'export Prometheus (jamais /q/metrics en dur) —
 * ex-classe imbriquée {@code MetricsPathCustom} de MetricsQuarkusTest, éclatée en classe
 * top-level le 2026-12-21 (les classes imbriquées statiques n'étaient jamais découvertes
 * par surefire).
 */
@QuarkusTest
@TestProfile(MetricsPathCustomQuarkusTest.Profile.class)
class MetricsPathCustomQuarkusTest {

    public static class Profile implements QuarkusTestProfile {
        @Override
        public Map<String, String> getConfigOverrides() {
            return Map.of(
                    "jingembed.allow-remote", "true",
                    "jingembed.api-token", "shared-secret-test-1234",
                    "quarkus.micrometer.export.prometheus.path", "/metrics");
        }
    }

    @Test
    void cheminPersonnaliseProtegeAussi() {
        // R9/T12bis : le filtre suit le chemin CONFIGURÉ (piège P2 MCP transposé — jamais de /q/metrics en dur).
        given().when().get("/metrics").then().statusCode(401);
        given().header("Authorization", "Bearer shared-secret-test-1234")
                .when().get("/metrics").then().statusCode(200);
        given().when().get("/q/health/ready").then().statusCode(200);
    }
}
