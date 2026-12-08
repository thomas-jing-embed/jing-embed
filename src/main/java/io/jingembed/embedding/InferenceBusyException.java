package io.jingembed.embedding;

/**
 * Le moteur est saturé : trop d'inférences simultanées. Mappé en HTTP 503 avec un
 * {@code Retry-After} CAUSAL (spec agent-33 §5.2, 2026-12-08 — valeurs à recalibrer par E503) :
 * queue_full 7 s, wait_timeout 15 s, shutting_down 120 s, slots_full 1 s. Le corps du 503 porte
 * la cause (champ additif {@code cause}) ; le 503 du rate-limiting nginx, lui, n'a PAS de
 * Retry-After — c'est le discriminateur « serveur saturé vs proxy » exigé par STRATEGIE §6.
 */
public final class InferenceBusyException extends RuntimeException {

    public enum Reason {
        QUEUE_FULL, WAIT_TIMEOUT, SHUTTING_DOWN, SLOTS_FULL
    }

    private final Reason reason;
    private final int retryAfterSeconds;

    public InferenceBusyException(Reason reason, int retryAfterSeconds, String message) {
        super(message);
        this.reason = reason;
        this.retryAfterSeconds = retryAfterSeconds;
    }

    public Reason reason() {
        return reason;
    }

    public int retryAfterSeconds() {
        return retryAfterSeconds;
    }
}
