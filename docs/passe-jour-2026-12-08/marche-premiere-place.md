# Axe fonctionnel-métier — « Peut-on être n°1 du créneau ? » — matrice concurrentielle re-vérifiée AUJOURD'HUI, revendications permises/interdites, segments, SWOT, signaux

- **Agent** : agent-29 (analyse marché, axe fonctionnel-métier de la passe du jour)
- **Rédigé le** : 2026-12-08, ~12:45+01:00 (Paris)
- **Méthode** : API GitHub sans token (timestamps exacts du jour), pages officielles (fetch direct), recherche web datée. Aucune mesure locale, aucun compte créé, aucun code modifié.
- **Données brutes compagnons** : `data/marche-premiere-place-github.json` (API GitHub, 2026-12-08 12:37 Paris), `data/marche-premiere-place-stars.json` (étoiles/forks des gros, 12:38 Paris), `data/marche-premiere-place-cloud.json` (conditions SiliconFlow/Gitee AI du jour).
- **Règle appliquée** : chaque fait porte sa date et sa source ; ce qui n'a pas pu être vérifié est dit tel quel (dont l'échec : `xinference.cn` → HTTP 403 anti-bot ; la page tarifs SiliconFlow est en JS, section embeddings non restituée au fetch).

---

## 1. Verdict exécutif

1. **Les quatre trous structurels des concurrents tiennent tous, re-vérifiés ce jour** : TEI (v1.10.1, 2026-12-02) n'a toujours pas bge-m3 dans sa liste officielle et toujours aucun sparse bge-m3 ; Ollama (v0.40.21, 2026-12-04) est toujours dense-only et sans MCP ; Xinference OSS (v5.0.0, 2026-12-05) n'expose toujours aucun serveur MCP natif ; CrispEmbed (v0.17.21, 2026-11-24) n'a toujours **ni MCP ni authentification** (écrit noir sur blanc dans son README lu aujourd'hui).
2. **En revanche, la fenêtre se referme par le bas** : CrispEmbed se professionnalise vite (429 + Retry-After, `/metrics` Prometheus, Matryoshka, `/v1/rerank` Cohere/Jina, cadence ~2 releases/semaine, activité repo il y a 11 h). Notre delta « 3 sorties, un binaire » est mort depuis avril 2026 ; notre delta réel reste **MCP natif + auth fail-closed + preuve mesurée + Chine**.
3. **« N°1 » est une question de définition** : sur le créneau étroit que nous définissons (bge-m3 3 sorties **+ MCP natif + auth**, un binaire, sans Python), la place est VIDE aujourd'hui — nous pouvons la prendre au lancement. Sur « serveur d'embeddings local » en général, c'est NON et inatteignable à moyen terme : Ollama = 189 576★, bge-m3 seul = 9,4 M de téléchargements (2 ans), Xinference = 9 710★, TEI = 5 159★. Nous : 0★, 0 téléchargement, repo pas encore poussé.
4. **Le signal cloud est confirmé ce jour** : SiliconFlow bge-m3 gratuit mais 实名认证 + rate limits fixes au niveau du compte ; Gitee AI gratuit petit lot / ¥0,07/M gros lot. L'argument « privé/sans quota » redevient central, daté.
5. **Le canal n°1 est bouillant** : mcpproxy-go a poussé aujourd'hui 11:18 UTC et sorti v0.77.0 aujourd'hui — l'issue d'intégration doit partir dès que le repo public existe.

---

## 2. Matrice concurrentielle complète — état re-vérifié le 2026-12-08

Légende : ✅ = vérifié ce jour (source datée) · ⚠️ = partiel/indirect · ❌ = absent · — = non applicable.

