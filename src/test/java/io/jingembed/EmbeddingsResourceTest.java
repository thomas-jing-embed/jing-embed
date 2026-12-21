package io.jingembed;

import static io.restassured.RestAssured.given;
import static org.hamcrest.Matchers.equalTo;
import static org.hamcrest.Matchers.greaterThan;
import static org.junit.jupiter.api.Assertions.assertEquals;

import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;
import java.util.concurrent.TimeUnit;

import org.junit.jupiter.api.Test;

import io.quarkus.test.junit.QuarkusTest;

@QuarkusTest
public class EmbeddingsResourceTest {

    @Test
    void embeddingsSmoke() {
        given()
                .contentType("application/json")
                .body("{\"input\": [\"DeepSeek 鲸\", \"hello world\"], \"model\": \"hash-512\"}")
                .when().post("/v1/embeddings")
                .then()
                .statusCode(200)
                .body("object", equalTo("list"))
                .body("data.size()", equalTo(2))
                .body("data[0].object", equalTo("embedding"))
                .body("data[0].embedding.size()", equalTo(512));
    }

    @Test
    void embeddingsAcceptSingleString() {
        given()
                .contentType("application/json")
                .body("{\"input\": \"un seul texte\"}")
                .when().post("/v1/embeddings")
                .then()
                .statusCode(200)
                .body("data.size()", equalTo(1))
                .body("data[0].embedding.size()", equalTo(512));
    }

    @Test
    void embeddingsRejectScalarEntries() {
        // Q1/C-C2 (variante proposée) : plus de stringification silencieuse des scalaires.
        given()
                .contentType("application/json")
                .body("{\"input\": [42, true]}")
                .when().post("/v1/embeddings")
                .then()
                .statusCode(400)
                .body("error.type", equalTo("invalid_request_error"))
                .body("error.message", equalTo(
                        "'input' entries must be strings (OpenAI token arrays are not supported)"));
    }

    @Test
    void tokenArrayEntriesAreRejected() {
        // {"input":[1,2,3]} est un token array OpenAI légitime : refusé, jamais 3 vecteurs de
        // « 1 », « 2 », « 3 » (résultat faux muet d'avant Q1/C-C2).
        given()
                .contentType("application/json")
                .body("{\"input\": [1, 2, 3]}")
                .when().post("/v1/embeddings")
                .then()
                .statusCode(400)
                .body("error.type", equalTo("invalid_request_error"));
    }

    @Test
    void usageCountsRealTokens() {
        // Moteur hash : comptage = nombre de mots. "DeepSeek 鲸" = 2, "hello world" = 2, "un seul texte" = 3.
        // usage.truncated (v0.2.2) : faux quand rien n'est tronqué — jamais de troncature muette.
        given()
                .contentType("application/json")
                .body("{\"input\": [\"DeepSeek 鲸\", \"hello world\", \"un seul texte\"]}")
                .when().post("/v1/embeddings")
                .then()
                .statusCode(200)
                .body("data.size()", equalTo(3))
                .body("usage.prompt_tokens", equalTo(7))
                .body("usage.total_tokens", equalTo(7))
                .body("usage.truncated", equalTo(false));
    }

    @Test
    void blankInputIsRejectedWithOpenAIErrorShape() {
        given()
                .contentType("application/json")
                .body("{\"input\": [\"ok\", \"\"]}")
                .when().post("/v1/embeddings")
                .then()
                .statusCode(400)
                .body("error.type", equalTo("invalid_request_error"))
                .body("error.code", equalTo("invalid_input"))
                .body("error.message", equalTo("'input' contains a blank entry"));
    }

    @Test
    void whitespaceOnlyEntryIsRejected() {
        // 2026-12-21 : alignement REST sur MCP (isBlank) — une chaîne d'espaces seule n'est
        // plus tokenisée en « <s> » muet ; elle est refusée comme la chaîne vide.
        given()
                .contentType("application/json")
                .body("{\"input\": [\"ok\", \"   \"]}")
                .when().post("/v1/embeddings")
                .then()
                .statusCode(400)
                .body("error.type", equalTo("invalid_request_error"))
                .body("error.code", equalTo("invalid_input"));
    }

