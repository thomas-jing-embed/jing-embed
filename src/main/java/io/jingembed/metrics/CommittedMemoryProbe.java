package io.jingembed.metrics;

import java.lang.management.ManagementFactory;
import java.util.Optional;
import java.util.OptionalLong;

/**
 * Commit via com.sun.management.OperatingSystemMXBean.getCommittedVirtualMemorySize()
 * (Windows = Private Bytes, mesuré 2026-12-08 à 340 ns/appel). Garde instanceof : JVM non-HotSpot
 * → bean absent → la jauge committed n'est PAS enregistrée (jamais de -1 poubelle).
 */
final class CommittedMemoryProbe implements ProcessMemoryProbe {

    private final Optional<com.sun.management.OperatingSystemMXBean> bean;

    CommittedMemoryProbe() {
        var os = ManagementFactory.getOperatingSystemMXBean();
        bean = os instanceof com.sun.management.OperatingSystemMXBean ext ? Optional.of(ext) : Optional.empty();
    }

    boolean available() {
        return bean.isPresent();
    }

    @Override
    public long committedBytes() {
        return bean.map(com.sun.management.OperatingSystemMXBean::getCommittedVirtualMemorySize).orElse(-1L);
    }

    @Override
    public OptionalLong rssBytes() {
        return OptionalLong.empty();
    }
}
