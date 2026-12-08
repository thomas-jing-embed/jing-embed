# Exigences de performance Jing-Embed (鲸维) — v0.2, fiche calibrée

> Rédigée le 2026-12-06 en réponse à un « bloc hyperscale » générique (Kafka/Redis/CQRS/
> Resilience4j) reçu d'un autre LLM. Cette fiche est la version **calibrée sur la nature
> mesurée de Jing-Embed** ; elle est lue à chaque discussion performance (comme STRATEGIE.md
> pour le produit). Chaque affirmation a été vérifiée contre le code le 2026-12-06.
> Règle du projet : les chiffres vivent dans le README et la mémoire, datés et reproductibles.

## 1. La nature du service — ce qui change tout

Jing-Embed est un **serveur d'inférence CPU-bound et stateless**, pas une application
transactionnelle. Pom vérifié (2026-12-06) : `onnxruntime`, `tokenizers`,
`quarkus-rest-jackson`, `quarkus-mcp-server-http`. **Pas de base de données, pas de broker,
pas de cache distribué, pas d'ORM, pas de Resilience4j.**

Conséquence : les règles « hyperscale » taillées pour Revolut/Netflix/Uber (écritures
transactionnelles, paiements, fichiers, base) sont **hors-sujet**. Notre « hyperscale » se
joue sur trois fronts : le **CPU d'inférence** (matmuls), la **mémoire native** (RSS ONNX),
et le **réseau** (HTTP compressé + MCP streamable). Le goulot est un seul, mesuré : l'inférence
(le plafond l'est ; la répartition interne session.run vs tokenisation n'est pas encore
profilée — chantier au PLAN-PRODUCTION).

## 2. Le bloc d'exigences calibré (celui à imposer, pas le générique)

