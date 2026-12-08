package io.jingembed.metrics;

import java.util.OptionalLong;

/** Sonde mémoire du processus : commit (bytes) et RSS (vide = indisponible). */
public interface ProcessMemoryProbe {
    long committedBytes();
    OptionalLong rssBytes();
}
