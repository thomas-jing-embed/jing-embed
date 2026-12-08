package io.jingembed.api;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.util.Map;
import java.util.Optional;
import java.util.Set;

import jakarta.ws.rs.container.ContainerRequestContext;
import jakarta.ws.rs.container.ContainerRequestFilter;
import jakarta.ws.rs.core.MediaType;
import jakarta.ws.rs.core.Response;
import jakarta.ws.rs.ext.Provider;

import org.eclipse.microprofile.config.inject.ConfigProperty;

/**
 * Jeton partagé sur les endpoints REST, exigé dès que le serveur est exposé
 * ({@code jingembed.allow-remote=true} impose {@code jingembed.api-token} — voir
 * StartupChecks). Endpoints de santé exemptés (un health check ne doit jamais
 * être refusé). Le MCP /mcp (routes Vert.x) est couvert par {@code McpTokenFilter}.
 */
@Provider
public class ApiTokenFilter implements ContainerRequestFilter {

    @ConfigProperty(name = "jingembed.api-token")
    Optional<String> apiToken;

    @ConfigProperty(name = "jingembed.allow-remote", defaultValue = "false")
    boolean allowRemote;

    private static final Set<String> HEALTH_PATHS = Set.of("/v1/health", "/v1/healthz");

    @Override
    public void filter(ContainerRequestContext ctx) {
        String token = apiToken.orElse("");
        if (!allowRemote || token.isBlank() || HEALTH_PATHS.contains(ctx.getUriInfo().getPath())) {
            return;
        }
        String header = ctx.getHeaderString("Authorization");
        // Comparaison en temps constant (MessageDigest.isEqual) : pas de timing attack
        // sur le jeton partagé en accès direct.
        boolean ok = header != null && header.startsWith("Bearer ")
                && MessageDigest.isEqual(
                        header.substring("Bearer ".length()).getBytes(StandardCharsets.UTF_8),
                        token.getBytes(StandardCharsets.UTF_8));
        if (!ok) {
            ctx.abortWith(Response.status(401)
                    .entity(Map.of("error", Map.of(
                            "message", "Unauthorized: Authorization: Bearer <token> header required (jingembed.api-token)",
                            "type", "invalid_request_error",
                            "code", "invalid_api_key")))
                    .type(MediaType.APPLICATION_JSON)
                    .build());
        }
    }
}
