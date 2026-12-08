package io.jingembed.embedding;

/** Le moteur est saturé : trop d'inférences simultanées. Mappé en HTTP 503. */
public final class InferenceBusyException extends RuntimeException {

    public InferenceBusyException(String message) {
        super(message);
    }
}
