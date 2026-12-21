package io.jingembed;

import static io.restassured.RestAssured.given;
import static org.hamcrest.Matchers.containsString;
import static org.hamcrest.Matchers.equalTo;

import org.junit.jupiter.api.Test;

import io.quarkus.test.junit.QuarkusTest;

/**
 * Verrouille les en-têtes de durcissement et les limites HTTP annoncés au README §Security
 * (mesurés en sonde réelle le 2026-12-20, rapport 08-rapport-mesures ; ici en test automatisé,
 * 2026-12-21) : {@code X-Content-Type-Options: nosniff}, {@code Cache-Control: no-store},
 * gzip, limite de corps 4 Mo → 413. Profil de test : moteur hash, aucune config particulière.
 */
@QuarkusTest
public class SecurityHeadersQuarkusTest {

    @io.quarkus.test.common.http.TestHTTPResource
    java.net.URL url;

    @Test
    void nosniffEtNoStoreSurModels() {
        given()
                .when().get("/v1/models")
                .then()
                .statusCode(200)
                .header("X-Content-Type-Options", equalTo("nosniff"))
                .header("Cache-Control", equalTo("no-store"));
    }

    @Test
    void gzipActiveSurEmbeddings() {
        given()
                .header("Accept-Encoding", "gzip")
                .contentType("application/json")
                .body("{\"input\":\"gzip probe\"}")
                .when().post("/v1/embeddings")
                .then()
                .statusCode(200)
                .header("Content-Encoding", containsString("gzip"));
    }

    @Test
    void corpsAuDelaDe4MoRefuse413() throws Exception {
        // 4,4 Mo > quarkus.http.limits.max-body-size=4m. Vert.x répond 413 dès la lecture des
        // en-têtes (Content-Length > limite) et ferme : un client HTTP haut niveau qui écrit le
        // corps complet peut recevoir un reset (mesuré 2026-12-21 avec RestAssured) — on lit
        // donc la ligne de statut en socket brute, sans envoyer le corps. La sonde réelle du
        // 2026-12-20 a mesuré le même 413 corps vide via node fetch.
        java.net.URL testUrl = url;
        try (java.net.Socket socket = new java.net.Socket("127.0.0.1", testUrl.getPort())) {
            // E-8 (contre-revue V4 Pro, 2026-12-21) : si Vert.x changeait de comportement et
            // attendait le corps complet avant de répondre, la lecture bloquerait — timeout
            // pour échouer au lieu de pendre.
            socket.setSoTimeout(5000);
            java.io.OutputStream out = socket.getOutputStream();
            String headers = "POST /v1/embeddings HTTP/1.1\r\n"
                    + "Host: 127.0.0.1\r\n"
                    + "Content-Type: application/json\r\n"
                    + "Content-Length: 4400000\r\n"
                    + "Connection: close\r\n\r\n";
            out.write(headers.getBytes(java.nio.charset.StandardCharsets.UTF_8));
            out.flush();
            java.io.BufferedReader in = new java.io.BufferedReader(
                    new java.io.InputStreamReader(socket.getInputStream(),
                            java.nio.charset.StandardCharsets.US_ASCII));
            String status = in.readLine();
            org.junit.jupiter.api.Assertions.assertTrue(
                    status != null && status.contains("413"),
                    "statut attendu 413, reçu : " + status);
        }
        // Le serveur reste vivant après le refus.
        given().when().get("/v1/health").then().statusCode(200);
    }
}
