# TEI — Rapport de recherche (passe Excellence Jing-Embed, marche 1 : mesurer l'écart de preuve)

- **Agent** : tei-recherche
- **Date de toutes les consultations** : 2026-12-10 (Europe/Paris)
- **Méthode** : web uniquement (web_search, web_fetch, API GitHub / HuggingFace publiques). Aucune commande locale, aucune modification de code.
- **Règle appliquée** : chaque fait porte sa source (URL) ; tout ce qui n'est pas vérifiable est marqué « à vérifier ».
- **Sources machine** : [tei-recherche-sources.json](data/tei-recherche-sources.json) (26 entrées).

---

## Verdict exécutif (10 lignes)

1. Dernière version stable TEI : **v1.10.1**, publiée le **2026-12-02** ; l'image CPU x86_64 à épingler est **`ghcr.io/huggingface/text-embeddings-inference:cpu-1.10.1`** (les tags `cpu-1.10` et `cpu-latest` bougent avec les patchs).
2. bge-m3 (XLM-RoBERTa) est **servi par TEI, dense uniquement** : le pooling CLS officiel est lu automatiquement depuis `1_Pooling/config.json` du modèle ; sparse/ColBERT ne sont pas supportés (PR en attente, non mergé).
3. Le Dockerfile CPU de `main` force bien `MKL_ENABLE_INSTRUCTIONS=AVX512_E4` + `LD_PRELOAD=libfakeintel.so` — mais **aucune issue TEI ne rapporte de SIGILL sur AMD sans AVX-512** ; les pannes AMD documentées étaient des erreurs SGEMM, **corrigées** (PR #715 mergé le 2025-09-09).
4. L'override `-e MKL_ENABLE_INSTRUCTIONS=AVX2` est **plausible mais non documenté officiellement** → à valider sur place ; plan B documenté : build local `cargo install` (`-F ort` portable, ou `-F mkl` natif sûr sur cette machine).
5. `POST /v1/embeddings` est OpenAI-compatible et **satisfait bench.js v2 tel quel** : `input` seul champ requis, réponse `data[].embedding` + `usage.prompt_tokens` (spec OpenAPI 1.10.1).
6. Sur amd64, TEI chargera l'**export ONNX du repo bge-m3 via ONNX Runtime** (le repo contient `onnx/model.onnx`), fallback Candle — et ORT **plafonne le batch à 8 séquences** (code source), contre 64 pour Jing : écart d'équité à documenter dans la mesure.
7. Threads : `RAYON_NUM_THREADS=8` (ENV de l'image), ORT intra-op = `num_cpus::get()` ; levier principal : `--max-batch-tokens` (défaut 16384) et `--max-client-batch-size` (défaut 32).
8. Téléchargement modèle : public sans token, `pytorch_model.bin` = 2 271 145 830 o (~2,3 Go), export ONNX ≈ 2,27 Go → ~8 min à 5 Mo/s ; volume à monter sur **`/data`** (`HUGGINGFACE_HUB_CACHE=/data`).
9. Repères datés : 4 vCPU « laptop-class » + bge-m3 + cpu-1.7 → 50–150 RPS, p50 ≈ 250 ms (tiers, 2026-05) ; AWS t3a.2xlarge + Qwen3-0.6B (avant fix MKL) → 0,79 req/s (2025-06).
10. Troncature : bge-m3 servi avec **max 8192 tokens/requête** ; il n'existe **pas de flag serveur « force 512 »** dans l'interface CLI publique — parité 512 à assurer côté protocole de mesure, pas côté TEI.

---

## Q1 — Version et image CPU à épingler

**Dernière version stable** : `v1.10.1`, `published_at` 2026-12-02 (créée 2026-12-02T10:20Z). Précédentes : v1.10.0 (2026-11-25), v1.9.4 (2026-09-15), v1.9.3 (2026-03-23) ([API releases](https://api.github.com/repos/huggingface/text-embeddings-inference/releases?per_page=8), consulté 2026-12-10). La v1.10.1 contient notamment « Fix `config.json` compatibility with Transformers v5 » et « Fix mean pooling in mixed pooled and raw Candle batches ».

**Tags d'images CPU (ghcr.io)** — l'API packages GitHub exige un token (401 constaté sur l'URL fournie par le lead, [API packages](https://api.github.com/orgs/huggingface/packages/container/text-embeddings-inference/versions), consulté 2026-12-10) ; la liste fiable vient donc de deux sources publiques :
- La **convention de publication** du workflow officiel : pour chaque variante, tags semver `{prefix}{version}`, `{prefix}{major}.{minor}`, `{prefix}latest`, `{prefix}sha-{7car.}` (+ suffixes `-grpc`) ([build.yaml](https://raw.githubusercontent.com/huggingface/text-embeddings-inference/main/.github/workflows/build.yaml), consulté 2026-12-10) ;
- La variante CPU = `imageNamePrefix: "cpu-"`, Dockerfile = `Dockerfile` (racine), publiée en `linux/amd64` ; variantes proches : `cpu-arm64-*` (aarch64) et `cpu-ipex-*` (Dockerfile-intel, **destiné aux CPU Intel**, pas à notre Ryzen) ([matrix.json](https://raw.githubusercontent.com/huggingface/text-embeddings-inference/main/.github/workflows/matrix.json), consulté 2026-12-10).

Tags CPU attendus pour la 1.10.1 : `cpu-1.10.1`, `cpu-1.10`, `cpu-latest`, `cpu-sha-e5bae87`, et leurs `-grpc`. Le README et la doc HF référencent officiellement `cpu-1.10` ([README](https://raw.githubusercontent.com/huggingface/text-embeddings-inference/main/README.md), [doc supported_models](https://huggingface.co/docs/text-embeddings-inference/supported_models), consultés 2026-12-10).

**Recommandation** : épingler **`ghcr.io/huggingface/text-embeddings-inference:cpu-1.10.1`** (reproductibilité maximale, tag immuable en pratique — chaque release ne republie pas un même tag patch). `cpu-1.10` reste pertinent et à jour (il suit les patchs de la branche 1.10) mais bouge : pour une campagne datée et reproductible, préférer le patch exact. Éviter `cpu-latest` (mouvant). L'image CPU n'est pas multi-arch (amd64 uniquement ; l'aarch64 a son propre tag).

---

## Q2 — AVX-512 / MKL dans l'image CPU

**Valeur par défaut constatée** dans le Dockerfile CPU (racine `Dockerfile`, branche `main`) :

```
ENV HUGGINGFACE_HUB_CACHE=/data \
    PORT=80 \
    MKL_ENABLE_INSTRUCTIONS=AVX512_E4 \
    RAYON_NUM_THREADS=8 \
    LD_PRELOAD=/usr/local/libfakeintel.so \
    LD_LIBRARY_PATH=/usr/local/lib
```

([Dockerfile](https://raw.githubusercontent.com/huggingface/text-embeddings-inference/main/Dockerfile), consulté 2026-12-10). Le fichier compile aussi une fausse lib `mkl_serv_intel_cpu_true() {return 1;}` (`libfakeintel.so`) pour que MKL croie tourner sur CPU Intel, et copie les `.so` MKL AVX2 **et** AVX512 (`libmkl_vml_avx512`, `libmkl_avx512`…) dans `/usr/local/lib`. Le build embarque les features `ort,candle,mkl,static-linking`.

**Ce que dit l'écosystème :**
- La variable `MKL_ENABLE_INSTRUCTIONS` est un mécanisme Intel documenté : elle force le dispatch oneMKL vers un ISA précis (`AVX2`, `AVX512_E4`…) ([doc Intel](https://www.intel.com/content/www/us/en/docs/onemkl/developer-guide-windows/2026-2/instruction-set-specific-dispatch-on-intel-archs.html), consulté 2026-12-10). Un override `AVX2` est donc sémantiquement correct pour un CPU AVX2-only.
- **Aucune issue TEI ne documente l'override `MKL_ENABLE_INSTRUCTIONS=AVX2` comme parade** : la recherche d'issues sur ce terme ne renvoie qu'une issue ([#636](https://github.com/huggingface/text-embeddings-inference/issues/636), consultée 2026-12-10) où l'auteur a essayé `LD_PRELOAD` et `MKL_DEBUG_CPU_TYPE=5` (vieille variable « force AVX2 ») **sans succès** — mais la cause réelle était un bug de dimensions SGEMM, pas le dispatch AVX-512.
- **Issues SIGILL / illegal instruction** : la recherche `SIGILL` renvoie 2 entrées, toutes deux sur les **builds source** (`target-cpu=native` dans `.cargo/config.toml`) : [#902](https://github.com/huggingface/text-embeddings-inference/issues/902) (binaire construit sur AMD, SIGILL sur Intel via SSE4a `EXTRQ`, 2026-07-28, ouvert) et le PR [#939](https://github.com/huggingface/text-embeddings-inference/pull/939) (« Make native CPU optimizations opt-in », ouvert). `"illegal instruction"` renvoie [#179](https://github.com/huggingface/text-embeddings-inference/issues/179) (2024-03, build GHA générique, fermé depuis). **Aucun SIGILL lié à `AVX512_E4` sur CPU AMD sans AVX-512 n'est rapporté.**
- Les pannes AMD **réellement documentées** sur l'image CPU sont des `Intel MKL ERROR: Parameter 8/13 … SGEMM` (Qwen3 sur t3a.2xlarge, [#636](https://github.com/huggingface/text-embeddings-inference/issues/636), 2025-06-13) : elles ont été **corrigées** par le PR [#715](https://github.com/huggingface/text-embeddings-inference/pull/715) « Fix intel-mkl-src dependency and use static-linking » (**mergé 2025-09-09**, fixe #706, #636, #667, #680), donc présent dans toutes les images ≥ 1.8.x. Le fait que la machine AMD de #636 ait vu des erreurs SGEMM (et non un SIGILL) suggère que MKL, sur CPU sans AVX-512, dégrade son dispatch au lieu d'émettre des instructions AVX-512 — même avec `AVX512_E4` + libfakeintel.

**Conclusion pour Ryzen 7520U (Zen 2, AVX2 only)** : le risque SIGILL est **théorique (plausible mécaniquement) mais non confirmé par l'historique public** ; les échecs AMD connus (SGEMM) sont corrigés dans 1.10.1. La parade `-e MKL_ENABLE_INSTRUCTIONS=AVX2` est **recommandée par prudence** (inoffensive si inutile, elle ne peut que restreindre le dispatch), mais elle est **« à vérifier »** : aucune source officielle TEI ne la documente.

**Alternative si l'override échoue (ou pour éviter MKL entièrement)** — documentée officiellement ([README § Local install](https://raw.githubusercontent.com/huggingface/text-embeddings-inference/main/README.md), [doc local_cpu](https://huggingface.co/docs/text-embeddings-inference/local_cpu), consultés 2026-12-10) :
- `cargo install --path router -F ort` (backend ONNX, recommandé pour x86 ; portable avec `RUSTFLAGS=''`) — bge-m3 a un export ONNX dans son repo, donc utilisable ;
- `cargo install --path router -F mkl` (backend Intel x86) ;
- un build local sur **cette machine** est sûr : `target-cpu=native` ne peut produire que du code AVX2 (le CPU n'a pas AVX-512) — le risque `native` ne concerne que le déploiement croisé entre machines (issues #902/#939).

---

## Q3 — Commande docker run (voir aussi la section finale)

Faits validés pour chaque brique :
- **Port** : l'image définit `ENV PORT=80` → conteneur sur 80, mapping hôte `8090 → 80` correct (toutes les commandes officielles utilisent `-p 8080:80`) ([Dockerfile](https://raw.githubusercontent.com/huggingface/text-embeddings-inference/main/Dockerfile), [README](https://raw.githubusercontent.com/huggingface/text-embeddings-inference/main/README.md), consultés 2026-12-10).
- **Volume cache** : `ENV HUGGINGFACE_HUB_CACHE=/data` → monter le volume sur **`/data`** ; flag CLI équivalent `--huggingface-hub-cache` ([Dockerfile](https://raw.githubusercontent.com/huggingface/text-embeddings-inference/main/Dockerfile), [README § CLI](https://raw.githubusercontent.com/huggingface/text-embeddings-inference/main/README.md), consultés 2026-12-10).
- **Épinglage du modèle** : TEI documente **`--revision <commit-id|branch|refs/pr/N>`** (pas de syntaxe `model-id@sha` documentée). Utilisation réelle confirmée en production : `--model-id BAAI/bge-m3 --revision 5617a9f61b028005a4858fdac845db406aefb181` sur cpu-1.9 ([issue #971](https://github.com/huggingface/text-embeddings-inference/issues/971), consultée 2026-12-10). SHA actuel de `main` du repo bge-m3 : `5617a9f61b028005a4858fdac845db406aefb181` ([API modèle HF](https://huggingface.co/api/models/BAAI/bge-m3), consultée 2026-12-10).
- **Limites CPU/mémoire** : `--cpus` et `--memory` sont des flags Docker standard ; TEI n'a pas de flag propre. Attention : `--cpus` limite le quota CPU mais **ne change pas** `num_cpus` vu par ONNX Runtime (threads intra-op = lecture de `/proc/cpuinfo` de la VM WSL2). `--memory 6g` est raisonnable pour bge-m3 fp32 (~2,3 Go de poids + activations) ; ne pas descendre sous ~4 Go.
- **`--rm` + nom** : `--name tei-bge-m3` et `--rm` (conteneur jetable de campagne) — recommandés, comme `-d` (mode détaché) pour lire les logs via `docker logs -f`.

---

## Q4 — bge-m3 dans TEI : architecture, pooling, dense uniquement

- **Architecture servie** : bge-m3 est un `XLMRobertaModel` (`model_type: xlm-roberta`, config 1024 dims) ([API modèle HF](https://huggingface.co/api/models/BAAI/bge-m3), consultée 2026-12-10) ; TEI supporte explicitement « XLM-RoBERTa models with absolute positions » ([README](https://raw.githubusercontent.com/huggingface/text-embeddings-inference/main/README.md), [doc supported_models](https://huggingface.co/docs/text-embeddings-inference/supported_models), consultés 2026-12-10). **Servi : oui.**
- **Issues bge-m3** : [#141](https://github.com/huggingface/text-embeddings-inference/issues/141) « Support for BAAI/bge-m3 » (2024-01-30, ouvert, 42 👍 — dense fonctionne, le fil traîne pour sparse/ColBERT) ; [#289](https://github.com/huggingface/text-embeddings-inference/issues/289) « splade is not supported for BAAI/bge-m3 » (ouvert) ; [#971](https://github.com/huggingface/text-embeddings-inference/issues/971) : panic `/embed_all` sur l'export ONNX de bge-m3 avec cpu-1.9, **fermée 2026-11-16**, corrigée dans 1.10.0 (PR #977 « Fix token embeddings for ONNX exports with sentence output ») ; [#385](https://github.com/huggingface/text-embeddings-inference/issues/385) (fine-tunés de bge-m3, hors sujet : le modèle officiel marche) ; [#670](https://github.com/huggingface/text-embeddings-inference/issues/670) (OOM CUDA sur turing-1.7, hors CPU).
- **Pooling par défaut** : le flag `--pooling` (valeurs `cls`, `mean`, `splade`, `last-token`) s'applique **sauf** si la config `1_Pooling/config.json` du modèle existe — alors c'est elle qui prime (« If pooling is not set, the pooling configuration will be parsed from the model 1_Pooling/config.json configuration ») ([README § CLI](https://raw.githubusercontent.com/huggingface/text-embeddings-inference/main/README.md), consulté 2026-12-10). Le repo bge-m3 contient `1_Pooling/config.json` avec **`pooling_mode_cls_token: true`** ([fichier brut](https://huggingface.co/BAAI/bge-m3/raw/main/1_Pooling/config.json), consulté 2026-12-10) → **CLS appliqué automatiquement**, conforme au pooling officiel bge-m3. Passer quand même `--pooling cls` explicitement est une ceinture de sécurité sans coût. Nuance : quand TEI passe par l'export ONNX (cas amd64), c'est la sortie `sentence_embedding` du graphe (poolée CLS par l'exporteur officiel) qui est servie — même résultat ([code ort](https://raw.githubusercontent.com/huggingface/text-embeddings-inference/main/backends/ort/src/lib.rs), consulté 2026-12-10).
- **Dense uniquement : confirmé.** Le PR communautaire [#899](https://github.com/huggingface/text-embeddings-inference/pull/899) « Add BAAI/bge-m3 sparse (lexical_weights) support via --pooling m3_sparse » est **ouvert, non mergé**, et écrit noir sur blanc : « Dense bge-m3 already works in TEI (`--pooling cls`)… Today the README/model support reflects "bge-m3, no sparse" ». `--pooling splade` échoue pour bge-m3 (pas de tête MLM) ([#289](https://github.com/huggingface/text-embeddings-inference/issues/289)). ColBERT : aucun support dans les versions actuelles (le fichier `colbert_linear.pt` du repo n'est pas exploité par TEI). → **TEI ne sert que le dense de bge-m3**, comme attendu.

---

## Q5 — Surface API (spec OpenAPI 1.10.1)

Source : [OpenAPI JSON officiel 1.10.1](https://huggingface.github.io/text-embeddings-inference/openapi.json), consulté 2026-12-10 (le README pointe vers le Swagger https://huggingface.github.io/text-embeddings-inference).

**`POST /v1/embeddings`** (« OpenAI compatible route ») :
- Requête : `input` **obligatoire** (string ou tableau) ; `model` **optionnel** (nullable, ignoré/remplacé par `--served-model-name`, défaut = `--model-id`) ; options : `dimensions`, `encoding_format` (`float` | `base64`, défaut `float`), `user`.
- Réponse : `{ "object": "list", "data": [ { "object": "embedding", "embedding": [floats], "index": n } ], "model": "<served-model-name>", "usage": { "prompt_tokens": N, "total_tokens": N } }`.
- **Verdict bench.js v2** : l'instrument qui lit `data[].embedding` et `usage.prompt_tokens` est **satisfait tel quel**. Seul écart possible : si bench.js envoie `model`, TEI l'accepte (champ présent dans le schéma) — aucun blocage. Le corps est en `float` par défaut (pas de `base64`), donc `data[].embedding` est un tableau de nombres.
- Erreurs : `400` (« Batch is empty »), `413` (batch trop grand), `422` (tokenisation), `424` (pas un modèle d'embedding), `429` (surchargé — backpressure `--max-concurrent-requests`), au format OpenAI `{message, code, error_type}`.

**`POST /embed`** (format natif) : requête `{ "inputs": "..." | ["..."], "normalize": bool (défaut true), "truncate": bool (défaut = auto-truncate serveur, true), "truncation_direction": "Right"|"Left", "prompt_name", "dimensions" }` ; réponse = tableau de vecteurs (`[[0.0, …], …]`). Pour bge-m3 servi via l'export ONNX, la réponse native reste une liste de vecteurs denses (1024 dims, normalisés par défaut). Autres routes : `/embed_sparse`, `/embed_all`, `/predict`, `/rerank`, `/similarity`, `/tokenize`, `/decode`, `/metrics`.

**`GET /health`** : 200 (corps vide, « Everything is working fine ») si prêt ; 503 `{"error":"unhealthy","error_type":"unhealthy"}` sinon.

**Troncature / longueur max** :
- bge-m3 dans TEI : **max 8192 tokens par requête** (log constaté « Maximum number of tokens per request: 8192 » avec cpu-1.5, [#408](https://github.com/huggingface/text-embeddings-inference/issues/408), consultée 2026-12-10) — la valeur vient de la config du modèle, pas d'un flag.
- `--auto-truncate` : **true par défaut depuis 1.9.0** (PR #829, [notes de release 1.9.0](https://api.github.com/repos/huggingface/text-embeddings-inference/releases), consultées 2026-12-10) — tronque au plus petit entre `--max-batch-tokens` et le max du modèle.
- **Il n'existe PAS de flag serveur public « force 512 »** : le `--help` et la [doc cli_arguments](https://huggingface.co/docs/text-embeddings-inference/cli_arguments) (consultés 2026-12-10) ne listent ni `--max-input-length` ni équivalent par-input. Les seuls leviers sont `--max-batch-tokens` (tokens **totaux du batch**, dont découle la troncature individuelle) et `--max-client-batch-size` (nb d'inputs par requête, défaut 32). Mettre `--max-batch-tokens 512` forcerait la troncature à 512 **mais plafonnerait aussi tout batch à 512 tokens cumulés** (≈1 texte de 512 par passe) : cela casserait la comparaison de batching. **Recommandation : garder `--max-batch-tokens 16384` (défaut) et assurer la parité 512 dans le protocole de mesure** (textes ≤ 512 tokens envoyés par bench.js — c'est déjà la longueur des jeux de mesure Jing). `--max-client-batch-size 64` pour la parité avec le max 64 textes de Jing.

---

## Q6 — Téléchargement du modèle et cache

- **Public, sans token : confirmé** (`private: false`, `gated: false` ; ~37,8 M téléchargements) ([API modèle HF](https://huggingface.co/api/models/BAAI/bge-m3), consultée 2026-12-10).
- **Tailles exactes** ([API tree HF](https://huggingface.co/api/models/BAAI/bge-m3/tree/main?recursive=true), consultée 2026-12-10) :
  - `pytorch_model.bin` = 2 271 145 830 o ≈ **2,27 Go** (fp32) — chemin Candle ;
  - `onnx/model.onnx` = 724 923 o + `onnx/model.onnx_data` = 2 266 820 608 o ≈ **2,27 Go** — chemin ONNX Runtime (celui qui sera tenté en premier sur amd64) ;
  - tokenizer ≈ 17,1 Mo ; `sparse_linear.pt` 3,5 Ko ; `colbert_linear.pt` 2,1 Mo (non utilisés par TEI).
- **Durée à ~5 Mo/s** : ~2,3 Go → ≈ 455 s ≈ **8 min** par chemin ; si les deux chemins étaient téléchargés (ORT échoue puis Candle), ≈ 15 min. Budget réaliste : **30–45 min** de timeout pour être large (incluant le pull de l'image, dont la taille n'est pas vérifiée — « à vérifier »).
- **Cache entre deux runs** : le conteneur télécharge dans `HUGGINGFACE_HUB_CACHE=/data` (structure `models--BAAI--bge-m3/snapshots/<sha>/…`). Monter un volume sur `/data` évite tout re-téléchargement : en Docker Desktop WSL2, soit un **bind mount** (`-v "C:\Users\thoma\tei-cache:/data"` — simple, inspectable, I/O plus lente), soit un **volume nommé** (`-v tei-cache:/data` — meilleure perf, moins inspectable). Le README officiel recommande exactement ce pattern (`-v $volume:/data`) ([README](https://raw.githubusercontent.com/huggingface/text-embeddings-inference/main/README.md), consulté 2026-12-10). Le cache est réutilisé tel quel entre deux runs avec `--revision` identique ; noter que le cache inclura les fichiers téléchargés par les deux backends si les deux chemins sont parcourus.

---

## Q7 — Threads, concurrence, équité avec Jing-Embed

- **Rayon (backend Candle)** : `RAYON_NUM_THREADS=8` est l'ENV **par défaut de l'image** ([Dockerfile](https://raw.githubusercontent.com/huggingface/text-embeddings-inference/main/Dockerfile), consulté 2026-12-10). Machine cible : 4 cœurs physiques / 8 logiques → 8 est le bon défaut.
- **ONNX Runtime (backend amd64 effectif)** : threads intra-op fixés dans le code à `with_intra_threads(num_cpus::get())` = nombre de CPU logiques vus par le conteneur (8 sur cette machine) ([code ort](https://raw.githubusercontent.com/huggingface/text-embeddings-inference/main/backends/ort/src/lib.rs), consulté 2026-12-10). Aucune ENV TEI documentée pour le réduire ; `--cpus` limite le quota mais pas `num_cpus`.
- **Tokenisation** : `--tokenization-workers`, défaut = nombre de cœurs ([README § CLI](https://raw.githubusercontent.com/huggingface/text-embeddings-inference/main/README.md), consulté 2026-12-10).
- **Batching dynamique** : TEI annonce « Token based dynamic batching » ([README](https://raw.githubusercontent.com/huggingface/text-embeddings-inference/main/README.md)) ; le regroupement est piloté par la file (`te_queue_size`, les requêtes restent en file jusqu'au dispatch du batch — PR #936, [release 1.10.0](https://api.github.com/repos/huggingface/text-embeddings-inference/releases), consultée 2026-12-10). **Le délai exact de regroupement inter-requêtes (équivalent du 2 ms de Jing) n'est pas documenté publiquement → « à vérifier »** ; observable via `te_request_queue_duration` ([doc metrics](https://huggingface.co/docs/text-embeddings-inference/metrics), consultée 2026-12-10).
- **Boutons principaux** : `--max-concurrent-requests` (défaut 512, backpressure), `--max-batch-tokens` (défaut 16384), `--max-batch-requests` (aucun défaut), `--max-client-batch-size` (défaut 32).
- **Écart d'équité majeur à documenter** : le backend ORT impose `max_batch_size = Some(8)` — **un batch d'inférence ≤ 8 séquences sur CPU** ([code ort](https://raw.githubusercontent.com/huggingface/text-embeddings-inference/main/backends/ort/src/lib.rs), consulté 2026-12-10 ; confirmé par un tiers : « Backend does not support a batch size > 8 on CPU » ([wiki Harbor](https://github.com/av/harbor/wiki/2.2.26-Backend-Text-Embeddings-Inference), consulté 2026-12-10)). Jing regroupe jusqu'à 64 textes. Un `--max-client-batch-size 64` reste utile (une requête = 64 inputs, découpée en passes de ≤8), mais la mesure devra noter que TEI CPU plafonne sa taille de batch matérielle à 8 (vs 64 pour Jing), et que le backend Candle n'a pas cette limite (variante possible si l'ORT pose problème).
- **Recommandation équité** : laisser `RAYON_NUM_THREADS` à 8 (défaut), ne pas mettre de `--cpus` au premier run (laisser TEI voir les 8 logiques comme Jing voit ses 7 threads intra-op + I/O — écart d'1 thread, documenté), `--max-client-batch-size 64`, `--max-batch-tokens 16384` (défaut). Variante de parité stricte : `-e RAYON_NUM_THREADS=7` (n'affecte que Candle, pas ORT).

---

## Q8 — Points de repère publics datés (CPU)

- **bge-m3 + TEI cpu-1.7, tiers caura-ai (docs v2.0.0, commit du 2026-05-04)** : 4 vCPU « laptop-class (M-series, Ryzen 7…) » → 50–150 RPS, p50 ≈ 250 ms (single-call) ; 8 vCPU AMD e2-standard-8 → 200–400 RPS, p50 ≈ 130 ms ; 8 vCPU Intel n2 (AVX-512) → 400–700 RPS, p50 ≈ 80 ms ; latence dégradée sous concurrence « mesurée : 57 ms idle → 571 ms à 5×2 fan-out sur CPU » ([commit patch](https://github.com/caura-ai/caura/commit/02141db1aac44a68a7dec9d6e4943cba176ddbf6.patch), consulté 2026-12-10). Réserve : chiffres tiers, protocole non audité — à utiliser comme ordre de grandeur, pas comme cible.
- **Qwen3-0.6B + image CPU sur AWS t3a.2xlarge (AMD, avant le fix MKL), juin 2025** : 100 requêtes, 0,79 req/s, 20,95 tokens/s, latence moyenne 3,69 s (dominée par la file) — utile comme « pire cas historique » et preuve qu'un CPU AMD 8 vCPU tourne, même si lent ([PR #638](https://github.com/huggingface/text-embeddings-inference/pull/638), consulté 2026-12-10).
- **bge-m3 dense sur machine AVX-512 (tiers Pseudolife-MCP, PR #661)** : charge 6,8 s, p90 28 ms/requête, 51,3 docs/s, RSS ~4 Go ([commit](https://github.com/Pseudogiant-xr/Pseudolife-MCP/pull/661/commits/9b708cc3fc9c37c788f6ead81184e4e02c9401df), consulté 2026-12-10) — machine non détaillée, à traiter avec réserve.
- **TEI Candle CPU (bge-small-en-v1.5), benchmark Infinity (2023-2024)** : 1104 s / 0,009 req/s — machine non visible dans l'extrait consulté, ancien, très défavorable : ne PAS utiliser comme référence de campagne, cité pour l'historique ([docs Infinity](https://github.com/michaelfeil/infinity/blob/f25b80850a7fc9736310496b64faf9903c01ac97/docs/docs/benchmarking.md), consulté 2026-12-10).
- Aucun benchmark officiel HuggingFace daté « bge-m3 + CPU + machine comparable à Ryzen 7520U » n'a été trouvé → **la mesure sur notre machine reste le premier point de preuve comparable**.

---

## Q9 — Santé / modèle chargé

- **`GET /health`** : 200 quand tout va bien ; 503 `{"error":"unhealthy"}` tant que le modèle n'est pas prêt ([OpenAPI](https://huggingface.github.io/text-embeddings-inference/openapi.json), consulté 2026-12-10). Usage réel confirmé : « once /health is 200 » ([#971](https://github.com/huggingface/text-embeddings-inference/issues/971)).
- **`GET /info`** : renvoie `model_id`, `model_dtype`, `model_sha`, `model_type` (dont `embedding.pooling`), `served_model_name`, `version` (ex. « 1.9.4 » sur cpu-1.9 — [issue #971](https://github.com/huggingface/text-embeddings-inference/issues/971)), `max_input_length`, `max_batch_tokens`, `max_client_batch_size`, `max_concurrent_requests`, `auto_truncate`, `tokenization_workers`, `docker_label` ([OpenAPI](https://huggingface.github.io/text-embeddings-inference/openapi.json), consulté 2026-12-10). C'est **le** moyen de confirmer la version servie et le pooling.
- **Logs à guetter** (séquence observée dans les issues, e.g. [#667](https://github.com/huggingface/text-embeddings-inference/issues/667), [#670](https://github.com/huggingface/text-embeddings-inference/issues/670)) : `Starting download` → `Downloading config.json / tokenizer.json / 1_Pooling/config.json` → `Maximum number of tokens per request: 8192` → `Starting N tokenization workers` → `Starting model backend` → `Downloading onnx/model.onnx(+_data)` (ou `model.safetensors`) → `Starting Bert model on Cpu` / lancement ORT → `Warming up model` → serveur HTTP prêt. Le message exact de readiness (`Starting HTTP server: 0.0.0.0:80`) est attendu — « à vérifier » dans les logs réels.
- **`GET /metrics`** : Prometheus sur le port API par défaut (v1.10+ : séparable via `--prometheus-port`) ; métriques utiles : `te_request_duration`, `te_request_queue_duration`, `te_request_inference_duration`, `te_request_input_length`, `te_request_count/success/failure` ([doc metrics](https://huggingface.co/docs/text-embeddings-inference/metrics), consultée 2026-12-10).

---

## Q10 — Checklist de campagne (pour le lead)

1. **Pull + démarrage** : `docker pull ghcr.io/huggingface/text-embeddings-inference:cpu-1.10.1` puis `docker run` de la section finale ; suivre `docker logs -f tei-bge-m3`.
2. **Détecter un SIGILL** : la mort par instruction illégale se traduit par une sortie brutale du conteneur avec **exit code 132** (128 + SIGILL=4) et souvent le texte `Illegal instruction (core dumped)` juste avant ; d'autres signes de la classe « instruction non supportée » : panique immédiate au démarrage du backend (juste après `Starting model backend`) sans message d'erreur métier. Guetter aussi les `Intel MKL ERROR: Parameter … SGEMM` (classe de panne AMD historique, corrigée dans 1.10.1 — si elle réapparaît, passer au plan B).
3. **Timeout téléchargement** : compter ~8 min pour ~2,3 Go à 5 Mo/s, jusqu'à ~15 min si les deux chemins (ONNX puis safetensors) sont parcourus ; **timeout global réaliste : 30–45 min** (pull d'image inclus). Le cache sur `/data` rend les runs suivants quasi immédiats.
4. **Modèle chargé** : attendre `GET http://127.0.0.1:8090/health` → 200 (sinon 503), puis vérifier `GET /info` : `version` = 1.10.1, `model_id` = BAAI/bge-m3, `model_sha` = 5617a9f…, `model_type.embedding.pooling` = cls, `max_input_length` = 8192, `max_client_batch_size` = 64.
5. **Smoke test API** : un `POST /v1/embeddings` `{"input":"test"}` doit renvoyer `data[0].embedding` (1024 floats) + `usage.prompt_tokens` ; un `POST /embed` `{"inputs":["a","b"]}` doit renvoyer 2 vecteurs. Comparer la dimension (1024) avec Jing.
6. **Confirmer le backend réellement utilisé** : dans les logs, `Downloading onnx/model.onnx…` + absence de « Starting Bert model on Cpu » ⇒ ORT ; si `model.safetensors` + « Starting Bert model on Cpu » ⇒ Candle (batch > 8 alors possible). Le noter dans les résultats de mesure.
7. **Parité de mesure** : garder `RAYON_NUM_THREADS=8`, `--max-batch-tokens 16384`, `--max-client-batch-size 64` ; documenter l'écart de batch matériel ORT ≤ 8 vs Jing ≤ 64 et l'écart de threads (8 vs 7) ; envoyer les mêmes textes (≤ 512 tokens) avec le même concurrency ladder que Jing ; récupérer `/metrics` (queue/inference duration) en fin de run.
8. **Reproductibilité** : noter dans le rapport : tag d'image exact, `--revision` du modèle, flags, date/heure, et `docker inspect` (ou `/info`) en début de run.

---

## Commande docker run recommandée (complète et commentée)

Variante A — image officielle, override MKL prudent, cache persistant (PowerShell) :

```powershell
# 1) Pré-télécharger l'image (épinglée à la release exacte v1.10.1, 2026-12-02)
docker pull ghcr.io/huggingface/text-embeddings-inference:cpu-1.10.1

# 2) Lancer TEI sur bge-m3
docker run -d --name tei-bge-m3 --rm `
  -p 8090:80 `
  #   ^ hôte 8090 -> conteneur 80 (ENV PORT=80 défini par l'image)
  -e MKL_ENABLE_INSTRUCTIONS=AVX2 `
  #   ^ parade de prudence contre le dispatch AVX512_E4 par défaut sur CPU sans AVX-512
  #     (non documentée officiellement par TEI -> à valider ; inoffensive sinon)
  -v tei-cache:/data `
  #   ^ cache HF : ENV HUGGINGFACE_HUB_CACHE=/data ; évite de re-télécharger ~2,3 Go entre runs
  #     alternative bind mount : -v "C:\Users\thoma\tei-cache:/data"
  --cpus 8 --memory 6g `
  #   ^ 8 CPU logiques (comme Jing : 7 intra-op + I/O), 6 Go RAM (poids fp32 ~2,3 Go + activations)
  ghcr.io/huggingface/text-embeddings-inference:cpu-1.10.1 `
  --model-id BAAI/bge-m3 `
  --revision 5617a9f61b028005a4858fdac845db406aefb181 `
  #   ^ épinglage du modèle à la révision main actuelle (TEI documente --revision, pas @sha)
  --pooling cls `
  #   ^ redondant avec 1_Pooling/config.json (CLS déjà lu) mais explicite
  --max-client-batch-size 64 `
  #   ^ parité avec le max 64 textes/requête de Jing (défaut TEI : 32)
  --max-batch-tokens 16384
  #   ^ défaut ; laisse le batching regrouper 64 textes courts (~3200 tokens)
  #     NB : le backend ORT plafonne le batch matériel à 8 séquences (limite du code)

# 3) Attendre le modèle : GET /health -> 200 ; puis confirmer via /info
```

**Ce qu'il faut savoir avant de la lancer** : sur amd64, TEI tentera d'abord l'ONNX Runtime avec l'export `onnx/` du repo bge-m3 (MKL actif) ; si l'override AVX2 ne suffit pas (ou MKL pose problème), plans B documentés :
1. `-e MKL_DEBUG_CPU_TYPE=5` (variante « force AVX2 » signalée par un tiers dans l'issue #636 — ancien mécanisme Intel, à vérifier) ;
2. build local sur la machine : `cargo install --path router -F ort` (avec `RUSTFLAGS=''` pour un binaire portable) ou `-F mkl` (natif = AVX2 max sur cette machine, donc sans risque SIGILL local) — doc officielle README/local_cpu.

---

## À vérifier (non prouvé par les sources consultées ce jour)

1. Que `-e MKL_ENABLE_INSTRUCTIONS=AVX2` empêche réellement tout SIGILL/erreur MKL sur Ryzen 7520U avec cpu-1.10.1 — aucune issue TEI ne le documente (seule la sémantique Intel de la variable est documentée).
2. Le comportement réel du dispatch MKL sur AMD Zen 2 avec `AVX512_E4` + `libfakeintel.so` : l'historique public suggère une dégradation (erreurs SGEMM) plutôt qu'un SIGILL, mais rien n'est prouvé pour ce CPU exact.
3. Le message exact de readiness dans les logs de la 1.10.1 (`Starting HTTP server: 0.0.0.0:80` attendu, non capturé dans une source consultée).
4. La taille compressée de l'image cpu-1.10.1 et donc la durée totale du pull à ~5 Mo/s.
5. Le délai de regroupement du batching dynamique TEI (équivalent du 2 ms de Jing) — non documenté publiquement ; à mesurer via `te_request_queue_duration`/`te_queue_size`.
6. L'existence d'un flag caché `--backend` (non listé dans le `--help` public) pour forcer Candle vs ORT — non vérifiable via les docs publiques ; le code ne l'expose pas dans l'interface documentée.
7. La présence/absence d'AVX-512 dans la VM WSL2 exposée par Docker Desktop sur cette machine (l'hôte n'en a pas ; vérifier `/proc/cpuinfo` dans le conteneur en cas de doute).
8. La validité des chiffres tiers (caura-ai, Pseudolife, Infinity) — protocoles non audités, machines parfois non décrites ; à n'utiliser que comme ordres de grandeur.
9. Le comportement de `--cpus` sur le nombre de threads intra-op d'ONNX Runtime dans Docker Desktop/WSL2 (quota CPU vs `num_cpus`).
10. La signature de sortie exacte de `POST /v1/embeddings` côté bench.js v2 (vérifier que la dimension 1024 et l'ordre des champs du JSON réel correspondent au schéma OpenAI — la spec le garantit, pas la lecture du code de bench.js faite ici).
