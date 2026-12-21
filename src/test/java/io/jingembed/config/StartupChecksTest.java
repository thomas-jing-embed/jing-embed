package io.jingembed.config;

import static org.junit.jupiter.api.Assertions.assertDoesNotThrow;
import static org.junit.jupiter.api.Assertions.assertThrows;

import java.util.Optional;

import org.junit.jupiter.api.Test;

/**
 * La logique fail-closed de StartupChecks (V2 de meta-controle 2026-12-07 : aucun test).
 * Le refus au DÉMARRAGE a été mesuré en conditions réelles par le re-scan 2026-12-09
 * (0.0.0.0 + allow-remote sans jeton → exit 1, aucune fenêtre d'exposition) — ici, la
 * logique pure des 4 branches, déterministe.
 */
class StartupChecksTest {

    @Test
    void loopbackToujoursAccepte() {
        assertDoesNotThrow(() -> StartupChecks.check("127.0.0.1", false, Optional.empty()));
        assertDoesNotThrow(() -> StartupChecks.check("localhost", true, Optional.empty()));
        assertDoesNotThrow(() -> StartupChecks.check("::1", false, Optional.of("t")));
    }

    @Test
    void expositionNueRefusee() {
        // Hors loopback SANS allow-remote → refus (jamais d'exposition sans authentification).
        IllegalStateException e = assertThrows(IllegalStateException.class,
                () -> StartupChecks.check("0.0.0.0", false, Optional.empty()));
        org.junit.jupiter.api.Assertions.assertTrue(e.getMessage().contains("allow-remote"));
    }

    @Test
    void allowRemoteSansJetonRefuse() {
        IllegalStateException e = assertThrows(IllegalStateException.class,
                () -> StartupChecks.check("0.0.0.0", true, Optional.empty()));
        org.junit.jupiter.api.Assertions.assertTrue(e.getMessage().contains("api-token"));
        // Jeton blanc = jeton absent.
        assertThrows(IllegalStateException.class,
                () -> StartupChecks.check("0.0.0.0", true, Optional.of("   ")));
        // Jeton trop court (< 16) = refusé (hygiène 6.7 du 08/12, appliquée 2026-12-21).
        assertThrows(IllegalStateException.class,
                () -> StartupChecks.check("0.0.0.0", true, Optional.of("court1234567")));
    }

    @Test
    void allowRemoteAvecJetonAccepte() {
        assertDoesNotThrow(() -> StartupChecks.check("0.0.0.0", true, Optional.of("0123456789abcdef")));
    }
}