    @Test
    void nullEntryIsRejected() {
        given()
                .contentType("application/json")
                .body("{\"input\": [\"ok\", null]}")
                .when().post("/v1/embeddings")
                .then().statusCode(400);
    }

    @Test
    void tokenArrayEntryIsRejected() {
        given()
                .contentType("application/json")
                .body("{\"input\": [[1, 2, 3]]}")
                .when().post("/v1/embeddings")
                .then().statusCode(400);
    }

    @Test
    void oversizedBatchIsRejected() {
        String body = "{\"input\": [" + String.join(",", Collections.nCopies(65, "\"x\"")) + "]}";
        given()
                .contentType("application/json")
                .body(body)
                .when().post("/v1/embeddings")
                .then().statusCode(400);
    }

    @Test
    void oversizedBatchWithoutEncodingFormatNamesFloatInMessage() {
        // C-C1 : encoding_format absent (défaut float) ne doit jamais s'afficher « null »
        // dans le message 400 — le défaut réel est « float ».
        String body = "{\"input\": [" + String.join(",", Collections.nCopies(65, "\"x\"")) + "]}";
        given()
                .contentType("application/json")
                .body(body)
                .when().post("/v1/embeddings")
                .then()
                .statusCode(400)
                .body("error.message", equalTo(
                        "Too many entries (65) — maximum is 64 for encoding_format float (jingembed.max-batch)"));
    }

    @Test
    void oversizedTextIsRejected() {
        String huge = "\"" + "a".repeat(16385) + "\"";
        given()
                .contentType("application/json")
                .body("{\"input\": [" + huge + "]}")
                .when().post("/v1/embeddings")
                .then().statusCode(400);
    }

    @Test
    void modelsHasOpenAIShape() {
        given().when().get("/v1/models")
                .then().statusCode(200)
                .body("object", equalTo("list"))
                .body("data[0].object", equalTo("model"))
                // Timestamp Unix réel (compatibilité OpenAI) — pas de « 1970 ».
                .body("data[0].created", greaterThan(1000000000))
                .body("data[0].id", equalTo("hash-512"));
    }

    @Test
    void modelsCreatedIsStableAcrossCalls() throws Exception {
        // C-C4 : OpenAI expose un created stable (timestamp du modèle) ; « maintenant »
        // à chaque appel casse les caches clients. 1,1 s d'écart pour traverser une seconde.
        long first = given().when().get("/v1/models")
                .then().statusCode(200)
                .extract().jsonPath().getLong("data[0].created");
        Thread.sleep(1100);
        long second = given().when().get("/v1/models")
                .then().statusCode(200)
                .extract().jsonPath().getLong("data[0].created");
        assertEquals(first, second, "created doit être constant d'un appel à l'autre");
    }

    @Test
    void healthJson() {
        given().when().get("/v1/health")
                .then().statusCode(200)
                .body("status", equalTo("ok"))
                .body("dimension", equalTo(512));
    }

    @Test
    void healthz() {
        // Contrat enrichi (spec agent-27 §2.2) : JSON détaillé, moteur hash = batching actif
        // (file 256), file vide et worker vivant → 200 + status ok.
        given().when().get("/v1/healthz")
                .then().statusCode(200)
                .body("status", equalTo("ok"))
                .body("workerAlive", equalTo(true))
                .body("queueDepth", equalTo(0))
                .body("queueCapacity", equalTo(256))
                .body("queuedChars", equalTo(0))
                .body("queueCharLimit", equalTo(33554432));
    }

    // ---- v0.3 : encoding_format ----

    @Test
    void unknownEncodingFormatIsRejected() {
        given()
                .contentType("application/json")
                .body("{\"input\": \"x\", \"encoding_format\": \"base64\"}")
                .when().post("/v1/embeddings")
                .then()
                .statusCode(400)
                .body("error.type", equalTo("invalid_request_error"))
                .body("error.message", equalTo(
                        "Unknown encoding_format 'base64' — accepted values: float, sparse, multivector"));
    }

    @Test
    void oversizedEncodingFormatEchoIsTruncatedInMessage() {
        // C-C6 : un encoding_format invalide très long ne doit pas être ré-émis en entier
        // (l'écho non borné permettait des messages de plusieurs Mo).
        String big = "x".repeat(200);
        given()
                .contentType("application/json")
                .body("{\"input\": \"x\", \"encoding_format\": \"" + big + "\"}")
                .when().post("/v1/embeddings")
                .then()
                .statusCode(400)
                .body("error.message", equalTo(
                        "Unknown encoding_format '" + "x".repeat(64) + "…(tronqué)"
                                + "' — accepted values: float, sparse, multivector"));
    }

