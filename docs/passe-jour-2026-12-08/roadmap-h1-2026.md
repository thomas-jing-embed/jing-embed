# Roadmap produits H1 2026 — ordonnée par levier (agent-31, axe fonctionnel-métier)

> **Agent :** agent-31 « roadmap-h1-2026 » (axe fonctionnel-métier). **Rédigé le :** 2026-12-08.
> **Règle respectée :** aucun fichier hors `docs/passe-jour-2026-12-08/` ; aucune ligne de code modifiée
> (les bugs et correctifs sont documentés, jamais appliqués par moi). Chaque fait porte sa date + sa
> source ; les coûts ci-dessous sont des **estimations d'effort, pas des mesures** — ils sont étiquetés
> comme tels et à recalibrer à la première itération réelle.
> **Données brutes :** `data/roadmap-h1-2026-bug2.json`, `data/roadmap-h1-2026-gpu-prix.json`,
> `data/roadmap-h1-2026-base-faits.json`.
> **Base lue (2026-12-08) :** README Roadmap honnête (l.337-360), EXIGENCES-PERFORMANCE v0.2,
> STRATEGIE §1-§7, PLAN-PRODUCTION v2, audit-nuit (perf-recherche-comparative, audit-flotte,
> agent-14, strategie-veille, design-nuit), code `src/main/java` (lecture directe), travaux frères du
> jour (agent-26 perf, agent-27 métriques, agent-30 acquisition).

---

## 0. Verdict exécutif — l'ordre réel par levier

L'ordre demandé (1 sparse/ColBERT → 2 hybride → 3 métriques/flotte → 4 GPU → 5 support → 6 UI) est
**le bon ordre de levier produit**, avec trois corrections franches issues de la réalité mesurée :

1. **« Reverser BUG-2 » est une formulation piégée.** L'élagage `Set.of(outputName)`
   (`OnnxEmbeddingEngine.java` l.335-340) a été appliqué le 2026-12-07 pour tuer un gaspillage
   **mesuré** : `colbert_vecs [64, 512, 1024] f32 = 128 MiB d'arène native par lot de 64`, calculés et
   jetés à chaque inférence (axe-memoire-analyse l.36). Un retour arrière global réintroduirait cette
   facture. La seule voie correcte = **flag par requête** (sorties à la demande), avec re-mesure
   mémoire avant/après comme critère de sortie. Le détail et le design sont au §2.
2. **Le chemin Chine par défaut n'a PAS les têtes sparse/ColBERT.** Mesuré le 2026-12-07 (agent-14
   §6.4) : l'export fp32 officiel `BAAI/bge-m3` (le seul sur ModelScope) expose uniquement
   `[token_embeddings, sentence_embedding]`. L'API sparse/ColBERT serait donc inopérante sur le chemin
   Chine par défaut tant qu'un export 3 têtes n'est pas hébergé sur ModelScope — c'est un prérequis de
   l'item 1, pas un détail (§2.4).
3. **L'ordre calendaire n'est pas l'ordre d'effort.** L'item 3 (métriques + flotte) a déjà sa
   spécification complète (agent-27, ce jour) et un protocole D2 E1-E8 (audit-flotte) : c'est le moins
   cher à démarrer et il débloque l'observabilité des paliers. L'item 4 (GPU) est le seul levier d'un
   ordre de grandeur sur le plafond CPU (~9 t/s ne se franchit par AUCUN réglage — agent-26 verdict 5),
   mais il coûte de l'argent et se décide sur mesure, après stabilisation du lancement. L'item 1 reste
   prioritaire en **valeur stratégique** : c'est lui qui rend la douve « hybride » (STRATEGIE §2.3)
   constructible, donc lui d'abord, même s'il est le plus gros morceau de code.

**Ordre recommandé pour H1 2026** (jalons-objectifs, jamais des engagements — règle README
« Nothing below has a promised date ») :

