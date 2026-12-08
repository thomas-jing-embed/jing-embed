package io.jingembed.api;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;

/** Comparaison Bearer en temps constant (MessageDigest.isEqual) — partagée par les 3 filtres de jeton. */
public final class TokenCheck {

    private TokenCheck() {
    }

    /** {@code header} = valeur brute de « Authorization » ; préfixe Bearer exigé, temps constant par contenu. */
    public static boolean authorized(String header, String token) {
        return header != null && header.startsWith("Bearer ")
                && MessageDigest.isEqual(
                        header.substring("Bearer ".length()).getBytes(StandardCharsets.UTF_8),
                        token.getBytes(StandardCharsets.UTF_8));
    }
}
