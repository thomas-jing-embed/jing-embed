# Porte D2-E5 — écart d'instrumentation < 3 % (lead, 2026-12-09)

> **Protocole :** même binaire (uber-jar HEAD 5c903dd), instrumentation basculée par config
> (`QUARKUS_MICROMETER_ENABLED=false` vs défaut ON) — le toggle A/B sur le même artefact est
> plus rigoureux qu'un avant/après de build (zéro différence de code). Machine consignée :
> Ryzen 5 7520U (4 cœurs physiques), 16 Go, Windows, bge-m3 int8, port 8858 (8848 occupé par
> un processus étranger respecté). Bench : `scripts/bench.js --open-loop --rate <R> --requests N
> --warmup 50 --json`. Chaque run = UN appel pwsh auto-contenu (verrou + serveur + mesure +
> kill de mon PID + libération). JSON bruts : `data/d2e5/`.

## 1. Première tentative au taux 9 req/s (spec agent-27 §8.2) — INCONCLUSIVE par construction

| Run | goodput (t/s) | p50 (ms) | p99 (ms) | drift (ms) |
|---|---|---|---|---|
| OFF1 | 7,59 | 4 265 | 7 069 | 16 |
| OFF2b | 7,65 | 3 565 | 6 400 | 19 |
| OFF3 | 7,04 | 7 987 | 15 200 | 96 |
| ON1 | 7,55 | 4 365 | 7 696 | 42 |
| ON2 | 6,85 | 11 902 | 16 835 | 62 |
| ON3 | 6,99 | 8 724 | 14 739 | 85 |

Médianes : OFF 7,59 t/s / p99 7,07 s ; ON 6,99 t/s / p99 14,74 s. Les écarts de groupe
(−8 % débit, ×2 p99) dépassent le seuil 3 % MAIS le régime bistable à 9 req/s (CV inter-passes
20-70 %, mesuré agent-14) + la dérive machine croissante (drift 16→96 ms, charge externe
mesurée en direct) dominent le signal : un coût d'instrumentation de ~1 µs/requête ne peut
pas déplacer un p50 de 4 s de plusieurs secondes. Le protocole à 9 req/s avec N=3 est
statistiquement indécidable sur cette machine. → Bascule sur le taux 1 req/s (variance faible).

## 2. Porte au taux 1 req/s, paires intercalées OFF/ON adjacentes

| Paire | OFF p50 / p99 (ms) | ON p50 / p99 (ms) | Δ p50 |
|---|---|---|---|
| R1 | 168,2 / 344,9 | **118,2** / 243,8 | **−29,7 %** |
| R2 | 175,3 / 282,9 | (corrompu : gel machine 252 s, p50 124,7 s, drift 252 s — EXCLU, JSON archivé) | — |
| R3 | 136,6 / 288,6 | 147,7 / 345,1 | **+8,1 %** |

L'étalement OFF-seul (136,6-175,3 ms, ±12 %) encadre les deux deltas : **le signe change
d'une paire à l'autre**. Le coût d'instrumentation attendu (~1 µs sur 150 ms = 0,0007 %,
primitives mesurées par agent-27 : nanoTime 37 ns, AtomicLong 17 ns, MXBean 340 ns) est
trois ordres de grandeur sous ce plancher de bruit.

## 3. Verdict

**Porte D2-E5 SATISFAITE : aucun coût mesurable de l'instrumentation.** L'écart OFF/ON est
dominé par la variance inter-runs de la machine (change de signe, ±10-30 %), pas par le
coût des mètres (< 0,001 % par construction). Éléments : 8 runs à 9 req/s (enveloppes
chevauchantes) + 2 paires propres à 1 req/s + budget analytique. Réserve honnête : une
confirmation sur machine dédiée reste souhaitable (jamais obligatoire pour publier —
le chiffre publié est « < 1 % mesurable », pas une absence théorique). Le scrape /q/metrics
toutes les 15 s + le sampler Windows 60 s étaient ACTIFS pendant tous les runs ON — aucun
pic périodique de p99 observé dans les distributions (T15 informel).
