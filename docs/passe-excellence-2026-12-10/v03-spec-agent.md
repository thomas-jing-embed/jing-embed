# Spec v0.3 hybride Jing-Embed — sparse + ColBERT + RRF + rerank (agent v03-spec)

> **Passe Excellence 2026-12-10, marche 2. Rédigé le 2026-12-10.**
> **Règle tenue** : lecture seule du repo, aucune écriture hors `docs/passe-excellence-2026-12-10/`,
> aucun code modifié — cette spec est le contrat que le lead implémente.
> **Base lue (2026-12-10)** : `OnnxEmbeddingEngine`, `DynamicBatchingEngine`, `EmbeddingsResource`,
> `EmbeddingsRequest/Response`, `EmbeddingMcpTools`, `ErrorMappers`, `Vectors`, `EmbeddingEngine`,
> `application.properties`, `pom.xml`, tests existants ; `CONCURRENTS-ET-PLAN.md` §5-6,
> `STRATEGIE.md` §2 (point 3), `EXIGENCES-PERFORMANCE.md`, `agent-26-perf-plan.md`,
> `agent-24-comparatif.md` §9.1, `roadmap-h1-2026.md` (item 1-2) + `data/roadmap-h1-2026-bug2.json`,
> `axe-memoire-analyse.md` §1.6, `banc-zh.md` + `docs/passe-perfection-2026-12-08/data/banc-zh.json`,
> `scripts/eval/eval.mjs` + `benchmark-v9.json`.
> **Règle des chiffres** : tout chiffre du projet est daté + sourcé ; tout calcul est montré ;
> tout fait externe porte sa source + date, sinon « à vérifier ».

---

## 1. Verdict exécutif (10 lignes)

1. **v0.3 livre** : les sorties sparse (poids lexicaux, vocabulaire 250 002) et ColBERT (vecteur par
   token) servies par `POST /v1/embeddings` via un paramètre `encoding_format` ; 3 outils MCP ;
   la recette de fusion RRF clé en main (`scripts/hybrid.mjs`) ; le rerank ColBERT MaxSim ; et un
   protocole de mesure qualité sur les 26 paires ZH jugées.
2. **Le moteur ne calcule PAS encore les 3 sorties** : l'élagage `Set.of(outputName)` (ajouté le
   2026-12-07, `OnnxEmbeddingEngine` l.351-356) ne calcule que le dense — les têtes sparse/colbert
   existent dans le graphe mais sont élaguées ; les exposer coûte ~128 MiB d'arène par lot de 64
   (mesuré 2026-12-07, axe-memoire-analyse §1.6).
3. **Correction de forme exigée par la mesure** : `colbert_vecs` = **[batch, seq, 1024]** dans cet
   export (64×512×1024 f32 = 128 MiB, mesuré), PAS 128 flottants/token (la dimension 128 est celle
   du papier ColBERT 2020, pas celle de bge-m3 — §2 et §8).
4. **v0.3 ne livre PAS** : index/stockage, `hybrid_search` MCP, pagination ColBERT, endpoint REST
   de rerank, hébergement ModelScope des 3 têtes (prérequis à trancher, §9), GPU.
5. **Positionnement honnête** : « premier à auto-héberger l'hybride M3 » serait FAUX (Vespa le fait
   depuis 2024) ; notre delta reste « un seul binaire, zéro Python, MCP natif, REST authentifié »
   (CONCURRENTS-ET-PLAN §5-6, 2026-12-10).
6. **Socle mesuré sur lequel v0.3 s'appuie** : int8 solo 174-179 ms (S1, 2026-12-09) ; RSS idle
   1,12-1,18 Go, stable 1,27 Go sous charge p99 ; qualité dense cos = 1,000000 vs export épinglé.
7. **Coût estimé (ordre de grandeur, source = estimations roadmap 2026-12-08, à recalibrer)** :
   ~6-9 j-h agent pour l'API multi-sorties + ~4-7 j-h pour la recette RRF/rerank + banc →
   **≈ 10-16 j-h agent au total**, plus la revue Thomas (30-60 min/j).
8. **Le risque n°1 n'est pas le code, c'est la mémoire** : un lot 64 × 512 tokens tout-ColBERT =
   128 MiB d'arène + ~370 Mo de JSON — v0.3 l'interdit par un plafond de lot dédié (§3.3, §8).
9. **La mesure qualité est un signal, pas une preuve** : 26 paires = petit banc ; critères chiffrés
   honnêtes au §7, résultat négatif publié s'il arrive (règle du projet).
10. **Jour J 2026-12-14 prime** : v0.3 se livre sans jamais retarder le lancement Chine (§8, ordre
    sparse → colbert → RRF → MCP → mesure).

---

## 2. Constat d'ingénierie — ce que le moteur produit exactement aujourd'hui

### 2.1 Ce que l'export ONNX int8 contient (faits du projet)

Modèle par défaut : `gpahal/bge-m3-onnx-int8` (HF-only, ~570 Mo, fichier `model_quantized.onnx`,
révision épinglée `2b34e84…`, SHA-256 épinglés — `application.properties`). C'est un export
FlagEmbedding : il expose les trois têtes **dans un seul graphe** (guide partie-07 §3/§6 ;
`data/roadmap-h1-2026-bug2.json`).

