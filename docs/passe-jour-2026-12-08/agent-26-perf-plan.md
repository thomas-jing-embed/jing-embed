# Axe PERFORMANCE — Plan d'optimisations ordonné (agent-26) — passe du jour 2026-12-08

**Agent** : agent-26 (auditeur/optimiseur perf). **Règle respectée** : aucun fichier hors de
`docs/passe-jour-2026-12-08/` ; aucune ligne de code source modifiée — ce rapport est un PLAN
que le lead implémentera ; les bugs constatés sont documentés, jamais corrigés par moi.
**Données brutes** : `data/agent-26-*.json` (41 fichiers, campagne du jour 13:00-13:23 sous
verrou `.bench-lock`, protocole auto-contenu en un seul appel pwsh — règle lead du jour) ;
les mesures de la nuit (agent-14, scalabilité, mémoire) sont citées avec leur source.

Machine consignée (nuit ET jour) : AMD Ryzen 5 7520U (4 cœurs physiques / 8 logiques,
Zen 2 « Mendocino », AVX2 sans AVX-512), 16 Go RAM, JDK 25.0.3 Temurin, Node v24.14.0,
Windows 11 (NT 10.0.26300), git HEAD `a444c70b`, modèle bge-m3 int8
`gpahal/bge-m3-onnx-int8` (révision épinglée), serveur =
`java -Xms256m -Xmx1g -XX:MaxDirectMemorySize=512m -XX:MaxMetaspaceSize=256m -XX:+ExitOnOutOfMemoryError -Djava.awt.headless=true -Djingembed.model.dir=…\.models -jar target\quarkus-app\quarkus-run.jar`, port 8848, client local (effet observateur assumé).

⚠ **Réserve de machine du jour** : la campagne a tourné sur une machine PARTAGÉE (6 agents
en parallèle). Preuves : solo p50 231 → 869 ms selon le moment, drift d'émetteur open-loop
44-775 ms (seuil de propreté = 50 ms). **Les chiffres absolus du jour valent comme ordres de
grandeur ; les ratios et les mécanismes (A/B sur un même serveur) sont robustes.** Les
chiffres de référence restent ceux de la nuit (3 passes, machine consignée).

---

## 1. Verdict en 5 lignes (franc)

1. **« La fenêtre 2 ms tue l'open-loop » est réfutée comme explication** : le balayage
   fenêtre 2/10/50 ms du jour ne montre AUCUN gain systématique de capacité open-loop
   (goodput à 6 req/s : 4,53 / 4,44 / 5,23 t/s — non monotone, contaminé). C'est
   arithmétiquement attendu : à 6 req/s les arrivées sont espacées de 167 ms, aucune fenêtre
   raisonnable ne les regroupe sans faire payer la latence. L'écart 5,3 vs 9,4 t/s est
   l'écart solo-vs-lots-pleins, pas un réglage de fenêtre.
2. **La fenêtre fait exactement une chose, mesurée au gap près** : elle ne fusionne que les
   arrivées tombant dans sa durée (fenêtre 2 ms : fusion à 1 ms d'écart, jamais à 5 ms ;
   fenêtre 50 ms : fusion 12/12 à 20 ms, 1/12 à 50 ms — gigue des timers). Garder 2 ms par
   défaut = préserver la latence solo. Le vrai goulot reste le service solo : p50 348 ms
   aujourd'hui pour 29 tokens (231-869 ms selon la charge) — à profiler avant tout (item 0).
3. **Le gain utilisateur le plus massif est la segmentation des textes longs, et le client
   NE PEUT PAS la garantir seul — mesuré** : deux requêtes « simultanées » (7 courts +
   1 long) fusionnent 3 fois sur 4 → les courts paient ×17 (25,4 s au lieu de 1,5 s) ;
   espacées de 5 ms, 1 fusion sur 4 ; espacées de 100 ms, 0 fusion sur 4 (mur 5,9 s au lieu
   de 25,4 s = ×4,3). Correctif = buckets de longueur côté serveur (item 3).