| # | Item | Valeur | Effort estimé | Jalon-objectif |
|---|---|---|---|---|
| 0 | Lancement Chine v0.2 + 2 semaines de réponses (hors périmètre de ce rapport — agent-30) | fondation | — | 2026-12-14 |
| 1 | API sparse/ColBERT à la demande (v0.3) | douve n°1 | 6-9 j-h agent + re-mesures | fin janvier 2026 |
| 2 | Recette hybride RRF + rerank ColBERT (v0.4) | « le plat » : démo + pivot mcpproxy | 4-7 j-h agent | février 2026 |
| 3 | Métriques + flotte D2 (v0.5) | observabilité des paliers, santé honnête | 4-6 j-h agent (spec déjà écrite) | mars 2026 |
| 4 | Campagne GPU à l'heure (1 journée louée) | seul levier ×10+ sur le plafond | 1 j-h + 10-40 € | février 2026 (fenêtre indépendante) |
| 5 | Politique support/entreprise écrite | option réelle, zéro revenu attendu | 0,5-1 j-h | mars 2026 |
| 6 | Décision mini-UI documentée : NON | évite une surface inutile | 0,5 j-h | 2026-03-31 (bilan trimestre) |

---

## 1. Base de faits mesurés (tout est daté + machine + commande)

Machine consignée : AMD Ryzen 5 7520U (4 cœurs physiques / 8 logiques, Zen 2, AVX2 sans AVX-512),
16 Go RAM, JDK 25.0.3 Temurin, Windows 11. Serveur : `java --% -Xms256m -Xmx1g
-XX:MaxDirectMemorySize=512m -XX:MaxMetaspaceSize=256m -XX:+ExitOnOutOfMemoryError
-Djava.awt.headless=true -Djingembed.model.dir=…\.models -jar target\quarkus-app\quarkus-run.jar`
(port 8848). Bench : `node scripts/bench.js` (v2 : `--open-loop --rate --warmup --requests --json`).

| # | Fait mesuré | Valeur | Source (date) |
|---|---|---|---|
| F1 | Plafond boucle fermée int8 | 9,3-9,4 textes/s (7,2-8,5 selon passe/thermique) | README, 2026-11-30 / agent-14, 2026-12-07 |
| F2 | Capacité open-loop mono-flux | ≈ 5,3 t/s int8 (4,4 fp32) ; genou 9,5-10 req/s ; ≥ 12 req/s → 281-315 rejets 503 stables | agent-14, 2026-12-07 |
| F3 | Longueur | p50 ≈ 13 + 4,6·n ms (27t→134 ms ; 512t→2,4 s) ; 1×512t dans lot de 8 → lot ×13,6 | agent-14, 2026-12-07 |
| F4 | Mémoire | idle 1,12-1,18 Go ; pire cas 64×16k conc 64 = 4,43 Go commit (62/64 rejetées 503) → borne queue-char-limit 2^25 en place | axe-memoire, 2026-12-07 |
| F5 | fp32 | ×1,5-1,65 plus lent ; sortie dense choisie = `token_embeddings` (bug documenté, §2.4) | agent-14 §6.4, 2026-12-07 |
| F6 | Élagage BUG-2 | `Set.of(output)` économise ~128 MiB d'arène/lot (colbert [64,512,1024] f32) | axe-memoire-analyse, 2026-12-07 |
| F7 | Tests | 48/48 verts ; 19 fichiers main (1 680 lignes), 8 fichiers test (49 @Test) | journal + comptage pwsh, 2026-12-08 |
| F8 | Créneau marché | « 3 sorties + MCP natif + auth, un binaire » vide au 2026-12-08 (CrispEmbed = 3 sorties SANS MCP ni auth) | marche-premiere-place.md, 2026-12-08 |
| F9 | mcpproxy-go | 445★ ; demande hybride #31 fermée not_planned (2026-11-24) ; 0 backend embeddings livré | agent-30, 2026-12-08 |

**Contrainte de calendrier** : Thomas consacre 30-60 min/jour au projet (mémoire utilisateur
2026-11-30). Les coûts ci-dessous sont exprimés en **jours-homme d'implémentation agent** ; le
calendrier réel dépend du temps de revue/décision de Thomas. Toute estimation de coût non encore
observée est signalée « estimation à recalibrer ».

---

## 2. ITEM 1 — API sparse/ColBERT à la demande (v0.3) — douve n°1

### 2.1 La réalité mesurée (ce qui conditionne le design)

- bge-m3 ONNX exporte 3 têtes : `dense_vecs`, `sparse_vecs`, `colbert_vecs`. Le code les **voit** au
  démarrage (`OnnxEmbeddingEngine.java` l.191) mais l'élagage `Set.of(outputName)` (l.335-340) ne
  calcule **que** la dense. Aucune route REST ni outil MCP n'expose sparse/ColBERT (vérifié code +
  README Roadmap l.342-349, 2026-12-08).
- L'élagage est un **correctif P0 mémoire mesuré**, pas une erreur : le calculer à chaque lot
  coûtait 128 MiB d'arène native par lot de 64 (F6). Le retour doit donc être **sélectif**.
