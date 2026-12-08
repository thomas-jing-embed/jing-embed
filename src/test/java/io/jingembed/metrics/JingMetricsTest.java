package io.jingembed.metrics;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertTrue;

import org.junit.jupiter.api.Test;

import io.jingembed.embedding.EngineHealthSnapshot;
import io.micrometer.core.instrument.simple.SimpleMeterRegistry;

class JingMetricsTest {

    private static SimpleMeterRegistry registry() {
        return new SimpleMeterRegistry();
    }

    @Test
    void overloadedCompteParCause() {
        var registry = registry();
        var metrics = new JingMetrics(registry);
        metrics.bind(EngineHealthSnapshot.NO_QUEUE, 0, 0, "hash");
        metrics.overloaded("char-limit");
        metrics.overloaded("char-limit");
        metrics.overloaded("queue-full");
        assertEquals(2.0, registry.get("jingembed_overloaded_total").tag("reason", "char-limit").counter().count());
        assertEquals(1.0, registry.get("jingembed_overloaded_total").tag("reason", "queue-full").counter().count());
    }

    @Test
    void bindEnregistreLesJaugesDuSnapshot() {
        var registry = registry();
        var metrics = new JingMetrics(registry);
        metrics.bind(EngineHealthSnapshot.NO_QUEUE, 0, 0, "hash");
        assertNotNull(registry.get("jingembed_queue_depth").gauge());
        assertNotNull(registry.get("jingembed_queue_capacity").gauge());
        assertNotNull(registry.get("jingembed_queue_chars").gauge());
        assertNotNull(registry.get("jingembed_queue_char_limit").gauge());
        assertNotNull(registry.get("jingembed_worker_alive").gauge());
        assertNotNull(registry.get("jingembed_worker_heartbeat_age_seconds").gauge());
        assertNotNull(registry.get("jingembed_batch_size_current").gauge());
        assertNotNull(registry.get("jingembed_start_time_epoch_seconds").gauge());
        // Piège spec §2.3 : snapshot « sans file » → worker vivant, jauge à 1.
        assertEquals(1.0, registry.get("jingembed_worker_alive").gauge().value());
        assertEquals(0.0, registry.get("jingembed_queue_capacity").gauge().value());
        assertTrue(registry.get("jingembed_start_time_epoch_seconds").gauge().value() > 1.7e9);
    }

    @Test
    void batchCompteTextesTokensEtOutcome() {
        var registry = registry();
        var metrics = new JingMetrics(registry);
        metrics.bind(EngineHealthSnapshot.NO_QUEUE, 0, 0, "hash");
        metrics.batch(3, 42, 1_000_000, true);
        metrics.batch(5, 0, 500_000, false);
        assertEquals(3.0, registry.get("jingembed_texts_total").counter().count());
        assertEquals(42.0, registry.get("jingembed_tokens_total").counter().count());
        assertEquals(1.0, registry.get("jingembed_batches_total").tag("outcome", "ok").counter().count());
        assertEquals(1.0, registry.get("jingembed_batches_total").tag("outcome", "error").counter().count());
        // Un lot en erreur ne compte pas ses textes/tokens (« embedded » mentirait sinon).
        assertEquals(3.0, registry.get("jingembed_texts_total").counter().count());
        assertEquals(2.0, registry.get("jingembed_batch_size").summary().count());
    }

    @Test
    void batchInFlightFaitUnAllerRetour() {
        var registry = registry();
        var metrics = new JingMetrics(registry);
        metrics.bind(EngineHealthSnapshot.NO_QUEUE, 0, 0, "hash");
        metrics.batchInFlight(7);
        assertEquals(7.0, registry.get("jingembed_batch_size_current").gauge().value());
        metrics.batch(7, 21, 1_000_000, true);
        assertEquals(0.0, registry.get("jingembed_batch_size_current").gauge().value());
    }
}
