package io.jingembed;

import static io.restassured.RestAssured.given;
import static org.hamcrest.Matchers.containsString;
import static org.hamcrest.Matchers.equalTo;

import java.util.Map;

import org.junit.jupiter.api.Test;

import io.quarkus.test.junit.QuarkusTest;
import io.quarkus.test.junit.QuarkusTestProfile;
import io.quarkus.test.junit.TestProfile;

/**
 * Limite de caractères de la file : 503 déterministe compté {@code reason="char-limit"} —
 * ex-classe imbriquée {@code CharLimit} de MetricsQuarkusTest, éclatée en classe top-level le
 * 2026-12-21 (les classes imbriquées statiques n'étaient jamais découvertes par surefire).
 */
@QuarkusTest
@TestProfile(MetricsCharLimitQuarkusTest.Profile.class)
class MetricsCharLimitQuarkusTest {

    public static class Profile implements QuarkusTestProfile {
        @Override
        public Map<String, String> getConfigOverrides() {
            return Map.of("jingembed.batching.queue-char-limit", "10");
        }
    }

    @Test
    void overloadedCounterDeterministe() {
        // 100 chars > limite 10 → 503 certain, compté reason="char-limit" (déterministe, pas de course).
        // T503.5 : Retry-After causal + cause additive queue_full dans le corps. La valeur exacte du
        // Retry-After est la formule dynamique max(7, min(60, …)) : sur une file quasi vide et un
        // serveur froid elle vaut 7 (plancher) — on assert le plancher, jamais une valeur fixe au-delà.
        given().contentType("application/json").body("{\"input\":\"" + "x".repeat(100) + "\"}")
                .when().post("/v1/embeddings").then().statusCode(503)
                .header("Retry-After", equalTo("7"))
                .body("error.code", equalTo("overloaded"))
                .body("error.cause", equalTo("queue_full"));
        given().when().get("/q/metrics").then().statusCode(200)
                .body(containsString("reason=\"char-limit\""));
    }
}