| Sortie | Shape attendue | Contenu | Statut de la preuve |
|---|---|---|---|
| `dense_vecs` | `[batch, 1024]` | déjà poolé CLS + normalisé L2 **dans le graphe** | **Utilisé par le code** (l.185-199, l.366-380) — c'est la sortie servie aujourd'hui |
| `sparse_vecs` | `[batch, vocab≈250 002, …]` | poids lexicaux par token (vocabulaire XLM-R = 250 002 entrées, guide partie-06 §3.3 ; `vocab:250002` dans le `/health` de CrispEmbed, agent-24 §4) | **Forme exacte non confirmée** : les candidats sont consignés dans `roadmap-h1-2026-bug2.json` (« sparse_vecs {0: batch, 1: token, 2: weight} » selon `export_onnx_int8.py`) — à confirmer par introspection (30 min, `session.getOutputInfo()`) |
| `colbert_vecs` | `[batch, seq, **1024**]` | un vecteur par token, normalisé dim=-1 (script d'export) | **Mesuré** : `colbert_vecs [64, 512, 1024] f32 = 128 MiB d'arène par lot de 64` (axe-memoire-analyse §1.6, 2026-12-07) |

**Correction explicite d'une hypothèse de la mission** : « colbert = 128 flottants/token » est la
dimension du **papier ColBERT** (Khattab & Zaharia, SIGIR 2020, arXiv:2004.12832 — projection
768→128 chez BERT-base). **bge-m3 ne compresse pas** : FlagEmbedding renvoie `colbert_vecs` en
`(seq_len, 1024)` (confirmé par le code FlagEmbedding et par le harnais tiers, source externe
2026-12-10 : <https://github.com/ogham-mcp/ogham-mcp/issues/13>), et notre export est mesuré à
1024 (2026-12-07). **Tous les calculs de mémoire/temps de cette spec utilisent 1024.** L'arithmétique
« 64×512×128×4 ≈ 16,8 Mo » de la mission vaut pour le papier, pas pour notre export :
64×512×1024×4 = **134 217 728 o = 128 MiB** (c'est exactement la mesure de 2026-12-07).

### 2.2 Ce que le moteur fait aujourd'hui (code vérifié en lecture, 2026-12-10)

1. `OnnxEmbeddingEngine.load()` **découvre dynamiquement** les noms d'entrées/sorties
   (l.180-199) : il cherche `dense_vecs`, puis `sentence_embedding`, puis `last_hidden_state` —
   et ne retient **qu'une seule** sortie dense (`this.outputName`). Les noms `sparse_vecs` /
   `colbert_vecs` sont mentionnés en commentaire mais **jamais lus**.
2. `doEmbedBatch()` appelle `session.run(Map.of(inputIds, mask), Set.of(outputName))`
   (l.351-356) : le `Set.of(outputName)` est un **élagage de graphe** — ORT ne matérialise QUE la
   sortie demandée. Sans lui, ORT calculait aussi sparse+colbert et les jetait (~128 MiB/lot de 64,
   mesuré 2026-12-07 ; correctif commit 8b9efd0, agent-26 §6.6).
3. La lecture du tenseur gère `[n, seq, dim]` (pooling CLS via `BatchMath.readClsRows`) ou
   `[n, dim]` (déjà poolé) et re-normalise L2 (no-op pour `dense_vecs`).
4. Conséquence : **aucune surface ne peut servir sparse/ColBERT aujourd'hui** — REST
   (`EmbeddingsResource` → `EmbeddingsResponse.Data(float[])`) et MCP (`embed`, `similarity`) ne
   connaissent que le dense. Constat identique fait par agent-24 §9.1 (2026-12-08) et roadmap-h1
   §2.1.

### 2.3 Ce qui manque pour exposer les 3 têtes (étapes, pas de code)

1. **Introspection** : confirmer noms/shapes/dtypes exacts de `sparse_vecs` et `colbert_vecs` sur
   le modèle réel (`session.getOutputNames()` + `getOutputInfo()` — la ligne de log existe déjà) ;
   consigner dans `data/v03-spec-*.json`. Rien ne s'affirme avant (règle roadmap §2.2).
2. **Moteur multi-têtes à la demande** : une méthode d'inférence qui accepte un jeu de sorties
   (`{dense}`, `{sparse}`, `{colbert}`, combinaisons) et ne matérialise que celles demandées —
   jamais un retour à l'élagage nul (mesuré 128 MiB gaspillés, interdit par roadmap §2.1).
3. **Conversion sparse** : tenseur brut → agrégation des poids ReLU par `token_id` hors tokens
   spéciaux (recette FlagEmbedding, roadmap §2.2) → liste triée par index croissant, plafonnée
   (§3.3). Forme exacte à confirmer à l'étape 1.
4. **Lecture ColBERT** : tenseur `[batch, seq, 1024]` → vecteurs des **tokens réels seulement**
   (masque d'attention, pas le padding), normalisés dim=-1 si le graphe ne le fait pas déjà.
5. **Batching dynamique** : le worker doit grouper les requêtes par jeu de sorties demandées
   (détail §3.5) — sinon un seul dense dans un lot colbert fait payer l'union à tout le lot.
6. **REST** : paramètre `encoding_format`, payloads (§3), erreurs (§3.6), plafonds (§3.3).
7. **MCP** : 3 outils (§4).
8. **Prérequis produit (pas du code)** : le chemin fp32 officiel `BAAI/bge-m3` (le seul sur
   ModelScope) **n'expose pas** les têtes sparse/colbert — mesuré 2026-12-07 (agent-14 §6.4 :
   `Sorties du modèle : [token_embeddings, sentence_embedding]`). Tant qu'un export 3 têtes n'est
   pas hébergé en Chine, « sparse/ColBERT hors Chine » doit être documenté tel quel (§9, question 1).

---

## 3. Design d'API REST

### 3.1 Choix : extension de `POST /v1/embeddings` par `encoding_format` (pas de routes dédiées)

```
POST /v1/embeddings
{ "input": "...", "encoding_format": "float" | "sparse" | "multivector" }
```

Valeurs : `float` (défaut — réponse **byte-compatible v0.2**, les clients OpenAI/Dify existants ne
voient rien), `sparse`, `multivector` (ColBERT). Le champ est ignoré-inconnu → il suit le schéma
`EmbeddingsRequest` existant (`@JsonIgnoreProperties(ignoreUnknown = true)` : un client v0.2 qui
enverrait déjà le champ ne casse pas).

**Pourquoi ce choix plutôt que les conventions des autres :**

| Convention | Ce qu'ils font | Pourquoi on ne copie pas |
|---|---|---|
| **TEI** (`/embed_sparse`, `/embed`, `/rerank`…) | une route par type de sortie — source : API TEI, <https://deepwiki.com/huggingface/text-embeddings-inference/3.1-http-and-grpc-endpoints> (consultée 2026-12-10) | TEI n'est pas OpenAI-compatible ; notre pitch = drop-in OpenAI (Dify/LangChain) : **un seul endpoint, un seul schéma**. Surtout : nos routes aboutissent toutes au **même worker de batching unique** — une route dédiée exigerait soit une file/worker séparés (duplique toute la backpressure mesurée), soit la même file (et alors la route distincte est purement cosmétique). |
| **Qdrant** | sparse = vecteurs nommés **stockés côté serveur** (base vectorielle) | Nous ne stockons rien (stateless, EXIGENCES §1). Ce qu'on aligne avec Qdrant, c'est le **format convertible** : nos paires `index→valeur` se découpent en `{"indices": [...], "values": [...]}` en 3 lignes côté client. |
| **Ollama** | dense seulement (issue sparse sans mouvement depuis 2024-08) | Rien à aligner — c'est précisément le trou qu'on comble. |

**Le précédent OpenAI joue pour nous** : l'API OpenAI `/v1/embeddings` a déjà un paramètre
`encoding_format` ∈ {`float`, `base64`} (source : docs OpenAI, consultées 2026-12-10,
<https://developers.openai.com/api/reference/resources/embeddings/methods/create>). Étendre le même
bouton avec `sparse` / `multivector` = la moindre surprise pour tout client OpenAI-compatible, et
ça nous évite d'inventer une convention maison.

> **Variante à trancher par le lead (§9, question 10)** : roadmap-h1-2026 §2.2 proposait
> `"outputs": ["dense","sparse","colbert"]` (multi-sélection, **une seule inférence** = les 2-3
> têtes). Avantage : l'ingestion hybride (dense+sparse par doc) coûte **un** passage de backbone au
> lieu de deux. Coût : schéma plus riche + groupement par combinaison de têtes dans le worker.
> Cette spec garde `encoding_format` comme bouton principal (simplicité, compat) et documente la
> variante comme extension possible — le moteur multi-têtes du §2.3 la rend triviale à ajouter
> ensuite.

### 3.2 Payloads JSON exacts

**`float` (inchangé, compatibilité v0.2 byte-identique) :**

```json
{ "object": "list", "model": "gpahal/bge-m3-onnx-int8/model_quantized.onnx",
  "data": [ { "object": "embedding", "index": 0, "embedding": [ 0.0123, … 1024 floats ] } ],
  "usage": { "prompt_tokens": 29, "total_tokens": 29 } }
```

**`sparse` — liste de couples `index→poids`, ordre d'index croissant :**

```json
{ "object": "list", "model": "…",
  "data": [ { "object": "embedding", "index": 0,
              "sparse": [ { "index": 4242, "value": 0.471 },
                          { "index": 8733, "value": 0.118 }, … ] } ],
  "usage": { "prompt_tokens": 29, "total_tokens": 29 } }
```

- `index` = id de token du vocabulaire XLM-R (0…250 001) ; `value` = poids lexical **ReLU (≥ 0)**.
- Ordre croissant d'`index` garanti (déterministe, stable, testé).
- Taille plafonnée : `jingembed.sparse.max-entries` (défaut **2048**) — justification §3.3.
- **Format choisi = celui de TEI `/embed_sparse`** (liste d'objets `{index, value}` — source TEI
  ci-dessus) : interop directe, et conversion Qdrant triviale (`indices`/`values`).

**`multivector` (ColBERT) — un vecteur de 1024 floats par token réel :**

```json
{ "object": "list", "model": "…",
  "data": [ { "object": "embedding", "index": 0,
              "colbert": [ [ 0.011, … 1024 floats ], [ 0.021, … ], … ],
              "tokens": 29 } ],
  "usage": { "prompt_tokens": 29, "total_tokens": 29 } }
```

- `colbert[i]` = vecteur du i-ème **token réel** (masque d'attention respecté — jamais de vecteur
  de padding), normalisé L2 par token ; `tokens` = nombre de vecteurs (= compteur de tokens
  réellement consommés, déjà produit par `tokenCounts`).
- La dimension est **1024** par token dans cet export (pas 128 — §2.1).
- Coût : 512 tokens → 524 288 floats = **2,0 MiB binaire ≈ 5,8 Mo en JSON float** par document.

### 3.3 Bornes de batch et limites de charge (justifiées par la mémoire)

| Format | Plafond de batch | Justification (calcul montré) |
|---|---|---|
| `float` | 64 (`jingembed.max-batch`, inchangé) | 64×1024×4 o = 256 Kio, négligeable |
| `sparse` | 64 (inchangé) | après plafond : 2048 entrées ≈ 50 Ko JSON/doc → **≈ 3 Mo** pour 64 docs. Sans plafond : liste dense de 250 002 couples ≈ 5-6 Mo JSON/doc → **320-390 Mo** pour 64 docs — interdit. Défaut 2048 proposé, **à recaler sur la distribution réelle des poids non nuls** (non mesurée — à mesurer à l'étape d'introspection ; 2048 = marge confortable si la médiane est de l'ordre de quelques centaines) |
| `multivector` | **16** (`jingembed.colbert.max-batch`, nouveau) | 512×1024×4 = 2,0 MiB binaire/doc → 16 docs = **32 MiB** d'arène de sortie ; en JSON float ≈ 5,8 Mo/doc → 16 docs ≈ **93 Mo** transitoires ; à 64 : 128 MiB d'arène (mesuré 2026-12-07) + **~370 Mo de JSON** — refusé par le plafond |

- **Pagination ou retour différé : NON en v0.3** (assumé et documenté). Motif : un retour différé
  introduit de l'état et un nouveau cycle de vie dans un serveur délibérément sans état
  (EXIGENCES §1) ; le plafond de lot 16 + l'usage réel (requêtes courtes ; chunks de 100-300
  tokens) bornent le pire cas à ~32 MiB d'arène + ~93 Mo JSON transitoires. **Extension optionnelle
  à coût nul** : `"encoding_format": "multivector"` + champ `"dtype": "float32-base64"` (base64 des
  4 o/float little-endian → 2,8 Mo/doc au lieu de 5,8) — à activer seulement si la mesure montre
  que 93 Mo gênent (§9, question 4).
- Le plafond est vérifié **dans la ressource** (400 avant toute inférence), comme les plafonds
  actuels (`EmbeddingsResource` l.73-82).

### 3.4 Jeton d'authentification

**Identique, aucun mécanisme nouveau** : le même `ApiTokenFilter` / `Authorization: Bearer
<jingembed.api-token>` couvre déjà `/v1` et `/mcp` dès que `allow-remote=true`
(`application.properties` l.19-23 : « REST ET MCP exigent alors Authorization: Bearer »). Les
nouveaux formats et outils héritent du filtre existant — zéro code d'auth à écrire.

### 3.5 Interaction avec le batching dynamique — peut-on batch les 3 têtes ?

**Oui, les 3 têtes se calculent en un seul passage** : le backbone transformeur est commun, les
trois sorties sont des projections terminales du même graphe — `session.run` avec
`Set.of(dense, sparse, colbert)` exécute le backbone une fois et matérialise les têtes demandées.
C'est d'ailleurs la situation **d'origine** avant l'élagage du 2026-12-07, dont le coût mesuré est
la référence : **~128 MiB d'arène par lot de 64** (colbert [64,512,1024] compris, mesuré).

**Mais il ne faut PAS faire payer l'union à tout le lot.** Le worker fusionne les requêtes
concurrentes en un seul run (fenêtre 2 ms, file unique). Si un lot mélange une requête dense et une
requête colbert, l'union des sorties réintroduit la facture 128 MiB pour un lot dense-only — la
régression exacte que l'élagage a tuée (roadmap-h1 §2.1 : « grouper par jeu de sorties (files par
combinaison) ou faire payer l'union — grouper préserve le gain mémoire du cas dense-only »).

**Design retenu (réutilise la machinerie existante)** : une **seule file FIFO** (la backpressure
mesurée ne bouge pas), et le worker groupe les requêtes consécutives par jeu de sorties demandées
(3 combinaisons : `{dense}`, `{sparse}`, `{dense+sparse+colbert}`) ; les requêtes d'un autre jeu
partent en **spillover** — exactement le mécanisme déjà en place pour les requêtes trop grosses
(`DynamicBatchingEngine.runLoop` l.163-234). Anti-famine : une requête qui attend > 250 ms rejoint
n'importe quel lot (règle d'aging d'agent-26 item 3). Le cas dense-only (le défaut, le seul
mesuré) reste strictement inchangé. Critère de sortie obligatoire : **re-mesure mémoire avant/après,
dense-only à ±3 % de la baseline v0.2** (roadmap §2.6.2).

### 3.6 Erreurs

- `encoding_format` inconnu → **400** `invalid_request_error`/`invalid_input`, message nommant les
  valeurs acceptées (via `BadRequestException`, mapper existant).
- Tête demandée absente du modèle (cas fp32 `BAAI/bge-m3`) → **400** explicite nommant les sorties
  disponibles — **jamais de repli silencieux vers le dense** (règle du projet, roadmap §2.2).
- Batch > plafond (`16` en multivector, `64` sinon) → **400** nommant la propriété concernée.
- Moteur `hash` (test/dev) incapable de sparse/colbert → **400** explicite « moteur sans sorties
  sparse/colbert » (même règle).
- 503 `overloaded` (file pleine / délai d'attente / arrêt) : **inchangé**, `Retry-After` dynamique
  conservé — le coût mémoire des nouvelles têtes ne change pas la backpressure en caractères.
- 500 générique inchangé (détails au log, jamais dans la réponse).

---

## 4. Design MCP — surface minimale

Existants : `embed` (dense), `similarity` (cosinus dense, `EmbeddingMcpTools`). Ajouts : **3 outils,
pas plus**. La philosophie des outils existants est conservée : un texte en entrée → un résultat
JSON en sortie, erreurs « overloaded » avec `retryAfterSeconds`, message générique sinon
(`EmbeddingMcpTools` l.48-58).

| Outil | Signature (Java) | JSON Schema (entrée → sortie) |
|---|---|---|
| `embed_sparse` | `String embed_sparse(String text)` | `{"type":"object","properties":{"text":{"type":"string"}},"required":["text"]}` → `{"model":…,"sparse":[{"index":0,"value":0.47},…]}` (ordre croissant, plafond 2048) |
| `similarity_sparse` | `String similarity_sparse(String a, String b)` | `{"type":"object","properties":{"a":{"type":"string"},"b":{"type":"string"}},"required":["a","b"]}` → `{"similarity_sparse": 12.7, "model":…}` — **produit scalaire des poids partagés** Σ w_a[i]·w_b[i] ; score **non borné** (poids ReLU, contrairement au cosinus dense borné [0,1]) — à documenter dans la description |
| `rerank` | `String rerank(String query, List<String> documents, Integer top_k)` | `{"type":"object","properties":{"query":{"type":"string"},"documents":{"type":"array","items":{"type":"string"}},"top_k":{"type":"integer"}},"required":["query","documents"]}` → `{"scores":[{"index":0,"score":21.3},…]}` triés décroissants, `top_k` tronque (défaut = tout) |

- `rerank` encode requête + documents **en un seul lot par le moteur Java directement** (pas de
  HTTP interne) : `documents ≤ 20` en v0.3 (justification §6.4 : pire cas 20 × 512×512×1024 MACs
  ≈ plusieurs secondes mono-thread — à mesurer). Au-delà de 20 : l'appelant découpe, ou utilise
  `scripts/hybrid.mjs` qui gère N quelconque par morceaux.
- Mêmes garde-fous que l'existant : `max-chars`, textes non vides, `InferenceBusyException` →
  `{"error":"overloaded","cause":…,"retryAfterSeconds":…}`.

**Ce qu'on ne fait PAS — pas de `hybrid_search`, pas de stockage d'index.** Argument en trois
faits du projet : (1) Jing-Embed est **sans état** par doctrine mesurée — pas de base, pas de
cache, pas de broker (EXIGENCES §1, 2026-12-06) ; la scalabilité documentée = réplication
d'instances identiques, incompatible avec un index vivant dans le serveur. (2) La ligne rouge
confidentialité interdit tout cache de textes/vecteurs (EXIGENCES §2) — un `hybrid_search` serait
obligé de recevoir le corpus à chaque appel ou de le retenir : deux impasses. (3) L'index vit chez
l'utilisateur (Qdrant, Vespa, Milvus, mcpproxy-go) — notre rôle de brique d'inférence s'arrête à
servir les 3 ingrédients + la recette (§5) ; la fusion RRF est un **utilitaire/recette**, pas un
service d'index (décision cohérente avec roadmap-h1 item 2 et STRATEGIE §2.3 : « une brique de
référence (recette documentée + petit utilitaire) »).

---

## 5. Recette RRF — la brique de référence

### 5.1 Formule exacte

```
score_RRF(d) = Σ_{r ∈ {dense, sparse}} 1 / (k + rang_r(d))
```

- `rang_r(d)` = position 1-indexée de `d` dans la liste classée `r` ; un document absent de la
  liste contribue **0** ; `k = 60`.
- Source + date : Cormack, Clarke & Büttcher, *Reciprocal Rank Fusion outperforms Condorcet and
  individual Rank Learning Methods*, SIGIR 2009 — le papier fixe k=60 et le montre efficace sur de
  nombreuses collections (PDF : <https://plg.uwaterloo.ca/~gvcormac/cormacksigir09-rrf.pdf>,
  vérifié 2026-12-10). k=60 est aussi la convention mcpproxy-go (roadmap §3.1).
- **Justification de k=60** : RRF ne consomme que des rangs, donc il est **insensible aux échelles
  des scores** — c'est exactement notre cas : cosinus dense borné [0,1] vs produit scalaire sparse
  non borné. k amortit les écarts de profondeur (un rang 1 pèse 1/61 ≈ 0,0164, un rang 100 pèse
  1/160 ≈ 0,00625) ; la valeur 60 est empirique et robuste (source ci-dessus), aucune raison de la
  changer sans mesure.
- **Quand normaliser : jamais pour le RRF pur** (il mange des rangs). La normalisation (min-max
  vers [0,1]) ne devient nécessaire que si l'on **mélange** RRF avec des scores bruts (ex. somme
  pondérée `α·dense + β·rrf`, comme le fait Vespa avec `0,4·dense + 0,2·lexicale + 0,4·max_sim`).
  **v0.3 n'en fait pas** : trois étages séparés — RRF(dense, sparse) → top-K → rerank ColBERT
  MaxSim du top-K. Pas de mélange de scores incomparables, donc pas de normalisation.
- **Égalités** : classement stable par score décroissant, départage déterministe par id de document
  (documenté + testé) — la fusion doit être reproductible bit à bit.

### 5.2 La brique : `scripts/hybrid.mjs` (utilitaire Node ESM zéro dépendance)

Cohérent avec `bench.js` v2 et `eval.mjs` (ESM pur, `fetch` natif Node 24, validé par un run réel —
leçon agent-24 §9.4). **C'est la recette clé en main, pas un index** : l'utilisateur fournit son
corpus en JSON, le script parle au binaire REST et rend un classement.

**Entrée :**
```
node scripts/hybrid.mjs --query "买错日期的高铁票能改签吗？" --docs corpus.json \
     [--url http://127.0.0.1:8848] [--k 60] [--top 10] [--rerank] [--rerank-k 20] [--json out.json]
```
- `corpus.json` : tableau `[ {"id": "…", "text": "…"}, … ]` (id unique, texte ≤ 16 384 chars).
- `--selftest` : cas jouet à 3 documents avec ordre attendu calculé à la main (exemple §5.3) —
  zéro réseau, vérifie `rrf()` et `maxSim()`.

**Algorithme :**
1. Dense : `POST /v1/embeddings` `{input: [query, …docs], encoding_format:"float"}` par paquets de
   60 (même découpe que `eval.mjs` l.28-51) → cosinus requête↔doc (requête et docs déjà normalisés
   → cos = produit scalaire) → rangs denses.
2. Sparse : même chose en `encoding_format:"sparse"` → produit scalaire des poids partagés →
   rangs sparse.
3. Fusion RRF k=60 → liste triée par score RRF décroissant.
4. Si `--rerank` : ré-encodage ColBERT (`encoding_format:"multivector"`, paquets de 15 docs +
   requête) des `--rerank-k` (défaut 20) premiers candidats RRF → MaxSim (§6) → classement final
   par score ColBERT décroissant.
5. Sortie JSON (stdout ou `--json`) : `[ {"id":…, "rank":1, "rrf":0.0325, "dense_rank":2,
   "sparse_rank":1, "dense_score":0.61, "sparse_score":18.2, "colbert_score":21.3?}, … ]` —
   `?` = champ présent seulement si `--rerank`.

**Complexité (N = documents, m = entrées non nulles d'un vecteur sparse, L = 1024) :** dense
O(N·L) ; sparse O(N·m) ; tri RRF O(N log N) ; MaxSim O(R·|q|·|d|·L) sur R candidats. Aucune étape
ne stocke d'index : tout est recalculé à chaque appel (stateless de bout en bout).

### 5.3 Exemple calculé à la main (à mettre dans `--selftest`)

3 documents A, B, C. Rangs denses : A=1, B=2, C=3. Rangs sparse : A=3, B=1, C=2. k=60 :

| Doc | dense | sparse | RRF |
|---|---|---|---|
| A | 1/61 = 0,016393 | 1/63 = 0,015873 | **0,032266** |
| B | 1/62 = 0,016129 | 1/61 = 0,016393 | **0,032522** ← 1er |
| C | 1/63 = 0,015873 | 1/62 = 0,016129 | **0,032002** |

Le dense seul aurait classé A ; le sparse seul, B ; la fusion met **B** premier (0,03252 > 0,03227
> 0,03200). C'est le mécanisme exact : chaque liste compense l'autre, et un document bien placé
des deux côtés (rang 1 + rang 2) bat un rang 1 seul.

---

## 6. Rerank ColBERT — scoring MaxSim

### 6.1 Formule (vérifiée dans la littérature, sourcée)

```
MaxSim(q, d) = Σ_{i=1..|q|}  max_{j=1..|d|}  ( q_i · d_j )
```

Chaque token de la **requête** choisit le token du document qui lui ressemble le plus (produit
scalaire, = cosinus car vecteurs L2-normalisés par token), puis on somme ces maxima.
**Source + date** : Khattab & Zaharia, *ColBERT: Efficient and Effective Passage Search via
Contextualized Late Interaction over BERT*, SIGIR 2020 (arXiv:2004.12832,
<https://arxiv.org/abs/2004.12832>) — « late interaction » : requête et document encodés
indépendamment, ils n'interagissent qu'au scoring. Attention à l'asymétrie : la somme porte sur
les tokens de la **requête** (le papier filtre en plus la ponctuation — à vérifier contre la
référence FlagEmbedding lors de la parité qualité, roadmap §2.6.4).

### 6.2 Dimension : 1024 dans cet export (correction assumée)

Le papier ColBERT utilise 128 dims (projection depuis BERT-base) ; **bge-m3 garde 1024**
(FlagEmbedding renvoie `(seq, 1024)` — §2.1). Tous les coûts ci-dessous sont donc en 1024, cohérents
avec la mesure d'arène du projet (128 MiB / lot 64, 2026-12-07).

### 6.3 Coût mémoire et temps (calculé à la main, montré)

- **Mémoire par document (512 tokens)** : 512 × 1024 floats × 4 o = 2 097 152 o = **2,0 MiB** par
  document. (Avec la dimension 128 du papier ce serait 262 Kio — ce n'est pas notre export.)
- **Temps MaxSim par paire (produits scalaires, pas de matmul pleine)** :
  |q|×|d|×1024 multiplications-accumulations (MACs). Exemples : requête 32 tokens × doc 512 tokens
  = 16,8 M MACs ≈ **1-5 ms** mono-thread (ordre de grandeur, AVX2 — **à mesurer**) ; pire cas
  512×512 = 268 M MACs ≈ **20-80 ms** (à mesurer).
- **Limite de documents à reranker** : top-**20** issus du RRF dans la recette (§5.2) ; outil MCP
  `rerank` plafonné à **20 documents** (§4). Justification : 20 × (32×512) ≈ 20-100 ms en usage
  normal ; 20 × (512×512) ≈ 0,4-1,6 s au pire cas — borné et acceptable pour un rerank de fin de
  chaîne ; au-delà, l'utilisateur pagine lui-même ses candidats.

### 6.4 Endpoint ou utilitaire ?

**Utilitaire + outil MCP, pas d'endpoint REST de rerank en v0.3** — cohérent avec §5 : MaxSim est
5 lignes de code pur, le coût est d'avoir les vecteurs, pas de les comparer. Le serveur reste
« ingrédients + recette », le rerank s'exécute côté client (`hybrid.mjs`) ou via l'outil MCP
(`rerank`, qui appelle le moteur Java sans HTTP). Un `POST /v1/rerank` n'ajoute rien que l'outil
MCP ne couvre pas ; il se réserve pour une demande réelle (§9, question 5).

---

## 7. Protocole de mesure qualité sur les paires jugées (marche 2)

### 7.1 Le banc et sa limite

`docs/passe-perfection-2026-12-08/data/banc-zh.json` : **26 groupes** = 26 requêtes ZH ×
(1 pertinent label 1 + 2 distracteurs label 0), 78 lignes, 5 registres, difficulté facile/moyenne/
difficile (banc-zh.md §1). **Deux prérequis avant toute mesure** :
1. Les verdicts sont **attendus, pas encore jugés par Thomas** (banc-zh.md §6 : protocole 1 page,
   critère ≥ 24/26 confirmés) — la campagne de mesure ne démarre qu'après validation.
2. Adaptation connue : `eval.mjs` ne moyenne que les labels 1 et 0.5 (l.63) ; le banc utilise
   1/0 → soit la correction d'une ligne, soit le nouveau script dédié ci-dessous (banc-zh.md §8.1).

**Limite affichée partout où le chiffre est publié** : 26 paires = petit banc → conclusion à
formuler « **signal, pas preuve** » (jamais « l'hybride bat le dense » sans cette réserve — règle
roadmap §3.1).

### 7.2 Métriques (par groupe, 3 candidats classés par score décroissant)

1. **success@1** (métrique principale) : le pertinent (label 1) est classé **1er** — 0/1 par groupe,
   somme sur 26.
2. **Rang moyen du pertinent** (complément) : 1,00 = parfait ; 3,00 = pire.
3. **Marge** : score(pertinent) − score(meilleur distracteur), par mode — mesure la **séparabilité**,
   c'est elle qui doit grandir avec l'hybride même quand success@1 ne bouge pas (cas du banc saturé).
4. Ventilation par registre (courant/technique/juridique/médical/littéraire) et par difficulté.

Trois modes comparés sur les **mêmes 26 groupes** : **dense seul** (cosinus), **hybride RRF**
(dense+sparse, k=60), **hybride + rerank** (RRF top-3 → MaxSim sur les 3 candidats — sur un groupe
de 3, le rerank MaxSim re-classe les 3 candidats directement).

### 7.3 Commandes exactes

Serveur lancé (lanceur habituel, port 8848, machine consignée — jamais pendant un build). Nouveau
script à écrire par le lead, `scripts/eval/eval-zh.mjs` (spec : lit un banc de groupes
`{groupe, requête, candidats:[{id,label,texte}]}` — produit par conversion du banc-zh existant,
déterministe) :

```
node scripts/eval/eval-zh.mjs docs/passe-perfection-2026-12-08/data/banc-zh.json \
     --modes dense,hybrid,rerank \
     --url http://127.0.0.1:8848 \
     --json docs/passe-excellence-2026-12-10/data/v03-banc-zh-resultats.json
```

- Sortie JSON : par groupe et par mode → classement des 3 candidats, success@1, marge ; puis les
  agrégats. Les agrégats sont recopiés **datés** dans le rapport de mesure du lead.
- Le classement étant **déterministe** (mêmes vecteurs → mêmes rangs), **1 exécution par mode
  suffit pour la qualité** (la règle des 3 répétitions s'applique aux latences, pas à un
  classement déterministe — à consigner dans le rapport).
- `eval.mjs` existant reste pour les bancs de similarité par paires ; il ne fait pas de classement
  par groupe (c'est un outil par paires) — ne pas le détourner.

### 7.4 Critères de succès chiffrés (honnêtes)

| Mode | Critère |
|---|---|
| dense seul | **≥ 24/26 success@1** (seuil calé sur le critère de validation des verdicts de Thomas ; si le modèle dense est bon sur ce banc — registres courants faciles — on attend au moins ça) |
| hybride RRF | **success@1 ≥ dense seul** ET **marge ≥ dense seul sur les 5 paires lexicales** (tableau §7.5) — l'hybride doit gagner là où le dense seul risque : les termes exacts |
| + rerank | **success@1 ≥ RRF** (jamais de dégradation) et marge améliorée sur les hard negatives — le gain du rerank est **chiffré, y compris s'il est nul** (publié tel quel) |

**Règle d'honnêteté** : si dense seul fait 26/26, le banc est **saturé** — il devient un test de
non-régression (l'hybride doit rester à 26/26), pas une preuve de supériorité : à écrire noir sur
blanc dans le rapport. Si l'hybride fait **moins bien** que le dense : résultat négatif publié
quand même, daté (règle roadmap §3.5.2 — jamais de cherry-picking).

### 7.5 Les paires « termes exacts » identifiées dans banc-zh (où sparse doit aider)

| Groupe | Piège (banc-zh.md) | Pourquoi le sparse est attendu |
|---|---|---|
| 5 | 退票 vs 改签 (frais de REMBOURSEMENT vs MODIFICATION) | discrimination de deux termes proches — le dense peut confondre, les poids lexicaux séparent |
| 14 | barème 年休假 : nombre de jours vs jours fériés | la réponse dépend du chiffre exact d'ancienneté (3 ans → 5 jours) |
| 16 | plancher 80 % vs durée d'essai | la règle chiffrée distingue les deux docs |
| 20 | 血压计 (appareil) vs 高血压 (maladie) | partage de caractères, sens différent — cas d'école du lexical |
| 25 | 买单 / 点单 / AA制 (qui paie) | partage du caractère 单, jeu de mots — le dense seul est attendu fragile |

Le fichier `data/v03-spec-protocole-qualite.json` (livré avec cette spec) porte ces flags et les
critères §7.4 pour la campagne.

### 7.6 Extension à benchmark-v9

`benchmark-v9.json` contient un **bloc RAG (ids 19-28)** : 5 requêtes FR × (1 pertinent label 1 +
1 distracteur label 0.5), exactement le pattern document→requête (« Combien la boîte
rembourse-t-elle par nuit d'hôtel ? » vs « plafond hébergement 160 € » / « plafond repas 25 € »).
Conversion triviale en 5 groupes de 2 candidats (le distracteur label 0.5 devient le candidat 0) →
mêmes 3 modes, mêmes métriques (success@1 binaire). Apport : des pièges de **termes exacts
chiffrés en français** (hébergement/repas, congés/RTT, mot de passe/PIN, sauvegarde complète/
incrémentale, seuils 5000/500) — complémentaire du ZH, même protocole, zéro re-jugement (labels
déjà jugés). Total : **26 groupes ZH + 5 groupes FR = 31 groupes** — toujours « signal, pas
preuve ».

---

## 8. Plan d'implémentation pour le lead (fichiers constatés, ordre, tests, risques)

### 8.1 Ordre (sparse d'abord — le plus simple — puis ColBERT, RRF, MCP, mesure)

| # | Étape | Fichiers (noms constatés dans le repo) | Tests associés |
|---|---|---|---|
| 0 | Introspection des sorties réelles int8 (30 min) : noms/shapes/dtypes de `sparse_vecs`/`colbert_vecs`, distribution des poids non nuls, norme des vecteurs colbert (normalisés ou pas dans le graphe) | aucun (log + JSON) → `docs/passe-excellence-2026-12-10/data/v03-spec-introspection.json` | — |
| 1 | Moteur multi-têtes : `session.run` avec le jeu de sorties demandé (jamais l'union par défaut), lecture sparse (agrégation ReLU par token_id hors spéciaux, plafond, tri) et colbert (masque → tokens réels) | `OnnxEmbeddingEngine.java` (+ record `SparseVector`, `ColbertVector`, `MultiHeadBatch` dans `io.jingembed.embedding`) | `SparseConversionTest` (conversion/plafond/tri/speciaux), `ColbertReadTest` (masque/padding), tests d'intégration sur le modèle réel |
| 2 | Batching : `Pending` porte le jeu de sorties ; groupement par jeu + spillover + aging 250 ms ; slice multi-têtes par requête | `DynamicBatchingEngine.java` | `DynamicBatchingEngineTest` : groupement, spillover, anti-famine |
| 3 | REST sparse | `EmbeddingsRequest.java` (+`encoding_format`), `EmbeddingsResponse.java` (variante sparse), `EmbeddingsResource.java`, `application.properties` (+`jingembed.sparse.max-entries=2048`) | `EmbeddingsResourceTest` (hash engine → 400 « sorties indisponibles » ; payload ordonné/plafonné ; format inconnu → 400) |
| 4 | REST multivector | mêmes fichiers + `jingembed.colbert.max-batch=16` | 400 dépassement batch ; `tokens` = compteur ; un vecteur par token réel |
| 5 | Math pures Java pour MCP + tests | nouvelle classe `io.jingembed.embedding.ColbertMath` (`maxSim`, `sparseDot`) | `ColbertMathTest` (MaxSim cas jouet calculé à la main, asymétrie requête/doc, vecteurs normalisés) |
| 6 | Recette RRF | **nouveau** `scripts/hybrid.mjs` (+ `--selftest` : exemple §5.3) | selftest + un run réel sur un mini-corpus (leçon agent-24 §9.4 : valider par un run réel) |
| 7 | MCP | `EmbeddingMcpTools.java` (+`embed_sparse`, `similarity_sparse`, `rerank`) | tests QuarkusTest MCP (pattern `McpRootPathTokenTest`) : garde-fous, overloaded, plafond 20 |
| 8 | Protocole qualité | **nouveau** `scripts/eval/eval-zh.mjs` | run sur banc-zh + v9-RAG, JSON datés (§7) |
| 9 | Docs | README EN/ZH, `docs/recette-hybride.md` (formules + exemple à la main), notes de version | — |

Cohérence avec les **85 tests existants** : les nouveaux tests suivent les mêmes motifs (records
immuables, classes de math pures testables sans modèle — cf. `VectorsTest`/`BatchMathTest` ;
QuarkusTest avec moteur `hash` pour l'API ; tests d'intégration ONNX conditionnés comme
`ExecutionProviderTests`). Objectif : 85 → ~100-105 tests, dont défaut `float` **byte-identique à
v0.2** (test de régression obligatoire).

### 8.2 Risques (calculés)

1. **Mémoire ColBERT (le risque n°1)** : lot 64 × 512 tokens = 64×512×1024×4 o = **128 MiB**
   d'arène (mesuré 2026-12-07) + **~370 Mo de JSON** si aucun plafond. **Réponse : plafond
   `jingembed.colbert.max-batch=16`** → 32 MiB d'arène + ~93 Mo JSON transitoires. Compatible avec
   les bornes actuelles : `queue-char-limit` (2^25 chars) borne les **textes en file**, pas les
   sorties — mais une seule requête part en inférence à la fois (worker unique), donc l'arène de
   sortie vaut **un lot**, borné par le plafond. RSS attendu sous pire cas : ~1,27 Go (référence
   sous charge) + ~0,1-0,2 Go transitoires ≈ **1,4-1,5 Go** — largement sous les 16 Go de la
   machine consignée, **à re-mesurer et publier** (critère roadmap §2.6.2 : dense-only ±3 %).
2. **Régression du chemin dense-only** : tout changement dans le worker risque de toucher le seul
   chemin mesuré. **Réponse : groupement par jeu de sorties** (le dense-only ne voit aucun
   changement) + critère de sortie ±3 %.
3. **Sparse sans plafond = 320-390 Mo/batch** : plafond 2048 (§3.3) ; valeur à recaler sur la
   distribution mesurée à l'étape 0.
4. **fp32/ModelScope sans têtes** : les 400 explicites protègent l'honnêteté, mais le pitch Chine
   reste affaibli tant que l'export 3 têtes n'est pas hébergé (§9.1).
5. **Qualité sparse/colbert de l'export int8 vs référence fp32 non mesurée** : parité à mesurer
   comme pour le dense (cos 1,000000) avant toute publication (roadmap §2.6.4).

### 8.3 Explicitement HORS v0.3

Pagination/retour différé ColBERT (sauf l'option base64 si décidée) ; endpoint REST `/v1/rerank` ;
fusion pondérée (type Vespa) ; `outputs` multi-sélection (variante §3.1) ; stockage/index serveur ;
`hybrid_search` MCP ; hébergement ModelScope 3 têtes ; buckets de longueur (agent-26 item 3) ;
GPU ; cache ; tout changement du chemin dense.

---

## 9. Questions ouvertes pour le lead

1. **Hébergement Chine des 3 têtes** (risque R3 roadmap) : publier l'export int8 3 têtes sur
   ModelScope avant le 14/12, ou documenter « sparse/ColBERT = hors Chine pour l'instant » ? Le
   pitch « hybride » Chine-first en dépend.
2. **Validation des verdicts banc-zh par Thomas** : quand planifier la session de jugement
   (30-50 min, banc-zh.md §6) ? La campagne qualité (§7) est bloquée dessus.
3. **Valeurs des plafonds** : confirmer `sparse.max-entries=2048` et `colbert.max-batch=16` après
   l'étape d'introspection (distribution réelle des poids non nuls) ?
4. **Base64 ColBERT** (`float32-base64`, ~3× moins de JSON) : en v0.3 ou différé ?
5. **Endpoint REST `/v1/rerank`** : confirmé hors v0.3 (l'outil MCP couvre) ?
6. **Plafond MCP `rerank` à 20 documents** : suffisant, ou chunking interne jusqu'à 64 ?
7. **Banc FR** : le bloc RAG v9 (5 groupes) suffit-il comme extension, ou faut-il aussi un bloc FR
   dédié « termes exacts » ?
8. **Troncature silencieuse à 512 tokens** (anomalie agent-26 §6.1) : les docs longs sont tronqués
   pour les 3 têtes — la rendre visible (`usage.truncated`) dans la foulée de v0.3 ou séparément ?
9. **Groupement par jeu de sorties** (§3.5) : valider le design spillover+aging contre l'alternative
   « union payée par tout le lot » par la mesure mémoire avant/après exigée (roadmap §2.6.2) ?
10. **Variante `outputs: ["dense","sparse","colbert"]`** (roadmap §2.2, une inférence = 2-3 têtes,
    utile à l'ingestion hybride) : à ajouter en v0.3.1, ou s'en tenir à `encoding_format` seul ?

---

## Annexes

- **Données livrées avec cette spec** : `docs/passe-excellence-2026-12-10/data/v03-spec-protocole-qualite.json`
  (critères §7.4, flags des paires lexicales §7.5, commandes, extension v9).
- **Corrections apportées aux hypothèses de la mission** (pour mémoire du lead) : (a) colbert =
  1024 flottants/token dans cet export, pas 128 (→ 2,0 MiB/doc à 512 tokens, lot 64 = 128 MiB
  mesuré) ; (b) le moteur ne calcule pas encore les 3 têtes (élagage 2026-12-07) ; (c) le banc-zh
  est sous `docs/passe-perfection-2026-12-08/data/`, pas `data/` ; (d) STRATEGIE.md n'a pas de §2.3
  — le contenu hybride/RRF est §2 point 3 + CONCURRENTS-ET-PLAN §5 ; (e) verdicts banc-zh à juger
  par Thomas avant mesure.
- **Fait externe sourcé** : RRF k=60 (Cormack et al., SIGIR 2009) ; MaxSim (Khattab & Zaharia,
  SIGIR 2020) ; TEI `/embed_sparse` (liste `{index,value}`) ; OpenAI `encoding_format`
  (float/base64). Tout le reste = mesures datées du projet ou calculs montrés.

*Agent v03-spec, 2026-12-10. Lecture seule respectée ; aucune écriture hors
`docs/passe-excellence-2026-12-10/`.*
