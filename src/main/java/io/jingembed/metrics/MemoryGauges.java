package io.jingembed.metrics;

import jakarta.annotation.PreDestroy;
import jakarta.enterprise.context.ApplicationScoped;
import jakarta.inject.Inject;

import org.eclipse.microprofile.config.inject.ConfigProperty;

import io.micrometer.core.instrument.Gauge;
import io.micrometer.core.instrument.MeterRegistry;

/**
 * Jauges mémoire : jingembed_memory_committed_bytes (toujours, MXBean ~340 ns) et
 * jingembed_memory_rss_bytes. RSS : Linux = /proc par scrape (enregistrée si la 1re lecture
 * réussit) ; Windows = sampler 60 s (enregistrée d'emblée, renvoie NaN tant que le cache est vide).
 */
@ApplicationScoped
public class MemoryGauges {

    private final CommittedMemoryProbe committed;
    private final ProcessMemoryProbe rss;
    private final WindowsRssProbe windows; // null hors Windows

    @Inject
    MemoryGauges(MeterRegistry registry,
                 @ConfigProperty(name = "jingembed.metrics.rss-refresh-seconds", defaultValue = "60") long rssRefreshSeconds) {
        this.committed = new CommittedMemoryProbe();
        this.rss = pick(committed, rssRefreshSeconds);
        this.windows = rss instanceof WindowsRssProbe w ? w : null;

        if (committed.available()) {
            Gauge.builder("jingembed_memory_committed_bytes", committed, ProcessMemoryProbe::committedBytes)
                    .description("Committed virtual memory of the process (Windows: Private Bytes; Linux: indicative)")
                    .strongReference(true).register(registry);
        }
        if (windows != null || rss.rssBytes().isPresent()) {
            Gauge.builder("jingembed_memory_rss_bytes", rss, p -> {
                        var v = p.rssBytes();
                        return v.isPresent() ? (double) v.getAsLong() : Double.NaN;
                    })
                    .description("Resident set size (Linux: /proc/self/status per scrape; Windows: 60s background sample)")
                    .strongReference(true).register(registry);
        }
    }

    private static ProcessMemoryProbe pick(CommittedMemoryProbe committed, long refreshSeconds) {
        String os = System.getProperty("os.name", "").toLowerCase();
        if (os.contains("win")) {
            return new WindowsRssProbe(refreshSeconds);
        }
        if (os.contains("linux")) {
            return new LinuxRssProbe();
        }
        return committed; // OS inconnu : RSS indisponible, commit seul
    }

    @PreDestroy
    void stop() {
        if (windows != null) {
            windows.stop();
        }
    }
}
