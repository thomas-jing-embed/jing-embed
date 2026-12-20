package io.jingembed.embedding;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.Set;
import java.util.concurrent.ArrayBlockingQueue;
import java.util.concurrent.BlockingQueue;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.ExecutionException;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.TimeoutException;
import java.util.concurrent.atomic.AtomicLong;

import org.jboss.logging.Logger;

import io.jingembed.metrics.BatchingMetrics;

/**
 * Mutualisation dynamique des requêtes concurrentes (« dynamic batching »).
 *
 * <p>Le moteur sous-jacent (ONNX) est le plus efficace quand il traite beaucoup de
 * textes en un seul passage du réseau. Ce décorateur collecte les requêtes qui
 * arrivent en même temps et les exécute en un seul {@link EmbeddingEngine#embedBatch}
 * : 16 requêtes concurrentes d'un texte deviennent <em>un</em> run de 16 textes au
 * lieu de 16 runs sérialisés (ou de 503 comme avec un simple sémaphore).</p>
 *
 * <p>v0.3 : les requêtes sont groupées par TÊTE de sortie ({@link OutputHeads}) — un
 * lot ne mélange jamais dense et sparse/colbert, sinon l'union des sorties ferait
 * payer ~128 MiB d'arène au chemin dense-only (régression mesurée et élaguée le
 * 2026-12-07). Le chemin dense seul (v0.2) est strictement identique à avant.</p>
 *
 * <p>Protocole du thread ouvrier unique :</p>
 * <ol>
 *   <li>vider la file (jusqu'à {@code maxBatch} textes au total, même tête) ;</li>
 *   <li>file vide : bloquer sur la première requête ;</li>
 *   <li>fenêtre courte ({@code windowMillis}) : agréger les arrivées quasi simultanées ;</li>
 *   <li>exécuter, découper le résultat par requête dans l'ordre d'arrivée, compléter
 *       chaque {@code CompletableFuture}.</li>
 * </ol>
 *
 * <p>Backpressure : file bornée (au-delà → {@link InferenceBusyException}, HTTP 503)
 * et délai d'attente par requête ({@code waitMillis}, au-delà → 503 aussi).
 * Les erreurs du moteur sont propagées à toutes les requêtes du lot.</p>
 */
public final class DynamicBatchingEngine implements MultiHeadEmbeddingEngine, EngineHealthSnapshot, AutoCloseable {

    private static final Logger LOG = Logger.getLogger(DynamicBatchingEngine.class);

    private final EmbeddingEngine delegate;
    private final int maxBatch;
    private final int colbertMaxBatch;
    private final long windowNanos;
    private final long waitNanos;
    private final BlockingQueue<Pending> queue;
    private final long queueCharLimit;
    private final AtomicLong queuedChars = new AtomicLong();
    private final Thread worker;
    private volatile boolean running = true;
    private final int queueCapacity;
    private final long startedNanos;
    private volatile long lastBatchEndNanos;
    private volatile boolean workerAlive;
    private final BatchingMetrics metrics;
    // Retry-After DYNAMIQUE (E503, 2026-12-09) : estimation du temps de vidange de la file.
    private final java.util.concurrent.atomic.AtomicInteger queuedTexts = new java.util.concurrent.atomic.AtomicInteger();
    private volatile int inflightTexts;
    private volatile double recentBatchSeconds = 1.0;

    /**
     * Une requête en attente : ses textes + sa tête de sortie + l'instant d'encodage +
     * la future à compléter (dense = EmbeddingBatch, autres têtes = HeadBatch —
     * transtypage confiné à cette classe).
     */
    private record Pending(List<String> texts, OutputHeads head, long enqueuedNanos,
                           CompletableFuture<Object> future, long chars) {
        Pending {
            texts = List.copyOf(texts);
        }
    }

    public DynamicBatchingEngine(EmbeddingEngine delegate, int maxBatch, long windowMillis,
                                 int queueCapacity, long waitMillis, long queueCharLimit) {
        this(delegate, maxBatch, maxBatch, windowMillis, queueCapacity, waitMillis, queueCharLimit,
                BatchingMetrics.NOOP);
    }

