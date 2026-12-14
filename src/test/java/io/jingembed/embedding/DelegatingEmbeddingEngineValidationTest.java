package io.jingembed.embedding;

import static org.junit.jupiter.api.Assertions.assertDoesNotThrow;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

import org.junit.jupiter.api.Test;

/**
 * C-I3 : le pas du sampler RSS Windows doit être validé au démarrage — 0 ferait
 * tourner le sampler en boucle serrée (powershell spawné en continu).
 */
class DelegatingEmbeddingEngineValidationTest {

    @Test
    void rssRefreshSecondsDoitEtreAuMoins1() {
        assertDoesNotThrow(() -> DelegatingEmbeddingEngine.validateRssRefreshSeconds(1));
        assertDoesNotThrow(() -> DelegatingEmbeddingEngine.validateRssRefreshSeconds(60));

        IllegalStateException zero = assertThrows(IllegalStateException.class,
                () -> DelegatingEmbeddingEngine.validateRssRefreshSeconds(0));
        assertTrue(zero.getMessage().contains("rss-refresh-seconds"), zero.getMessage());
        assertTrue(zero.getMessage().contains("0"), zero.getMessage());

        assertThrows(IllegalStateException.class,
                () -> DelegatingEmbeddingEngine.validateRssRefreshSeconds(-5));
    }
}
