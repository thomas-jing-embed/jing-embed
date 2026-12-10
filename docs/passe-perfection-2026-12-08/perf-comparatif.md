# Passe perfection 2026-12-08/09 — Campagne comparative complète Jing-Embed vs Ollama / fastembed / torch fp32 / TEI

**Agent :** perf-comparatif (vague 2, expérimentateur). **Date :** 2026-12-09, mesures 00:48–06:50+01:00.
**Machine :** AMD Ryzen 5 7520U (4 cœurs physiques / 8 logiques, AVX2, sans AVX-512), 16 Go RAM, Windows 10,
JDK 25.0.3 Temurin, Node v24.14.0, Python bundled DSH 3.12.14, git HEAD `6d63076a23f12ce9064107b2d34cbdc4038ae69e`.
**Règles respectées :** AUCUNE écriture hors `docs/passe-perfection-2026-12-08/` ; aucune modification du code source
ni des outils existants ; jamais de `mvn` ; jamais de kill-all java ; campagne auto-contenue en un appel pwsh
(verrou `.bench-lock` + serveur + mesures + kill de MON PID + libération en `finally`) ; 3 répétitions + warmup 50 ;
chaque chiffre = date + machine + commande exacte + JSON brut ; zéro hallucination (cellules non mesurées déclarées).

---

## 1. Verdict exécutif

1. **Jing-Embed est le plus rapide des 4 moteurs mesurés sur les 3 scénarios** (même machine, même texte,
   même instrument) : solo p50 **174-179 ms** (vs 273-280 Ollama F16, 383-901 fastembed fp32, 14-30 s torch fp32) ;
   S2 16c×512 p50 **1,85-1,92 s** à **7,4-7,9 t/s** (vs 3,4-3,8 s Ollama, 2,6-2,9 s fastembed, 6,8-7,4 s torch) ;
   S3 6 req/s p50 **0,53-1,17 s** (vs 12,0-12,6 s Ollama, 2,1-5,1 s fastembed, 51-52 s torch). **0 rejet partout.**
2. **L'avance vient du batching dynamique inter-requêtes**, mesurée en contraste : Ollama (file FIFO sans
   batching, 1 slot effectif) s'effondre dès 6 req/s (p50 ×23 vs Jing) ; torch/fastembed in-process sans serveur
   n'ont aucun batching (le parallélisme multithread ne compense pas : torch S2 = 1,9-2,0 t/s).