    /** Compatibilité : mêmes bornes pour toutes les têtes (colbertMaxBatch = maxBatch). */
    public DynamicBatchingEngine(EmbeddingEngine delegate, int maxBatch, long windowMillis,
                                 int queueCapacity, long waitMillis, long queueCharLimit, BatchingMetrics metrics) {
        this(delegate, maxBatch, maxBatch, windowMillis, queueCapacity, waitMillis, queueCharLimit, metrics);
    }

    public DynamicBatchingEngine(EmbeddingEngine delegate, int maxBatch, int colbertMaxBatch, long windowMillis,
                                 int queueCapacity, long waitMillis, long queueCharLimit, BatchingMetrics metrics) {
        this.delegate = delegate;
        this.maxBatch = maxBatch;
        this.colbertMaxBatch = colbertMaxBatch;
        this.windowNanos = TimeUnit.MILLISECONDS.toNanos(windowMillis);
        this.waitNanos = TimeUnit.MILLISECONDS.toNanos(waitMillis);
        this.queue = new ArrayBlockingQueue<>(queueCapacity);
        this.queueCapacity = queueCapacity;
        this.queueCharLimit = queueCharLimit;
        this.metrics = metrics;
        this.startedNanos = System.nanoTime();
        this.lastBatchEndNanos = startedNanos;
        this.worker = Thread.ofPlatform().daemon().name("jing-embed-batcher").start(this::runLoop);
    }

    @Override
    public String name() {
        return delegate.name();
    }

    @Override
    public int dimension() {
        return delegate.dimension();
    }

    @Override
    public Set<OutputHeads> availableHeads() {
        if (delegate instanceof MultiHeadEmbeddingEngine multi) {
            return multi.availableHeads();
        }
        return Set.of();
    }

    @Override
    public Set<String> modelOutputNames() {
        if (delegate instanceof MultiHeadEmbeddingEngine multi) {
            return multi.modelOutputNames();
        }
        return Set.of();
    }

    /** Soumet la requête et attend son tour dans un lot — appelable depuis des threads virtuels. */
    @Override
    public EmbeddingBatch embedBatch(List<String> texts) {
        return (EmbeddingBatch) submit(texts, OutputHeads.DENSE);
    }

    @Override
    public HeadBatch embedHeads(List<String> texts, OutputHeads head) {
        return (HeadBatch) submit(texts, head);
    }

