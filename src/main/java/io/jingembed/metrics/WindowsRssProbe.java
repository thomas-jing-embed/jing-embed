package io.jingembed.metrics;

import java.util.OptionalLong;
import java.util.stream.Collectors;

import org.jboss.logging.Logger;

/**
 * Échantillonneur RSS Windows : thread daemon qui lance « powershell.exe Get-Process » toutes les
 * jingembed.metrics.rss-refresh-seconds (défaut 60 s) et met la valeur en cache (volatile).
 * Immunisé à la localisation (pas de chemins typeperf) ; échec → cache invalidé (la jauge renvoie
 * NaN, jamais de fausse valeur) + log UNE fois par changement d'état. Testable par Sampler injecté.
 */
final class WindowsRssProbe implements ProcessMemoryProbe {

    private static final Logger LOG = Logger.getLogger(WindowsRssProbe.class);

    @FunctionalInterface
    interface Sampler {
        OptionalLong sample(long pid);
    }

    private static OptionalLong realSample(long pid) {
        try {
            Process p = new ProcessBuilder("powershell.exe", "-NoProfile", "-NonInteractive",
                    "-Command", "(Get-Process -Id " + pid + ").WorkingSet64")
                    .redirectErrorStream(true).start();
            try (var in = p.inputReader()) {
                String out = in.lines().collect(Collectors.joining());
                p.waitFor();
                return OptionalLong.of(Long.parseLong(out.trim()));
            }
        } catch (Exception e) {
            return OptionalLong.empty();
        }
    }

    private final long pid = ProcessHandle.current().pid();
    private final long refreshSeconds;
    private final Sampler sampler;
    private final Thread thread;
    private volatile long cached = -1;
    private volatile boolean lastStateOk = true;

    WindowsRssProbe(long refreshSeconds) {
        this(refreshSeconds, WindowsRssProbe::realSample);
    }

    WindowsRssProbe(long refreshSeconds, Sampler sampler) {
        this.refreshSeconds = refreshSeconds;
        this.sampler = sampler;
        this.thread = Thread.ofPlatform().daemon().name("jing-embed-rss-sampler").start(this::loop);
    }

    private void loop() {
        try {
            while (!Thread.currentThread().isInterrupted()) {
                OptionalLong value = sampler.sample(pid);
                boolean ok = value.isPresent();
                if (ok != lastStateOk) {
                    LOG.infof("Windows RSS sampler %s (PID %d)",
                            ok ? "healthy: " + value.getAsLong() + " bytes" : "FAILED — gauge returns NaN until a sample succeeds",
                            pid);
                    lastStateOk = ok;
                }
                cached = ok ? value.getAsLong() : -1;
                Thread.sleep(refreshSeconds * 1000);
            }
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
        }
    }

    /** Appelé par MemoryGauges @PreDestroy. */
    void stop() {
        thread.interrupt();
    }

    @Override
    public long committedBytes() {
        return -1;
    }

    @Override
    public OptionalLong rssBytes() {
        long v = cached;
        return v < 0 ? OptionalLong.empty() : OptionalLong.of(v);
    }
}