3. **Précision : découverte importante.** Sur le corpus 60 textes FR/EN/ZH, cos dense : fastembed-CLS ↔ torch-CLS =
   **1,000000** (la recette CLS+L2-norm = l'espace officiel FlagEmbedding) ; Ollama F16 ↔ torch fp32 = **0,99999** ;
   **Jing int8 ↔ torch fp32 = 0,9828-0,9844** — le dense servi par Jing (sortie dédiée `dense_vecs` de l'export
   int8 gpahal) s'écarte de ~1,7 point de cos de la recette officielle. C'est le même ordre que Jing↔CrispEmbed
   (0,983, agent-24). Point produit à trancher par le lead (voir §7, question 1).
4. **Réserve d'équité obligatoire :** Jing = int8 ; Ollama = F16 ; fastembed/torch = fp32. Les écarts de latence
   Jing↔fastembed solo (174 ms vs ~164 ms in-process… mais 383-901 ms en scénario) montrent que l'emballage HTTP
   coûte peu ; la comparaison brute reste favorable à Jing malgré sa quantification PLUS agressive.
5. **TEI = NON MESURÉ** (échec daté 06:49 : named pipe Docker Desktop refusé sous sandbox DSH + `wsl -l -v` =
   Wsl/E_ACCESSDENIED — frontière du sandbox, pas un échec du produit). Le concurrent structurel reste non mesuré
   sur cette machine.

---

## 2. Protocole (identique pour tous les moteurs)

- **Texte** : la phrase française de `scripts/bench.js` v2 (~29 tokens) ; batch 1 partout.
- **Scénarios** : S1 open-loop 3 req/s × 120 requêtes (warmup 50) — mono-flux sous la capacité ;
  S2 boucle fermée 16 concurrence × 512 requêtes (warmup 50) — saturation ;
  S3 open-loop 6 req/s × 180 requêtes (warmup 50) — sous le genou, variance bistable (3 reps OBLIGATOIRES).
- **Instrument** : `node scripts/bench.js` v2 NON MODIFIÉ (latence après lecture du corps, distributions
  OK + toutes-tentatives, `maxDriftMs`, warmup jeté) pour les serveurs HTTP (Jing 8858, Ollama 11434) ;
  pour fastembed/torch (bibliothèques sans serveur), wrappers in-process DÉCLARÉS répliquant exactement la
  même sémantique (émetteur open-loop à cadence fixe, latence depuis l'instant PRÉVU à l'achèvement de la
  tâche, percentiles nearest-rank, warmup 50) — fichiers : `data/perf-comparatif/scripts/{scenarios.py,
  fastembed-bench.py, torch-bench.py}`.
- **Warmup** : 50 requêtes jetées par run + pré-chauffe serveur (16c×64 w0) + JIT 50 batch-1 avant les wrappers.
- **Versions épinglées** :
  - Jing-Embed : uber-jar `target/jing-embed-0.2.0-SNAPSHOT-runner.jar` (construit par le lead, 101 649 434 o),
    modèle `gpahal/bge-m3-onnx-int8` en cache `.models`, port **8858** (`$env:QUARKUS_HTTP_PORT='8858'`).
  - Ollama v0.40.21 (zip portable, SHA-256 `FA72024C5E…C64130` = digest officiel GitHub ✓), modèle
    `bge-m3:latest` (ID 790764642607, blob `sha256-daec91ff…`, 1 157 671 200 o, digest vérifié par Ollama au pull),
    port 11434, runner « llamacpp » 100 % CPU, CONTEXT 4096, `OLLAMA_NUM_PARALLEL` défaut (1 slot effectif mesuré).
  - fastembed 0.9.1 (wheel local pydeps agent-24) + onnxruntime 1.32.0, threads intra-op 7, modèle **BAAI/bge-m3
    ONNX fp32 local** (SHA-256 vérifiés le 2026-12-08 par perf-protocoles M4 : model.onnx `F8425123…`,
    model.onnx_data `1EEBFB28…`, tokenizer.json `21106B6D…`, sentencepiece `CFC8146A…`) via
    `TextEmbedding.add_custom_model` (pooling CLS + L2-normalisation = recette dense FlagEmbedding).
  - torch 2.15.0+cpu + transformers 4.57.6, threads intra-op 7, checkpoint BAAI/bge-m3 fp32 téléchargé et
    vérifié : `pytorch_model.bin` 2 271 145 830 o, SHA-256 `b5e0ce3470…aad38` = oid LFS ✓ (repris par Range depuis
    le partiel agent-24, 47,2 % → 100 %) ; `colbert_linear.pt` `19bfbae3…5f9abb` ✓ ; `sparse_linear.pt`
    `45c93804…3595ad9` ✓ ; recette gpahal : dense = L2-normalize(CLS(last_hidden)) (mode `dense`), + variante
    3 têtes (mode `heads`, S1 seul).
- **Machine partagée (réserve consignée)** : un processus java ÉTRANGER (serveur ONNX int8 d'une autre session
  DSH, PID 13140, port 8848) était présent pendant TOUTE la campagne — jamais touché, jamais tué (healthz 200,
  `workerAlive:true`, uptime 21 767 s, `lastBatchAgeMs` = 360 min au 06:36 : au repos). Son empreinte mémoire
  (WS ~4,5 Go au début, ~0,6-0,7 Go paginé ensuite) n'a pas chargé le CPU pendant mes runs (dernier lot servi 6 h
  avant). Ports vérifiés par `netstat` au début de chaque tranche.
- **Verrou** : `.bench-lock` acquis par tranche, contenu = identité + heure, libéré en `finally` ; un verrou
  orphelin (le mien, job tué) purgé après vérification que le détenteur était mort.

---

## 3. Résultats — tableau publiable (3 répétitions par cellule, pire passe publiée pour S3)