    @SuppressWarnings("unchecked")
    private <T> T submit(List<String> texts, OutputHeads head) {
        long chars = 0;
        for (String t : texts) {
            if (t != null) {
                chars += t.length();
            }
        }
        long enqueuedNanos = System.nanoTime();
        CompletableFuture<Object> future = new CompletableFuture<>();
        // Admission sous budget en CARACTÈRES (borne de la mémoire en file : le pire cas
        // 64 × 16 k chars par requête a été mesuré à 4,4 Go de commit — 2026-12-07) puis
        // sous capacité de la file ; sinon 503 immédiat (jamais d'exception de file pleine).
        // C-A3 : admission ATOMIQUE — l'ajout et le test de limite sont une seule opération
        // atomique (accumulateAndGet), rollback si dépassement (remplace le check-then-act).
        // Invariant de comptabilité (C-A1) : tout caractère en file (queue ou spillover) est
        // compté exactement une fois ; le décompte est fait par l'OUVRIER quand l'item sort
        // de la file (exécuté ou écarté) ; le client ne décompte plus sur le chemin timeout ;
        // file vide ⇒ compteur 0.
        if (!running) {
            metrics.overloaded("not-running");
            throw new InferenceBusyException(InferenceBusyException.Reason.SHUTTING_DOWN, 120, "server shutting down");
        }
        long after = queuedChars.accumulateAndGet(chars, (cur, add) -> cur + add);
        if (after > queueCharLimit) {
            queuedChars.addAndGet(-chars);
            metrics.overloaded("char-limit");
            throw new InferenceBusyException(InferenceBusyException.Reason.QUEUE_FULL,
                    dynamicRetryAfter(head), "server busy, retry shortly");
        }
        Pending pending = new Pending(texts, head, enqueuedNanos, future, chars);
        if (!queue.offer(pending)) {
            queuedChars.addAndGet(-chars);
            metrics.overloaded("queue-full");
            throw new InferenceBusyException(InferenceBusyException.Reason.QUEUE_FULL,
                    dynamicRetryAfter(head), "server busy, retry shortly");
        }
        if (!running && queue.remove(pending)) {
            // C-A4 : fermeture concurrente entre le check initial et l'offre — le drain final
            // de l'ouvrier a déjà eu lieu, l'item serait resté en file jusqu'au wait-ms (60 s).
            // On le retire immédiatement et le client reçoit SHUTTING_DOWN.
            queuedChars.addAndGet(-chars);
            metrics.overloaded("not-running");
            throw new InferenceBusyException(InferenceBusyException.Reason.SHUTTING_DOWN, 120,
                    "server shutting down");
        }
        queuedTexts.addAndGet(texts.size());
        try {
            return (T) future.get(waitNanos, TimeUnit.NANOSECONDS);
        } catch (TimeoutException e) {
            metrics.overloaded("timeout");
            future.cancel(false); // l'ouvrier écartera cet item et décomptera ses caractères
            throw new InferenceBusyException(InferenceBusyException.Reason.WAIT_TIMEOUT, 15, "server busy, retry shortly");
        } catch (InterruptedException e) {
            metrics.overloaded("interrupted");
            Thread.currentThread().interrupt();
            throw new InferenceBusyException(InferenceBusyException.Reason.WAIT_TIMEOUT, 15, "server busy, retry shortly");
        } catch (ExecutionException e) {
            throw unwrap(e);
        } finally {
            // PAS de décompte ici (C-A1) : les caractères restent comptés jusqu'à ce que
            // l'ouvrier sorte l'item de la file (timeout client compris).
            metrics.requestWait(System.nanoTime() - enqueuedNanos);
        }
    }

    private static RuntimeException unwrap(ExecutionException e) {
        Throwable cause = e.getCause();
        if (cause instanceof RuntimeException re) {
            return re;
        }
        if (cause instanceof Error err) {
            throw err;
        }
        return new IllegalStateException("Inference failed: " + cause, cause);
    }

    private int maxBatchFor(OutputHeads head) {
        return head == OutputHeads.COLBERT ? colbertMaxBatch : maxBatch;
    }