| Critère | **TEI v1.10.1** | **Ollama v0.40.21** | **Xinference v5.0.0** | **CrispEmbed v0.17.21** | **FastEmbed v0.9.1** | **SiliconFlow / Gitee AI (cloud)** | **Jing-Embed v0.2.0 (nous)** |
|---|---|---|---|---|---|---|---|
| bge-m3 dense | ⚠️ servable (XLM-R) mais **absent de la liste officielle** (issue #141 ouverte, 42 👍) | ✅ dense-only | ✅ | ✅ | ✅ (Qdrant/bge-m3-onnx-Q) | ✅ dense-only | ✅ |
| bge-m3 sparse | ❌ (le `embed_sparse` de TEI = pooling SPLADE MaskedLM, pas les têtes bge-m3) | ❌ (issue #6230 ouverte 2024-08-07, activité 2026-10-24) | ✅ via moteurs Python (FlagEmbedding/vLLM) | ✅ | ❌ (BM42/miniCOIL ≠ bge-m3) | ❌ | ✅ |
| bge-m3 ColBERT | ❌ | ❌ | ✅ via Python | ✅ | ⚠️ (ColBERT générique, pas la tête bge-m3) | ❌ | ✅ |
| **Un binaire, zéro Python** | ✅ (Rust) mais Docker/WSL sur Windows | ✅ (Go) | ❌ (plateforme Python lourde, multi-services) | ✅ (C++/ggml, binaire Windows officiel) | ❌ (bibliothèque pip) | — | ✅ (JRE embarqué) |
| **Serveur MCP natif** | ❌ (0 mention dans les notes v1.9.4→v1.10.1) | ❌ (issue #7865 ouverte 2024-11-27, **222 👍**, 60 commentaires, activité 2026-08-08) | ❌ dans l'OSS (issues #3253/#3266 not_planned 2025) ; ⚠️ offre commerciale **XMCP** signalée sur xinference.cn (page 403 au fetch) | ❌ (0 résultat « MCP » sur le repo, recherche API ce jour) | ❌ | ❌ | ✅ (**embed + similarity, jeton couvert, 48/48 tests**) |
| Auth REST | ❌ (derrière proxy) | ⚠️ non par défaut, loopback | ⚠️ auth de plateforme (DB) | ❌ **« no authentication » écrit dans le README** | — | ✅ (clés API, 实名认证 côté SiliconFlow) | ✅ (Bearer + clé, fail-closed) |
| Serveur HTTP embeddings | ✅ | ✅ (`/api/embed`, `/v1/embeddings`) | ✅ | ✅ (4 dialectes : natif/OpenAI/Ollama) | ❌ (pas de serveur) | ✅ (OpenAI-compatible) | ✅ (REST + MCP) |
| Preuve perf CPU bge-m3 publiée (machine décrite, datée, reproductible) | ❌ (GPU only) | ❌ | ❌ | ❌ (M1 Metal MiniLM non daté) | ❌ (test tiers bge-small ARM) | ❌ | ✅ (**9,3-9,4 t/s boucle fermée Ryzen 7520U ; open-loop 5,3 t/s ; genou 9,5-10 req/s ; p99 warmup −38 % ; 4,43 Go pire cas — 2026-11-30→12-07**) |
| Échelle (étoiles, aujourd'hui) | 5 159★ / 480 forks | **189 576★** / 19 469 forks ; bge-m3 = 9,4 M DL | 9 710★ / 917 forks | 84★ / 14 forks | 3 329★ / 333 forks | — | **0★ / 0 DL (pas encore poussé)** |
| Activité au 2026-12-08 | push 12-02 ; v1.10.1 le 12-02 | push aujourd'hui 04:56 UTC | push aujourd'hui 07:52 UTC | push 12-04 ; release v0.17.21 le 11-24 | push aujourd'hui 11:35 UTC ; v0.9.1 le 10-24 | — | locale (48/48 tests, jour J 12-14) |
| Distribution Chine | ❌ (HF/Docker, VPN requis) | ⚠️ installable, pas Chine-first | ✅ (écosystème chinois natif) | ❌ (HF seulement) | ❌ | ✅ (natif chinois) | ✅ prévue (ModelScope + Gitee/GitCode, README_ZH) |

**Lecture datée de la matrice** : personne ne coche aujourd'hui les 4 cases « 3 sorties bge-m3 + MCP natif + auth + un binaire sans Python », sauf nous. C'est le constat n°1 du pitch. Mais les deux cases « 3 sorties » et « un binaire » sont copiées par CrispEmbed depuis ~8 mois — notre avance réelle tient sur MCP, auth et preuve.

---

## 3. Ce qui a changé depuis la veille du 2026-12-07 (honnêteté)

| Delta | Détail daté |
|---|---|
| mcpproxy-go v0.77.0 sorti **aujourd'hui** | release stable le 2026-12-08 (newreleases « one hour ago » à ~12:20 Paris) ; repo poussé 11:18 UTC, 445★ (+1). Fenêtre idéale pour l'issue d'intégration. |
| CrispEmbed : serveur qui se professionnalise | README d'aujourd'hui : `CRISPEMBED_SERVER_MAX_INFLIGHT` (429 avant le modèle + `Retry-After`), `/metrics` Prometheus, Matryoshka sur HTTP, `/v1/rerank` Cohere/Jina, 4 dialectes embeddings. **Il rattrape nos garde-fous de charge** (nous : file bornée par caractères + rate limiting). Toujours 0 auth, 0 MCP. |
| Xinference : signal « XMCP » | Le site commercial xinference.cn affiche « XMCP — 标准化工具与能力接入，为 Agent/应用提供可复用、可管控的 MCP 服务层 ». Page non fetchable (403). **Formulation correcte pour nous** : « aucun serveur MCP natif dans Xinference OSS (v5.0.0 incluse) ; l'écosystème Xinference commercialise une couche MCP séparée (XMCP, statut OSS à vérifier) ». Ne plus jamais dire « Xinference n'a pas de MCP » sans cette précision. |
| FastEmbed très actif | push aujourd'hui 11:35 UTC ; v0.9.1 (2026-10-24) — bibliothèque Python, hors du créneau serveur, mais à surveiller comme composant. |
| TEI / Ollama / sparse / MCP | **Aucun mouvement** : issues #141/#6230/#7865 toujours ouvertes avec les mêmes dates d'activité. La fenêtre tient une semaine de plus. |
| APIs cloud | Confirmé durci (SiliconFlow 实名认证 + rate limits fixes ; Gitee AI ¥0,07/M gros lots) — cf. §1.4. |

---

## 4. Ce que nous POUVONS revendiquer en public (aujourd'hui, la combinaison mesurée)

Chaque ligne ci-dessous est vraie au 2026-12-08 avec la preuve entre parenthèses. **C'est cette liste exacte qui est publiable, rien de plus.**

1. « Le seul serveur qui sert dense + sparse + ColBERT de bge-m3 **et** parle MCP nativement, dans un seul binaire, zéro Python, zéro Docker » — vérifié concurrent par concurrent ce jour (matrice §2).
2. « MCP natif intégré : outils `embed` et `similarity`, sans bridge ni proxy externe » (48/48 tests ; endpoint `/mcp`).
3. « Authentification par jeton sur REST **et** MCP, fail-closed » (tests ApiToken 5/5 dont `mcpSansJeton401`).
4. « Preuve mesurée, datée, machine décrite, protocole reproductible » : 9,3-9,4 textes/s en boucle fermée (Ryzen 5 7520U, bge-m3 int8), open-loop 5,3 t/s, genou 9,5-10 req/s, p99 warmup −38 %, 4,6 ms/token, lot mixte ×13,6, fp32 ×1,65, mémoire pire cas 4,43 Go — **aucun des 6 concurrents vérifiés ne publie l'équivalent CPU bge-m3** (constat 2026-12-07, réaffirmé : rien trouvé aujourd'hui).
5. « Modèle épinglé par commit SHA, téléchargement vérifié, jamais de poids flottants » (design vérifié en CI).
6. « Apache-2.0, zéro télémétrie, zéro compte, zéro quota, 100 % hors-ligne après le premier téléchargement ».
7. « Chine-first : poids officiels via ModelScope, README 中文, miroirs Gitee/GitCode » (aucun concurrent mono-binaire occidental ne le fait).
8. « Banc d'évaluation de similarité publié (paires jugées, méthode documentée), limites assumées » (scripts/eval v1→v9).
9. « Spécialisé embeddings + MCP » (vs Ollama généraliste 189 k★, Xinference plateforme multi-services) : un seul produit, un seul fichier de config, une seule chose à surveiller.

### INTERDIT en public au 2026-12-08 (et pourquoi)

1. **« Le plus rapide du monde » / « plus rapide que TEI/Ollama/CrispEmbed »** — aucun comparatif même-machine n'existe ; le seul repère CPU public daté (embeddings.cpp, 2026-04-29) est sur machine non décrite. C'est LE chiffre que tout le monde attend et le seul qu'on ne peut pas donner.
2. **Tout comparatif chiffré (« ×2 vs Ollama »…)** tant que la campagne comparative épinglée (versions + SHA + même machine + protocole public) n'a pas tourné. TEI CPU reste le trou de données n°1.
3. **« 3 sorties, unique au monde »** — faux depuis CrispEmbed (~2026-04, v0.17.21 aujourd'hui).
4. **Extrapoler le débit** : boucle fermée 9,3-9,4 t/s ≠ open-loop 5,3 t/s ; « N instances = N× débit » réfuté même-machine (2026-12-07) ; toute extension « N machines » exige la mesure D2.
5. **Toute promesse GPU** (jamais mesuré chez nous) et toute promesse de qualité non couverte par le banc (nos v1/v2 montrent des faiblesses documentées sur registres techniques — hexose 0.61, sel/dissociation 0.44).
6. **« Production-ready entreprise » au-delà du testé** : config ModelScope jamais testée depuis la Chine ; variante nginx exposition à publier ; pas de bêta-testeur chinois.
7. **Dire « Xinference n'a pas de MCP » sans la précision XMCP** (cf. §3) — sinon c'est réfutable en une recherche.

---

## 5. Les segments prioritaires et leur douleur EXACTE (datée, sourcée)

### A. Développeurs chinois RAG (V2EX / 掘金 / CSDN / OSCHINA) — priorité 1
Douleurs mesurables aujourd'hui :
- **Les API gratuites changent de conditions** : SiliconFlow exige la 实名认证 pour tout modèle gratuit et applique des rate limits fixes au niveau du compte (docs officielles api-docs.siliconflow.cn, vérifiées ce jour) ; Gitee AI facture ¥0,07/M tokens en gros lots (page modèle, ce jour) ; témoignage forum : recharge minimale 10 RMB pour les packs gratuits Gitee AI (non officiel). → « gratuit et illimité » n'existe plus ; le local sans quota redevient l'argument.
- **Aucun outil local ne donne les 3 sorties** : Ollama dense-only (issue #6230, 2 ans 4 mois d'attente) ; TEI sans bge-m3 officiel (issue #141) ; le sparse de bge-m3 n'est servi proprement que par la pile Python (vLLM/FlagEmbedding), lourde à déployer.
- **Recherche hybride en chinois** : dense+sparse+RRF est la recette de qualité documentée de bge-m3 ; personne ne la livre clé en main dans un binaire.
- Leur réflexe reste l'API cloud ; la bascule se fait sur quota/prix/panne (Mom Test Q4/Q7/Q10 préparés — à passer avant le jour J).

### B. Entreprises offline / données sensibles (finance, juridique, santé, gouvernance) — priorité 2
- **Contrainte : les données ne doivent pas sortir de la machine** (conformité). Xinference = plateforme Python multi-services (lourde à opérer, 9 710★) ; Ollama local = auth non activée par défaut ; **CrispEmbed l'écrit lui-même : « no authentication », et conseille de mettre « an authenticating proxy in front »** — c'est leur doc qui valide notre argument.
- Douleur précise : démontrer à la conformité qu'un serveur local d'embeddings est sûr. Notre réponse : jeton fail-closed sur REST **et** MCP, loopback par défaut, modèle épinglé SHA, nginx de référence, pire cas mémoire mesuré (4,43 Go). Aucun concurrent n'offre ce dossier complet.

### C. Intégrateurs MCP / outils desktop (mcpproxy-go et dérivés) — priorité 1 bis (canal)
- **mcpproxy-go garde BM25 pur** faute d'option locale acceptable (issue #31 fermée « Not planned » le 2026-11-24 ; objections du mainteneur = poids, démarrage, données hors machine). Jing-Embed répond exactement à ses trois objections : processus externe optionnel, zéro poids dans le binaire Go, rien ne sort de la machine — et apporte dense **+ sparse + ColBERT** là où leur roadmap ne prévoyait que du dense.
- Porte d'entrée sans code : Jing-Embed EST un serveur MCP → utilisable comme upstream MCP aujourd'hui (brouillon d'issue prêt, à poster dès le push public).
- Douleur générique MCP : Ollama sans MCP (issue #7865, 222 👍, 2 ans) ; TEI sans MCP ; Xinference OSS sans MCP. Le seul serveur MCP d'embeddings mono-binaire, c'est nous.

---

## 6. SWOT — daté 2026-12-08

**Forces (toutes mesurées ou vérifiées ce jour)**
- S1. Combinaison vide du marché : 3 sorties bge-m3 + MCP natif + auth + un binaire — matrice §2 re-vérifiée aujourd'hui, aucun concurrent ne coche les 4.
- S2. Seule preuve CPU bge-m3 publiée, machine décrite, protocole reproductible (bench.js v2 open-loop) + banc de qualité assumé.
- S3. Garde-fous documentés : jeton REST+MCP fail-closed, loopback par défaut, SHA épinglés, file bornée, pire cas mémoire 4,43 Go.
- S4. Distribution Chine prête (ModelScope, miroirs, README_ZH) — différenciateur réel vs CrispEmbed (HF only) et TEI.
- S5. Focus produit : un seul souci à opérer, vs plateformes multi-services.

**Faiblesses (à dire franchement)**
- W1. **Zéro distribution** : pas de repo public, 0★, 0 téléchargement — face à Ollama 9,4 M DL sur bge-m3 seul.
- W2. Douves fines : MCP natif est ajoutable par TEI/Ollama en quelques semaines s'ils décident de bouger ; CrispEmbed copie vite (cadence ~2 releases/semaine).
- W3. Un seul mainteneur débutant, sans cofondateur ni seed users chinois ; pas de test Chine réel.
- W4. Troncature 512 tokens (concurrents : 8K) ; int8 vs Q8_0/F16 ailleurs ; pas de comparatif concurrents mesuré (le trou n°1).
- W5. Marque inconnue ; « Jing » proche de Jina (risque déjà consigné).

**Opportunités (datées)**
- O1. Conditions cloud durcies CONFIRMÉES ce jour (实名认证 + rate limits + ¥0,07/M) → le local regagne.
- O2. mcpproxy-go v0.77.0 sorti aujourd'hui, mainteneur actif — issue/PR à verrouiller dans la semaine.
- O3. Aucun mouvement sparse/MCP chez TEI/Ollama depuis ≥ 2 ans (issues datées) — fenêtre encore ouverte.
- O4. Écosystème chinois de découverte (HelloGitHub, OSCHINA, V2EX) + demande hybride ZH non servie en binaire.

**Menaces (datées)**
- T1. CrispEmbed se professionnalise : 429/Retry-After, metrics, rerank Cohere/Jina, Matryoshka (README d'aujourd'hui). S'il ajoute MCP + un jeton, notre delta tombe à « preuve mesurée + Chine ».
- T2. TEI : cadence ~1 release/mois → v1.11 attendue ~fin décembre ; un ajout sparse bge-m3 tuerait notre argument « TEI dense-only ».
- T3. Ollama (189 576★, poussé aujourd'hui) : une release « sparse embeddings » ferait de son bge-m3 1,2 Go le choix par défaut des 9,4 M utilisateurs existants.
- T4. Xinference XMCP (commercial) peut normaliser le « MCP sur Xinference » côté entreprises chinoises.
- T5. FastEmbed (3 329★, poussé aujourd'hui) : si Qdrant lui ajoute un serveur + sparse bge-m3, le « zéro Python » tombe aussi chez eux.

---

## 7. Réponse à « peut-on être n°1 du créneau ? »

### 7.1 Définir le créneau — c'est la moitié de la réponse
- **Créneau étroit (le nôtre, défendable)** : « serveur d'embeddings **bge-m3 3 sorties + MCP natif + authentification**, en un seul binaire sans Python/Docker ». Vérifié VIDE aujourd'hui (§2). → **OUI, nous pouvons être n°1 de ce créneau dès le jour J — c'est une place de catégorie, pas une place de marché.** Le risque : c'est un créneau que nous définissons nous-mêmes, donc réfutable si un gros le coche.
- **Créneau large (« serveur d'embeddings local »)** : **NON, et à ne pas viser** — Ollama est le leader de distribution inatteignable (189 576★ ; 9,4 M DL sur bge-m3 seul ; 2 ans d'avance), Xinference est le standard local chinois (9 710★), TEI la référence qualité HF (5 159★). Prétendre « n°1 » face à eux nous discréditerait — c'est l'erreur de positionnement à ne jamais commettre.

### 7.2 Conditions pour que la place n°1 du créneau étroit soit réelle (pas un slogan)
1. **Exécuter le lancement** (bloquant : compte GitHub de Thomas) : repo `jing-embed` → push → tag v0.2.0 → release CI signée → miroirs.
2. **Verrouiller le canal mcpproxy-go dans les 7 jours** : issue (brouillon prêt) → réponse → PR ou doc. C'est la première intégration tierce possible, la plus crédible.
3. **Produire le comparatif même-machine** (Ollama, CrispEmbed, FastEmbed, puis TEI en WSL2) : seule façon de transformer « 9,3 t/s sur Ryzen 7520U » en « plus rapide que X sur cette machine, à cette date ». Sans ça, la revendication de vitesse reste interdite et le créneau reste à moitié vide de preuve.
4. **Livrer la brique hybride RRF** (recette + utilitaire + démo ZH) avant que TEI/Ollama ne bougent — c'est le « plat », les 3 sorties ne sont que les ingrédients.
5. **Tenir la promesse communautaire** : réponses en mandarin sous 24-48 h pendant 2 semaines (recette « Frère Baleine », déjà consignée).

### 7.3 Les signaux qui PROUVERAIENT la place n°1 (mesurables, avec seuils de départ proposés)
Adoption = téléchargements, issues, intégrations tierces — jamais des étoiles achetées. Étalonnage honnête du jour : CrispEmbed = 84★ en 8 mois ; mcpproxy-go = 445★ en 18 mois ; ne pas espérer mieux qu'eux.

| Signal | Seuil « lancement réussi » (J+30) | Seuil « n°1 du créneau prouvée » (J+90 à J+180) |
|---|---|---|
| Téléchargements release (GitHub + miroirs) | ≥ 200 | ≥ 2 000 et croissance soutenue |
| Étoiles organiques | ≥ 30 (aucun star-farming) | ≥ 300, ratio issues/étoiles sain |
| Issues/PR de NON-auteurs | ≥ 3 | ≥ 20 dont au moins 1 PR mergé |
| **Intégrations tierces** (signal n°1) | ≥ 1 mention externe (issue mcpproxy-go répondue, tutoriel tiers) | ≥ 3 intégrations maintenues par d'autres (mcpproxy-go backend, Dify/FastGPT/anything-llm, wrapper npm/pip tiers) |
| Reproductions du bench par des tiers | ≥ 1 demande/essai | ≥ 2 reproductions publiées |
| Seed users WeChat/QQ actifs | ≥ 10 | groupe qui vit sans nous |
| Comparatif par un tiers nous citant en référence | — | ≥ 1 (le vrai test : être la référence que les autres citent) |

**La preuve ultime** : qu'un tiers compare Jing-Embed à TEI/Ollama/CrispEmbed de sa propre initiative, ou qu'une issue Ollama/TEI « sparse/MCP » cite Jing-Embed comme l'exemple à suivre. Tant que personne d'autre que nous ne le dit, « n°1 » reste une auto-proclamation — même exacte, elle ne vaut rien.

---

## 8. Sources datées (toutes consultées le 2026-12-08, sauf mention)

| # | Fait | Source | Date du fait |
|---|---|---|---|
| 1 | TEI releases v1.10.1 / v1.10.0 / v1.9.4 (aucun sparse bge-m3, aucun MCP) | API GitHub `huggingface/text-embeddings-inference/releases` | 2026-12-02 / 11-25 / 09-15 |
| 2 | issue TEI #141 « Support for BAAI/bge-m3 » toujours OUVERTE, 42 👍, activité 2026-07-18 | API GitHub issue 141 | créée 2024-01-30 |
| 3 | bge-m3 absent de la liste officielle des modèles supportés TEI | https://huggingface.co/docs/text-embeddings-inference/en/supported_models | page lue 2026-12-08 |
| 4 | Ollama v0.40.21 (aucun sparse/MCP) | API GitHub releases/latest | 2026-12-04 |
| 5 | Ollama sparse #6230 ouverte (activité 2026-10-24) ; MCP #7865 ouverte (222 👍, activité 2026-08-08) | API GitHub issues 6230 / 7865 | créées 2024 |
| 6 | Ollama bge-m3 : dense-only, 9,4 M DL, « Updated 2 years ago », 3 tags | https://ollama.com/library/bge-m3 | page lue 2026-12-08 |
| 7 | Xinference v5.0.0 (2026-12-05) : assistant Xagent, aucune mention MCP ; v4.3.0/v4.2.0 idem | API GitHub releases | 2026-12-05 / 11-26 / 11-07 |
| 8 | Xinference : 25 résultats « MCP », les plus récents = PRs de l'assistant Xagent (déploiement), pas de serveur MCP | API GitHub search issues | consulté 2026-12-08 |
| 9 | Site commercial Xinference : « XMCP — MCP 服务层 » ; page 403 au fetch direct | https://xinference.cn/ | consulté 2026-12-08 (via indexation) |
| 10 | CrispEmbed repo : 84★, créé 2026-04-14, push 2026-12-04, activité repo 2026-12-08 01:36 UTC | API GitHub repo | 2026-12-08 |
| 11 | CrispEmbed v0.17.21 (11-24), v0.17.20 (11-21), v0.17.19 (11-12) | API GitHub releases | 2026 |
| 12 | CrispEmbed : 0 résultat « MCP » (recherche API) | API GitHub search issues | 2026-12-08 |
| 13 | README CrispEmbed : 3 têtes bge-m3 ✅, serveur 4 dialectes ✅, **« no authentication »** ✅, 429/Retry-After ✅, metrics ✅, Windows baseline AVX2 ✅, SHA-256 pinned ✅ | https://raw.githubusercontent.com/CrispStrobe/CrispEmbed/main/README.md | lu 2026-12-08 |
| 14 | FastEmbed : 3 329★, push aujourd'hui 11:35 UTC, v0.9.1 (2026-10-24), Apache-2.0 | API GitHub repo + releases | 2026-12-08 |
| 15 | mcpproxy-go : 445★, push aujourd'hui 11:18 UTC ; v0.77.0 sortie aujourd'hui | API GitHub repo + newreleases.io | 2026-12-08 |
| 16 | SiliconFlow bge-m3 : gratuit + **实名认证 obligatoire** + rate limits fixes au niveau compte ; Pro/bge-m3 ¥0,07/M | https://api-docs.siliconflow.cn/docs/userguide/faqs/rate-limit-and-upgradation ; guides 2026-08-21 et 2026-10-10 | vérifié 2026-12-08 |
| 17 | Gitee AI bge-m3 : petit lot gratuit, gros lot ¥0,07/M ; concurrency « ajustée dynamiquement » | https://ai.gitee.com/serverless-api?service=400&model=bge-m3&tab=info | page indexée, lue 2026-12-08 |
| 18 | Étoiles TEI 5 159 / Ollama 189 576 / Xinference 9 710 | API GitHub repos | 2026-12-08 12:38 Paris |
| 19 | TEI CPU = trou de données ; aucun bench CPU bge-m3 publié par les concurrents | docs/audit-nuit-2026-12-07/perf-recherche-comparative.md | constat 2026-12-07, réaffirmé |
| 20 | Nos chiffres mesurés (9,3-9,4 t/s, 5,3 t/s open-loop, genou, p99, 4,43 Go…) | campagnes 2026-11-30 → 2026-12-07 (consignées STRATEGIE + journaux) | 2026 |

*Rapport généré par l'agent-29 de la passe jour 2026-12-08. Aucune modification de code, aucun compte créé. Fichiers compagnons : data/marche-premiere-place-{github,stars,cloud}.json.*