| Moteur (version/SHA) | Scénario | Débit (t/s) | p50 (ms) | p99 (ms) | Rejets | RSS pic | Précision (cos vs torch fp32 CLS) | Date |
|---|---|---|---|---|---|---|---|---|
| **Jing-Embed int8** (uber-jar, gpahal int8, port 8858) | S1 3/s | 1,75-1,76 | **173,8 / 178,5 / 178,9** | 300,5 / 344,2 / 374,8 | 0 | — | **0,9828-0,9844** (moy. par langue) | 2026-12-09 ~01:0x |
| Jing-Embed int8 | S2 16c | **7,41 / 7,69 / 7,88** | **1847 / 1887 / 1916** | **2219 / 2714 / 2763** | 0 | **4534-4556 Mo** (WS) | idem | 2026-12-09 ~01:2x |
| Jing-Embed int8 | S3 6/s | 4,23-4,28 | **528,2 / 607,4 / 1170,1** (pire : 1170,1) | 1478,4 / 2203,9 / **2659,9** | 0 | — | idem | 2026-12-09 ~01:1x |
| **Ollama 0.40.21** (bge-m3 F16, port 11434) | S1 3/s | — | 272,9 / 273,1 / 279,6 | 329,9 / 343,7 / 351,1 | 0 | — | 0,99999 (0,999992-0,999993) | 2026-12-09 ~01:1x |
| Ollama | S2 16c | 2,66 / 3,78 / 4,18 | 3442 / 3624 / 3833 | 4345 / 4427 / **63 661** (r1, vraie queue) | 0 | **1258 Mo** (serve+runner) | idem | 2026-12-09 ~01:4x / 05:1x |
| Ollama | S3 6/s | — | **12 030,2 / 12 205,0 / 12 611,1** (pire : 12 611,1) | 17 631,0 / 18 108,8 / 18 522,4 | 0 | — | idem | 2026-12-09 ~01:2x |
| **fastembed 0.9.1** (BAAI ONNX fp32, in-process déclaré) | S1 3/s | 1,74-1,75 | 383,3 / 618,4 / 901,4 | 1064,9 / 1129,4 / 1410,6 | 0 | — | **1,000000** | 2026-12-09 ~05:5x |
| fastembed | S2 16c | 4,72 / 5,14 / 5,23 | 2641 / 2706 / 2912 | 3873 / 4087 / 4252 | 0 | **1560 Mo** | idem | 2026-12-09 ~05:5x |
| fastembed | S3 6/s | 3,86-4,07 | 2112,8 / 4713,2 / **5063,5** (pire : 5063,5) | 3737,4 / 6891,4 / 7752,9 | 0 | — | idem | 2026-12-09 ~05:5x |
| **torch 2.15 fp32** (dense CLS, in-process déclaré) | S1 3/s | 1,12-1,33 | 14 181 / 27 864 / 30 067 | 17 912 / 30 897 / 33 025 | 0 | — | 1,000000 (ancre) | 2026-12-09 ~06:1x |
| torch fp32 dense | S2 16c | 1,86 / 1,90 / 2,02 | 6784 / 7146 / 7421 | 10 034 / 10 139 / 10 715 | 0 | **3483 Mo** | — | 2026-12-09 ~06:2x-06:4x |
| torch fp32 dense | S3 6/s | 1,46-1,49 | 51 315 / 51 729 / **52 027** (pire : 52 027) | 59 640 / 60 216 / 61 648 | 0 | — | — | 2026-12-09 ~06:3x |
| torch fp32 **3 têtes** (bonus, S1 seul) | S1 3/s | 1,16-1,38 | 14 351 / 18 694 / 24 283 | 16 727 / 21 268 / 27 641 | 0 | — | — | 2026-12-09 ~06:4x |
| **TEI cpu-1.10** | S1/S2/S3 | **NON MESURÉ** — docker pull refusé (`permission denied` sur `npipe:////./pipe/dockerDesktopLinuxEngine`) + `wsl -l -v` Wsl/E_ACCESSDENIED sous sandbox DSH, 2026-12-09 06:49 — voir §6 | — | — | — | — | — | — |

**Solo (probe, hors matrice)** : Jing int8 ≈ 174-179 ms ; Ollama F16 ≈ 273 ms ; fastembed fp32 ≈ 164 ms ;
torch fp32 ≈ 480-550 ms ; torch 3 têtes ≈ 700-800 ms. → Capacité mono-flux : Jing ≈ 5,6 t/s, Ollama ≈ 3,6 t/s,
fastembed ≈ 6,1 t/s, torch ≈ 2,0 t/s. **Le S1 (3 req/s) est donc saturant pour torch** (capacité 2 t/s < 3 req/s) :
ses p50 S1 de 14-30 s sont une conséquence légitime de la charge, pas une anomalie.