    private void runLoop() {
        List<Pending> batch = new ArrayList<>(maxBatch);
        // Requêtes d'une AUTRE tête ou trop grosses pour le lot courant : reportées au tour
        // suivant — jamais ré-enfilées via queue.add (ArrayBlockingQueue.add lève
        // IllegalStateException si la file s'est re-remplie : l'ouvrier mourrait en silence).
        List<Pending> spillover = new ArrayList<>();
        workerAlive = true;
        metrics.workerAlive(true);
        while (running) {
            batch.clear();
            int texts = 0;
            try {
                OutputHeads batchHead = null;
                // 0) Ré-intègre le spillover : les éléments de la MÊME tête que le plus ancien
                //    rejoignent le lot (les autres attendent leur tour — jamais de lot mixte).
                //    Une requête seule plus grosse que le plafond part ENTIÈRE (le moteur ONNX
                //    découpe en interne) — jamais de famine.
                if (!spillover.isEmpty()) {
                    OutputHeads seed = spillover.get(0).head;
                    int limit = maxBatchFor(seed);
                    for (Pending x : new ArrayList<>(spillover)) {
                        if (x.head != seed) {
                            continue;
                        }
                        if (!batch.isEmpty() && texts + x.texts.size() > limit) {
                            continue;
                        }
                        batch.add(x);
                        queuedChars.addAndGet(-x.chars()); // C-A1 : sorti de la file → décompté (une fois)
                        texts += x.texts.size();
                        spillover.remove(x);
                    }
                    if (!batch.isEmpty()) {
                        batchHead = seed;
                    }
                }
                // 1) Vider la file : tout le travail en attente de la MÊME tête rejoint le lot
                //    (borné au maxBatch de la tête) — les autres têtes attendent leur tour
                //    (FIFO global : chaque boucle repart du plus ancien élément de la file).
                Pending p;
                while (running && (p = queue.poll()) != null) {
                    if (batchHead == null) {
                        batchHead = p.head;
                    }
                    int limit = maxBatchFor(batchHead);
                    queuedTexts.addAndGet(-p.texts.size());
                    if (!batch.isEmpty() && p.head != batchHead) {
                        // Tête différente : on ne mélange JAMAIS les têtes dans un lot (union
                        // de sorties = ~128 MiB d'arène sur un lot dense, mesuré 2026-12-07).
                        queuedTexts.addAndGet(p.texts.size());
                        spillover.add(p);
                        break;
                    }
                    if (!batch.isEmpty() && texts + p.texts.size() > limit) {
                        queuedTexts.addAndGet(p.texts.size()); // restera en spillover : toujours en attente
                        spillover.add(p); // trop gros pour ce lot : au tour suivant (FIFO conservé)
                        break;
                    }
                    metrics.queueWait(System.nanoTime() - p.enqueuedNanos);
                    batch.add(p);
                    queuedChars.addAndGet(-p.chars()); // C-A1 : sorti de la file → décompté
                    texts += p.texts.size();
                }
                // 2) File vide : attendre la première requête (l'ouvrier dort, zéro coût).
                if (batch.isEmpty() && running) {
                    try {
                        p = queue.take();
                    } catch (InterruptedException e) {
                        break;
                    }
                    queuedTexts.addAndGet(-p.texts.size());
                    queuedChars.addAndGet(-p.chars()); // C-A1 : sorti de la file (exécuté ou écarté si annulé)
                    if (!p.future.isCancelled()) {
                        metrics.queueWait(System.nanoTime() - p.enqueuedNanos);
                        batch.add(p);
                        batchHead = p.head;
                        texts = p.texts.size();
                    }
                }
                if (batch.isEmpty()) {
                    continue;
                }
                int limit = maxBatchFor(batchHead);
                // 3) Fenêtre : laisser les arrivées quasi simultanées de la MÊME tête rejoindre le lot.
                long deadline = System.nanoTime() + windowNanos;
                while (running && texts < limit) {
                    long remaining = deadline - System.nanoTime();
                    if (remaining <= 0) {
                        break;
                    }
                    try {
                        p = queue.poll(remaining, TimeUnit.NANOSECONDS);
                    } catch (InterruptedException e) {
                        break;
                    }
                    if (p == null) {
                        break;
                    }
                    queuedTexts.addAndGet(-p.texts.size());
                    if (p.head != batchHead) {
                        queuedTexts.addAndGet(p.texts.size());
                        spillover.add(p);
                        continue;
                    }
                    metrics.queueWait(System.nanoTime() - p.enqueuedNanos);
                    if (texts + p.texts.size() > limit) {
                        queuedTexts.addAndGet(p.texts.size()); // spillover : toujours en attente
                        spillover.add(p); // trop gros : on laisse la place aux requêtes plus petites
                        continue;
                    }
                    batch.add(p);
                    queuedChars.addAndGet(-p.chars()); // C-A1 : sorti de la file → décompté
                    texts += p.texts.size();
                }
                // 4) Exécuter et servir chaque requête dans l'ordre d'arrivée.
                execute(batch, batchHead);
            } catch (Throwable t) {
                // JAMAIS laisser mourir l'ouvrier : on libère le lot en erreur et on continue.
                metrics.overloaded("worker-error");
                LOG.error("Unexpected error in the batching loop — the worker keeps going", t);
                for (Pending x : batch) {
                    if (!x.future.isDone()) {
                        // Panne du worker ≠ saturation : un retry ne répare pas une panne interne
                        // → IllegalStateException → mapper 500 (jamais déguisé en « busy », agent-33 §5.2.4).
                        x.future.completeExceptionally(new IllegalStateException("internal error"));
                    }
                }
            }
        }
        workerAlive = false;
        metrics.workerAlive(false);
        // Arrêt : débloquer tout ce qui attend encore.
        List<Pending> leftovers = new ArrayList<>();
        queue.drainTo(leftovers);
        leftovers.addAll(spillover);
        for (Pending x : leftovers) {
            queuedChars.addAndGet(-x.chars()); // C-A1 : file vidée à l'arrêt ⇒ compteur 0
            if (!x.future.isDone()) {
                metrics.overloaded("shutdown");
                x.future.completeExceptionally(
                        new InferenceBusyException(InferenceBusyException.Reason.SHUTTING_DOWN, 120, "server shutting down"));
            }
        }
    }

