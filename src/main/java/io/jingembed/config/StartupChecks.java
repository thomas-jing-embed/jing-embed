package io.jingembed.config;

import java.util.Optional;

import jakarta.enterprise.context.ApplicationScoped;
import jakarta.enterprise.event.Observes;

import org.eclipse.microprofile.config.inject.ConfigProperty;
import org.jboss.logging.Logger;

import io.quarkus.runtime.StartupEvent;

/**
 * Contrôles de sécurité au démarrage. Par défaut, toute écoute hors loopback est
 * REFUSÉE ; l'exposition explicite ({@code jingembed.allow-remote=true}) exige
 * désormais un jeton partagé ({@code jingembed.api-token}), sinon le démarrage
 * échoue — jamais d'exposition nue.
 */
@ApplicationScoped
public class StartupChecks {

    private static final Logger LOG = Logger.getLogger(StartupChecks.class);

    @ConfigProperty(name = "quarkus.http.host", defaultValue = "0.0.0.0")
    String httpHost;

    @ConfigProperty(name = "jingembed.allow-remote", defaultValue = "false")
    boolean allowRemote;

    @ConfigProperty(name = "jingembed.api-token")
    Optional<String> apiToken;

    void onStart(@Observes StartupEvent event) {
        check(httpHost, allowRemote, apiToken);
    }

    /** Logique pure (testable sans CDI) : refuse l'exposition nue, exige le jeton hors loopback. */
    static void check(String host, boolean allowRemote, Optional<String> apiToken) {
        if (isLoopback(host)) {
            return;
        }
        if (!allowRemote) {
            throw new IllegalStateException("quarkus.http.host=" + host
                    + " would expose the server on the network WITHOUT authentication. "
                    + "Stay on 127.0.0.1, or set jingembed.allow-remote=true ONLY "
                    + "if an authenticated proxy protects the service.");
        }
        if (apiToken.filter(t -> !t.isBlank() && t.length() >= 16).isEmpty()) {
            throw new IllegalStateException("jingembed.allow-remote=true requires jingembed.api-token "
                    + "(shared token of at least 16 characters — REST and MCP will require "
                    + "Authorization: Bearer <token>, health exempt). Bare exposure is refused by design.");
        }
        LOG.warnf("Network exposure explicitly accepted (jingembed.allow-remote=true, token configured) — "
                + "REST and MCP require Authorization: Bearer. CAUTION: without TLS in front of the "
                + "service (https proxy), the token travels in CLEARTEXT — put a TLS proxy in front.");
    }

    private static boolean isLoopback(String host) {
        return "127.0.0.1".equals(host)
                || "::1".equals(host)
                || "localhost".equalsIgnoreCase(host);
    }
}
