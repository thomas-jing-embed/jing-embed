package io.jingembed.metrics;

import java.util.Optional;

import jakarta.enterprise.context.ApplicationScoped;

import org.eclipse.microprofile.config.inject.ConfigProperty;

import io.jingembed.api.TokenCheck;
import io.quarkus.vertx.web.RouteFilter;
import io.vertx.ext.web.RoutingContext;

/**
 * Jeton partagé sur /q/metrics dès exposition réseau (allow-remote=true).
 * MÊME piège que McpTokenFilter (rescan 2026-12-08 §1.4/P2) : ne JAMAIS coder le chemin en dur —
 * il dérive de quarkus.micrometer.export.prometheus.path (configurable). /q/health* reste ouvert
 * (sondes). 401 JSON identique aux autres filtres (TokenCheck). ATTENTION : ce filtre ne couvre
 * PAS l'interface de management (quarkus.management.enabled) — voir application.properties.
 */
@ApplicationScoped
public class MetricsTokenFilter {

    @ConfigProperty(name = "jingembed.api-token")
    Optional<String> apiToken;

    @ConfigProperty(name = "jingembed.allow-remote", defaultValue = "false")
    boolean allowRemote;

    @ConfigProperty(name = "quarkus.micrometer.export.prometheus.path", defaultValue = "/q/metrics")
    String metricsPath;

    private boolean isMetricsPath(String path) {
        String p = "/" + metricsPath.replaceAll("^/+|/+$", "");
        return path.equals(p) || path.startsWith(p + "/");
    }

    @RouteFilter(900)
    void filter(RoutingContext rc) {
        String token = apiToken.orElse("");
        if (!allowRemote || token.isBlank() || !isMetricsPath(rc.normalizedPath())) {
            rc.next();
            return;
        }
        if (TokenCheck.authorized(rc.request().getHeader("Authorization"), token)) {
            rc.next();
        } else {
            rc.response().setStatusCode(401).putHeader("content-type", "application/json")
                    .end("{\"error\":{\"message\":\"Unauthorized: Authorization: Bearer <token> header required (jingembed.api-token)\",\"type\":\"invalid_request_error\",\"code\":\"invalid_api_key\"}}");
        }
    }
}