    private void execute(List<Pending> batch, OutputHeads head) {
        List<Pending> active = new ArrayList<>(batch.size());
        List<String> allTexts = new ArrayList<>();
        for (Pending p : batch) {
            if (!p.future.isCancelled()) {
                active.add(p);
                allTexts.addAll(p.texts);
            }
        }
        if (active.isEmpty()) {
            return;
        }
        inflightTexts = allTexts.size();
        metrics.batchInFlight(allTexts.size());
        long inferenceStart = System.nanoTime();
        try {
            if (head == OutputHeads.DENSE) {
                EmbeddingBatch result = delegate.embedBatch(allTexts);
                completeDense(active, allTexts, result, inferenceStart);
            } else {
                if (!(delegate instanceof MultiHeadEmbeddingEngine multi)) {
                    throw new IllegalArgumentException("Head " + head
                            + " unavailable — engine without multi-head support");
                }
                HeadBatch result = multi.embedHeads(allTexts, head);
                completeHeads(active, allTexts, result, inferenceStart);
            }
        } catch (Throwable t) {
            inflightTexts = 0;
            metrics.overloaded("worker-error");
            metrics.batch(allTexts.size(), 0, System.nanoTime() - inferenceStart, false);
            lastBatchEndNanos = System.nanoTime();
            metrics.heartbeat();
            for (Pending p : active) {
                p.future.completeExceptionally(t);
            }
        }
    }

    private void completeDense(List<Pending> active, List<String> allTexts, EmbeddingBatch result,
                               long inferenceStart) {
        // C-A6 : jamais de découpage silencieusement mal aligné — un résultat de taille
        // incohérente fait échouer TOUT le lot (l'appelant transforme l'exception en
        // complétion exceptionnelle de chaque future du lot).
        if (result.vectors().size() != allTexts.size()
                || result.tokenCounts().length != allTexts.size()
                || result.truncated().length != allTexts.size()) {
            throw new IllegalStateException("engine result size mismatch");
        }
        // EMA du temps de service d'un lot (α=0,2) : calibre le Retry-After dynamique
        // sous charge réelle (un lot de 64 textes ≈ 7-9 s en saturation, mesuré 2026-12-07).
        recentBatchSeconds = 0.8 * recentBatchSeconds + 0.2 * ((System.nanoTime() - inferenceStart) / 1_000_000_000d);
        inflightTexts = 0;
        int tokens = 0;
        for (int c : result.tokenCounts()) {
            tokens += c;
        }
        metrics.batch(allTexts.size(), tokens, System.nanoTime() - inferenceStart, true);
        lastBatchEndNanos = System.nanoTime();
        metrics.heartbeat();
        int from = 0;
        for (Pending p : active) {
            int n = p.texts.size();
            try {
                EmbeddingBatch slice = new EmbeddingBatch(
                        result.vectors().subList(from, from + n),
                        Arrays.copyOfRange(result.tokenCounts(), from, from + n),
                        Arrays.copyOfRange(result.truncated(), from, from + n));
                p.future.complete(slice);
            } catch (Throwable t) {
                p.future.completeExceptionally(t);
            }
            from += n;
        }
    }

