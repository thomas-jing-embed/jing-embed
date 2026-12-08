package io.jingembed.metrics;

/**
 * API d'enregistrement appelée par DynamicBatchingEngine (chemin chaud : coût ~1 µs/requête).
 * NOOP : zéro coût pour les tests unitaires purs et pour tout usage sans instrumentation.
 */
public interface BatchingMetrics {

    void overloaded(String reason);
    void queueWait(long nanos);
    void requestWait(long nanos);
    void batchInFlight(int texts);
    void batch(int texts, int tokens, long inferenceNanos, boolean ok);
    void workerAlive(boolean alive);
    void heartbeat();

    BatchingMetrics NOOP = new BatchingMetrics() {
        @Override public void overloaded(String reason) { }
        @Override public void queueWait(long nanos) { }
        @Override public void requestWait(long nanos) { }
        @Override public void batchInFlight(int texts) { }
        @Override public void batch(int texts, int tokens, long inferenceNanos, boolean ok) { }
        @Override public void workerAlive(boolean alive) { }
        @Override public void heartbeat() { }
    };
}