4. **Retry-After: 5 s reste incohérent avec la vidange mesurée** : 31-34 s à 12 req/s
   (3 passes de nuit stables), 19,2 s aujourd'hui (N=250, file non pleine) : un client
   docile retente en pleine saturation. Correctif petit, à faire avant le jour J.
5. **Le plafond CPU ~9 t/s ne se franchit par AUCUN réglage** : aujourd'hui la boucle fermée
   16c ne donnait que 5,3 t/s (machine chargée) contre 7,2-7,7 la nuit et 9,1 le matin du
   12-06 — le chiffre est machine-dépendant, le seul levier d'ordre de grandeur reste CUDA
   (PLAN-PRODUCTION §2.1, jamais mesuré). Publier la paire honnête : capacité open-loop
   mono-flux ET plafond boucle fermée daté, jamais « 9,3-9,4 » seul.

---

## 2. Base de faits mesurés (tout est daté + machine + commande + JSON)

| # | Fait | Valeur | Source (date) |
|---|---|---|---|
| F1 | Solo (texte bench.js) | 134-268 ms p50 (nuit) ; **348 ms p50 aujourd'hui, min 229 / max 503** | agent-14 C1 + `data/agent-26-a2-svc-b1.json` |
| F2 | Courbe solo p50 ≈ 13 + 4,6·n ms | 27 t → 134 ms ; 512 t → 2,4 s (nuit) ; long 512 t aujourd'hui ≈ 4,4-5 s | agent-14 §4 + `agent-26-a6-solo1.json` |
| F3 | Service par lot (1 requête = 1 lot, aujourd'hui) | 1 t : 348 ms ; 8 t : 1,49 s ; 16 t : 3,81 s ; 32 t : 5,26 s ; 64 t : 8,89 s | `data/agent-26-a2-svc-b*.json` (13:00-13:02) |
| F4 | Capacité open-loop mono-flux int8 | ≈ 5,3 t/s (nuit, 3 passes) | agent-14 §3, 2026-12-07 |
| F5 | Genou open-loop int8 | 9,5-10 req/s ; ≥ 12 → 281-315 rejets stables | agent-14 §3, 2026-12-07 |
| F6 | Plafond boucle fermée | 9,1-9,3 t/s (matin 12-06) ; 7,2-7,7 (nuit) ; **5,3 aujourd'hui (machine chargée)** | README + agent-14 + `agent-26-a3-16c512-w50.json` |
| F7 | Warmup 50 requêtes | p99 −38 % (2,37 vs 3,82 s) | agent-14 §2, 2026-12-07 |
| F8 | Segment froid (A4) | p50 3352 ms sur les 50 premières requêtes | agent-14 §2, 2026-12-07 |
| F9 | Variance sous le genou | CV(p50) = 70 % à 6 req/s (bistable) — 3 reps obligatoires | agent-14 §3, 2026-12-07 |
| F10 | Lot mixte (nuit, 32 textes fusionnés) | 1 texte 512 t → lot ×13,6 (56,9 vs 4,2 s) | agent-14 §5, 2026-12-07 |
| F11 | **Fusion client (jour)** : 7 courts + 1 long | simultané : 3/4 fusionné → courts ×17-19 (25,4 s vs 1,5 s) ; offset 5 ms : 1/4 ; offset 100 ms : 0/4 (mur 5,9 s) | `agent-26-a6-*.json` (13:06-13:09) |
| F12 | Frontière de fenêtre (jour) | w=2 ms : fusion à 1 ms (8/12), jamais à 5/10 ms ; w=50 ms : fusion à 20 ms (12/12), à 50 ms (1/12) | `agent-26-a7-gap*.json`, `agent-26-c-gap*.json` |
| F13 | Balayage fenêtre open-loop (jour, contaminé) | R=6 : 4,53 / 4,44 / 5,23 t/s pour w=2/10/50 ; R=10 : 2,10 / 6,31 / 5,96 t/s, rejets 296/0/0 — non monotone, drift 44-775 ms | `agent-26-{a9,b,c}-ol-*.json` |
| F14 | Retry-After | `Retry-After: 5` fixe (code) ; **vidange réelle : 31-34 s à 12 req/s (nuit, 3 passes stables), 13 s à 9,5, 19,2 s aujourd'hui (N=250)** | ErrorMappers l.33 + JSON nuit + `agent-26-a8-drain12.json` |
| F15 | Compression HTTP | activée (`enable-compression=true`) ; **mesuré aujourd'hui : 1 vecteur 12 919 B → 5 528 B = ratio 2,34×** ; coût au lot 64 ≈ +2,5 % de latence (12,1 vs 11,8 s, dans le bruit) | application.properties + `agent-26-a5-cmp-*.json` |
| F16 | Keep-alive (jour) | poolé : mean 301 ms/req, 3,32 req/s ; connexion neuve à chaque requête : mean 362 ms (+20 %), 2,76 req/s → **~60 ms économisés par requête même en localhost** | `agent-26-a4-ka/close.json` (13:03-13:04) |
| F17 | Warmup serveur au démarrage | 1 seule inférence courte (~149 ms) ; healthz 10-15 s ; RSS 1124-1132 MB | OnnxEmbeddingEngine l.206 + camps du jour |
| F18 | Troncature | 512 t, SILENCIEUSE (LOG.debug) ; 16 384 chars acceptés, 4 096 tokenisés | OnnxEmbeddingEngine l.308-319, vérifié |
| F19 | intra-op threads | `max(1, cœurs−1)` = 7 sur 8 logiques / 4 physiques, non configurable | OnnxEmbeddingEngine l.89-93, vérifié |
| F20 | **Texte bench.js = 29 tokens réels** (révision épinglée), PAS 28 ni 37 — le tokenizer a changé avec l'épinglage de révision (la nuit mesurait 37) | `usage.prompt_tokens` du jour, 13:00 |

---

## 3. Le modèle mental de la capacité (arithmétique vérifiée sur les mesures)

1. **Capacité mono-flux = 1 / S(1)**. S(1) ≈ 190 ms (nuit) → 5,3 t/s ; 348 ms (aujourd'hui,
   machine chargée) → 2,9 t/s. C'est un plafond PHYSIQUE pour un flux dont les requêtes
   arrivent plus espacées que S(1) : la fenêtre n'y peut rien (cf. verdict 1).
2. **Le batching ne paie qu'à partir de ~32-64 textes/lot sur cette machine** : coût par
   texte mesuré aujourd'hui — 1 t : 348 ms ; 8 t : 187 ms ; 16 t : 238 ms ; 32 t : 164 ms ;
   64 t : 139 ms. Le point 16 t (238 ms > 8 t) est du bruit machine, mais la tendance est
   nette : le gain réel n'apparaît qu'aux gros lots (bande passante mémoire, pas d'Amdahl
   visible en dessous).
3. **Le genou open-loop** est le plus petit R tel que R × S(k)/k > 1 pour tout k réalisable
   (k=64 → 7,2-9,1 t/s selon le jour) : à 12 req/s, même des lots pleins ne suffisent pas →
   la file monte → 503. Cohérent avec le genou mesuré 9,5-10 req/s.
4. **La fenêtre ne regroupe que des arrivées distantes de ≤ fenêtre** (démontré au gap près,
   F12). À R = 6 req/s l'espacement est 167 ms : aucune fenêtre ≤ 100 ms ne fusionne rien,
   et au-delà elle ferait payer la latence pour un gain nul (équation 1).

Conséquence stratégique : **l'ordre des leviers est (a) réduire S(1) — profilage d'abord ;
(b) rendre les lots efficaces ET équitables — buckets de longueur + max-batch-tokens ;
(c) aider les clients à survivre à la saturation — Retry-After cohérent ; (d) tout le reste
est de la police d'assurance (warmup, compression, keep-alive), pas du débit.**

---

## 4. Les items demandés, un par un (coût, gain attendu « estimation à mesurer », test, ordre)

### ITEM 0 — Profiler le solo (~350 ms aujourd'hui) — PRÉALABLE (ordre 1)

- **Constat** : la répartition tokenisation / `session.run` / HTTP+JSON du solo n'est
  toujours pas mesurée (README l.272 l'assume). Sans elle, intra-op et fenêtre sont du
  tâtonnement.
- **Coût** : ~1-2 h (mini-harnais Java appelant `engine.embedBatch` directement — sans HTTP —
  pour séparer HTTP+JSON du reste ; JFR/async-profiler pour split tokenisation vs run).
- **Gain attendu** : identifie le levier Amdahl ; si la tokenisation pèse > 30 ms du solo,
  son traitement parallèle (ou par lot anticipé) devient l'item n°1 des gains
  (**estimation à mesurer**, 0-20 % sur S(1) selon le split réel).
- **Test** : `jcmd <pid> JFR.start settings=profile` pendant un solo ×30 ; livrable = le
  tableau S(1) = tokenisation + run + HTTP+JSON, à ± 10 %.
- **Critère de passage** : composantes chiffrées ; ensuite seulement décider des items
  dépendants (intra-op, fenêtre).

### ITEM 1 — Retry-After cohérent (ordre 2 — avant le jour J, petit et client-visible)

- **Constat** : `Retry-After: 5` fixe (ErrorMappers l.33) alors qu'un lot de 64 dure
  8,9 s aujourd'hui (7-8,5 la nuit) et que la vidange dure **31-34 s à 12 req/s** (F14,
  3 passes stables — le chiffre le plus reproductible de la nuit). Un client docile
  retente en pleine saturation et reprend un 503 quasi garanti.
- **Correctif proposé** (au lead) : exposer la profondeur de file depuis
  `DynamicBatchingEngine` (elle sert aussi aux items healthz/métriques du PLAN-PRODUCTION) ;
  `Retry-After = max(5, ceil((queuedTexts + inflight) / maxBatch) × batchServiceRecent)`,
  borné à 60 s ; distinguer les causes (sous-codes `queue_full` / `wait_timeout` /
  `shutting_down` — reprise de design-nuit F8/F9) ; ajouter `Retry-After` aux 503 du
  rate-limit nginx (nginx.conf).
- **Coût** : petit (1 classe + 2 tests unitaires + 1 ligne nginx).
- **Gain attendu** : pas de débit direct ; élimine le retry-thrash. **Estimation à
  mesurer** : 100 % des retentées dociles réussissent après le délai annoncé (base de
  vérité : 31-34 s à 12 req/s).
- **Test** : `node docs/passe-jour-2026-12-08/data/agent-26-svc.mjs --mode drain --rate 12
  --requests 800` (N=800 pour dépasser la file 256 et capturer des 503 + leurs Retry-After),
  avant/après implémentation.

### ITEM 2 — Politique warmup (ordre 3 — avant le jour J)

- **Constat** : warmup serveur = 1 inférence courte (F17) ; segment froid p50 3352 ms (F8) ;
  warmup 50 → p99 −38 % (F7). Le warmup actuel n'amortit ni le chemin loté ni les arènes
  512 t.
- **Correctif proposé** : étendre `warmup()` à (1) un lot de maxBatch textes courts,
  (2) un texte 512 t, (3) 2-3 répétitions — coût +2-3 s de démarrage (healthz 10-15 s
  aujourd'hui).
- **Coût** : petit (1 méthode + log).
- **Gain attendu** : segment froid p50 3352 ms → **objectif ≤ 500 ms, fourchette réaliste
  500-1500 ms** (une partie du coût froid est le JIT C2 des chemins Java/HTTP, hors de
  portée du warmup moteur — **estimation à mesurer**).
- **Test** : après redémarrage, `node scripts/bench.js --concurrency 16 --requests 50
  --warmup 0 --json` immédiatement après healthz, ×3 ; comparer à 3352 ms.
- **Déjà acquis** : warmup 50 obligatoire pour tout p99 publié — à maintenir.

### ITEM 3 — Segmentation des textes longs (ordre 4 — après lancement ; le gros gain)

- **Constat mesuré aujourd'hui (F11)** : le client NE PEUT PAS garantir la séparation.
  Envoi simultané (7 courts + 1 long) : 3 fusions sur 4 → courts à 25,4 s au lieu de 1,5 s
  (×17-19), mur ×4,3 ; offset 5 ms : 1 fusion sur 4 (une paire à 24,3 s) ; offset 100 ms :
  0 fusion sur 4 (mur 5,9 s stable). « Espacer » est un contournement fragile (dépend de la
  fenêtre ET de la gigue du client), pas une garantie d'API.
- **Correctif proposé** (au lead) — deux briques, par ordre de risque :
  1. **`max-batch-tokens`** (style TEI) : borne le travail d'un lot en TOKENS (ex. 1024)
     au lieu de textes — borne le padding (1 × 512 t n'entraîne plus que ~1 court) et la
     mémoire d'arène du run (aujourd'hui : 64 × 512 t = 32 768 tokens possibles par run).
  2. **Buckets de longueur** ({≤64, ≤128, ≤256, ≤512} tokens) : au drainage, l'ouvrier
     groupe les textes de même bucket ; les incompatibles attendent le tour suivant ;
     **anti-starvation obligatoire** : un texte attendu > T (ex. 250 ms) rejoint n'importe
     quel lot. Équité : FIFO intra-bucket, aging inter-bucket.
  3. Option produit : rendre la troncature 512 t NON silencieuse (log WARN +
     `usage.truncated: true`) — F18 — car « segmenter » doit être visible.
- **Coût** : moyen-gros (rework `DynamicBatchingEngine` + `OnnxEmbeddingEngine` : composition
  du lot par buckets, compteurs, 6-8 tests ; risque de régression sur le chemin chaud —
  exiger la contre-validation bench-mixte ± 5 %).
- **Gain attendu** : sous charge mixte, les courts reviennent de ×17 à ×1,0-1,5 de leur
  référence ; le mur d'un mixte passe de 25,4 s (échelle du jour) à ≈ 5,9 s (**estimation à
  mesurer**, référence = mes offsets du jour).
- **Test** : `node docs/audit-nuit-2026-12-07/data/bench-mixte.mjs --mix 8,0 / 7,1 / 4,4 /
  0,8 --requests 20 --concurrency 4 --warmup 5 --json`, ×3 reps, avant/après (ajouter
  `usage.prompt_tokens` au harnais, cf. §6-3) ; critère : p50(mix 7,1 courts) ≤ 1,5 ×
  p50(mix 8,0) ; + test d'équité : en charge mixte continue, p50 longs ≤ 1,2 × actuel.

### ITEM 4 — Fenêtre de batching : garder 2 ms ; « adaptative » seulement si une charge
de rafales le justifie (ordre 5)

- **Constat mesuré aujourd'hui** :
  - Frontière (F12) : la fenêtre fusionne exactement ce qui tombe dans sa durée — rien
    d'autre. w=2 ms : 8/12 fusions à 1 ms d'écart, 0/12 à 5 et 10 ms ; w=50 ms : 12/12 à
    20 ms, 1/12 à 50 ms (gigue de timers de la machine partagée).
  - Balayage open-loop (F13) : aucun effet systématique sur la capacité (non monotone,
    contaminé par le drift d'émetteur 44-775 ms — la charge de l'équipe). C'est le résultat
    attendu : à 6-10 req/s, l'espacement (100-167 ms) dépasse toute fenêtre raisonnable.
- **Correctif proposé** : **NE PAS toucher au défaut 2 ms** (il préserve la latence solo).
  Ajouter UNIQUEMENT une fenêtre « à budget de latence » optionnelle
  (`jingembed.batching.window-max-ms`, désactivée par défaut) : l'ouvrier prolonge la
  fenêtre jusqu'à window-max-ms seulement si le plus ancien arrivant a consommé < X % de son
  budget — cible les micro-rafales d'ingestion (clients qui poussent par paquets de 2-4),
  jamais le flux régulier.
- **Coût** : petit-moyen (1 propriété + deadline dans la boucle + 2 tests).
- **Gain attendu** : 0 sur flux régulier 6-10 req/s ; +0-15 % de débit sur rafales espacées
  de 3-30 ms (**estimation à mesurer** — le harnais gap est exactement le test).
- **Test** : harnais gap aux écarts 3/10/30 ms avec window-max-ms ∈ {10, 30}, sur machine
  calme (drift émetteur < 50 ms exigé — leçon du jour) ; critère : fusion des rafales sans
  hausse mesurable du solo.

### ITEM 5 — Compression HTTP : mesurée, garder, documenter (ordre 6)

- **Constat mesuré aujourd'hui (F15)** : 1 vecteur = 12 919 B brut → 5 528 B gzip
  (**ratio 2,34×**) ; coût au lot 64 ≈ +2,5 % de latence (12,1 vs 11,8 s — dans le bruit de
  la journée). ⚠ Mes ratios lot 8/64 (15×/54×) sont un ARTEFACT de mon harnais (8/64 textes
  IDENTIQUES → vecteurs identiques → gzip sur-récompensé) : ne publier que le ratio 1
  vecteur (2,34×), ou re-mesurer avec des textes distincts. Rappel : bench.js (undici)
  négocie gzip par défaut → tous les chiffres publiés incluent déjà la compression, y
  compris son coût CPU.
- **Correctif proposé** : aucun changement (garder `enable-compression=true`) ; documenter
  ratio 2,3× + coût ~2,5 % au README ; si un jour le niveau gzip sature le CPU, tester
  `quarkus.http.compression.level` (à mesurer avant tout changement).
- **Coût** : nul + 1 ligne de doc.
- **Test** : `node docs/passe-jour-2026-12-08/data/agent-26-compress.mjs --enc identity|gzip
  --batch 1 --requests 10 --json` (déjà exécuté ; rejouer après tout changement).

### ITEM 6 — Keep-alive : mesuré, garder, documenter (ordre 7)

- **Constat mesuré aujourd'hui (F16)** : poolée (défauts undici/curl) : mean 301 ms/req ;
  connexion neuve à chaque requête (`Connection: close` + agent désactivé) : mean 362 ms
  (+20 %) → **~60 ms économisés par requête même en localhost** ; en déploiement distant le
  gain croît de RTT × (2-3) par requête non poolée. nginx amont : `keepalive 16` déjà en
  place (nginx.conf l.23).
- **Correctif proposé** : aucun (vérification + doc) ; mentionner dans le guide de
  déploiement que les clients doivent réutiliser leurs connexions (tous les SDK standards le
  font par défaut).
- **Coût** : nul.
- **Test** : `node docs/passe-jour-2026-12-08/data/agent-26-keepalive.mjs --mode ka|close
  --requests 40 --json` (déjà exécuté).

### ITEM 7 — Arbitrage équité/latence revisité + chiffres publiés (ordre 8 — doc, jour J)

- **Constat** : la file FIFO donne une queue délibérément plate (p99 ≈ max) : équité
  temporelle brute. Son coût collectif est mesuré : le padding au max du lot fait payer 7
  courts pour 1 long (F10, F11). Le bon arbitrage n'est pas « équité vs latence » mais
  « équité par classe de longueur ».
- **Décision proposée (à valider par le lead, chiffrée par les items 3-4)** :
  1. FIFO intra-classe conservé (queue plate = promesse tenue) ;
  2. buckets + aging (item 3) : les courts ne paient plus le padding des longs, les longs
     gardent un service borné ;
  3. toute extension de fenêtre plafonnée par un budget de latence EXPLICITE (item 4) ;
  4. publication honnête : « capacité open-loop mono-flux ≈ 5,3 t/s int8 ; plafond boucle
     fermée 7,2-9,3 t/s selon machine/date ; genou 9,5-10 req/s » remplace le « 9,3-9,4 »
     partout où il sert de promesse (README EN/ZH, FAQ, EXIGENCES §2) — et le texte de
     bench.js fait **29 tokens réels** (F20), pas 28.
- **Coût** : doc + décision.
- **Test** : relire les chiffres publiés contre F1-F20.

---

## 5. Segmentation : la preuve expérimentale du jour (mécanisme + chiffres)

Code vérifié (`DynamicBatchingEngine.runLoop`) : l'ouvrier vide la file dès qu'il démarre
un lot (drainage immédiat) ; la fenêtre 2 ms ne s'applique qu'aux arrivées pendant ce
drainage. Conséquence mesurée (13:06-13:09, 4 paires par mode) :

| Mode d'envoi (7 courts + 1 long) | fusions | courts p50 | long p50 | mur p50 |
|---|---|---|---|---|
| solo7 (réf.) / solo1 (réf.) | — | 1 488 ms | 4 400 ms | — |
| **simultané** | **3/4** | **25 376 ms (×17)** | 25 372 ms | **25,4 s (×4,3)** |
| offset 5 ms | 1/4 | 3 338 ms | 9 743 ms | 9,7 s (une paire à 24,3 s) |
| offset 100 ms | 0/4 | 2 144 ms | 5 884 ms | **5,9 s (stable)** |

Lecture : même « simultané », la gigue du client fait rater la fusion 1 fois sur 4 (paire 1 :
1,27 s + 4,95 s) — le client ne contrôle donc NI la fusion NI la séparation. Espacer de
100 ms marche mais double la complexité client et casse la sémantique « un appel = un lot ».
Seul le serveur peut garantir la séparation par classe de longueur → item 3. L'équité :
buckets + aging ne créent pas de famine ; ils créent deux classes de service (courts
rapides / longs lents) — c'est le but produit « segmenter les longs », à documenter.

---

## 6. Anomalies constatées au passage (documentées, NON corrigées — règle)

1. **Troncature silencieuse à 512 t** (F18) : un client qui envoie 16 384 chars reçoit un
   vecteur de 512 t sans aucun signal (LOG.debug). Interaction directe avec la segmentation
   : « segmenter » doit être visible (`usage.truncated` ou WARN).
2. **Texte bench.js = 29 tokens réels** (F20, révision épinglée) — les libellés « ~28
   tokens » de l'outillage sont désormais faux (la nuit mesurait 37 : le tokenizer a changé
   avec l'épinglage de révision). Corriger les libellés ou re-calibrer.
3. **bench-mixte.mjs (nuit) n'exporte pas `usage.prompt_tokens`** (agent-14 §8.7) — la
   contre-validation de l'item 3 doit l'ajouter.
4. **Micro-lots induits par le drift de l'émetteur** : aujourd'hui maxDrift 44-775 ms sur
   une machine partagée (seuil de propreté 50 ms) — un run open-loop dont maxDrift > 50 ms
   ne se publie pas sans réserve. Leçon renforcée pour les prochaines campagnes : machine
   dédiée ou passes intercalées.
5. **Artefact de mon harnais compress** : textes identiques → ratios 15×/54× sur-récompensés
   (le ratio honnête = 2,34×, lot 1). Ne pas réutiliser le harnais avec `batch > 1` sans
   textes distincts.
6. **`session.run` sans élagage des sorties** : CORRIGÉ la nuit (commit 8b9efd0) — pour
   mémoire, pas à refaire.

---

## 7. Ordre final exécutable (pour le lead)

| # | Item | Effort | Avant jour J (14/12) ? | Dépend de | Preuve attendue |
|---|---|---|---|---|---|
| 0 | Profilage du solo (tokenisation/run/HTTP) | 1-2 h | idéalement | — | S(1) décomposé ± 10 % |
| 1 | Retry-After dynamique + sous-codes + nginx | petit | **OUI** | — | drain A/B (N=800) + tests |
| 2 | Warmup étendu (lot + 512 t) | petit | **OUI** | — | A4-like ≤ 500 ms ×3 |
| 3 | Segmentation : max-batch-tokens + buckets + aging | moyen-gros | non | 0-1 | bench-mixte ×3 avant/après |
| 4 | Fenêtre : défaut 2 ms conservé + window-max-ms optionnelle | petit-moyen | non | 0 | gap 3/10/30 ms, machine calme |
| 5 | Compression : documenter ratio 2,3× + coût ~2,5 % | nul | **OUI** (doc) | — | harnais compress (déjà fait) |
| 6 | Keep-alive : documenter ~60 ms/req économisés | nul | **OUI** (doc) | — | harnais keepalive (déjà fait) |
| 7 | Re-arbitrage équité + chiffres README honnêtes (29 tokens inclus) | doc | **OUI** | 1-6 | README EN/ZH + EXIGENCES |
| 8 | (option) intra-op threads configurable (4/6/7) | petit | non | 0 | A/B 3 reps, débit + p99 |

Rappels de protocole : 3 répétitions par scénario (CV 70 % sous le genou — un run unique est
une anecdote) ; warmup 50 pour tout p99 publié ; machine + commande + JSON brut par chiffre ;
campagne auto-contenue dans UN appel pwsh (verrou + serveur + mesures + kill de SON pid +
libération), jamais de kill-all-java (règle du lead, 2026-12-08).

---

## 8. Incidents du jour (datés, pour mémoire)

1. **Collision de verrou 12:57:35 (serveur d'agent-24 tué)** : un processus java d'un autre
   agent est mort à 12:57:35 sans hs_err (= kill externe). Chronologie attestée par mes
   journaux : mon job n°1 a attendu le verrou de ~12:36 à 12:58:56 (boucle
   Test-Path/Sleep — aucune commande de kill possible avant acquisition), puis a échoué sur
   un piège pwsh (`java -version` écrit sur stderr → NativeCommandError sous
   `$ErrorActionPreference='Stop'`) AVANT toute mesure ; ses contrôles ont trouvé **0 java**
   (killed=0, journalisé) et le finally a relâché le verrou. Job n°2 : acquisition 12:59:59,
   stale-check = 0 java. **Mes jobs n'ont tué aucun processus java aujourd'hui** ; le tueur
   reste non identifié (racine probable : kill-all d'un script tiers + l'arbre de processus
   tué par le sandbox en fin d'appel pwsh — découverte agent-28). Règle corrigée par le
   lead : ne tuer QUE son PID, campagne auto-contenue dans un seul appel.
2. **Contamination machine partagée (13:00-13:23)** : solo 231 → 869 ms selon le moment,
   drift d'émetteur 44-775 ms, boucle fermée 16c à 5,3 t/s (vs 7,2-7,7 la nuit). Tous les
   chiffres absolus du jour portent cette réserve (§0) ; les ratios et mécanismes sont
   robustes (A/B sur même serveur).
3. **Pas de 503 capturés aujourd'hui** (drain N=250 à 12 req/s : file non pleine) : le
   Retry-After « 5 » cité vient du code et des captures de nuit ; la vidange de référence
   reste 31-34 s (nuit, 3 passes).

---

## 9. Fichiers produits par cet agent

- `docs/passe-jour-2026-12-08/agent-26-perf-plan.md` — ce rapport.
- `docs/passe-jour-2026-12-08/data/agent-26-*.json` — 41 JSON bruts : courbe de service
  (1/8/16/32/64), boucle fermée 16c, keep-alive A/B, compression A/B (1/8/64),
  segmentation (solo7/solo1/merged/offset5/offset100), frontière de fenêtre (gap 1-50 ms),
  vidange à 12 req/s, balayage open-loop fenêtres 2/10/50 ms à 6 et 10 req/s, solo par
  fenêtre, contexte machine complet (`agent-26-contexte.json`) + journaux serveur
  (`camp-*.out.log` / `.err.log`).
- `docs/passe-jour-2026-12-08/data/agent-26-{svc,compress,keepalive,seg}.mjs` — harnais
  rejouables (ESM pur, validés par run réel).