    private void completeHeads(List<Pending> active, List<String> allTexts, HeadBatch result,
                               long inferenceStart) {
        // C-A6 : contrôle de taille AVANT tout découpage (même invariant que le dense).
        if (result.size() != allTexts.size()
                || result.tokenCounts().length != allTexts.size()
                || result.truncated().length != allTexts.size()) {
            throw new IllegalStateException("engine result size mismatch");
        }
        recentBatchSeconds = 0.8 * recentBatchSeconds + 0.2 * ((System.nanoTime() - inferenceStart) / 1_000_000_000d);
        inflightTexts = 0;
        int tokens = 0;
        for (int c : result.tokenCounts()) {
            tokens += c;
        }
        metrics.batch(allTexts.size(), tokens, System.nanoTime() - inferenceStart, true);
        lastBatchEndNanos = System.nanoTime();
        metrics.heartbeat();
        int from = 0;
        for (Pending p : active) {
            int n = p.texts.size();
            try {
                // Une seule liste est peuplée selon la tête : slicer uniquement celle-là.
                HeadBatch slice = switch (result.head()) {
                    case DENSE -> new HeadBatch(
                            result.head(),
                            result.dense().subList(from, from + n),
                            List.of(), List.of(),
                            Arrays.copyOfRange(result.tokenCounts(), from, from + n),
                            Arrays.copyOfRange(result.truncated(), from, from + n));
                    case SPARSE -> new HeadBatch(
                            result.head(),
                            List.of(),
                            result.sparse().subList(from, from + n),
                            List.of(),
                            Arrays.copyOfRange(result.tokenCounts(), from, from + n),
                            Arrays.copyOfRange(result.truncated(), from, from + n));
                    case COLBERT -> new HeadBatch(
                            result.head(),
                            List.of(), List.of(),
                            result.colbert().subList(from, from + n),
                            Arrays.copyOfRange(result.tokenCounts(), from, from + n),
                            Arrays.copyOfRange(result.truncated(), from, from + n));
                };
                p.future.complete(slice);
            } catch (Throwable t) {
                p.future.completeExceptionally(t);
            }
            from += n;
        }
    }

    @Override
    public int queueDepth() {
        return queue.size();
    }

    /**
     * Retry-After DYNAMIQUE (E503, 2026-12-09) : un 7 s fixe faisait retenter le client
     * docile en pleine vidange (mesuré : 277 rejets à 20 req/s → 90/277 retentées OK).
     * Estimation de la vidange : (textes en file + en vol) ÷ maxBatch × temps de service
     * récent du lot, bornée [7, 60] s — le drain de référence mesuré vaut 31-34 s à 12 req/s.
     */
    private int dynamicRetryAfter(OutputHeads head) {
        int work = Math.max(0, queuedTexts.get()) + Math.max(0, inflightTexts);
        double batches = Math.ceil(work / (double) maxBatchFor(head));
        long seconds = Math.round(batches * Math.max(1.0, recentBatchSeconds));
        return (int) Math.max(7, Math.min(60, seconds));
    }

    @Override
    public int queueCapacity() {
        return queueCapacity;
    }

    @Override
    public long queuedChars() {
        return queuedChars.get();
    }

    @Override
    public long queueCharLimit() {
        return queueCharLimit;
    }

    @Override
    public boolean workerAlive() {
        return workerAlive;
    }

    @Override
    public long lastBatchAgeNanos() {
        return System.nanoTime() - lastBatchEndNanos;
    }

    @Override
    public long startedNanos() {
        return startedNanos;
    }

    /** Arrête l'ouvrier (après son lot courant), débloque les requêtes en attente, ferme le moteur délégué. */
    @Override
    public void close() {
        if (!running) {
            return;
        }
        running = false;
        worker.interrupt();                 // débloque take/poll (pas un session.run natif en cours)
        try {
            // C-A2 : attendre la fin du lot courant SANS timeout — un run natif n'est pas
            // interruptible, et fermer la session ONNX sous le worker produisait un arrêt
            // non propre (OrtException / crash natif possible, contrat E6). La borne d'arrêt
            // est donc la durée du lot courant (mesurée jusqu'à ~60 s pire cas — Q5 par
            // défaut (a) : attente illimitée acceptée ; quarkus.shutdown.timeout=90s couvre
            // le lot pire cas + marge, cf. application.properties / README).
            worker.join();
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
        }
        // Fermer le délégué SEULEMENT maintenant (workerAlive == false).
        if (delegate instanceof AutoCloseable closeable) {
            try {
                closeable.close();
            } catch (Exception e) {
                // La fermeture du moteur sous-jacent est déjà journalisée par le délégant ; rien à faire ici.
            }
        }
    }
}