- Le batching dynamique fusionne les requêtes concurrentes en un seul run (fenêtre 2 ms, un worker).
  Des requêtes aux jeux de sorties différents ne peuvent pas partager un run élagué : il faut **grouper
  par jeu de sorties** (files par combinaison) ou faire payer l'union à tout le lot. Grouper préserve
  le gain mémoire du cas dense-only (le cas par défaut, le seul mesuré) — recommandé.

### 2.2 Design proposé (à valider par le lead, jamais appliqué par moi)

**REST (`POST /v1/embeddings`)** — champ optionnel rétro-compatible :

```json
{ "input": ["texte…"], "outputs": ["dense", "sparse", "colbert"] }
```

- défaut `["dense"]` → réponse strictement identique à aujourd'hui (compatibilité OpenAI préservée) ;
- `outputs: ["sparse"]` ajoute `"sparse": {"indices": [...], "values": [...]}` par entrée (format
  dict token_id → poids, le standard Qdrant/lanceDB) ;
- `outputs: ["colbert"]` ajoute `"colbert": [[...], ...]` (seq × 128, normalisé par token) ;
- une sortie demandée mais absente du modèle (cas fp32 officiel, §2.4) → **400 explicite avec le nom
  des sorties disponibles**, jamais un repli silencieux (règle du projet).

**MCP** — deux nouveaux outils `embed_sparse` et `embed_colbert` (mêmes garde-fous max-chars/token que
`embed`), la description mentionnant le modèle requis (export 3 têtes).

**Conversion sparse** (à implémenter) : `sparse_vecs [batch, token, weight]` → agrégation des poids
relu par `token_id` hors tokens spéciaux (recette FlagEmbedding ; forme exacte à confirmer par
l'étape d'introspection — les formats candidats sont consignés dans `roadmap-h1-2026-bug2.json`).

### 2.3 Valeur

- C'est la condition de la douve hybride (STRATEGIE §2.3) : TEI (dense seul, issue #141 ouverte),
  Ollama (dense seul, #6230 sans mouvement), Xinference (MCP refusé) ne peuvent pas livrer « 3 sorties
  servies + MCP » ; CrispEmbed sert les 3 sorties mais sans MCP ni auth. **Servir les 3 sorties sur
  REST + MCP authentifié restaure un delta unique au 2026-12-08** (F8).
- Rend le pitch « hybride » véridique dans l'issue mcpproxy-go (aujourd'hui le texte doit préciser
  « dense only » — agent-30 correction a).

### 2.4 Les deux prérequis que la réalité impose (sinon l'item ment)

1. **Corriger le choix de sortie dense fp32** (`token_embeddings` au lieu de `sentence_embedding`,
   mesuré 2026-12-07, agent-14 §6.4) avant toute affirmation de qualité fp32 — le flag `outputs`
   expose ce bug au grand jour.
2. **Héberger un export 3 têtes accessible en Chine.** Le modèle int8 (HF-only) a les 3 têtes ; le
   fp32 ModelScope ne les a pas (agent-14 §6.4). Options à trancher : (a) publier l'export int8 3 têtes
   sur ModelScope (le script `export_onnx_int8.py` existe déjà dans `data/scripts/`, mais compte +
   upload + épinglage SHA = friction non vérifiée) ; (b) accepter et documenter « sparse/ColBERT = hors
   Chine pour l'instant » — honnête mais affaiblit le pitch Chine-first. Décision à mettre au backlog
   du lead AVANT de promettre quoi que ce soit.

### 2.5 Coût estimé (j-h agent, estimation à recalibrer)

| Morceau | Effort |
|---|---|
| Introspection des sorties réelles des 2 exports (formes, noms, dtypes) | 0,5 j |
| Moteur : sélection des sorties + groupement par jeu de sorties dans le worker | 2-3 j |
| Conversion sparse (agrégat par token_id) + ColBERT (normalisation) | 1 j |
| REST (schéma + validation + 400 explicites) + outils MCP | 1-1,5 j |
| Tests unit/intégration + e2e hash/onnx | 1,5-2 j |
| Re-mesures (mémoire dense-only inchangée ; surcoût sparse/colbert ; latence) + docs EN/ZH + OpenAPI | 1-2 j |
| **Total** | **≈ 6-9 j-h agent** + revue Thomas |

### 2.6 Jalon et critère de sortie mesurable