    @Test
    void sparseHeadUnavailableOnHashEngineIsExplicit400() {
        // Moteur hash : aucune tête sparse — jamais de repli silencieux vers le dense.
        given()
                .contentType("application/json")
                .body("{\"input\": \"x\", \"encoding_format\": \"sparse\"}")
                .when().post("/v1/embeddings")
                .then()
                .statusCode(400)
                .body("error.message", equalTo(
                        "encoding_format sparse is not available in this model — available heads: [] "
                                + "— model outputs: [] "
                                + "(a head is served only when the graph exposes dense_vecs / sparse_vecs / colbert_vecs)"));
    }

    @Test
    void multivectorHeadUnavailableOnHashEngineIsExplicit400() {
        given()
                .contentType("application/json")
                .body("{\"input\": \"x\", \"encoding_format\": \"multivector\"}")
                .when().post("/v1/embeddings")
                .then()
                .statusCode(400)
                .body("error.message", equalTo(
                        "encoding_format multivector is not available in this model — available heads: [] "
                                + "— model outputs: [] "
                                + "(a head is served only when the graph exposes dense_vecs / sparse_vecs / colbert_vecs)"));
    }

    @Test
    void colbertBatchCapIs16() {
        // Plafond dédié multivector : 17 entrées → 400 nommant jingembed.colbert.max-batch
        // (contrôlé AVANT la disponibilité du moteur — 16 ou moins passerait puis 400 moteur).
        String body = "{\"input\": [" + String.join(",", Collections.nCopies(17, "\"x\""))
                + "], \"encoding_format\": \"multivector\"}";
        given()
                .contentType("application/json")
                .body(body)
                .when().post("/v1/embeddings")
                .then()
                .statusCode(400)
                .body("error.message", equalTo(
                        "Too many entries (17) — maximum is 16 for encoding_format multivector (jingembed.colbert.max-batch)"));
    }

    @Test
    void densePathIgnoresUnknownFieldsStill() {
        // Compatibilité : un client v0.2 qui enverrait déjà encoding_format=float ne casse pas.
        given()
                .contentType("application/json")
                .body("{\"input\": [\"ok\"], \"encoding_format\": \"float\"}")
                .when().post("/v1/embeddings")
                .then()
                .statusCode(200)
                .body("data.size()", equalTo(1))
                .body("data[0].embedding.size()", equalTo(512));
    }

    @Test
    void readyReturnsOkJson() {
        // /v1/ready : même corps et mêmes conditions que healthz — la sonde de bascule nginx.
        given().when().get("/v1/ready")
                .then().statusCode(200)
                .body("status", equalTo("ok"))
                .body("workerAlive", equalTo(true));
    }

    @Test
    void concurrentRequestsAreConsistent() throws Exception {
        // Valeur de référence : le premier coefficient du premier vecteur, calcul déterministe.
        float reference = given()
                .contentType("application/json")
                .body("{\"input\": [\"alpha\", \"beta\"]}")
                .when().post("/v1/embeddings")
                .then().statusCode(200)
                .extract().jsonPath().getFloat("data[0].embedding[0]");

        int threads = 8;
        int perThread = 10;
        ExecutorService pool = Executors.newFixedThreadPool(threads);
        try {
            List<Future<Boolean>> futures = new ArrayList<>();
            for (int t = 0; t < threads; t++) {
                futures.add(pool.submit(() -> {
                    for (int i = 0; i < perThread; i++) {
                        given()
                                .contentType("application/json")
                                .body("{\"input\": [\"alpha\", \"beta\"]}")
                                .when().post("/v1/embeddings")
                                .then()
                                .statusCode(200)
                                .body("data.size()", equalTo(2))
                                .body("data[0].embedding[0]", equalTo(reference));
                    }
                    return true;
                }));
            }
            for (Future<Boolean> f : futures) {
                f.get(60, TimeUnit.SECONDS);
            }
        } finally {
            pool.shutdown();
        }
    }
}
