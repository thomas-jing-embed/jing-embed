# E503 — Validation du Retry-After causal puis dynamique (lead, 2026-12-09 soir)

> **Protocole** : harnais `docs/passe-perfection-2026-12-08/data/capture-503-retry.mjs`
> (agent perf-protocoles M2) — drain open-loop 20 req/s × 800 requêtes, mode « retentée
> docile » (chaque 503 programme UNE retentée après le délai annoncé). Serveur : uber-jar
> HEAD, ONNX int8 (modèle en cache), port 8858, verrou `.bench-lock` try/finally, kill de
> mon PID. Machine consignée : Ryzen 5 7520U, 16 Go, Windows. JSON bruts : `.ci-tmp/` (copiés
> `data/retryafter-e503/`).

## 1. Valeurs causales fixes (7 s) — le problème MESURÉ

Run du 2026-12-09 ~22:14 : **277 rejets 503 sur 800**, tous `Retry-After: 7` +
`cause: queue_full` (le mécanisme causal fonctionne parfaitement). **Retentées dociles :
90/277 OK (32 %)** — un client qui obéit au délai annoncé retente en pleine vidange
(surcharge soutenue ~40 s > 7 s). C'est exactement l'incohérence prédite par agent-26
(item 1) : « Retry-After: 5 s reste incohérent avec la vidange mesurée 31-34 s à 12 req/s ».

## 2. Formule dynamique (calibrée) — le correctif

`Retry-After(queue_full) = max(7, min(60, ceil((file+en vol)/maxBatch × EMA(α=0,2) du temps
de service du lot)))` — l'EMA démarre à 1,0 s et converge vers le temps réel d'un lot chargé
(~7-9 s/lot de 64 en saturation, mesuré 2026-12-07).

Run de re-mesure 2026-12-09 ~23:20 : **217 rejets**, valeurs distribuées `17-27 s` ;
**retentées dociles : 152/217 OK (70 %)**. Par valeur :

| Retry-After | Retentées | OK |
|---|---|---|
| 17 s | 65 | 0 (phase transitoire d'initialisation de l'EMA — surcharge naissante) |
| 21 s | 2 | 2 |
| 22 s | 120 | **120 (100 %)** |
| 27 s | 30 | **30 (100 %)** |

## 3. Verdict

1. **Les valeurs causales sont mécaniquement correctes** (en-tête + corps + compteur
   `reason`, retentées programmées au délai annoncé exact).
2. **La formule dynamique fait passer le taux de réussite des retentées dociles de 32 % à
   70 %**, et **100 % dès que l'EMA a convergé (≥ 21 s)** — le critère du protocole
   (« 100 % des retentées dociles réussissent après le délai annoncé ») tient en régime
   établi.
3. **Limite honnête documentée** : pendant les premières secondes d'une surcharge soudaine,
   l'EMA sous-estime encore (17 s au lieu de ~22+) — les retentées de cette fenêtre
   reçoivent un 2ᵉ 503 (avec un Retry-After mis à jour). Amélioration possible (non faite) :
   amorcer l'EMA depuis le warmup ONNX, ou plancher adaptatif `min(60, max(7, 3 × queueDepth
   / maxBatch))`.
4. Le 503 du serveur porte TOUJOURS un Retry-After (7-60 s selon la cause) ; le 503 sans
   Retry-After reste le discriminateur nginx — la règle de STRATEGIE §6 tient.