**maxDriftMs** (cadence d'émission, seuil 50 ms) : tous les runs open-loop publiés ≤ 29 ms ✓ — aucune réserve
de cadence. La seule exception datée : torch S1 r3 drift 19,3 ms ✓ (toujours < 50).

**RSS** : Jing pic 4534-4556 Mo (WS uber-jar) — **observation à creuser** : agent-24 mesurait 1242 Mo pic sur le
runner `quarkus-app` ; le processus étranger (même code, autre session) affiche le même ordre (~4,5 Go WS au repos).
Ollama pic 1258 Mo (ollama.exe + llama-server.exe) ; fastembed 1560 Mo ; torch 3483 Mo.

---

## 4. Lecture honnête

- **S1 (3 req/s)** : personne ne sature sauf torch (2 t/s). Jing 174-179 ms devance Ollama (×1,6) et fastembed
  (×2-5, variance de démarrage de thread mesurée). fastembed a le meilleur SOLO brut (164 ms — pas de couche HTTP),
  mais en scénario mesuré il paie ~100-700 ms d'overhead de thread executor.
- **S2 (16c×512)** : Jing 7,4-7,9 t/s grâce au batching dynamique (lots mutualisés) ; fastembed 4,7-5,2 t/s
  (16 threads Python sur 7 threads ORT, sans batching) ; Ollama 2,7-4,2 t/s (1 slot FIFO, aucune mutualisation) ;
  torch 1,9-2,0 t/s (16 threads sur 7 threads intra-op : oversubscription totale, le parallélisme n'apporte RIEN
  vs son solo ~2 t/s). p99 Ollama r1 à 63,7 s = vraie variance de queue (file 512 jamais pleine → 0 rejet).
- **S3 (6 req/s, le scénario bistable)** : Jing p50 0,5-1,2 s (variance inter-reps ×2,2 — bistabilité attendue,
  pire passe publiée) ; fastembed 2,1-5,1 s ; Ollama 12,0-12,6 s (file qui monte à ~2,4 t/s d'excès) ; torch
  51-52 s (saturation profonde, 3 reps stables ±1 % — la variance disparaît au-delà du genou, comme prévu par
  agent-14).
- **Classement honnête du 2026-12-09, cette machine** : Jing-Embed int8 **n°1 sur les 3 scénarios** parmi les
  4 moteurs mesurés. Le concurrent structurel réel (TEI, batching par tokens) reste non mesuré ici (sandbox) ;
  « parmi les plus rapides du monde » reste non démontrable sur une seule machine — ce protocole + ces JSON bruts
  sont publiables pour reproduction.
- **Ce qui n'est PAS mesuré** : sparse/colbert des concurrents (seul le dense est comparé — Ollama/fastembed/TEI
  ne servent que le dense de toute façon) ; TEI ; courbe de longueur ; lots batch>1 pour Ollama/fastembed/torch.

---

## 5. Précision (corpus 60 textes : 20 FR / 20 EN / 20 ZH, cos dense, torch fp32 CLS = ancre)

| Paire | FR | EN | ZH |
|---|---|---|---|
| torch fp32 ↔ fastembed (ONNX fp32, CLS) | **1,000000** | **1,000000** | **1,000000** |
| torch fp32 ↔ Ollama F16 | 0,999992 | 0,999993 | 0,999992 |
| torch fp32 ↔ Jing int8 | **0,982814** | **0,984402** | **0,983342** |
| Jing int8 ↔ Ollama F16 | 0,982864 | 0,984463 | 0,983378 |
| Jing int8 ↔ fastembed fp32 | 0,982814 | 0,984402 | 0,983342 |

- fastembed↔torch à 1,000000 valide la chaîne : l'export ONNX fp32 local + pooling CLS + L2-norm = la recette
  dense officielle FlagEmbedding, bit pour bit à la précision float près.
- Ollama F16 ≈ fp32 à 8×10⁻⁶ près : la quantification F16 est transparente sur ce corpus.
- **Jing int8 est à ~0,983 de la référence fp32** — écart trop grand pour la quantification int8 seule
  (attendu ~0,99-0,999). Diagnostic : l'export int8 expose une sortie dédiée `dense_vecs` [batch, 1024]
  (vérifié par inspection ONNX 2026-12-09) — le dense servi n'est pas `L2-norm(CLS(last_hidden))` du BAAI/bge-m3
  officiel. Cohérent avec agent-24 (Jing↔CrispEmbed = 0,983) et agent-14 §6.4 (Δcos int8↔fp32 0,008-0,015).
  Rappel : Jing REST ↔ onnxruntime int8 (mêmes poids) = 1,000000 (agent-24, 60 textes, non re-mesuré — cité).
  **Question produit au lead : le dense int8 est-il la recette voulue ?** (voir §7).

---

## 6. Incidents datés (transparence obligatoire)

1. **Port 8848 / processus étranger PID 13140 : JAMAIS tué.** Vérifié vivant au début et à la fin de CHAQUE
   tranche (netstat + Get-Process + healthz 200 à 05:05 : `workerAlive:true`, uptime 21 767 s). À 03:03, un
   `Get-Process` a rendu un faux négatif transitoire (« 13140 disparu ») — corrigé à 05:05 (processus présent,
   StartTime inchangé 00:15:58) et signalé au lead en deux messages. Le port 8848 n'a JAMAIS été utilisé.
2. **Suspension de session DSH (gap ~2 h, ~01:48→05:02)** : mon job d'arrière-plan (tranche Ollama B1) a été
   GELÉ pendant la suspension puis a repris — son run S2 r1 n'a servi que 324/576 requêtes (JSON 0 octet) →
   re-mesuré ; S2 r3 idem (timeout 1476 s) → re-mesuré. Leçon : une campagne en job d'arrière-plan est vulnérable
   à la suspension de session ; préférer les tranches courtes en avant-plan.
3. **Bug harnais #1 (PowerShell)** : `$proc.HasExited` ne se rafraîchit pas après Start-Process → ma boucle de
   sondage RSS ne sortait jamais (job tué par moi). Corrigé : `Get-Process -Id` en test de vivacité.
4. **Bug harnais #2 (Python, scenarios.py)** : en open-loop in-process, la latence était mesurée au moment de la
   COLLECTE des résultats (après la fin de l'émission), pas à l'achèvement de la tâche → effondrement artificiel
   des latences S1/S3 fastembed/torch (premiers JSON invalides archivés, jamais publiés). Corrigé :
   `add_done_callback` (horodatage à l'achèvement). Validé par test factice (100 ms → 101 ms ✓). fastembed
   re-mesuré en entier ; torch mesuré avec le harnais corrigé.
5. **Ollama** : `OLLAMA_HOME` ignoré pour la clé d'identité → écriture `C:\Users\thoma\.ollama` refusée par le
   sandbox. Contournement : `$env:USERPROFILE` redirigé vers mon dossier pour le processus serve (os.UserHomeDir
   de Go lit %USERPROFILE%). Tout l'état Ollama (clé, modèles, blobs) vit sous `data/perf-comparatif/ollama/`.
6. **fastembed — résolution du nom de modèle (consignée)** : `Qdrant/bge-m3` = 404 le 2026-12-08 (perf-protocoles
   M4) ; le 2026-12-09, `Qdrant/bge-m3` ET `Qdrant/bge-m3-onnx-Q` répondent **HTTP 401 « Invalid username or
   password »** (repos gated) → identifiant retenu : **BAAI/bge-m3** (fichiers ONNX fp32 locaux, SHA vérifiés),
   enregistré via `TextEmbedding.add_custom_model` (fastembed 0.9.1 n'a AUCUNE entrée bge-m3 intégrée — grep du
   paquet = 0 occurrence). Bugs d'API corrigés : `ModelSource.hf` (pas `.HF`) ; `tokenizer_config.json`
   obligatoire dans le répertoire modèle (ajouté, 444 o, téléchargé HF) ; structure `onnx/model.onnx` préservée.
7. **Torch** : reprise du checkpoint par HTTP Range (partiel agent-24 47,2 % copié SANS le supprimer de son
   dossier) ; SHA-256 final = oid LFS ✓ ; 3 tranches S2 nécessaires (runs ~250 s chacun ; r1 sauvée par écriture
   incrémentale, r2/r3 re-faites par tranche dédiée). Mode 3 têtes = S1 seul (budget).
8. **TEI** : NON MESURÉ (2026-12-09 06:49) — `docker pull ghcr.io/huggingface/text-embeddings-inference:cpu-1.10`
   → « permission denied while trying to connect to the docker API at npipe:////./pipe/dockerDesktopLinuxEngine »
   (les named pipes sont bloqués sous sandbox — frontière documentée) ; `wsl -l -v` → Wsl/E_ACCESSDENIED.
   Preuve : `data/perf-comparatif/logs/tei-echec-date.txt`. Une exécution hors sandbox (lead) suffirait à tenter
   la voie Docker Desktop.
9. **RSS Jing 4,5 Go** (WS) vs 1,24 Go mesurés par agent-24 sur le runner quarkus-app : écart à investiguer
   (packaging uber-jar vs quarkus-app, ou méthode de mesure — le processus étranger, même code, affiche aussi
   ~4,5 Go WS au repos). Signalé, non conclu.
10. **Verrou orphelin** (le mien, tranche B1 tuée) purgé après vérification que le détenteur (PID 21328) était
    mort — conforme à la convention (le lead purge les orphelins).

---

## 7. Blocages / questions

1. **Espace dense int8 ≠ recette officielle (cos 0,983)** : le lead doit trancher — l'export `gpahal/bge-m3-onnx-int8`
   sert une sortie `dense_vecs` dédiée qui n'est pas `L2-norm(CLS(last_hidden))` du BAAI/bge-m3. Est-ce voulu
   (tête dense fine-tunée ?) ou un écart à corriger avant publication ? Impact : toute comparaison de qualité
   « Jing vs Ollama/fastembed » doit dire que les espaces diffèrent de ~1,7 point de cos.
2. **RSS 4,5 Go (WS)** sur l'uber-jar : à investiguer (vs 1,24 Go quarkus-app, agent-24) — possible effet de
   mesure (WorkingSet Windows vs RSS), à confirmer avant d'écrire un chiffre RSS au README.
3. **TEI** : nécessite une exécution hors sandbox (Docker Desktop) — le protocole est prêt (matrice identique,
   port 8090, `-e MKL_ENABLE_INSTRUCTIONS=AVX2` obligatoire sur ce CPU sans AVX-512).
4. **fastembed « officiel » impossible sans token HF** : les repos Qdrant bge-m3 sont gated (401) — si le lead
   veut le modèle quantisé Qdrant, il faudra un token (hors de mon périmètre : aucun secret en clair).
5. **Machine partagée** : toutes les mesures ont été prises avec le serveur étranger au repos (lastBatchAge 6 h)
   — pour une publication, le déclarer (résidence mémoire ~0,7 Go, CPU inactif).

---

## 8. Fichiers produits (tous sous `docs/passe-perfection-2026-12-08/`)

- `perf-comparatif.md` — ce rapport.
- `data/perf-comparatif/results/` — 29 JSON bruts : `jing-{s1,s2,s3}-rep1..3.json` (+ prechauffes, meta),
  `ollama-{s1,s2,s3}-rep1..3.json` (+ prechauffes), `fastembed-bench.json` (9 runs), `torch-bench-dense-{s1,s3}.json`,
  `torch-bench-dense-s2{-r2,-r3}.json` + `torch-bench-dense-s2.json` (r1), `torch-bench-heads-s1.json`,
  `{jing,ollama,fastembed,torch}-corpus.json`, `precision-matrix.json`.
- `data/perf-comparatif/scripts/` — harnais (déclarés, hors code source) : `resume-torch.mjs`, `scenarios.py`,
  `fastembed-bench.py`, `torch-bench.py`, `precision-capture.mjs`, `compare-precision.py`.
- `data/perf-comparatif/logs/` — journaux serveurs (Jing 8858, Ollama), logs de tranches, `tei-echec-date.txt`.
- `data/perf-comparatif/models/` — checkpoint torch fp32 vérifié SHA ; copie locale BAAI/bge-m3 ONNX (+
  tokenizer_config.json) pour fastembed ; méta de téléchargement.
- `data/perf-comparatif/ollama/` — binaire Ollama 0.40.21 dézippé + modèles/blobs + home.
- `data/perf-comparatif/corpus/corpus-60.json` — copie du corpus 60 textes d'agent-24.