- **Jalon-objectif : v0.3 « multi-sorties », fin janvier 2026** (après les 2 semaines de réponses du
  lancement ; ajustable à la charge réelle).
- **Critères de sortie (tous mesurables, datés, machine consignée) :**
  1. Tests verts (48/48 → N≥60), dont : défaut `["dense"]` byte-identique à v0.2 ; `outputs` inconnu →
     400 ; sortie absente du modèle → 400 nommant les sorties disponibles.
  2. Mémoire re-mesurée : bench dense-only inchangé à ±3 % vs baseline v0.2 (l'élagage par défaut est
     préservé) ; pic de commit pour `dense+sparse+colbert` à lot 64 publié avec la commande exacte.
  3. Latence : surcoût sparse et colbert mesuré (p50 solo, 3 reps — règle des 3 répétitions, agent-14
     §8.2) et publié au README.
  4. Qualité : vecteurs sparse/ColBERT comparés à la référence fp32 du même export sur les bancs
     `scripts/eval` (parité consignée comme pour le dense).
  5. README EN/ZH + FAQ mis à jour ; le chemin Chine (2.4) est tranché et documenté tel quel.

---

## 3. ITEM 2 — Recette hybride RRF + rerank ColBERT (v0.4) — « le plat »

### 3.1 Réalité mesurée

- STRATEGIE §2.3 : les 3 sorties sont des ingrédients ; le plat = fusion RRF (dense + sparse) avec
  rerank ColBERT — c'est ce que TEI/Ollama ne peuvent pas faire sans refonte et ce que mcpproxy-go
  cherche (roadmap hybrid RRF k=60, demande #31 fermée not_planned le 2026-11-24 faute de modèle local
  léger — exactement notre proposition de valeur).
- Nous n'avons **aucun banc de retrieval** (les bancs v1-v9 mesurent la similarité de paires, pas la
  recherche) : l'item 2 doit commencer par fabriquer un mini-banc jugé ZH (documents + requêtes +
  jugements de pertinence), faute de quoi « l'hybride bat le dense » serait une affirmation sans
  mesure — interdit par la règle du projet.

### 3.2 Livrables

1. **`docs/recette-hybride.md`** : recette de référence end-to-end — indexer un corpus (dense +
   sparse via Jing-Embed), requêter, fusion RRF (k=60, la convention mcpproxy), rerank ColBERT MaxSim
   du top-K, avec les formules et un exemple calculé à la main.
2. **Utilitaire zéro dépendance** (`scripts/hybrid-demo.mjs`, Node pur ESM, même discipline que
   bench.js v2) : un fichier, sans pip, qui appelle le binaire (REST) et déroule la recette sur un
   corpus de démonstration.
3. **Mini-banc de retrieval ZH** (`scripts/eval/retrieval-zh.json`) : ~20-30 requêtes × documents
   jugés (à faire valider par Thomas, seul juge des paires — même méthode que les bancs v1-v9).
