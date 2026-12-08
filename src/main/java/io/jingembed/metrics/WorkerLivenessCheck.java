package io.jingembed.metrics;

import jakarta.enterprise.context.ApplicationScoped;
import jakarta.inject.Inject;

import org.eclipse.microprofile.health.HealthCheck;
import org.eclipse.microprofile.health.HealthCheckResponse;
import org.eclipse.microprofile.health.Liveness;

import io.jingembed.embedding.DelegatingEmbeddingEngine;
import io.jingembed.embedding.EngineHealthSnapshot;

/**
 * Liveness MINIMALE (k8s, spec §2.1) : UP ⟺ worker vivant. Une file pleine n'est PAS une raison
 * de redémarrer (le restart tuerait le travail en vol) — la saturation relève de la readiness.
 */
@Liveness
@ApplicationScoped
public class WorkerLivenessCheck implements HealthCheck {

    @Inject
    DelegatingEmbeddingEngine engine;

    @Override
    public HealthCheckResponse call() {
        EngineHealthSnapshot s = engine.health();
        return HealthCheckResponse.builder()
                .name("worker-liveness")
                .status(s.workerAlive())
                .withData("workerAlive", s.workerAlive())
                .withData("queueDepth", s.queueDepth())
                .withData("queueCapacity", s.queueCapacity())
                .withData("queuedChars", s.queuedChars())
                .withData("lastBatchAgeMs", s.lastBatchAgeNanos() / 1_000_000L)
                .build();
    }
}
