package io.jingembed.metrics;

import jakarta.enterprise.context.ApplicationScoped;
import jakarta.inject.Inject;

import org.eclipse.microprofile.config.inject.ConfigProperty;
import org.eclipse.microprofile.health.HealthCheck;
import org.eclipse.microprofile.health.HealthCheckResponse;
import org.eclipse.microprofile.health.Readiness;

import io.jingembed.embedding.DelegatingEmbeddingEngine;
import io.jingembed.embedding.EngineHealthSnapshot;

/** Readiness (k8s / bascule nginx) : UP ⟺ alive && queueOk && charsOk && stallOk (garde capacity==0 inclus, §2.3). */
@Readiness
@ApplicationScoped
public class WorkerReadinessCheck implements HealthCheck {

    @Inject
    DelegatingEmbeddingEngine engine;

    @ConfigProperty(name = "jingembed.health.queue-fraction", defaultValue = "0.9")
    double queueFraction;

    @ConfigProperty(name = "jingembed.health.stall-seconds", defaultValue = "30")
    long stallSeconds;

    @Override
    public HealthCheckResponse call() {
        EngineHealthSnapshot s = engine.health();
        boolean up = HealthEvaluator.ready(s, queueFraction, stallSeconds);
        return HealthCheckResponse.builder()
                .name("worker-readiness")
                .status(up)
                .withData("workerAlive", s.workerAlive())
                .withData("queueDepth", s.queueDepth())
                .withData("queueCapacity", s.queueCapacity())
                .withData("queuedChars", s.queuedChars())
                .withData("lastBatchAgeMs", s.lastBatchAgeNanos() / 1_000_000L)
                .build();
    }
}
