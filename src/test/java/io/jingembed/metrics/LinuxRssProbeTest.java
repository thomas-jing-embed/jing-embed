package io.jingembed.metrics;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.util.OptionalLong;

import org.junit.jupiter.api.Test;

class LinuxRssProbeTest {

    private static final String STATUS_REEL = """
            Name:	java
            Umask:	0022
            State:	S (sleeping)
            VmPeak:	 4261900 kB
            VmSize:	 3986180 kB
            VmHWM:	  783200 kB
            VmRSS:	  783200 kB
            Threads:	42
            """;

    @Test
    void parseVmRSSReel() {
        assertEquals(OptionalLong.of(783_200L * 1024), LinuxRssProbe.parseVmRss(STATUS_REEL));
    }

    @Test
    void parseMalformeRendVide() {
        assertTrue(LinuxRssProbe.parseVmRss("VmRSS:\n").isEmpty());
        assertTrue(LinuxRssProbe.parseVmRss("VmRSS: abc kB\n").isEmpty());
        assertTrue(LinuxRssProbe.parseVmRss("").isEmpty());
    }
}
