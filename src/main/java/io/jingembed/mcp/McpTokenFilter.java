package io.jingembed.mcp;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.util.Optional;

import jakarta.enterprise.context.ApplicationScoped;

import org.eclipse.microprofile.config.inject.ConfigProperty;

import io.quarkus.vertx.web.RouteFilter;
import io.vertx.ext.web.RoutingContext;

/**
 * Jeton partagé sur /mcp dès exposition réseau : les routes MCP sont servies par
 * Vert.x (hors JAX-RS), le filtre REST ne les couvre pas. En allow-remote=true avec
 * jingembed.api-token, les clients MCP doivent envoyer Authorization: Bearer <token>
 * (supporté par les SDK MCP). Comparaison en temps constant (MessageDigest.isEqual).
 */
@ApplicationScoped
public class McpTokenFilter {

    @ConfigProperty(name = "jingembed.api-token")
    Optional<String> apiToken;

    @ConfigProperty(name = "jingembed.allow-remote", defaultValue = "false")
    boolean allowRemote;

    // Préfixe MCP : aligné sur la config de l'extension — un root-path personnalisé ne
    // doit JAMAIS faire sortir les routes MCP du périmètre du jeton (silence sinon).
    @ConfigProperty(name = "quarkus.mcp.server.http.root-path", defaultValue = "mcp")
    String mcpRootPath;

    private boolean isMcpPath(String path) {
        String root = "/" + mcpRootPath.replaceAll("^/+|/+$", "");
        return path.equals(root) || path.startsWith(root + "/");
    }

    // Priorité haute (les valeurs élevées s'exécutent d'abord) : le filtre doit
    // précéder les routes MCP de l'extension, sinon le jeton ne serait jamais
    // vérifié sur /mcp. Vérifié par ApiTokenTest (mcpSansJeton401 / mcpAvecJetonPasseLeFiltre).
    @RouteFilter(900)
    void filter(RoutingContext rc) {
        String token = apiToken.orElse("");
        if (!allowRemote || token.isBlank() || !isMcpPath(rc.normalizedPath())) {
            rc.next();
            return;
        }
        String header = rc.request().getHeader("Authorization");
        boolean ok = header != null && header.startsWith("Bearer ")
                && MessageDigest.isEqual(
                        header.substring("Bearer ".length()).getBytes(StandardCharsets.UTF_8),
                        token.getBytes(StandardCharsets.UTF_8));
        if (ok) {
            rc.next();
        } else {
            rc.response().setStatusCode(401).putHeader("content-type", "application/json")
                    .end("{\"error\":{\"message\":\"Unauthorized: Authorization: Bearer <token> header required (jingembed.api-token)\",\"type\":\"invalid_request_error\",\"code\":\"invalid_api_key\"}}");
        }
    }
}
