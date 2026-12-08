package io.jingembed.metrics;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.OptionalLong;

/** RSS Linux : lit /proc/self/status à CHAQUE scrape (lecture kernel ~µs) et parse VmRSS (kB → bytes). */
final class LinuxRssProbe implements ProcessMemoryProbe {

    static final Path PROC_STATUS = Path.of("/proc/self/status");

    @Override
    public long committedBytes() {
        return -1;
    }

    /** Parse VmRSS (kB → bytes) depuis un extrait de /proc/self/status — statique pour être testable sans Linux. */
    static OptionalLong parseVmRss(String statusText) {
        for (String line : statusText.split("\n")) {
            if (line.startsWith("VmRSS:")) {
                String[] parts = line.trim().split("\\s+");
                if (parts.length >= 2) {
                    try {
                        return OptionalLong.of(Long.parseLong(parts[1]) * 1024);
                    } catch (NumberFormatException e) {
                        return OptionalLong.empty();
                    }
                }
            }
        }
        return OptionalLong.empty();
    }

    @Override
    public OptionalLong rssBytes() {
        try {
            return parseVmRss(Files.readString(PROC_STATUS));
        } catch (IOException e) {
            return OptionalLong.empty();
        }
    }
}