4. **Démo publique** : RAG sur documents chinois (support de l'article OSCHINA et de la démo B站).

### 3.3 Valeur

- Premier (et seul) acteur à livrer une recette hybride clé en main **sans Python** au 2026-12-08 :
  TEI = dense seul, Ollama = dense seul, CrispEmbed = 3 sorties mais aucune recette, mcpproxy = BM25
  pur (F8, F9). C'est la douve « plat fini » que STRATEGIE désigne comme prochain livrable stratégique.
- Matériau de démonstration mesuré pour le lancement Chinois (les chiffres hybrid-vs-dense datés sont
  l'argument n°1 d'OSCHINA).

### 3.4 Coût estimé (estimation à recalibrer)

| Morceau | Effort |
|---|---|
| Mini-banc retrieval ZH (documents, requêtes, jugements) + validation Thomas | 1,5-2 j |
| Recette + utilitaire `hybrid-demo.mjs` | 2-3 j |
| Mesures (dense seul vs RRF vs RRF+ColBERT, nDCG@k/rappel@k, 3 reps, JSON bruts) | 1 j |
| Docs EN/ZH + démo | 1 j |
| **Total** | **≈ 4-7 j-h agent** |

### 3.5 Jalon et critère de sortie mesurable

- **Jalon-objectif : v0.4 « brique hybride », février 2026** (dépend de l'item 1).
- **Critères de sortie :**
  1. La recette se reproduit en une commande sur le corpus figé (corpus + seed + SHA consignés).
  2. Mesuré sur la machine consignée : **RRF ≥ dense seul** en nDCG@10 et rappel@10 sur le mini-banc
     (si ce n'est PAS le cas : publier le résultat négatif quand même — jamais de cherry-picking) ;
     effet du rerank ColBERT chiffré (gain ou nullité, daté).
  3. Zéro nouvelle dépendance serveur : la recette n'utilise que le binaire + le script (règle
     « un binaire, zéro Python »).
  4. README EN/ZH mis à jour avec les chiffres datés + la démo référencée.

---

## 4. ITEM 3 — Métriques + flotte D2 (v0.5) — observabilité et santé honnête

### 4.1 Réalité mesurée (et ce que les frères ont déjà produit)

- Aujourd'hui : **zéro métrique** (pas de Micrometer dans le pom, vérifié l.58-100, 2026-12-08),
  `/v1/healthz` renvoie la chaîne littérale `"ok"` sans sonder le worker ni la file
  (`EmbeddingsResource.java` l.106-111) — un worker coincé laisse un serveur 503-en-boucle déclaré
  « ok » (audit-flotte §3.1).
- Les déclencheurs de paliers de STRATEGIE §6 (saturation CPU, profondeur de file, 503 serveur vs
  503 rate-limit) sont **inobservables** aujourd'hui (audit-flotte §4.1) : c'est exactement ce que
  l'avocat production a noté.
- **Le travail de conception est déjà fait** : la spec agent-27 (ce jour) fixe tout — dépendances
  (micrometer 1.17.1 du BOM, ~2-3 Mo), trois portes de santé (`/v1/healthz` enrichie JSON,
  `/q/health/live`, `/q/health/ready`), jauges branchées sur `DynamicBatchingEngine`, RSS Windows via
  `Get-Process`/60 s (typeperf écarté : noms localisés, mesuré fr-FR), `/q/metrics` derrière le même
  Bearer (`@RouteFilter(900)`), porte de validation « écart < 3 % bench avant/après ». Le protocole
  D2 E1-E8 (audit-flotte §5) couvre la flotte : `nginx.fleet.conf` (`least_conn`, jamais
  `hash $http_mcp_session_id` — antipattern démontré), CI `nginx-fleet-e2e` T1-T7, linéarité même
  machine (E3), linéarité horizontale sur 2 machines (E4 — la seule mesure qui valide « N × 9,3 »),
  bascule douce + vrais clients mcpproxy (E6), re-dimensionnement **au SLO** (E7 : proposition p99
  ≤ 1 s interactif — l'audit montre que le calcul « 30 instances / 1 M » sans SLO garantit « tout
  passe », pas « ça répond »).

### 4.2 Valeur

- Rend observables les déclencheurs de paliers → les décisions STRATEGIE §6 cessent d'être aveugles.
- Santé honnête = prérequis de TOUTE vitrine (une vitrine dont la healthz ment est une faille
  publique).
- E7 remplace le dimensionnement optimiste par une capacité **au SLO mesuré** — c'est la correction la
  plus rentable du calcul « 30 instances » (l'audit-flotte §6.2 estimait 2-4× d'instances pour un
  p99 ≤ 1 s ; E3a l'a tranché ce jour : C_SLO(p99 ≤ 1 s) = 2 req/s → ×4,3, ~130 instances — agent-28 §3).

### 4.3 Coût estimé (estimation à recalibrer — la spec existe, c'est de l'implémentation)

| Morceau | Effort |
|---|---|
| Instrumentation spec agent-27 (D1-D6) + tests (T1-T9 de la spec) | 2-3 j |
| `nginx.fleet.conf` (E1) + job CI `nginx-fleet-e2e` (E2, T1-T7) | 1-2 j |
| Campagne E3 (nuit, verrou) + E5 (chaos worker) | 1 nuit agent + 0,5 j |
| E4 (2 machines/VPS loués à l'heure) | 0,5 j + 5-15 € |
| E6 (bascule douce + mcpproxy-go réel) + E7 (SLO, re-dimensionnement) + docs | 1-2 j |
| **Total** | **≈ 4-6 j-h agent + ~5-15 € de VPS** |

### 4.4 Jalon et critère de sortie mesurable

- **Jalon-objectif : v0.5 « flotte D2 », mars 2026** (peut démarrer en parallèle dès janvier).
- **Critères de sortie :**
  1. `/q/metrics` exposé (Bearer), `/v1/healthz` enrichie : un test de chaos (worker bloqué) la fait
     passer à 503 `degraded` — démontré en CI.
  2. Bench solo avant/après instrumentation : **écart < 3 %** sur débit ET p99 (porte agent-27 D8).
  3. E2 vert en CI (7 tests, dont T4 qui prouve l'antipattern du hash) ; E3/E4 publiés en JSON datés :
     la linéarité « N machines » est soit mesurée, soit explicitement réfutée — jamais supposée.
  4. E7 publié : capacité par instance **au SLO** (p99 ≤ 1 s proposé), comparée au « 30 instances »
     historique, README et STRATEGIE mis à jour.

---

## 5. ITEM 4 — Campagne GPU à l'heure (1 journée louée) — le seul levier d'ordre de grandeur

### 5.1 Réalité mesurée

- Le plafond CPU ~9 t/s ne se franchit par aucun réglage (agent-26 verdict 5, 2026-12-08) : le seul
  levier ×10+ est le GPU. Le profil `-P gpu` (onnxruntime_gpu 1.32.0) existe avec fail-fast, mais
  **aucune mesure GPU n'existe** — aucune vitesse ni qualité ne peut être affirmée (README FAQ l.392-393).
- DirectML est une impasse en binding Java (aucun artefact ORT 1.32.0, vérifié 2026-12-06) → le poste
  AMD reste CPU ; **CUDA uniquement**, sur machine NVIDIA louée.
- Risque consigné R1 (PLAN-PRODUCTION §6) : CUDA peut être **plus lent** que CPU sur bge-m3 int8
  (transferts H2D/D2H) — l'issue reste ouverte tant que la mesure n'existe pas. Uniquement des
  repères publics GPU : TEI sur H100 ≈ 470 phrases/s (64 tokens, source secondaire non datée, réserve
  maximale) — rien sur bge-m3 int8 CUDA.

### 5.2 Protocole (hérité de PLAN-PRODUCTION §2.1, complété)

Sur la MÊME machine louée (comparaison honnête, jamais machine-à-machine) :
1. `scripts/bench.js` **CPU vs CUDA** (débit, p50/p95/p99, RSS/VRAM) sur int8 ET fp32, 3 reps,
   warmup 50 — mêmes commandes que le référentiel local ;
2. banc `scripts/eval` : parité qualité CPU-vs-CUDA (TF32 actif par défaut depuis ORT 1.18 — compter
   les bascules de verdict, seuil ±0,02 comme la nuit) ;
3. re-réglage batching/threads/sémaphore **mesuré** (les réglages CPU sont hérités, pas des vérités) ;
4. lecture des release notes ORT 1.32.0 : confirmer « CC ≥ 7.5 / pilote ≥ R580 » et le statut cuDNN
   (dlopen — requis ou non pour bge-m3, à mesurer) avant toute publication.

### 5.3 Coût (prix datés, à re-chiffrer à la commande — les places de marché bougent à l'heure)

| Poste | Valeur datée |
|---|---|
| RunPod RTX 4090 Secure Cloud | $0,89/h (page produit, maj 2026-08-27) ; Community $0,34/h (page GPU, consultée 2026-12-08) |
| Vast.ai RTX 4090 | médiane ~$0,33/h (page pricing, consultée 2026-12-08) |
| RTX 3090 24 Go | RunPod médiane $0,49/h, plancher $0,18/h (gpueconomy, déc 2026) |
| Budget campagne (4-8 h GPU + 1-2 h CPU même machine) | **≈ 10-40 € total** (estimation, à re-chiffrer à la commande) |
| Location mensuelle (uniquement APRÈS chiffres) | Hetzner GEX45 (RTX PRO 4000 24 Go) 214 € HT/mois + 209 € HT d'installation, ~2 500 € HT an 1 (relevé 09/2026) |

### 5.4 Valeur

- Seul chemin vers « plusieurs centaines de textes/s » (EXIGENCES-PERFORMANCE §4) et vers un chiffre
  GPU **mesuré et daté** — la revendication « GPU » devient un fait au lieu d'une promesse.
- Décide la location mensuelle sur chiffres, pas sur envie (doctrine STRATEGIE §6 palier 2).

### 5.5 Jalon et critère de sortie mesurable

- **Jalon-objectif : campagne d'1 journée, février 2026** (fenêtre indépendante des items 1-2 ; à
  déclencher quand une journée calme se présente).
- **Critères de sortie :**
  1. JSON bruts CPU-vs-CUDA même machine louée (machine décrite, commandes exactes, 3 reps).
  2. Speed-up publié (ou son absence — R1) + parité qualité (bascules de verdict comptées).
  3. Décision documentée : Go/No-Go location mensuelle, avec les chiffres à l'appui.
  4. README mis à jour : chiffres GPU datés OU « non encore mesuré » conservé si la campagne échoue
     (jamais de chiffre inventé).

---

## 6. ITEM 5 — Options support/entreprise : une POLITIQUE, pas un produit

### 6.1 Réalité mesurée et franche

- Règle d'or STRATEGIE §7 (2026-12-07) : **zéro revenu prévu** — actif de réputation ; options
  support/entreprise à re-décider **uniquement sur signaux réels**.
- Signaux réels au 2026-12-08 : **0★, 0 téléchargement, 0 issue** (marche-premiere-place.md). Aucun
  utilisateur n'a jamais demandé de support. Construire une offre aujourd'hui serait de la
  sur-ingénierie commerciale — exactement ce que la stratégie interdit.
- Honnêteté de marché : personne ne facture un serveur d'embeddings OSS (Ollama/TEI/CrispEmbed/Xinference
  = gratuits) ; l'offre réaliste si des signaux arrivent = **abonnement support entreprise** (SLA de
  réponse, canaux privés), ancrage plausible 500-3 000 €/an — chiffre d'ordre de grandeur à ne PAS
  publier sans signal.

### 6.2 Ce qu'on écrit (livrable unique)

`docs/support-entreprise.md` : les options **pré-écrites mais non activées**, chacune avec son seuil de
déclenchement mesuré et ses garde-fous :

- **Seuils de déclenchement (signaux réels, datés, cumulables)** : ≥ 3 demandes indépendantes d'une
  même fonctionnalité « entreprise » ; OU ≥ 1 demande écrite avec budget ; OU ≥ 10 000 téléchargements
  cumulés (à mesurer via GitHub API/ModelScope, jamais par star-farming).
- **Garde-fous** : jamais de paywall sur le cœur Apache-2.0 (tout ce qui est mergé reste libre —
  impossibilité d'une licence duale rétroactive) ; jamais de télémétrie ; jamais de « bugfix payant » ;
  jamais de SLA sur la version gratuite ; le jour J d'une offre éventuelle = re-décision documentée,
  pas une activation silencieuse.

### 6.3 Valeur / coût / jalon / critère

- **Valeur** : protège l'actif de réputation (« pas de facture » reste une posture produit) et évite
  la distraction commerciale — la valeur est l'OPTION, pas le revenu.
- **Coût** : 0,5-1 j-h agent (rédaction + validation Thomas).
- **Jalon-objectif** : mars 2026.
- **Critère de sortie mesurable** : le fichier existe, daté, avec les seuils chiffrés ; si aucun seuil
  n'est atteint au 2026-06-30 → la décision « pas d'offre » est consignée comme telle (c'est une sortie
  valide, pas un échec).

---

## 7. ITEM 6 — Mini-UI : NON en H1, décision documentée

### 7.1 Argumentaire (franc, contre la mode)

1. **Aucune demande mesurée.** Zéro utilisateur, zéro signal. Construire une UI aujourd'hui = résoudre
   un problème que personne n'a encore eu.
2. **Les clients MCP SONT l'UI.** Le parcours réel (Cline, mcpproxy, tout client MCP) se fait par
   `/mcp` ; une UI web ajouterait une surface (CORS déjà fermée par liste, auth, XSS, maintenance) sans
   raccourcir ce parcours d'un mètre.
3. **Le marché valide l'absence d'UI.** Ollama n'en a pas (Open WebUI est communautaire), TEI non,
   CrispEmbed non ; seul Xinference (plateforme Python lourde) en embarque une — ce n'est pas notre
   segment, c'est précisément ce que le pitch « un binaire, zéro Docker » fuit.
4. **Ce qui remplace utilement l'UI en H1** : OpenAPI sur `/v1` (généré, zéro entretien), un
   cookbook curl EN/ZH, et l'inspector MCP officiel — trois artefacts qui servent tous les clients,
   pas seulement un navigateur.

### 7.2 Gate de re-décision (pour ne pas enterrer l'idée par dogme)

- ≥ 3 demandes utilisateurs datées (issues/WeChat) OU 1 signal du Mom Test (les 10 questions agent-30
  incluent la découverte d'outils) → réouvrir le dossier.
- Si construit un jour : version minimale = une page statique (état santé + curl + logs), **pas** une
  SPA — coût de référence 3-8 j-h, à re-mesurer le moment venu.

### 7.3 Valeur / coût / jalon / critère

- **Valeur** : préserve le focus sur la douve réelle ; la non-décision est une décision documentée.
- **Coût** : 0,5 j-h (cet argumentaire, daté).
- **Jalon-objectif** : 2026-03-31 (bilan du premier trimestre de lancement).
- **Critère de sortie mesurable** : la décision « NON + gate » est écrite dans le README Roadmap
  (remplaçant le « Later » actuel) et re-contrôlée au bilan trimestriel avec les signaux datés.

---

## 8. Séquencement H1 2026 (jalons-objectifs, jamais des engagements)

```
2026-12-14 ─── LANÇEMENT Chine v0.2 (agent-30) — 2 semaines de réponses mandarin (toute l'énergie)
2026-12-22 ─── bilan lancement chiffré (DL, issues, WeChat) — recalibrage de CETTE roadmap
2026-01 ────── ITEM 1 : v0.3 sparse/ColBERT (6-9 j-h) — démarre aussi ITEM 3 (spec prête)
2026-02 ────── ITEM 2 : v0.4 recette hybride (dépend v0.3) · ITEM 4 : journée GPU louée (~10-40 €)
2026-03 ────── ITEM 3 : v0.5 métriques + flotte D2 (E1-E8) · ITEM 5 : politique support écrite
2026-03-31 ─── ITEM 6 : décision mini-UI documentée (bilan trimestre)
2026-06-30 ─── fin H1 : bilan signaux (DL, issues, WeChat, support) → recalibrage H2
```

Règle de re-priorisation : le lancement et les réponses utilisateur priment toujours sur les items
(STRATEGIE §4 : le canal passe avant la perfection) ; chaque item se déplace si les signaux réels le
demandent — c'est la raison pour laquelle aucun jalon n'est une date promise.

---

## 9. Risques transverses (acceptés, datés)

- **R1 — Le temps de Thomas est le vrai goulot.** 30-60 min/j (2026-11-30) : les 6 items totalisent
  ≈ 16-24 j-h d'agent, mais les revues, jugements du banc retrieval et décisions (hébergement
  ModelScope 3 têtes, offre support, Go/No-Go mensuel) sont à lui seul. Si la charge de lancement est
  forte, H1 tiendra peut-être seulement v0.3 + v0.4 — c'est un résultat correct, pas un échec.
- **R2 — La douve est copiable.** CrispEmbed (84★, ~2 releases/semaine) peut ajouter MCP en quelques
  semaines : la vitesse compte, d'où l'ordre 1-2 avant le reste. Veille datée à chaque release
  candidate (STRATEGIE §2.5).
- **R3 — Le chemin Chine sans têtes sparse** (§2.4) : si l'hébergement ModelScope 3 têtes est trop
  frictionnel, l'argument hybride devient « hors Chine » — à trancher AVANT toute promesse publique.
- **R4 — La campagne GPU peut répondre « CUDA plus lent »** (R1 PLAN-PRODUCTION) : le critère de
  sortie accepte ce résultat et l'exige publié — la doctrine « pas de repli silencieux » s'applique
  aussi aux mauvaises nouvelles.
- **R5 — Les estimations de coût de ce rapport ne sont pas des mesures** : la première itération de
  chaque item doit produire un ratio réel j-h/point, et recalibrer les suivants.

---

## 10. Données brutes et références

- `data/roadmap-h1-2026-bug2.json` — BUG-2 (lieu, mesure 128 MiB, têtes par export, formats candidats,
  contrainte de batching).
- `data/roadmap-h1-2026-gpu-prix.json` — prix GPU datés (RunPod/Vast.ai/Hetzner) + budget de campagne.
- `data/roadmap-h1-2026-base-faits.json` — échelle du code (19/8 fichiers, 1 680/679 lignes, 49 @Test),
  faits mesurés, travaux frères à ne pas dupliquer.
- Travaux frères à lire avec ce rapport : `agent-27-spec-metriques.md` (spec item 3),
  `agent-26-perf-plan.md` (leviers perf complémentaires), `marche-premiere-place.md` (créneau),
  `agent-30-acquisition.md` (textes du lancement).

*Rapport agent-31, 2026-12-08. Règle tenue : aucun fichier hors docs/passe-jour-2026-12-08/ ;
aucun code modifié ; tout chiffre daté + sourcé ; tout le reste est dit « à mesurer ».*
