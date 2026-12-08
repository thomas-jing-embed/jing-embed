package io.jingembed.api;

import java.util.Map;

import jakarta.ws.rs.BadRequestException;
import jakarta.ws.rs.core.MediaType;
import jakarta.ws.rs.core.Response;
import jakarta.ws.rs.ext.Provider;

import org.jboss.logging.Logger;

import io.jingembed.embedding.InferenceBusyException;
import org.jboss.resteasy.reactive.server.ServerExceptionMapper;

/**
 * Format d'erreur unique, compatible OpenAI : {@code {"error": {"message", "type", "code"}}}.
 * Les détails techniques restent côté serveur (logs) — jamais dans la réponse.
 */
@Provider
public class ErrorMappers {

    private static final Logger LOG = Logger.getLogger(ErrorMappers.class);

    @ServerExceptionMapper
    public Response badRequest(BadRequestException e) {
        return error(400, e.getMessage(), "invalid_request_error", "invalid_input");
    }

    @ServerExceptionMapper
    public Response busy(InferenceBusyException e) {
        LOG.warnf("Inference saturated (%s): %s", e.reason(), e.getMessage());
        return Response.status(503)
                .header("Retry-After", String.valueOf(e.retryAfterSeconds()))
                .entity(Map.of("error", Map.of(
                        "message", e.getMessage(),
                        "type", "server_error",
                        "code", "overloaded",
                        "cause", e.reason().name().toLowerCase())))
                .type(MediaType.APPLICATION_JSON)
                .build();
    }

    @ServerExceptionMapper
    public Response internal(IllegalStateException e) {
        LOG.error("Internal server error", e);
        return error(500, "internal error", "server_error", "internal_error");
    }

    private static Response error(int status, String message, String type, String code) {
        return Response.status(status)
                .entity(Map.of("error", Map.of(
                        "message", message,
                        "type", type,
                        "code", code)))
                .type(MediaType.APPLICATION_JSON)
                .build();
    }
}
