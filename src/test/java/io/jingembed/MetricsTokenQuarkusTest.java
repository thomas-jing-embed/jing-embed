package io.jingembed;

import static io.restassured.RestAssured.given;

import java.util.Map;

import org.junit.jupiter.api.Test;

import io.quarkus.test.junit.QuarkusTest;
import io.quarkus.test.junit.QuarkusTestProfile;
import io.quarkus.test.junit.TestProfile;

/**
 * /q/metrics exige le jeton partagé quand allow-remote=true ; les sondes /q/health* restent
 * ouvertes — ex-classe imbriquée {@code MetricsToken} de MetricsQuarkusTest, éclatée en classe
 * top-level le 2026-12-21 (les classes imbriquées statiques n'étaient jamais découvertes par
 * surefire : cette preuve 401/200 ne s'exécutait PAS ; le jeton a aussi été aligné à ≥ 16
 * caractères, politique StartupChecks du 2026-12-21).
 */
@QuarkusTest
@TestProfile(MetricsTokenQuarkusTest.Profile.class)
class MetricsTokenQuarkusTest {

    public static class Profile implements QuarkusTestProfile {
        @Override
        public Map<String, String> getConfigOverrides() {
            return Map.of(
                    "jingembed.allow-remote", "true",
                    "jingembed.api-token", "shared-secret-test-1234");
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
