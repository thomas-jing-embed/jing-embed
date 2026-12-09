package io.jingembed.metrics;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.util.OptionalLong;
import java.util.concurrent.atomic.AtomicInteger;

import org.junit.jupiter.api.Test;

class WindowsRssProbeTest {

    private static OptionalLong awaitSample(WindowsRssProbe probe) throws InterruptedException {
        // 5 s : marge pour les runners CI chargés (le sampler échantillonne toutes les refreshSeconds).
        for (int i = 0; i < 250; i++) {
            OptionalLong v = probe.rssBytes();
            if (v.isPresent()) {
                return v;
            }
            Thread.sleep(20);
        }
        return OptionalLong.empty();
    }

    @Test
    void samplerInjectionDonneLaValeur() throws Exception {
        WindowsRssProbe probe = new WindowsRssProbe(1, pid -> OptionalLong.of(123_456_789L));
        try {
            assertEquals(OptionalLong.of(123_456_789L), awaitSample(probe));
        } finally {
            probe.stop();
        }
    }

    @Test
    void echecInvalideLeCache() throws Exception {
        WindowsRssProbe probe = new WindowsRssProbe(1, pid -> OptionalLong.empty());
        try {
            // Cache jamais rempli : la sonde rend vide (jamais de valeur poubelle — la jauge rend NaN).
            for (int i = 0; i < 5; i++) {
                assertTrue(probe.rssBytes().isEmpty());
                Thread.sleep(30);
            }
        } finally {
            probe.stop();
        }
    }

    @Test
    void echecPuisSuccesRecupere() throws Exception {
        AtomicInteger calls = new AtomicInteger();
        // Un seul échec avant le succès : le 2e échantillon (t≈1 s) porte déjà la valeur —
        // pas de course avec la fenêtre d'attente (flake mesuré sur runner CI, 2026-12-09).
        WindowsRssProbe probe = new WindowsRssProbe(1, pid -> calls.incrementAndGet() == 1
                ? OptionalLong.empty() : OptionalLong.of(42_000_000L));
        try {
            assertEquals(OptionalLong.of(42_000_000L), awaitSample(probe));
        } finally {
            probe.stop();
        }
    }
}
