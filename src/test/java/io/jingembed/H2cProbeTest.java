package io.jingembed;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.io.InputStream;
import java.io.OutputStream;
import java.net.InetSocketAddress;
import java.net.Socket;
import java.nio.charset.StandardCharsets;

import org.junit.jupiter.api.Test;

import io.quarkus.test.junit.QuarkusTest;
import io.restassured.RestAssured;

/**
 * h2c ACTIF : la préface HTTP/2 en clair reçoit une trame SETTINGS (pile Netty HTTP/2).
 * C'est la surface qui justifie le P1 Netty 4.1.142 (CVE-2026-93579, injection CR/LF/NUL
 * dans les en-têtes HTTP/2 — h2c mesuré actif en exposition directe, rescan 2026-12-08).
 * Garde-fou anti-régression : si la pile h2 disparaît, le test le voit.
 */
@QuarkusTest
public class H2cProbeTest {

    @Test
    void prefaceH2cRecoitUnSettingsFrame() throws Exception {
        int port = RestAssured.port;
        try (Socket socket = new Socket()) {
            socket.connect(new InetSocketAddress("127.0.0.1", port), 5000);
            socket.setSoTimeout(5000);
            OutputStream out = socket.getOutputStream();
            // Préface HTTP/2 (RFC 7540 §3.5) : "PRI * HTTP/2.0\r\n\r\nSM\r\n\r\n"
            out.write("PRI * HTTP/2.0\r\n\r\nSM\r\n\r\n".getBytes(StandardCharsets.US_ASCII));
            out.flush();
            InputStream in = socket.getInputStream();
            // En-tête de trame : length(3 octets) | type(1) | flags(1) | stream-id(4)
            byte[] header = in.readNBytes(9);
            assertEquals(9, header.length, "9 octets d'en-tête de trame attendus");
            int type = header[3] & 0xFF;
            assertEquals(0x04, type, "type de trame = SETTINGS (0x04), reçu : " + type);
            int streamId = ((header[5] & 0xFF) << 24) | ((header[6] & 0xFF) << 16)
                    | ((header[7] & 0xFF) << 8) | (header[8] & 0x7F);
            assertEquals(0, streamId, "stream-id 0 (trame de connexion)");
            assertTrue(header.length == 9);
        }
    }
}
