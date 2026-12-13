# Axe Sécurité — Re-scan de la surface v0.3 + veille CVE (session Pro, ANALYSE)

**Rédigé par :** lead (session V4 PRO, ANALYSE/TEXTE). **Date :** 2026-12-13 (nuit du 12 au 13,
Europe/Paris). **Méthode :** relecture ligne à ligne du code v0.3 (lecture seule, aucun serveur,
aucune mesure locale — la machine appartient à la session Flash) + veille web sourcée et datée.
**Fichiers lus (2026-12-13) :** `EmbeddingsRequest/Response`, `EmbeddingsResource`,
`EmbeddingMcpTools`, `SparseVector`, `ColbertVector`, `ColbertMath`, `MultiHeadEmbeddingEngine`,
`HeadBatch`, `OnnxEmbeddingEngine`, `DynamicBatchingEngine`, `DelegatingEmbeddingEngine`,
`ApiTokenFilter`, `McpTokenFilter`, `MetricsTokenFilter`, `TokenCheck`, `StartupChecks`,
`ErrorMappers`, `ModelConfig`, `application.properties`, `pom.xml`, spec
`docs/passe-excellence-2026-12-10/v03-spec-agent.md`, rescan
`docs/passe-jour-2026-12-08/securite-rescan.md`, tests (`EmbeddingsResourceTest`,
`ApiTokenTest`, `ColbertMathTest`), `.github/workflows/release.yml`.
**Contrôle git :** `git diff v0.2.1..HEAD -- pom.xml` → **vide** (confirmation demandée par le plan).

---

## Verdict exécutif

1. **Aucune faille P1/P2 introduite par la v0.3.** La nouvelle surface est bornée par conception
   (plafonds de batch/tokens/entrées, arène ≤ 32 MiB par chunk, plafond 20 docs du rerank) et
   hérite des filtres de jeton existants **sans aucun nouveau chemin réseau** : `encoding_format`
   n'étend pas les routes, les 3 nouveaux outils MCP vivent sur le même `/mcp` déjà couvert.
2. **Le point d'attention n°1 est le coût CPU du rerank MCP** : pire cas ≈ 5,4 G MACs mono-thread
   par appel + ~2 MiB/doc en copies Java — borné et exécuté sur un thread worker (pas l'event
   loop, preuve doc officielle ci-dessous), mais 20 appels concurrents peuvent saturer le pool
   worker (20 threads par défaut) et le CPU. **À mesurer par la session Flash** (protocole §3.5),
   pas une faille.
3. **La borne sparse 2048 n'est jamais la borne réelle en config par défaut** : le vrai plafond
   est `max-tokens=512` (≤ 512 ids de vocabulaire distincts par texte après troncature) — 2048 ne
   devient liant que si `jingembed.max-tokens` est monté au-dessus de 2048 (§2).
4. **CVE veille 2026-12-13 : tout est vert sur notre épinglage** — Netty 4.1.142.Final couvre les
   2 CVE publiées le 10/12 ; Jackson 2.21.8 (BOM Quarkus 3.40.1.2) couvre les 6 CVE récentes ;
   DJL 0.40.0 > 0.37.0 (CVE-2026-85228 corrigée) ; ORT 1.32.0 hors du range CVE-2026-14647 (≤ 1.21.x).
   **Deux recommandations non bloquantes** : bump `quarkus-mcp-server` 2.1.0 → 2.1.1 (corrige
   CVE-2026-149279, publiée le 10/12 — inapplicable à Jing-Embed aujourd'hui car aucun
   `@Resource` déclaré, mais 2.1.1 = même série stable) et veille maintenue sur ORT 1.33
   (toujours pas publié au 13/12 — Maven Central `latest = 1.32.0`).
5. **Dépendances v0.3 : zéro ajout** — `pom.xml` strictement identique entre v0.2.1 et HEAD
   (vérifié par git, 2026-12-13). Les épinglages Quarkus 3.40.1.2 / ORT 1.32.0 / Netty
   4.1.142.Final / DJL 0.40.0 / MCP 2.1.0 sont inchangés.