- **Goulot mesuré = inférence CPU** : plafond ~9,3–9,4 textes/s par instance EN BOUCLE
  FERMÉE (bge-m3 int8, textes courts ~28 tokens, mesuré 2026-11-30, README) ; capacité au
  SLO interactif : C_SLO(p99 ≤ 1 s) = 2 req/s (mesuré 2026-12-08, machine consignée).
  Optimiser la portion dominante (loi d'Amdahl) — rien d'autre avant mesure.
- **Dynamic batching** (vérifié dans `DynamicBatchingEngine.java`, 2026-12-06) : un worker
  unique (thread plateforme), fenêtre d'agrégation 2 ms, max-batch 64, file bornée 256
  (backpressure → 503), attente max 60 s (`jingembed.batching.*`). Les threads virtuels
  (`@RunOnVirtualThread`) servent **l'attente HTTP**, jamais le calcul — sur CPU-bound,
  paralléliser au-delà des cœurs dégrade.
- **Pas de cache de textes ni de vecteurs** — ligne rouge confidentialité (partie-10 §5.3) ;
  `Cache-Control: no-store` est déjà en place. Le seul cache = le modèle sur disque,
  empreintes SHA-256 épinglées.
- **Pas de verrous, pas de clé d'idempotence** : `POST /v1/embeddings` est idempotent par
  nature (même texte → même vecteur). Il n'y a rien à protéger contre un rejeu.
- **Rate limiting au proxy** : nginx 10 r/s + burst 30 nodelay par IP, santé exemptée,
  timeouts alignés (65 s proxy vs 60 s serveur) — validé en CI (`nginx-e2e`).
- **Flags JVM bornés** (README) : `-Xmx1g`, `-XX:MaxDirectMemorySize=512m`,
  `-XX:MaxMetaspaceSize=256m`. La vraie facture mémoire = RSS natif ONNX (~1,1 Go à froid,
  ~1,3 Go sous charge), pas le heap.
- **Scalabilité = réplication** : instances stateless identiques derrière nginx. Linéarité
  MÊME MACHINE RÉFUTÉE (2026-12-07 : 2 instances ≈ 1,0× — CPU 8 cœurs saturé dès 1 instance) :
  le duo même machine vaut pour isolation/HA, pas le débit ; « N × 9,3 » ne peut valoir que
  pour N MACHINES, à prouver (D2). Kubernetes répond à « opérer la flotte », pas à « aller
  plus vite ».
- **Capacité open-loop (2026-12-07, 3 reps)** : ~5,3 textes/s mono-flux int8 (4,4 fp32) ;
  genou 9,5-10 req/s ; ≥ 12 req/s → 281-315 rejets stables, p50(OK) 34-38 s ; warmup 50 →
  p99 −38 % ; courbe de longueur p50 ≈ 13 + 4,6·n ms (27t→134 ms, 512t→2,4 s) ; 1 texte de
  512 t dans un lot de 8 → lot ×13,6 (segmenter les longs) ; fp32 ×1,5-1,65 plus lent et
  wait-ms 60 s se déclenche ; qualité int8-vs-fp32 non « transparente » (5 bascules/111).
- **SLO mesuré (2026-12-08, courbe open-loop 1-6 req/s × 3 passes, pire passe)** : au
  p99 ≤ 1 s, la capacité par instance est C_SLO = **2 req/s** sur la machine consignée
  (Ryzen 5 7520U, 4 cœurs physiques, 16 Go) — chiffre portable : ~0,33-0,38 req/s par
  cœur utilisé ; tout chiffre de flotte doit préciser « au plafond »
  (9,3 boucle fermée, p99 7-12 s) ou « au SLO » (~130 instances pour l'exemple 1 M, ×4,3).
- **Comparatif même machine (2026-12-08, daté, reproductible)** : Jing-Embed int8 = n°1 des
  serveurs mesurés (6,5-7,1 textes/s c64, 0 rejet) vs CrispEmbed Q8_0 1,3-1,6 (p99 70 s,
  pertes) — ×3-6 ; précision dense prouvée cos 1,000000 vs l'export épinglé ; « plus rapide
  du monde » reste indémontrable (TEI non mesuré, une seule machine) — tableau au README.
- **Mémoire (2026-12-07)** : idle 1,12-1,18 Go ; pire cas 64 × 16 k chars conc 64 = commit
  pic 4,43 Go (62/64 rejetées 503, serveur vivant) → file du batching bornée en caractères
  (`jingembed.batching.queue-char-limit` = 2^25 par défaut) ; flags JVM bornent le réservé
  virtuel, PAS le pic natif ORT ; instance = ≥ 8 Go de RAM recommandés.

## 3. Verdict sur les règles génériques (vérifié contre le code)

| Règle générique | Verdict | Motif (vérifié) |
|---|---|---|
| Transactional Outbox + Kafka/RabbitMQ | ❌ écarté | Aucune écriture lourde à découpler ; l'asynchrone = dynamic batching. |
| Cache Caffeine + Redis + anti-stampede | ❌ écarté | Cache d'embeddings interdit (confidentialité) ; Redis casserait « un fichier, zéro dépendance ». |
| ZGC/G1GC + DTO immuables | ✅ déjà en place | Flags mesurés ; DTOs immuables (records) ; le RSS natif prime sur le heap. |
| Resilience4j (circuit/bulkhead/rate limit) | ⚠️ incarné autrement | Rate limit = nginx prouvé ; bulkhead = file bornée 256 + sémaphore slots=1 ; circuit breaker = sans objet (un seul appel externe : téléchargement du modèle au démarrage). |
| Interdire `SELECT FOR UPDATE`, `@Version` | ❌ sans objet | Pas de base relationnelle — rien à verrouiller. |
| Idempotency-Key | ⚠️ inutile | L'endpoint d'embeddings est idempotent par nature. |
| CQRS Hibernate/jOOQ | ❌ sans objet | Pas de lecture SQL ; les « lectures complexes » sont des matmuls. |
| Presigned URLs S3/R2 | ❌ sans objet | Aucun octet de fichier client ne transite. |
| 202 Accepted + Virtual Threads/Kafka | ⚠️ faux pour nous | Le client attend son vecteur ; les VT servent déjà l'attente, pas le calcul. |
| Keyset pagination vs OFFSET | ⚠️ sans objet aujourd'hui | Pas d'endpoint de liste ; à ressortir si on liste modèles/documents. |

## 4. Les vrais leviers d'un serveur d'inférence (ce que le conseil générique oublie)

- **Execution provider GPU** (partie-07 §5) : CUDA (NVIDIA), DirectML (tout GPU Windows),
  OpenVINO (Intel) — le seul levier qui ferait sauter le plafond de ~9 à plusieurs
  centaines de textes/s. **État vérifié 2026-12-06** : le poste a un driver AMD, mais
  **DirectML est une impasse en binding Java** (aucun artefact `onnxruntime_directml` sur
  Maven Central pour ORT 1.32.0 ; l'EP est en « sustained engineering ») → le poste AMD
  reste CPU. **CUDA est la seule voie GPU viable**, pour des machines NVIDIA de production :
  artefact `onnxruntime_gpu:1.32.0` (Maven Central, ~399 Mo, Windows/Linux x64 uniquement) ;
  EN PLUS du binaire, il faut pilote NVIDIA ≥ R580 + runtime CUDA 13 (cudart/cublas/curand)
  + cuDNN 9 installés séparément, et un GPU Turing (CC ≥ 7.5) — chaîne prouvée par DT_NEEDED
  du jar GPU (2026-12-06) ; « CC ≥ 7.5 / R580 » restent à confirmer par les release notes ORT.
  Bascule = re-réglage threads/sémaphore + re-mesure vitesse ET qualité (banc d'évaluation ;
  TF32 actif par défaut sur GPU depuis ORT 1.18).
- **fp32 vs int8** : comparaison qualité / vitesse / mémoire **jamais mesurée** (chantier).
- **Textes longs** (max-chars 16 384) : latence et mémoire jamais mesurées (chantier).
- Déjà en place : quantification int8 par défaut, compression HTTP (`enable-compression`),
  MCP streamable HTTP, distribution du modèle (SHA-256 + miroir ModelScope).

## 5. Chantiers de mesure ouverts (datés, 2026-12-06)

1. **p99 — MESURÉ le 2026-12-06** (`scripts/bench.js`, 512 requêtes/run, timeout client
   aligné sur 70 s) : 16 concurrentes → p50 1,74 s / p95 2,29 s / p99 2,49 s / max 2,50 s,
   9,1 textes/s ; 64 concurrentes → p50 6,86 s / p95 8,59 s / p99 8,61 s / max 8,68 s,
   8,9 textes/s ; 0 rejet aux deux niveaux ; RSS stable 1,27 Go. La queue est volontairement
   plate (p99 ≈ max) : la file FIFO rend l'attente presque uniforme — l'équité fonctionne.
   Chiffres consignés au README.
2. **fp32 vs int8** (qualité via le banc d'évaluation + vitesse + mémoire).
3. **Textes longs** (latence/mémoire en fonction de la longueur).
4. **Multi-instances** (D2) : protocole = 2 instances sur 2 ports, bench réparti, comparer
   la somme des débits à celui de la flotte derrière le proxy — le socle CI `nginx-e2e`
   existe déjà.
5. **GPU EP — CUDA uniquement** : DirectML écarté (pas d'artefact Java ORT 1.32.0, vérifié
   2026-12-06) ; intégration = config `jingembed.execution-provider` + profil Maven `gpu`
   + fail-fast ; MESURE = louer un GPU NVIDIA à l'heure (RunPod/Vast.ai) pour bench +
   banc qualité avant toute location mensuelle (réf. Hetzner GEX45, coût complet daté
   09/2026).

## 6. Ce qu'on ne fera pas (motifs datés)

- **Kafka/Redis** : casserait « un fichier, zéro dépendance » sans gain mesuré.
- **Cache d'embeddings distribué** : violerait la ligne rouge confidentialité.
- **202 Accepted** : l'utilisateur attend son vecteur ; l'asynchrone est déjà dans le batching.
- **Hibernate/jOOQ/CQRS, verrous pessimistes, presigned URLs** : pas de base, pas de fichiers.

## 7. Règles d'or

- Rien ne s'affirme sans mesure ; tout chiffre porte sa date et sa reproduction
  (`scripts/bench.js`).
- Un conseil générique se juge contre la nature **mesurée** du service, jamais contre le
  prestige de son auteur.
