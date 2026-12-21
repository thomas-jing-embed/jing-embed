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
 * Preuves d'intégration de l'observabilité (spec agent-27 §9.2, T8-T12bis).
 * Moteur hash forcé par src/test/resources — aucun modèle, aucun téléchargement.
 */
class MetricsQuarkusTest {

    @QuarkusTest
    static class Defaults {

        @Test
        void metricsShape() {
            // Réchauffe le binder HTTP : au moins une requête servie.
            given().contentType("application/json").body("{\"input\":\"metrics warm\"}")
                    .when().post("/v1/embeddings").then().statusCode(200);
            given().when().get("/q/metrics").then().statusCode(200)
                    .body(containsString("jingembed_queue_depth"))
                    .body(containsString("jingembed_worker_alive"))
                    .body(containsString("jingembed_queue_capacity"))
                    .body(containsString("jingembed_memory_committed_bytes"))
                    .body(containsString("jingembed_start_time_epoch_seconds"))
                    .body(containsString("process_uptime_seconds"))
                    .body(containsString("jvm_memory_used_bytes"))
                    .body(containsString("http_server_requests_seconds_count"))
                    .body(containsString("jingembed_texts_total"))
                    .body(containsString("jingembed_batches_total{engine=\"hash\",outcome=\"ok\""));
        }

        @Test
        void smallryeHealth() {
            given().when().get("/q/health/live").then().statusCode(200)
                    .body(containsString("\"status\":\"UP\""));
            given().when().get("/q/health/ready").then().statusCode(200)
                    .body(containsString("\"status\":\"UP\""));
        }
    }

    @QuarkusTest
    @TestProfile(BatchingOff.Profile.class)
    static class BatchingOff {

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

    @QuarkusTest
    @TestProfile(CharLimit.Profile.class)
    static class CharLimit {

        public static class Profile implements QuarkusTestProfile {
            @Override
            public Map<String, String> getConfigOverrides() {
                return Map.of("jingembed.batching.queue-char-limit", "10");
            }
        }

        @Test
        void overloadedCounterDeterministe() {
            // 100 chars > limite 10 → 503 certain, compté reason="char-limit" (déterministe, pas de course).
            // T503.5 : Retry-After causal 7 s + cause additive queue_full dans le corps.
            given().contentType("application/json").body("{\"input\":\"" + "x".repeat(100) + "\"}")
                    .when().post("/v1/embeddings").then().statusCode(503)
                    .header("Retry-After", "7")
                    .body("error.code", equalTo("overloaded"))
                    .body("error.cause", equalTo("queue_full"));
            given().when().get("/q/metrics").then().statusCode(200)
                    .body(containsString("reason=\"char-limit\""));
        }
    }

    @QuarkusTest
    @TestProfile(MetricsToken.Profile.class)
    static class MetricsToken {

        public static class Profile implements QuarkusTestProfile {
            @Override
            public Map<String, String> getConfigOverrides() {
                return Map.of(
                        "jingembed.allow-remote", "true",
                        "jingembed.api-token", "secret-test");
            }
        }

        @Test
        void metricsSansJeton401() {
            given().when().get("/q/metrics").then().statusCode(401);
        }

        @Test
        void metricsAvecJeton200() {
            given().header("Authorization", "Bearer shared-secret-test-1234")
                    .when().get("/q/metrics").then().statusCode(200);
        }

        @Test
        void healthLiveResteOuverte() {
            // Les sondes restent exemptées : /q/health* ne passe pas par MetricsTokenFilter.
            given().when().get("/q/health/live").then().statusCode(200);
        }
    }

    @QuarkusTest
    @TestProfile(MetricsPathCustom.Profile.class)
    static class MetricsPathCustom {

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
}
