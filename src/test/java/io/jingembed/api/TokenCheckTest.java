package io.jingembed.api;

import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

import org.junit.jupiter.api.Test;

class TokenCheckTest {

    @Test
    void autoriseLeBonJeton() {
        assertTrue(TokenCheck.authorized("Bearer abc", "abc"));
    }

    @Test
    void refuseMauvaisContenu() {
        assertFalse(TokenCheck.authorized("Bearer abd", "abc"));
    }

    @Test
    void refuseSansPrefixeBearer() {
        assertFalse(TokenCheck.authorized("abc", "abc"));
    }

    @Test
    void refuseHeaderAbsent() {
        assertFalse(TokenCheck.authorized(null, "abc"));
    }

    @Test
    void refuseJetonVideApresPrefixe() {
        assertFalse(TokenCheck.authorized("Bearer ", "abc"));
    }

    @Test
    void refuseJetonVideConfigure() {
        assertFalse(TokenCheck.authorized("Bearer abc", ""));
    }
}
