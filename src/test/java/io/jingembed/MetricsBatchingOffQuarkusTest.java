package io.jingembed;

import static io.restassured.RestAssured.given;
import static org.hamcrest.Matchers.equalTo;

import java.util.Map;

import org.junit.jupiter.api.Test;

import io.quarkus.test.junit.QuarkusTest;
import io.quarkus.test.junit.QuarkusTestProfile;
import io.quarkus.test.junit.TestProfile;

/**
 * Batching off : la santé reste UP (jamais DOWN permanent) — ex-classe imbriquée
 * {@code BatchingOff} de MetricsQuarkusTest, éclatée en classe top-level le 2026-12-21
 * (les classes imbriquées statiques n'étaient jamais découvertes par surefire).
 */
@QuarkusTest
@TestProfile(MetricsBatchingOffQuarkusTest.Profile.class)
class MetricsBatchingOffQuarkusTest {

    public static class Profile implements QuarkusTestProfile {
        @Override
        public Map<String, String> getConfigOverrides() {
            return Map.of("jingembed.batching.enabled", "false");
        }
    }

    @Test
    void healthzOkAvecQueueCapacityZero() {
        // Le piège spec §2.3 : batching off → capacity 0 → la santé reste UP (jamais DOWN permanent).
        given().when().get("/v1/healthz").then().statusCode(200)
                .body("status", equalTo("ok"))
                .body("queueCapacity", equalTo(0))
                .body("queueCharLimit", equalTo(0));
    }
}
