package io.jingembed.metrics;

import io.jingembed.embedding.EngineHealthSnapshot;

/** Conditions de readiness partagées (spec agent-27 §2.1, garde capacity==0/charLimit==0 du §2.3 inclus). */
public final class HealthEvaluator {

    private HealthEvaluator() {
    }

    public static boolean queueOk(EngineHealthSnapshot s, double fraction) {
        long capacity = s.queueCapacity();
        return capacity == 0 || s.queueDepth() < fraction * capacity;
    }

    public static boolean charsOk(EngineHealthSnapshot s, double fraction) {
        long limit = s.queueCharLimit();
        return limit == 0 || s.queuedChars() < fraction * limit;
    }

    public static boolean stallOk(EngineHealthSnapshot s, long stallSeconds) {
        return s.queueDepth() == 0 || s.lastBatchAgeNanos() < stallSeconds * 1_000_000_000L;
    }

    public static boolean ready(EngineHealthSnapshot s, double fraction, long stallSeconds) {
        return s.workerAlive() && queueOk(s, fraction) && charsOk(s, fraction) && stallOk(s, stallSeconds);
    }
}