6. **Secrets : aucun hit** — re-grep des fichiers suivis par git (motifs
   `api[-_]?key|secret|password|passwd|pwd|token` suivi d'une valeur ≥ 8 caractères) → 0
   occurrence (2026-12-13). Le mot de passe Gitee affiché en captures d'écran reste une **action
   Thomas** (le changer), hors repo.

---

## 1. `encoding_format` — injection et tailles de payload

**Code :** `EmbeddingsRequest` (record, `@JsonIgnoreProperties(ignoreUnknown = true)`),
`outputHead()` lignes 60-72.

1. **Injection : néant.** La valeur est comparée case-insensiblement à `float`/`sparse`/
   `multivector` ; toute autre valeur → `BadRequestException` 400 dont le message nomme les
   valeurs acceptées et **écho la valeur reçue** (« Unknown encoding_format '…' »). L'écho est
   sérialisé en JSON par Jackson (échappement des `"`, `\`, caractères de contrôle) → pas
   d'injection JSON dans la réponse. Le message n'est **pas loggé** côté REST
   (`ErrorMappers.badRequest` ne logge pas) → pas d'injection de log via ce champ.
2. **Taille du champ :** bornée par `quarkus.http.limits.max-body-size=4m` (le corps entier).
   Un `encoding_format` de plusieurs Mo est possible mais plafonné à 4 Mo ; l'écho dans le 400
   reste donc ≤ 4 Mo. **Hygiène suggérée (P3)** : tronquer la valeur échouée à ~64 caractères
   dans le message d'erreur (évite de renvoyer des Mo à l'attaquant qui les a envoyés).
3. **Cohérence d'erreur (note design, pas sécurité) :** un `encoding_format` non-chaîne
   (ex. `123`) échoue à la désérialisation Jackson → 400 générique Quarkus dont le format peut
   différer du format OpenAI (`{"error":{…}}`). Acceptable, à documenter.
4. **Ordre de validation (note de charge, P3) :** `request.texts()` construit la liste complète
   AVANT le rejet « Too many entries ». Un corps de 4 Mo en `[1,1,…]` (~1 M d'entrées) alloue
   ~1 M de `String` (≈ 30-60 Mo transitoires) puis rend un 400. Borné par le corps 4 Mo, pas de
   DoS sérieux — mais un rejet anticipé au 65ᵉ élément serait plus propre. **Ce chemin existait
   déjà en v0.2** (pas une régression v0.3).

**Verdict §1 :** aucune injection exploitable ; tailles bornées par le corps 4 Mo. ✔

---

## 2. Sparse — la borne réelle (réponse à la question du plan)

Le plan demande « payload sparse 2048 entrées (borne réelle) ». **Réponse calculée sur le code**
(2026-12-13) :

1. La troncature tokenise en amont : `tokenizeChunk()` (OnnxEmbeddingEngine) coupe à
   `maxTokens` (défaut **512**) et pose `truncated=true`. `readSparseRow()` n'agrège que les
   tokens réels (masque == 1) dont `tokenId > 3` (spéciaux XLM-R exclus).
2. Donc un texte produit **≤ 512 ids de vocabulaire distincts** ; `keep = min(sparseMaxEntries,
   agg.size())` est **toujours plafonné à 512 en config par défaut**. Le défaut
   `jingembed.sparse.max-entries=2048` est un plafond de sécurité qui ne devient liant que si un
   opérateur monte `jingembed.max-tokens` au-dessus de 2048 (config non défaut).
3. **Pire cas de réponse JSON** (batch 64 × 512 entrées, ~30 octets/entrée) ≈ **1 Mo** par
   réponse (gzipé par `quarkus.http.enable-compression`). À comparer aux « 320-390 Mo sans
   plafond » du risque spec §3.3 : le risque est bien éteint, et la borne réelle est même 4×
   plus serrée que le plafond annoncé. La spec v0.3 §3.3 demandait de recaler 2048 sur la
   distribution réelle des poids non nuls — **la réponse honnête : 2048 est un plafond mort en
   défaut ; le liant est 512** (`max-tokens`), à documenter tel quel au README.
4. Intégrité des données : `SparseVector` valide indices strictement croissants + valeurs ≥ 0
   à la construction ; `sparseDot` en O(|a|+|b|) ≤ 1024 itérations. Rien à exploiter.

**Verdict §2 :** borne réelle = **min(max-tokens, sparse.max-entries) = 512 par défaut** ; charge
JSON bornée ≈ 1 Mo/pire cas. ✔

---

## 3. ColBERT — 16 × 512 × 1024 floats/doc et le risque DoS du rerank MCP

### 3.1 Ce qui est borné par conception (vérifié statiquement)

- **Arène ONNX :** `doEmbedColbert` découpe en chunks de `colbertMaxBatch=16` → chaque
  `session.run` matérialise ≤ 16 × 512 × 1024 × 4 o = **32 MiB** (calcul spec §3.3, confirmé
  dans le code : boucle `from += colbertMaxBatch`). L'appel rerank MCP (21 textes max) fait 2
  chunks **séquentiels** (16 + 5) — jamais 2 arènes simultanées.
- **Copies Java :** `readColbertRow` ne copie que les tokens réels (≤ 512) → ≤ 2 MiB de
  `float[][]` par texte ; un appel rerank (1 requête + 20 docs) ≈ **44 Mo de heap transitoire**.
- **Admission :** le rerank MCP passe par le moteur délégué (`DelegatingEmbeddingEngine`) donc
  par la file de batching : `queue-char-limit` (2²⁵ chars) borne les textes en attente ;
  `maxChars` (16 384) borne chaque texte ; `RERANK_MAX_DOCS=20` borne le nombre de documents.
- **Garde-fous d'entrée :** `query`/`documents` null-safe, `documents` non vide, documents
  `null` rejetés, `top_k` négatif → liste vide (pas de crash), `top_k` géant → min(k, n).

### 3.2 Le coût réel du pire cas (calcul montré, mono-thread)

```
MaxSim(q, d) = Σ_{i∈q} max_{j∈d} (q_i · d_j)      (Khattab & Zaharia, SIGIR 2020, arXiv:2004.12832)
Pire cas : |q| = 512 tokens, 20 docs × 512 tokens, dim 1024
= 512 × 20 × 512 × 1024 ≈ 5,37 × 10⁹ multiplications-accumulations
≈ 1-3 s CPU par appel en Java scalaire (ordre de grandeur — la spec §6.3 estimait 0,4-1,6 s ;
   À MESURER, jamais affirmé sans mesure)
```

En plus du MaxSim, l'inférence ColBERT de 21 × 512 tokens traverse la file de batching
(≈ 2-3 s à ~4-5 t/s dense — la latence sparse/colbert n'a **jamais été mesurée**, axe perf n°3
de la session Flash).

### 3.3 Où s'exécute le MaxSim — la question décisive, tranchée par la doc officielle

Les méthodes d'outils MCP de `EmbeddingMcpTools` retournent `String` (type non-async). La doc
officielle `quarkus-mcp-server` 2.1.x, section « Execution Model / Automatic Detection » :
« *Method returning non-async type is blocking by convention → Automatically offloaded to
worker thread* » — **consultée le 2026-12-13** :
<https://docs.quarkiverse.io/quarkus-mcp-server/2.1.x/concepts-architecture.html>.

→ **Le MaxSim + l'attente d'inférence ne bloquent PAS l'event loop Vert.x.** Conséquences :
- Les routes MCP/vert.x (handshake, metrics) restent servies pendant un rerank lourd ;
- MAIS l'exécution bloque un thread du **pool worker Vert.x, fini (20 threads par défaut** —
  `VertxOptions.DEFAULT_WORKER_POOL_SIZE = 20`, <https://vertx.io/docs/4.5.36/apidocs/io/vertx/core/VertxOptions.html>,
  et `quarkus.vertx.worker-pool-size` défaut 20, <https://cn.quarkus.io/version/3.40/guides/vertx-reference>,
  consultés le 2026-12-13).

**Scénario DoS résiduel (client authentifié uniquement — `allow-remote=true` exige le jeton) :**
20 appels `rerank` concurrents (20 × 512-token docs chacun) → 20 workers occupés ~4-6 s chacun
(attente d'inférence + MaxSim) + CPU saturé par les MaxSim en parallèle + ~44 Mo de heap par
appel en vol. Effets : tous les autres outils MCP et tout consommateur du pool worker attendent ;
le REST (virtual threads) reste fonctionnel mais lent (CPU volé). **Borne atteignable : non
testée en charge — à mesurer (session Flash, §3.5).**

### 3.4 Recommandations (classées)

- **P2 (avant exposition publique large, pas bloquant pour le 14/12)** : (a) mesurer le pire cas
  réel (protocole §3.5) ; (b) envisager un sémaphore dédié au rerank (ex. 2-4 exécutions
  MaxSim concurrentes max — `Semaphore` dans `EmbeddingMcpTools`) ou `@RunOnVirtualThread` sur
  `rerank` pour ne plus consommer le pool worker ; (c) documenter le coût dans la description
  de l'outil (« expensive: up to 20 × 512-token docs, seconds-scale »).
- **P3 :** plafonner aussi le nombre de tokens totaux du rerank (21 × 512 max aujourd'hui par
  `max-tokens`) — c'est déjà borné ; rien d'autre.

### 3.5 Protocole de mesure pour la session Flash (1 campagne auto-contenue, verrou .bench-lock)

1. Serveur int8 local (modèle en cache), `JINGEMBED_ALLOW_REMOTE=false` (pas besoin de jeton).
2. 3 répétitions : `rerank` MCP avec requête 512 tokens + 20 docs 512 tokens (corpus généré,
   non sémantique) → mesurer le temps total de l'appel + le temps MaxSim seul (pas d'API pour
   l'isoler : soustraire le temps du même appel avec `top_k=0`... non — utiliser
   `similarity_sparse` en témoin n'isole pas ; **mesurer l'appel complet et le publier comme
   « appel complet »**).
3. Concurrence : 1, 5, 10, 20 reranks simultanés → observer p50/p99 des autres outils MCP
   (`embed` 1 texte) pendant la saturation + CPU + heap (JSON bruts datés).
4. Conclusion attendue du rapport Flash : « coût pire cas mesuré = X s ; à N concurrents, les
   autres outils MCP dégradés de Y % ». Ces chiffres alimentent la note de limites du README.

**Verdict §3 :** le risque DoS est réel mais (a) limité aux clients porteurs du jeton,
(b) borné en mémoire (32 MiB d'arène + ~44 Mo heap/appel), (c) isolé de l'event loop.
**Aucun blocage du lancement ; une mesure + un éventuel sémaphore après le 14/12.**

---

## 4. Les 3 nouveaux outils MCP — jeton, bornes, messages d'erreur

| Outil | Jeton (allow-remote=true) | Bornes vérifiées (statique, 2026-12-13) | Messages d'erreur |
|---|---|---|---|
| `embed_sparse` | couvert (même `/mcp`) | blank → erreur ; `maxChars` 16 384 ; tête absente → erreur explicite « available: float » ; jamais de repli dense | `{"error":…}` JSON ; `overloaded` + `cause` + `retryAfterSeconds` ; détails internes aux logs |
| `similarity_sparse` | couvert | idem + les deux textes bornés | idem ; score documenté NON borné (produit scalaire, pas cosinus) dans la description de l'outil ✔ |
| `rerank` | couvert | `docs ≤ 20` (RERANK_MAX_DOCS), `docs` non vide, null-safe, `top_k` sanitisé, `maxChars` par texte | idem |

- **Messages d'erreur** : alignés sur la philosophie « générique côté client, détails au log »
  (`ErrorMappers`) — aucune fuite d'interne ; `InferenceBusyException` conserve la sémantique
  503 → `{"error":"overloaded","cause":…,"retryAfterSeconds":…}` (agent-33 §5.2.6).
- **Un seul appel d'inférence pour deux textes** (`similarity`, `similarity_sparse` : batching
  interne) — pas de double coût ; `rerank` encode requête + docs en un seul lot par tête.
- **Limite assumée et documentée (spec §4)** : pas de `hybrid_search`, pas de stockage —
  cohérent avec la doctrine stateless ; rien à corriger.

**Verdict §4 :** conforme au contrat spec §3.6/§4 ; les nouveaux 400/erreurs sont testés
(`EmbeddingsResourceTest` lignes 159-222 : format inconnu, têtes absentes, dépassement
colbert 17 > 16). ✔

---

## 5. Couverture des filtres de jeton sur les nouveaux chemins

**Réponse à la question du plan : OUI, couverture complète — et c'est structurel, pas
accidentel.**

1. **`encoding_format` ne crée aucun chemin réseau.** C'est un champ du même
   `POST /v1/embeddings` (JAX-RS) → `ApiTokenFilter` (`@Provider` ContainerRequestFilter) couvre
   la route comme avant. Rien à ajouter.
2. **Les 3 nouveaux outils MCP vivent sur le même `/mcp`** (routes Vert.x de l'extension :
   `/mcp`, `/mcp/messages/:id`, `/mcp/sse` — inventaire par décompilation du rescan 08/12 §1.2).
   `McpTokenFilter` (`@RouteFilter(900)`) couvre le préfixe ET suit
   `quarkus.mcp.server.http.root-path` (correction §6.3 du rescan 08/12, présente dans le code :
   ConfigProperty `mcpRootPath`). Aucun outil nouveau n'ajoute de route.
3. **Exemptions santé** : `/v1/health`, `/v1/healthz`, `/v1/ready` (probe nginx) + `/q/health*`
   (sondes) — par design, corps non sensibles (statut + files uniquement).
4. **Rappels du rescan 08/12 toujours valables** (mesures réelles de l'époque, non rejouées
   cette nuit — machine Flash) : `/mcp/sse`, DELETE de session, OPTIONS, HEAD couverts ; pas de
   bypass par encodage (`/mcp%2F..%2F`) ; timing du jeton sans fuite exploitable (< 1 % d'écart
   médian mesuré).
5. **Non-régression vérifiée statiquement** : les tests `ApiTokenTest`/`McpRootPathTokenTest`
   sont présents dans l'arbre (existence vérifiée ce soir ; leur couverture avec/sans jeton
   est un acquis du rescan 08/12 §1.3, non rejoué cette nuit) ; aucun changement de filtre
   dans les commits v0.3 (`1ad1d26`, `a8bfa21` — `git show --stat` vérifié ce soir : zéro
   fichier Filter/Token touché).

**Verdict §5 :** rien à faire. ✔

---

## 6. CVE / dépendances — veille datée (toutes les URLs consultées le 2026-12-13)

**Confirmation plan : aucune dépendance ajoutée en v0.3.** `git diff v0.2.1..HEAD -- pom.xml` →
vide (vérifié 2026-12-13 00:15 CET). Épinglages inchangés : Quarkus 3.40.1.2, quarkus-mcp-server
2.1.0, ORT 1.32.0, Netty 4.1.142.Final (netty-bom importé AVANT quarkus-bom — le fix P1 du
08/12), DJL tokenizers 0.40.0.

| Composant (épinglé) | CVE / fait récent | Verdict au 2026-12-13 |
|---|---|---|
| Netty **4.1.142.Final** | **CVE-2026-147409** (race `AdaptivePoolingAllocator`, pub 2026-12-10) et **CVE-2026-147406** (fd leak kqueue half-close, pub 2026-12-10) — toutes deux « addressed in 4.1.142 / 4.2.22 » (cybersecurity-help.cz, <https://www.cybersecurity-help.cz/vdb/vulns/177540/> et <https://www.cybersecurity-help.cz/vdb/vulns/177541/>) | **Corrigé** : nous sommes exactement sur 4.1.142.Final. L'épinglage du 08/12 absorbe les CVE publiées 2 jours après. ✔ |
| quarkus-mcp-server **2.1.0** | **CVE-2026-149279** (ReDoS sur les URI templates des `@Resource`, pub 2026-12-10 — CIRCL : <https://vulnerability.circl.lu/vuln/CVE-2026-149279>) | **Inapplicable aujourd'hui** : l'exposition exige ≥ 1 resource template à 2+ variables séparées par un littéral non-`/` — Jing-Embed ne déclare **aucun** `@Resource` (que des `@Tool`) + jeton requis en remote. **Corrigée dans 2.1.1** (pub 2026-12-10 13:07 UTC, release notes : « core: fix ReDoS in resource template URI matching », <https://api.github.com/repos/quarkiverse/quarkus-mcp-server/releases/tags/2.1.1>). **Recommandation P3** : `mcp.version` 2.1.0 → 2.1.1 à la prochaine fenêtre (même série stable, une ligne pom + 98/98 tests + THIRD-PARTY-NOTICES) — défense en profondeur, pas une urgence. |
| DJL tokenizers **0.40.0** | **CVE-2026-85228** (integer overflow validation de buffer de tenseurs → OOB read, amont CVSS 9.1) — affecté 0.13.0-0.36.0, corrigé 0.37.0+ (bulletin AWS : <https://aws.amazon.com/es/security/security-bulletins/2026-106-aws/>, consulté 2026-12-13) | **Corrigé** : 0.40.0 > 0.37.0. ✔ |
| ONNX Runtime **1.32.0** | **CVE-2026-14647** (OOB read `convPoolShapeInference_opset19`, pub 2026-07-04) — affecte onnx **≤ 1.21.x** (Ubuntu : <https://ubuntu.com/security/CVE-2026-14647>) | **Hors range** (1.32.0 > 1.21.x) + double protection : modèles SHA-256 épinglés fail-closed (un modèle malveillant ne charge pas). ✔ |
| ORT 1.33 (zlib CVE-2026-85091, veille du 08/12) | Maven Central consulté le 2026-12-13 : `latest = 1.32.0` (<https://repo1.maven.org/maven2/com/microsoft/onnxruntime/onnxruntime/maven-metadata.xml>) ; PR de préparation #34096 toujours ouvert | **1.33 toujours non publié** → veille maintenue, non corroborée localement (08/12), chemin d'attaque non atteignable (pas de gzprintf non-bloquant). Aucun blocage. |
| Quarkus **3.40.1.2** | **3.40.2** sortie (LTS maintenance) : corrige CVE-2026-121837 (REST Data **Panache**) + CVE-2026-111108 (Apache **Kafka**) (<https://quarkus.io/blog/quarkus-3-40-2-released/>) | **Non applicables** : ni Panache ni Kafka dans notre arbre (pom vérifié). 3.40.1.2 intègre déjà Jackson **2.21.8** (fix CVE-2026-110879 + les 6 CVE de la fournée 2.21.8 : CVE-2026-89407/89425/68497/83557/19032/91777 — blog officiel 3.40.1.2, <https://quarkus.io/blog/quarkus-3-40-1-2-released/>). ✔ Upgrade 3.40.2 = optionnel, hors critique. |
| Brotli4j 1.24.0 (transitif) | CVE-2026-111497 | **Corrigé** (acquis rescan 08/12 §4.1 — 1.24.0 = version corrigée). ✔ |

**Verdict §6 :** aucune CVE active sur notre épinglage au 2026-12-13 ; deux actions de fond de
tunnel (MCP 2.1.1, veille ORT 1.33), aucune ne bloque le 14/12.

---

## 7. Secrets / hygiène (re-vérifié ce soir)

1. **Repo : propre.** `git grep -E 'api[-_]?key|secret|password|passwd|pwd|token' '=' <valeur≥8>`
   sur les fichiers suivis → **0 hit** (2026-12-13). Les seules occurrences de `token` restent
   les filtres et leurs tests (acquis 08/12 §4.4, re-confirmé).
2. **Hors repo — action Thomas rappelée** : le mot de passe Gitee a été affiché en clair dans
   des captures d'écran (plan §3 Axe 3 item 4) → **le changer** (settings Gitee → mot de passe,
   nouveau en Proton Pass + papier), indépendamment du lancement.
3. **Rappels sécurité transverses non liés à v0.3** (inchangés) : jamais de secret dans les
   chats (placeholders `A-REMPLACER-*`) ; `.bench-lock` reste untracked (jamais commité) ;
   identité publique « Thomas Jing ».

---

## 8. Synthèse des recommandations classées

| # | Priorité | Action | Qui / quand |
|---|---|---|---|
| 1 | P3 | `mcp.version` 2.1.0 → **2.1.1** (fix ReDoS MCP, inapplicable mais gratuit) | lead + Flash, prochaine fenêtre de commit (pas dans la nuit du lancement) |
| 2 | P2 | Mesurer le pire cas rerank MCP + concurrence (protocole §3.5) | Flash cette nuit si possible, sinon après le 14/12 |
| 3 | P2 | Après mesure : sémaphore dédié au rerank ou `@RunOnVirtualThread` + doc du coût dans la description de l'outil | après le 14/12 |
| 4 | P3 | Tronquer l'écho de `encoding_format` invalide à ~64 chars dans le 400 | avec la fournée v0.3.1 |
| 5 | P3 | Rejet anticipé de `input` au 65ᵉ élément (avant de construire la liste complète) | avec la fournée v0.3.1 |
| 6 | Veille | ORT 1.33 (zlib) — vérifier Maven Central à chaque passe ; Quarkus 3.40.2 optionnel | mensuel |
| 7 | Thomas | Changer le mot de passe Gitee (affiché en captures) | lundi 14/12, 5 min |
| 8 | Docs | Documenter la borne sparse réelle (min(max-tokens, 2048) = 512 par défaut) au README EN/ZH | avec le patch README v0.2.2 (axe design) |

---

## Sources web consultées le 2026-12-13 (règle : URL + date)

- Doc officielle quarkus-mcp-server 2.1.x (execution model, détection auto blocking) :
  <https://docs.quarkiverse.io/quarkus-mcp-server/2.1.x/concepts-architecture.html>
- Vert.x worker pool défaut 20 : <https://vertx.io/docs/4.5.36/apidocs/io/vertx/core/VertxOptions.html>
  et <https://cn.quarkus.io/version/3.40/guides/vertx-reference>
- CVE-2026-149279 : <https://vulnerability.circl.lu/vuln/CVE-2026-149279> ; fix 2.1.1 :
  <https://api.github.com/repos/quarkiverse/quarkus-mcp-server/releases/tags/2.1.1> ; BOM MCP :
  <https://repo1.maven.org/maven2/io/quarkiverse/mcp/quarkus-mcp-server-bom/maven-metadata.xml>
- CVE-2026-147409 / CVE-2026-147406 (Netty) :
  <https://www.cybersecurity-help.cz/vdb/vulns/177540/> et <https://www.cybersecurity-help.cz/vdb/vulns/177541/>
- CVE-2026-85228 (DJL) : <https://aws.amazon.com/es/security/security-bulletins/2026-106-aws/>
- CVE-2026-14647 (ORT) : <https://ubuntu.com/security/CVE-2026-14647>
- ORT versions Maven Central : <https://repo1.maven.org/maven2/com/microsoft/onnxruntime/onnxruntime/maven-metadata.xml>
- Quarkus 3.40.1.2 : <https://quarkus.io/blog/quarkus-3-40-1-2-released/> ; Quarkus 3.40.2 :
  <https://quarkus.io/blog/quarkus-3-40-2-released/>

*Rapport statique (aucune mesure locale — machine = session Flash). Les verdicts « vérifié en
réel » cités proviennent du rescan du 2026-12-08 (acquis) ou sont explicitement marqués
« à mesurer ».*

*Agent sécurité — session Pro, 2026-12-13.*
