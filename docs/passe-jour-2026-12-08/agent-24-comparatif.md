# Passe jour 2026-12-08 — Axe Performance : 1re passe comparative RÉELLE (Jing-Embed vs concurrents CPU)

**Agent :** agent-24 (expérimentateur, axe performance)
**Date :** 2026-12-08 (mesures 13:24–21:30, toutes horodatées ISO dans les JSON bruts)
**Machine :** AMD Ryzen 5 7520U (Family 23 Model 160, Zen 2 « Mendocino » — **4 cœurs physiques / 8 logiques, AVX2, SANS AVX-512**), 16 Go RAM, Windows 10 Home, JDK 25.0.3 (Adoptium), Node 24.14.0, Python bundled DSH 3.12.14, commit git `a444c70`.
**Règle respectée :** rien n'affirmé sans mesure (date + machine + commande + JSON brut). Aucune modification de code source. Tous les fichiers de campagne sont sous `docs/passe-jour-2026-12-08/data/`.

---

## 1. Verdict exécutif

1. **Jing-Embed est, sur cette machine et à cette date, le plus rapide des 3 serveurs mesurés** : 3,4–7,1 textes/s en boucle fermée (batch 1) contre **1,1–1,7 textes/s pour CrispEmbed** (Q8_0) — soit ≈ **3 à 6× d'avance** — avec zéro rejet sur 2×256 requêtes à 64 conc (p99 9,1 s) là où CrispEmbed dépasse 70 s de p99 et perd des requêtes dès 64 conc.
2. **Le gap structurel confirmé par mesure** : Jing-Embed mutualise les requêtes concurrentes (8 simultanées servies en 2 vagues de ~1 s, contrôle mesuré) ; CrispEmbed **sérialise tout** (modèle verrouillé : 8 requêtes batch-8 = 8× ~4 s, p50 33 s).
3. **Précision prouvée, pas seulement revendiquée** : le dense servi par le serveur Jing est **identique au cosinus 1,000000** à l'exécution onnxruntime du même `model_quantized.onnx` en Python (60 textes FR/EN/ZH). L'écart Jing-int8 ↔ Crisp-Q8_0 est de **cos ≈ 0,983** — les deux espaces « bge-m3 dense » ne sont **pas interchangeables** (< 0,999) : toute comparaison de qualité doit le déclarer.
4. **Deux limites produit mesurées** (documentées §7, correctifs proposés, non appliqués) : le REST/MCP de Jing n'expose que le dense (les 3 sorties existent dans le moteur mais aucune surface HTTP ne les sert) ; la config alternative `repo=BAAI/bge-m3` (fp32) changerait silencieusement l'espace d'embedding (cos 0,98 mesuré).
5. **Non livré ce soir (délai, pas échec technique)** : Ollama (zip portable v0.40.21 téléchargé, non lancé — budget), fastembed (installé, modèle 2,1 Go non téléchargé — réseau dégradé le soir), référence fp32 torch (checkpoint BAAI/bge-m3 incomplet, réseau passé de 2,5 à ~0,7 Mo/s). TEI reste la 2e passe (WSL2, risque SIGILL AVX-512 documenté par l'audit de nuit).

---

## 2. Protocole (identique pour tous les moteurs)

- **Texte** : 1 phrase française type RAG (~29 tokens, texte de `scripts/bench.js` v2) ; batch 1 sauf scénarios b8/b64 (8/64 textes par requête).
- **Matrice par serveur** : boucle fermée c16 (128 req, 2×) et c64 (256 req, 2×) ; lots b8 (2×) et b64 (1×) ; open-loop à 6 / 9,5 / 12 req/s (120 req, 2× chacune) ; warmup 50 req partout (jetées de la distribution) ; timeout client 70 s.
- **Instrument** : `scripts/bench.js` v2 (non modifié) ; RSS échantillonné toutes les 300 ms pendant le run c64 (pic) + relevé au repos ; machine contrôlée à **4,5 % CPU sur 4 s** avant la matrice Jing (propre).
- **Versions épinglées** : Jing = jar construit le 2026-12-08 12:16 (commit a444c70), modèle `gpahal/bge-m3-onnx-int8/model_quantized.onnx` (SHA-256 `16de7ea1…250bcb` vérifié = config épinglée) ; CrispEmbed v0.17.21 (release 2026-11-24, zip CPU officiel SHA-256 `49dd1ad4…a4619` = digest GitHub, GGUF `bge-m3-heads-q8_0-enc0-15-f16.gguf` 763 Mo SHA-256 `3379a216…1ee0c`) ; Python : onnxruntime 1.32.0, numpy 2.3.5, tokenizers 0.22.1 (31 wheels PyPI, SHA-256 consignés dans `agent-24-wheels-meta.json`).
- **Commandes** : Jing = `java -Xms256m -Xmx1g -XX:MaxDirectMemorySize=512m -XX:MaxMetaspaceSize=256m -XX:+ExitOnOutOfMemoryError -Djava.awt.headless=true -Djingembed.model.dir=…\.models -jar target\quarkus-app\quarkus-run.jar` ; Crisp = `crispembed-server.exe -m <gguf> --host 127.0.0.1 --port 8849` ; Python = exécution in-process onnxruntime (intra-op 7, comme Jing), déclarée comme telle.
- **Verrou** : `.bench-lock` acquis/libéré dans chaque appel (mode single-call imposé par le sandbox) ; jamais plus d'un serveur à la fois ; chaque serveur tué par **son propre PID** et vérifié mort.

---

## 3. Résultats Jing-Embed (int8, référence propre 13:24–13:32, machine à 4,5 % CPU)

| Scénario | Débit (textes/s) | p50 | p99 | Erreurs/rejets |
|---|---|---|---|---|
| Fermé c16 (r1/r2) | **3,70 / 3,44** | 2,80 s / 2,71 s | 5,40 s / 3,86 s | 0 |
| Fermé c64 (r1/r2) | **6,52 / 7,05** | 7,42 s / 7,05 s | 9,10 s / 8,15 s | 0 |
| Lot de 8 (r1/r2) | **7,12 / 6,20** | 7,73 s / 8,32 s | 9,09 s / 11,01 s | 0 |
| Lot de 64 | **7,34** (16 lots en 122 s = 7,6 s/lot) | 7,51 s | 8,57 s | 0 |
| Open-loop 6 req/s | goodput 3,49 / 3,14, **p50 225 / 230 ms** | — | 4,4 s | 0 (sous le plafond) |
| Open-loop 9,5 req/s | p50 6,36 s / 1,82 s | — | 9,70 s / 2,60 s | 0 (file qui se remplit) |
| Open-loop 12 req/s | p50 4,78 s / 3,78 s, goodput ≈ 5,0–5,2 t/s | — | 6,86 s / 5,28 s | 0 |

- **Capacité open-loop ≈ 5,2–5,3 textes/s** (batch 1, ce texte) ; le genou est **entre 6 et 9,5 req/s**.
- **Batching dynamique actif et mesuré** : 8 requêtes simultanées servies en 2 vagues (~964 + ~2044 ms, total 2047 ms) au lieu de 8× ~300 ms sérialisés ; 5 séquentielles : 846 / 317 / 270 / 282 / 355 ms.
- **RSS** : pic **1242 Mo** pendant c64 ; ~1175–1210 Mo au repos (modèle chargé). Aucun rejet, aucun timeout (p99 ≪ wait-ms 60 s), serveur tué proprement par PID.

## 4. Résultats CrispEmbed v0.17.21 (Q8_0-mixte, 3 têtes chargées)

- **`GET /health`** : `{"status":"ok","dim":1024,"layers":24,"vocab":250002,"sparse":true,"colbert":true,…}` — les 3 têtes sont **chargées**.
- **Format de réponse documenté** (échantillons bruts dans `data/`) : `/v1/embeddings` = forme OpenAI (`data[].embedding`, `usage.prompt_tokens`) ✓ ; `/embed` = `{"embeddings": [[…1024 floats…]]}` — **dense SEUL** : sparse/colbert ne sont pas renvoyés par `/embed` par défaut (la CLI et la C-API les exposent, pas la route HTTP testée) ; `/api/embed` = compatibilité Ollama ✓ ; **aucune authentification** (Jing en a une, optionnelle).
- **Débits** : c16 = **1,44 / 1,44 t/s** (p50 2,9 s) ; c64 = **1,58 / 1,33 t/s** avec **p99 ≈ 70 s et ~15 requêtes perdues par run** (timeouts) ; b8 = 1,42 / 1,63 t/s (p50 33–34 s — sérialisation totale : 8 requêtes × ~4 s) ; b64 = 1,65 t/s (34 s/requête) ; open-loop 6/9,5/12 = **1,07–1,12 t/s** avec p50 34–41 s (la file explose dès 6 req/s).
- **RSS** : pic 806 Mo (modèle Q8_0-mixte : couches 0–15 en f16) — plus léger que Jing mais **~4–6× plus lent** sur ce CPU. Threads ggml = défaut (non exposé sur la CLI) : hypothèse 4 threads physiques vs 7 (cœurs−1) chez Jing — à confirmer en 2e passe.

## 5. Résultats Python (bundled DSH 3.12.14, in-process, intra-op 7)

| Pôle | Batch | p50 | Débit |
|---|---|---|---|
| onnxruntime **int8** (mêmes poids que Jing) | 1 | **240 ms** | 3,56 t/s |
| onnxruntime int8 | 8 | 1243 ms | 6,02 t/s |
| onnxruntime **fp32** (export Optimum BAAI/bge-m3) | 1 | **344 ms** | 2,82 t/s |
| (corpus 60 textes int8) | 1 | ~160 ms/texte | 9,42 s pour 60 |

- **Lecture honnête** : en batch 1 solo, le serveur Jing (~270–355 ms) colle à l'exécution onnxruntime pure (240 ms) — l'emballage Java/HTTP ne coûte presque rien ; le gain de Jing vient du **batching dynamique sous concurrence** (les requêtes simultanées sont mutualisées, Crisp les sérialise).
- fp32 ≈ ×1,43 plus lent que int8 à batch 1 (344 vs 240 ms) — coût mesuré de la précision sur cette machine.
- **Non mesurés ce soir** : fastembed 0.9.1 (installé ; modèle Qdrant/bge-m3 2,1 Go non téléchargé — réseau dégradé) ; torch fp32 (checkpoint incomplet, voir §6). Statuts consignés « installé non mesuré » avec cause.

## 6. Précision (corpus 60 textes : 20 FR / 20 EN / 20 ZH, cosinus dense)

| Paire | EN | FR | ZH |
|---|---|---|---|
| **Jing REST int8 ↔ onnxruntime int8 (mêmes poids)** | **1,000000** | **1,000000** | **1,000000** |
| Jing int8 ↔ CrispEmbed Q8_0 | 0,984212 | 0,982537 | 0,983109 |
| Crisp Q8_0 ↔ onnxruntime int8 | 0,984212 | 0,982537 | 0,983109 |

- La paire 1 valide **toute la chaîne** (tokenisation + inférence + HTTP) : le serveur sert exactement l'export int8 épinglé.
- La paire 2/3 : **0,983** = différence systématique de recette/quantification entre lignées (Crisp publie ≥ 0,9996 pour Q8_0 **vs son propre** F32 ; nos deux lignées divergent de ~1,7 point de cos). **Ne jamais mélanger les deux espaces dans un même index** ; toute comparaison « qui est le plus fidèle à fp32 » exige la référence torch fp32 (non livrée ce soir — téléchargement à relancer, le script vérifie le SHA-256 LFS).
- Constat documenté : l'export Optimum local (`sentence_embedding`, mean-pooling) n'est **pas** l'espace dense FlagEmbedding (cos 0,9805 vs int8, mesuré) — il ne peut pas servir de référence fp32.

## 7. Tableau « où sommes-nous classés » (même machine, mêmes textes, 2026-12-08)

| Outil | Précision | c16 | c64 | p50 c16 | RSS pic | 3 têtes HTTP | Statut |
|---|---|---|---|---|---|---|---|
| **Jing-Embed int8** (Java/ORT, 1 binaire) | int8, cos 1,0 vs export | **3,4–3,7 t/s** | **6,5–7,1 t/s** | **2,7–2,8 s** | 1,24 Go | dense seul (3 sorties dans le moteur) | **MESURÉ** |
| CrispEmbed Q8_0 (C++/ggml, 1 binaire) | Q8_0-mixte, cos 0,983 vs Jing | 1,44 t/s | 1,3–1,6 t/s (pertes à 64 conc) | 2,9 s | 0,81 Go | dense seul sur /embed (sparse/colbert chargés) | **MESURÉ** |
| onnxruntime int8 (Python, mêmes poids) | int8 | — (in-process) | — | 240 ms solo | ~1 Go | 3 sorties ONNX | **MESURÉ** |
| onnxruntime fp32 (Python, export Optimum) | fp32 | — | — | 344 ms solo | — | — | **MESURÉ** |
| Ollama bge-m3 (F16) | F16, dense seul | non mesuré | non mesuré | — | — | dense seul (doc) | zip v0.40.21 téléchargé, non lancé (budget) |
| fastembed 0.9.1 | quantifié (défaut) | non mesuré | non mesuré | — | — | dense seul | installé, modèle non téléchargé (réseau) |

**Classement honnête de ce soir** : Jing-Embed **n°1 des serveurs mesurés** sur cette machine (×3–6 sur CrispEmbed, ≈ parité avec l'inférence pure en solo, ×4 par batching en concurrence). « Parmi les plus rapides du monde » : **non démontrable sur une seule machine** — TEI (le concurrent structurel, batching par tokens) et Ollama restent à mesurer, et la reproduction externe doit être invitée avec ce protocole.

## 8. Incidents datés (transparence obligatoire)

- **12:56–12:59** : 1re matrice Jing polluée par de la charge externe (java étranger démarré 12:59:59, CPU ~5 cœurs) → archivée telle quelle dans `data/polluted-jing/` (preuve, jamais recyclée).
- **12:57:35** : mon 1er serveur (PID 25344) tué par un kill-all java extérieur (aucun hs_err) — le lead a tranché : **on ne tue que SON PID**, campagne en un seul appel pwsh (l'arbre meurt en fin d'appel sandbox). Le « crash c64 » observé à 12:57 était ce kill, pas le produit : la matrice propre (13:24) montre 0 rejet à 64 conc.
- **12:59:58** : `.bench-lock` réécrit vide par un tiers (convention différente) → conséquence de la même ambiguïté, purgée par le lead.
- **19:47** : verrou orphelin (ma session suspendue entre appels : gaps 18 min → 6 h → 1 h) purgé par le lead — la suspension de session est la cause du retard, pas un blocage technique.
- **Soir** : débit réseau dégradé (2,5 → ~0,7 Mo/s) → checkpoint torch fp32 incomplet (369/2166 Mo) → référence fp32 torch et modèle fastembed reportés.

## 9. Bugs & constats produit (documentés, correctifs proposés — RIEN appliqué)

1. **Les 3 sorties bge-m3 ne sont servies par AUCUNE surface HTTP** : `EmbeddingsResource` renvoie le dense seul ; les MCP tools n'exposent que `embed`/`similarity` (dense). `OnnxEmbeddingEngine` calcule pourtant sparse/colbert (commentaires lignes ~182/336). Correctif proposé : un paramètre `encoding_format` (à la TEI) ou une route `/v1/embeddings` étendue `sparse`/`colbert` — sinon le positionnement « 3 sorties » reste non démontrable par l'API (constat symétrique chez CrispEmbed : `/embed` ne renvoie que le dense).
2. **La config alternative `jingembed.model.repo=BAAI/bge-m3` (fp32) change d'espace d'embedding en silence** : l'export Optimum n'expose pas `dense_vecs` → le moteur retombe sur `token_embeddings` [n,seq,1024] avec pooling CLS = cos 0,98 vs l'int8, alors que les commentaires de config la présentent comme « qualité de référence ». Correctif : refuser cette config (fail-fast) ou documenter l'espace, et vérifier `inferDim` sur un tenseur 3D.
3. **JDK 25 + ORT** : warning « restricted method `System::load` » au démarrage (ORT 1.32.0 natif) — ajouter `--enable-native-access=ALL-UNNAMED` au launcher avant qu'un JDK futur ne bloque le chargement.
4. **Mineur** : `corpus-rest.mjs`/`control.mjs` (mes scripts, pas le produit) avaient 2 bugs corrigés pendant la campagne (commentaire `#` en tête de .mjs ; `require` + top-level await) — rappel utile : valider un instrument par un run réel (leçon déjà en mémoire).

## 10. Suite recommandée (2e passe)

1. **TEI CPU** (WSL2/Docker, image `cpu-1.10` + `MKL_ENABLE_INSTRUCTIONS=AVX2`) — le vrai concurrent structurel ; risque SIGILL documenté.
2. **Ollama** : ~20 min restantes (dézipper `data/ollama/ollama-windows-amd64.zip`, `OLLAMA_MODELS` local, `serve` + `pull bge-m3` 1,2 Go, même matrice via `/v1/embeddings`).
3. **Référence fp32** : relancer `download-torch.mjs` (vérification SHA LFS incluse) puis `fp32-reference.py embed/bench` — cos int8↔fp32 (attendu ≥ 0,999) et sparse/colbert des deux côtés.
4. **Publier ce protocole + ces chiffres bruts** (machine décrite, versions épinglées) et inviter la reproduction — c'est la seule voie honnête vers « du monde ».

---

**Données brutes** (toutes sous `docs/passe-jour-2026-12-08/data/`) : `jing-*.json` (13 runs propres), `jing-control.json`, `jing-corpus.json`, `crisp-*.json` (runs + échantillons d'endpoints + corpus), `crisp-embed-sample-raw.json`, `py-int8-*.json`, `py-fp32-b1.json`, `py-int8-corpus.json`, `precision-matrix.json`, `corpus-precision.json`, `agent-24-wheels-meta.json`, `agent-24-download-meta.json`, `polluted-jing/` (runs pollués archivés), logs serveurs (`jing-server*.log`, `crisp-server.log`).
