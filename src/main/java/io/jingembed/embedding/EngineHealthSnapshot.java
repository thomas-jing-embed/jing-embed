package io.jingembed.embedding;

/**
 * Vue lecture seule de la santé du moteur actif — implémentée par DynamicBatchingEngine
 * (source unique de vérité, aucun état dupliqué). NO_QUEUE couvre hash / batching désactivé :
 * capacity==0 rend les conditions « file pleine » inoffensives (piège spec agent-27 §2.3).
 */
public interface EngineHealthSnapshot {

    int queueDepth();
    int queueCapacity();
    long queuedChars();
    long queueCharLimit();
    boolean workerAlive();
    long lastBatchAgeNanos();
    long startedNanos();

    EngineHealthSnapshot NO_QUEUE = new NoQueue();

    final class NoQueue implements EngineHealthSnapshot {
        private final long started = System.nanoTime();

        @Override public int queueDepth() { return 0; }
        @Override public int queueCapacity() { return 0; }
        @Override public long queuedChars() { return 0; }
        @Override public long queueCharLimit() { return 0; }
        @Override public boolean workerAlive() { return true; }
        @Override public long lastBatchAgeNanos() { return 0; }
        @Override public long startedNanos() { return started; }
    }
}
