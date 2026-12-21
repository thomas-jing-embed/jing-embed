package io.jingembed;

import static io.restassured.RestAssured.given;
import static org.hamcrest.Matchers.containsString;
import static org.hamcrest.Matchers.equalTo;

import org.junit.jupiter.api.Test;

import io.quarkus.test.junit.QuarkusTest;

/**
 * Preuves d'intégration de l'observabilité (spec agent-27 §9.2, T8-T12bis).
 * Moteur hash forcé par src/test/resources — aucun modèle, aucun téléchargement.
 *
 * <p>2026-12-21 : les anciennes classes imbriquées statiques ({@code Defaults},
 * {@code BatchingOff}, {@code CharLimit}, {@code MetricsToken}, {@code MetricsPathCustom})
 * n'étaient JAMAIS découvertes par surefire (aucun « Running io.jingembed.MetricsQuarkusTest »,
 * aucune entrée surefire-reports — découvert par la contre-revue V4 Pro de la vérification
 * 6 axes). Elles ont été éclatées en classes top-level : {@link MetricsBatchingOffQuarkusTest},
 * {@link MetricsCharLimitQuarkusTest}, {@link MetricsTokenQuarkusTest},
 * {@link MetricsPathCustomQuarkusTest}.</p>
 */
@QuarkusTest
class MetricsQuarkusTest {

    @Test
    void metricsShape() {
        // Réchauffe le binder HTTP : au moins une requête servie.
        given().contentType("application/json").body("{\"input\":\"metrics warm\"}")
                .when().post("/v1/embeddings").then().statusCode(200);
        given().when().get("/q/metrics").then().statusCode(200)
                .body(containsString("jingembed_queue_depth"))
                .body(containsString("jingembed_worker_alive"))
                .body(containsString("jingembed_queue_capacity"))
                .body(containsString("jvm_memory_committed_bytes"))
                .body(containsString("jingembed_start_time_epoch_seconds"))
                .body(containsString("process_uptime_seconds"))
                .body(containsString("jvm_memory_used_bytes"))
                .body(containsString("http_server_requests_seconds_count"))
                .body(containsString("jingembed_texts_total"))
                .body(containsString("jingembed_batches_total{engine=\"hash\",outcome=\"ok\""));
    }

    @Test
    void smallryeHealth() {
        // SmallRye Health pretty-print son JSON (« "status": "UP" » avec espaces) : on assert
        // par chemin JSON, pas par sous-chaîne brute (2026-12-21 : l'ancienne assertion par
        // chaîne ne serait jamais passée — test jamais exécuté, corrigé avec l'éclatement).
        given().when().get("/q/health/live").then().statusCode(200)
                .body("status", equalTo("UP"));
        given().when().get("/q/health/ready").then().statusCode(200)
                .body("status", equalTo("UP"));
    }
}
