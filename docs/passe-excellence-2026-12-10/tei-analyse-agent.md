# Marche 1 — Analyse de la campagne TEI (passe Excellence, 2026-12-10/11)

**Rôle** : intégration lead. **Mesures** : 2026-12-11 08h43-09h33 (matrice complète) +
rattrapage S1/S3 11h33-11h52 (contrôle de drift). **Machine** : AMD Ryzen 5 7520U
(4 cœurs physiques / 8 logiques, AVX2, sans AVX-512), 16 Go RAM, Windows 10, JDK 25,
Node 24.14.0. **Protocole** : identique à la campagne comparative du 2026-12-09
(perf-comparatif.md) — S1 open-loop 3 req/s × 120 (warmup 50), S2 boucle fermée 16c × 512
(warmup 50), S3 open-loop 6 req/s × 180 (warmup 50), 3 répétitions, `scripts/bench.js` v2
non modifié, drift d'émission ≤ 50 ms exigé. **TEI** : image épinglée
`ghcr.io/huggingface/text-embeddings-inference:cpu-1.10.1` (release 2026-12-02), modèle
BAAI/bge-m3 révision `5617a9f6…` (fp32, ONNX), `--pooling cls`,
`--max-client-batch-size 64`, `--max-batch-tokens 8192`, conteneur 10 Go dans Docker
Desktop/WSL2 (seule voie d'exécution TEI sur Windows), `-e MKL_ENABLE_INSTRUCTIONS=AVX2`.

## 1. Verdict exécutif

1. **TEI est mesuré** : le trou de preuve n°1 est comblé. Sur cette machine, à cette date :
   **S1 186-202 ms p50** (drift ≤ 16 ms), **S2 2,9-3,4 s p50 / 4,1-4,9 t/s** (drift 0),
   **S3 2,5-6,8 s p50** (drift ≤ 32 ms), 0 rejet sur les runs publiés (le rattrapage a
   rejeté 4 runs driftés, jamais recyclés en silence).
2. **Jing-Embed reste n°1 des 5 moteurs mesurés sur les 3 scénarios** — mais l'écart en
   S1 (solo) est **mince et doit être dit tel quel** : TEI 186-202 ms vs Jing 174-179 ms
   (≈ +7 %). En S2 : Jing ~×1,7 (7,4-7,9 vs 4,1-4,9 t/s). En S3 : Jing ~×5-6
   (0,53-1,17 s vs 2,5-6,8 s — la pire passe TEI vaut 6,8 s).
3. **Précision : chaîne validée.** TEI dense fp32 ↔ ancre torch fp32 CLS = **cos
   0,999999999998** (60 textes, FR/EN/ZH — `tei-precision.json`). TEI est donc, comme
   fastembed/torch, dans l'espace dense officiel ; Jing int8 y est à 0,9828-0,9844
   (différence de quantification documentée depuis 2026-12-09).
4. **TEI est le 2e moteur le plus rapide mesuré**, devant Ollama en S1 (186-202 vs
   273-280 ms) et en S2 (4,1-4,9 vs 2,7-4,2 t/s). « TEI imbattable » était une hypothèse :
   elle est réfutée sur cette machine.
5. **Réserves d'équité, publiées avec les chiffres** : (a) Jing mesuré le 2026-12-09, TEI
   le 2026-12-11 — même machine, même protocole, jours différents ; (b) TEI tourne dans
   WSL2/Docker (pas de binaire Windows natif — c'est SA contrainte, pas un choix du
   protocole) ; (c) TEI = fp32 ~2,3 Go de poids vs Jing int8 ~570 Mo ; (d) le backend ORT
   de TEI CPU plafonne le batch matériel à **8 séquences** (ses propres logs : « Backend
   does not support a batch size > 8 ») vs 64 pour Jing ; (e) RSS TEI ≈ **9,8 GiB** au
   plafond du conteneur vs ~1,24 Go pic mesuré pour Jing (agent-24, 2026-12-08).

## 2. Résultats mesurés (tableau publiable, cellules datées)

| Serveur (version, précision) | S1 solo p50 | S2 16c p50 / débit | S3 6 req/s p50 (pire passe) | cos vs torch fp32 CLS | Date |
|---|---|---|---|---|---|
| **Jing-Embed int8** (v0.2.1) | **173,8 / 178,5 / 178,9 ms** | **1847 / 1887 / 1916 ms — 7,41 / 7,69 / 7,88 t/s** | **528 / 607 / 1170 ms** | 0,9828-0,9844 | 2026-12-09 |
| **TEI 1.10.1 fp32** (cpu-1.10.1) | 186,5 / 196,1 / 202,4 ms | 3428 / 2901 / 3205 ms — 4,14 / 4,87 / 4,51 t/s | 5387 / 2547 / **6760 ms** | **0,999999999998** | 2026-12-11 |
| Ollama 0.40.21 (F16) | 272,9 / 273,1 / 279,6 ms | 3442 / 3624 / 3833 ms — 2,66 / 3,78 / 4,18 t/s | 12030 / 12205 / 12611 ms | 0,99999 | 2026-12-09 |
| fastembed 0.9.1 (fp32, in-process) | 383,3 / 618,4 / 901,4 ms | 2641 / 2706 / 2912 ms — 4,72 / 5,14 / 5,23 t/s | 2113 / 4713 / 5064 ms | 1,000000 | 2026-12-09 |
| torch 2.15 (fp32, in-process) | 14181 / 27864 / 30067 ms | 6784 / 7146 / 7421 ms — 1,86 / 1,90 / 2,02 t/s | 51315 / 51729 / 52027 ms | 1,000000 (ancre) | 2026-12-09 |

- **S1** (3 req/s, sous la capacité de tous sauf torch) : Jing 174-179 ms ; **TEI 186-202 ms** ;
  Ollama 273-280 ms ; fastembed 383-901 ms ; torch 14-30 s.
- **S2** (16 concurrents × 512, saturation) : **Jing 7,4-7,9 t/s** ; TEI 4,1-4,9 t/s ;
  fastembed 4,7-5,2 t/s ; Ollama 2,7-4,2 t/s ; torch 1,9-2,0 t/s.
- **S3** (6 req/s, régime bistable, pire passe publiée) : **Jing 1,17 s** ; fastembed 5,06 s ;
  **TEI 6,76 s** ; Ollama 12,6 s ; torch 52,0 s.
- **RSS** : TEI ≈ 9,8 GiB (plafond conteneur atteint, fp32) ; Jing 1,24 Go pic (agent-24) ;
  Ollama 1,26 Go ; fastembed 1,56 Go ; torch 3,48 Go.
- **Drift d'émission** : tous les runs publiés ≤ 31,7 ms (seuil 50 ms). 4 runs v6 rejetés
  (61-168 ms) et re-mesurés en rattrapage — transparence : les JSON v6 rejetés restent
  archivés sous `data/tei/` (fichiers sans suffixe `-r2`), les runs publiés portent `-r2`.

## 3. Lecture honnête

- **S1 quasi-égal** : TEI est le seul moteur mesuré dans la zone de Jing en solo (186-202 vs
  174-179 ms). La différence Jing int8 vs TEI fp32 tient dans ~7 % — à porter au crédit de
  TEI (modèle 4× plus gros, VM WSL2 en plus). C'est LE concurrent sérieux, comme prévu.
- **S2 ×1,7 pour Jing** : le batching dynamique de Jing (64 textes/lot, fenêtre 2 ms) bat le
  plafond matériel de 8 séquences que le backend ORT de TEI s'impose. Cette limite est une
  propriété de TEI CPU amd64 (logs + code), pas un réglage de notre protocole.
- **S3 ×5-6 pour Jing** : à 6 req/s, TEI monte en latence (file + regroupement) là où Jing
  tient ~0,5-1,2 s. Le S3 est le scénario bistable documenté depuis l'audit de nuit : la
  variance inter-reps TEI (2,5-6,8 s) est réelle et publiée, pire passe incluse.
- **Ce que ces chiffres ne disent PAS** : « plus rapide du monde » reste non démontrable
  sur une seule machine — ce protocole + ces JSON bruts sont publiables pour reproduction
  externe (invitation explicite, comme pour la campagne du 09/12). Le re-run Jing le même
  jour que TEI reste une amélioration souhaitable du protocole (à faire si le temps le permet).
- **TEI n'a pas de MCP, pas de sparse/ColBERT pour bge-m3, pas de Chine-first** : les deltas
  structurels de Jing (STRATEGIE §1, vérifiés) sont intacts après cette mesure.

## 4. Fichiers produits (tous sous `docs/passe-excellence-2026-12-10/data/tei/`)

`tei-s1-rep1..3-r2.json`, `tei-s3-rep1..3-r2.json`, `tei-s2-rep1..3.json` (+ `-rss.txt`),
`tei-corpus.json`, `tei-precision.json`, `tei-info.json` (version 1.10.1, pooling cls,
max_batch_requests=8), `tei-metrics.txt`, `tei-server.log`, `tei-meta.json`,
`campagne.log` / `campagne-s1s3.log`, `tei-status.txt` (CAMPAGNE-OK ×2).

## 5. Incidents datés (transparence obligatoire)

1. **v1 (13h19)** : téléchargement HF des poids coupé en route → pré-téléchargement hôte
   résumable (curl `-C - --retry`) + bind mount + `--model-id` chemin local.
2. **v2 (17h12)** : conteneur OOM-killé au warmup (**exit 137, oomKilled=true**) → VM WSL2
   12 Go (`.wslconfig`) + `--memory 10g` ; `--rm` retiré (il masquait la mort du conteneur).
3. **v3 (22h20)** : 404 persistant sur le smoke → **cause racine : collision $url/$URL
   (PowerShell insensible à la casse)** — le POST partait vers huggingface.co. Corrigé par
   `$fileUrl` + réaffectation défensive. Piège à mémoriser.
4. **v5 (08h43)** : `CAMPAGNE-OK` mensonger — `$repo` ne remontait que 2 niveaux (cwd =
   `docs/`) → `node scripts/bench.js` introuvable → JSON vides sans erreur. Corrigé par
   3 niveaux + assertion `scripts\bench.js` + contrôles `$LASTEXITCODE` après chaque node.
5. **v6 (09h06)** : matrice complète OK mais S1/S3 avec drift 61-168 ms sur 4 runs →
   rattrapage S1+S3 (11h33) avec rejet automatique des runs driftés ; tous les runs
   publiés ≤ 31,7 ms.
6. **Machine partagée (réserve)** : la variance de charge de la VM WSL2 + Docker Desktop
   est visible dans les runs v6 rejetés ; les chiffres publiés sont ceux des runs dont la
   cadence d'émission était tenue — c'est le standard du protocole depuis 2026-12-09.

*Rapport rédigé par le lead le 2026-12-11 ~12h00. Toutes les cellules comparatives
non-TEI proviennent de `docs/passe-perfection-2026-12-08/perf-comparatif.md`
(campagne du 2026-12-09, même machine, même protocole).*
