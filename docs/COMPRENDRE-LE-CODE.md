# Lire Jing-Embed à 100 % — Cours 1 : la carte du projet et le voyage d'une requête

*Écrit la nuit du 2026-12-10 pour Thomas. Préparation 100 % en lecture seule : rien n'a été lancé,
rien n'a été exécuté, aucun fichier existant n'a été modifié. Ce fichier est le seul fichier nouveau
de la nuit — à committer avec la prochaine fournée de docs.*

**Ce que ce cours EST :** le troisième pilier de ta formation, à côté de tes deux manuels :
1. [docs/COMPRENDRE-JING-EMBED.md](COMPRENDRE-JING-EMBED.md) — le PRODUIT, en 10 leçons (ta porte d'entrée).
2. [docs/guide/](guide/) — Le Grand Guide, la référence complète (vol. 1 : de zéro à héros ; vol. 2 : de héros à expert mondial).
3. **Ce cours-ci : le CODE.** La carte des fichiers, puis le voyage d'une requête fichier par fichier.

L'ordre conseillé : la porte d'entrée (produit) d'abord, ce cours (code) ensuite, le guide (références) au fil de l'eau. Ce cours ne réinvente rien : il pointe vers le guide à chaque notion approfondie.

## Comment lire ce cours

- **À ton rythme, par tranches de 30 à 60 minutes.** Suggestion : Séance A = avant-propos + Partie 1 ; Séance B = voyage, étapes 0 à 6 ; Séance C = étapes 7 à 12 ; puis les exercices.
- **La règle de ta charte, rappelée une fois pour toutes :** rien n'est fini tant que tu n'as pas reformulé AVEC TES MOTS. Les exercices de reformulation sont en Partie 3 — tu y réponds demain matin, ici, dans cette discussion.
- **Chaque terme est défini à sa première rencontre**, avec une analogie d'abord. Chaque partie se termine par un mini-lexique et un « À retenir », comme dans ton guide.
- **Les vrais chiffres** viennent du README et des docs, tous datés. Quand je calcule à la main, c'est sur ces chiffres-là.

## Avant-propos honnête : que veut dire « lire à 100 % » ?

**L'analogie d'abord.** Ton projet est un restaurant. Lire « à 100 % », ce n'est pas démonter le four, le frigo et la machine à café des fournisseurs : c'est connaître chaque pièce de TON restaurant, chaque geste de TON personnel, et savoir exactement ce que tu confies aux fournisseurs et ce qu'ils te rendent.

**La définition.** Ton code = 32 classes principales dans `src/main/java/io/jingembed/` + 18 fichiers de test. C'est TOUT ce que tu dois lire à 100 %. Les bibliothèques (Quarkus, ONNX Runtime, DJL, le JDK) sont les fournisseurs : tu lis leur CONTRAT (ce qu'on leur donne, ce qu'elles rendent), pas leurs millions de lignes internes — même les experts font ainsi. « 100 % » = 100 % de ton code + le contrat exact des bibliothèques. C'est borné, faisable, et c'est déjà l'Himalaya pour un débutant.

**Une vérité de lecture qui te servira toute ta vie :** quand une doc et le code ne racontent pas la même chose, c'est le code qui a raison. Tu en verras trois exemples dans ce cours (le pooling, le commentaire du Retry-After, la licence dans le guide).

---

# PARTIE 1 — LA CARTE DU PROJET (du plus simple au plus profond)

**Objectifs :** savoir citer chaque fichier principal et dire en une phrase ce qu'il fait ; savoir dans quel ordre les lire (toujours de la porte vers le cœur).

## 1.1 L'image d'ensemble : ton projet est un restaurant

| Dans le restaurant | Dans ton projet | Fichier (une phrase) |
|---|---|---|
| Le client qui commande | la commande `curl` | — |
| Le portier / serveur en salle | la porte HTTP | `api/EmbeddingsResource.java` |
| Le carnet de commande | le JSON entrant | `api/EmbeddingsRequest.java` |
| L'addition | le JSON sortant | `api/EmbeddingsResponse.java` |
| Le maître d'hôtel | le chef d'orchestre | `embedding/DelegatingEmbeddingEngine.java` |
| Le passe-plat qui regroupe les commandes | le batching dynamique | `embedding/DynamicBatchingEngine.java` |
| La cuisine | le moteur ONNX | `embedding/OnnxEmbeddingEngine.java` |
| Le robot-cuisinier | ONNX Runtime + modèle bge-m3 | bibliothèque + modèle téléchargé |
| Le découpeur d'ingrédients | le tokenizer | dans `OnnxEmbeddingEngine` + `BatchMath.java` |
| Les maths de l'assiette | norme + cosinus | `embedding/Vectors.java` |
| Le mannequin d'entraînement | le faux moteur des tests | `embedding/HashEmbeddingEngine.java` |
| La porte de service (livraisons robots) | le serveur MCP | `mcp/EmbeddingMcpTools.java` |
| Les gardes | sécurité d'accès | `config/StartupChecks.java`, filtres de jeton |
| Le tableau de bord | les métriques | `metrics/*` |
| Le menu | le README | `README.md` (+ `README_ZH.md`) |
| Le règlement | la licence | `LICENSE` |
| La notice de montage | le build Maven | `pom.xml` |
| Les réglages | la configuration | `src/main/resources/application.properties` |

**Règle d'or de lecture :** on commence toujours par les portes d'entrée, on descend vers le cœur, on finit par les services — exactement ce que le guide conseille (partie-04b §6).

## 1.2 Cercle 1 — les fichiers qu'on lit sans savoir coder

- `README.md` — le menu affiché à la porte : tout le produit, la configuration, les endpoints, et tous les chiffres mesurés, datés et reproductibles (EN).
- `README_ZH.md` — le même menu en chinois, enrichi (config complète, campagnes de mesure 2026-12-06/07/08, comparatif 2026-12-09) — le levier du lancement Chine.
- `LICENSE` — le règlement juridique : AGPL-3.0-only (libre pour tous ; seule condition : si tu modifies le code et le proposes en service public, tu publies tes modifications). Piège : le guide partie-04b §7 dit encore Apache-2.0 — écrit avant le changement du 2026-12-09 ; le repo gagne.
- `THIRD-PARTY-NOTICES.md` / `CONTRIBUTING.md` — les remerciements aux fournisseurs (Quarkus, ONNX Runtime, bge-m3…) et les règles pour contribuer (`git commit -s`).
- `docs/COMPRENDRE-JING-EMBED.md` — ta porte d'entrée : le produit en 10 leçons + le voyage en 6 étapes + le lexique. À relire avant ce cours si besoin.
- `docs/guide/` — Le Grand Guide : 13 parties en 2 volumes (vol. 1 : de zéro à héros, parties I-V ; vol. 2 : de héros à expert mondial, parties VI-XIII). Ta référence de fond, à consulter par chapitre, jamais d'une traite.
- `docs/EXIGENCES-PERFORMANCE.md` — la fiche des exigences de performance (goulot = inférence, SLO, ce qu'on ne fera pas — Kafka, cache distribué…).
- `docs/STRATEGIE.md`, `docs/POSITIONNEMENT.md`, `docs/CONCURRENTS-ET-PLAN.md` — la doctrine produit, le pitch, le plan face aux concurrents (Ollama, TEI, fastembed…).
- `docs/PLAN-PRODUCTION.md`, `docs/LANCEMENT-CHINE.md` — le plan d'ingénierie v2 et la checklist du lancement chinois (jour J : 2026-12-14).
- `docs/passe-*/`, `docs/audit-nuit-*/` — les journaux de bord des sessions passées. Archives : plus tard, pas maintenant.

## 1.3 Cercle 2 — les deux fichiers de configuration

- `pom.xml` — la notice de montage que lit **Maven** (= l'outil qui assemble le programme à partir de la liste des fournisseurs). Versions épinglées : Java 21, Quarkus 3.40.1.2, ONNX Runtime 1.32.0, tokenizer DJL 0.40.0, MCP 2.1.0, Netty 4.1.142.Final (la bibliothèque réseau, épinglée en premier exprès : correction de sécurité). Une seule dépendance ONNX Runtime embarque ses bibliothèques natives ; un seul **profil Maven** (= une variante de construction) : `gpu`.
- `src/main/resources/application.properties` — tous les réglages, avec des commentaires français qui expliquent le POURQUOI : port 8848 (= l'altitude de l'Everest, 8 848 m, clin d'œil), hôte 127.0.0.1 (la machine elle-même), max-tokens 512, max-batch 64, fenêtre de batching 2 ms, file 256, empreintes SHA-256 épinglées des 3 fichiers du modèle…
- `src/test/resources/application.properties` — la version tests : une seule ligne, `jingembed.engine=hash`. Les tests tournent avec le faux moteur, sans jamais télécharger les 570 Mo.

## 1.4 Cercle 3 — le code Java, de la porte au cœur

*(chaque fichier = une phrase ; ils sont dans l'ordre où tu les liras dans la Partie 2)*

1. `api/EmbeddingsRequest.java` — le carnet de commande : le JSON entrant devient un objet Java (`input` = une chaîne OU une liste ; `model` est ignoré, un seul moteur local).
2. `api/EmbeddingsResponse.java` — l'addition : l'objet Java devient le JSON sortant (`object: "list"`, `data[]`, `usage`).
3. `api/EmbeddingsResource.java` — la porte d'entrée HTTP : `/v1/embeddings`, `/v1/models`, `/v1/health…` ; elle valide la commande puis délègue.
4. `api/ErrorMappers.java` — le standard d'erreurs OpenAI : 400 (commande mal formée), 503 (cuisine saturée, avec Retry-After), 500 (panne interne).
5. `api/TokenCheck.java` + `api/ApiTokenFilter.java` — la clé et le garde : si le serveur est exposé au réseau, tout le REST exige `Authorization: Bearer <jeton>` (comparaison en temps constant, anti-attaque par chronométrage).
6. `embedding/EmbeddingEngine.java` — le contrat commun de tous les moteurs (une interface : `name()`, `dimension()`, `embedBatch(texts)`).
7. `embedding/DelegatingEmbeddingEngine.java` — le maître d'hôtel : choisit le moteur (`onnx` ou `hash`) selon la config, valide tout, refuse de démarrer en cas de problème — jamais de repli silencieux.
8. `embedding/DynamicBatchingEngine.java` — le passe-plat : regroupe les commandes quasi simultanées (fenêtre de 2 ms) en UN seul passage cuisine, avec file bornée et refus propre (503).
9. `embedding/OnnxEmbeddingEngine.java` — le cœur : charge le modèle (~570 Mo, vérifié SHA-256), tokenise, appelle ONNX Runtime, récupère le vecteur, normalise.
10. `embedding/HashEmbeddingEngine.java` — le mannequin d'entraînement : faux moteur déterministe, sans aucune valeur sémantique, pour tester sans modèle.
11. `embedding/EmbeddingBatch.java` — le plateau : le résultat d'un lot (vecteurs + compteurs de tokens), profondément immuable.
12. `embedding/BatchMath.java` — les maths de lot pures : remplissage (padding) et lecture des lignes (déjà poolées, ou CLS).
13. `embedding/Vectors.java` — TON fichier maths, 42 lignes : la norme (`l2Normalize`) et le cosinus (`cosine`). Tu sauras le lire ligne à ligne à la fin de ce cours.
14. `embedding/EngineHealthSnapshot.java` + `embedding/InferenceBusyException.java` — la fiche de santé du moteur + l'exception « serveur saturé » (→ 503).
15. `model/ModelConfig.java` — les garde-fous de la config modèle : chemins sûrs, URL du hub limitée à huggingface.co / modelscope.cn, empreintes SHA-256.
16. `model/ModelDownloader.java` — le livreur qui connaît deux adresses (HuggingFace / ModelScope) : 3 tentatives, progression tous les 64 Mo, fichier provisoire `.part` puis renommage d'un coup.
17. `config/StartupChecks.java` — le gardien de l'entrée : refuse toute exposition réseau sans jeton (jamais d'exposition nue).
18. `mcp/EmbeddingMcpTools.java` — la porte de service pour les IA : les outils `embed` et `similarity`, sur `/mcp` (MCP = le protocole qui permet à un assistant IA d'appeler tes outils — porte d'entrée, leçon 8).
19. `mcp/McpTokenFilter.java` — le garde de la porte MCP (même jeton).
20. `metrics/*` — le tableau de bord : compteurs Prometheus (le format standard de surveillance — `JingMetrics`, `BatchingMetrics`), conditions de santé (`HealthEvaluator`, `WorkerLivenessCheck`, `WorkerReadinessCheck`), mesures mémoire (`MemoryGauges` + sondes Windows/Linux), garde du tableau de bord (`MetricsTokenFilter`).

## 1.5 Cercle 4 — les garde-fous (tests, CI, scripts)

- `src/test/java/...` — 18 fichiers de tests (48 tests verts à l'état v0.2) qui verrouillent chaque comportement : `VectorsTest` teste la norme et le cosinus, `DynamicBatchingEngineTest` le passe-plat, `EmbeddingsResourceTest` la porte, etc. Règle du projet : on ne modifie jamais un comportement sans un test qui le verrouille.
- `.github/workflows/release.yml` — l'usine GitHub : à chaque tag `v*`, trois machines (Windows, Linux, macOS arm64) compilent, `jpackage` (l'outil du JDK qui empaquette ton programme avec un JRE embarqué) fabrique `jing-embed.exe` — aucun Java à installer chez le client —, tout est signé SHA-256 et publié (12 fichiers par release).
- `scripts/bench.js` — l'outil de mesure qui a produit tous les chiffres du README (p50 = la valeur sous laquelle tombent 50 % des mesures ; p95/p99 pareil pour 95 %/99 % — guide partie-12 ch.3 ; boucle fermée ou ouverte).
- `scripts/eval/` — 9 jeux d'évaluation de similarité (paires de textes avec une vérité : 1 = même sens, 0,5 = piège, 0 = sans rapport).
- `docs/deploy/nginx.conf` + `docs/deploy/Dockerfile` — le proxy de protection optionnel (10 requêtes/s + rafale de 30, sinon 503) et le conteneur optionnel (le produit reste « un binaire, zéro Docker »).

**> À retenir (Partie 1) :**
1. « 100 % » est borné : 32 classes de code + 18 fichiers de test. C'est fini, et c'est faisable.
2. Toujours lire de la porte vers le cœur : `api/` → `embedding/` → `model/` → `config/` → `mcp/` → `metrics/`.
3. La chaîne qui compte : Resource → Delegating → DynamicBatching → Onnx → (BatchMath, Vectors).
4. Tout le reste (pom, properties, CI, scripts) sert ou protège cette chaîne.
5. Quand doc et code divergent, le code a raison.

**Mini-lexique (Partie 1) :**
- **Serveur** : un programme qui ouvre une porte réseau et attend qu'on frappe (ton exécutable EST le serveur — porte d'entrée, leçon 2).
- **Port** : le numéro de la porte dans l'immeuble réseau (ici 8 848 — l'Everest).
- **Endpoint** : un chemin précis de cette porte (`/v1/embeddings`).
- **HTTP** : le protocole (= les règles de politesse) des échanges web : une requête, une réponse.
- **JSON** : le format d'échange texte : paires nom/valeur, tableaux — lisible par un humain ET par une machine.
- **Framework** : un cadre de travail qui s'occupe des formalités (réseau, HTTP, JSON) pendant que tu écris tes méthodes (ici : Quarkus).
- **Maven** : l'outil qui assemble ton programme à partir du `pom.xml` (la liste des fournisseurs).
- **Dépendance** : une bibliothèque fournisseur (ONNX Runtime, DJL…).
- **Interface** : un contrat signé par plusieurs classes (« toute classe moteur sait faire `embedBatch` »).
- **Record** : une classe-boîte de données, immuable, écrite en une ligne.
- **Annotation** : une étiquette collée sur le code, que le framework lit (`@Path`, `@POST`, `@Inject`…).
- **SHA-256** : l'« empreinte digitale » d'un fichier : 64 caractères qui changent si un seul octet change.
- **JRE** : l'environnement d'exécution Java embarqué dans le binaire (le client n'installe rien).

---

# PARTIE 2 — LE VOYAGE D'UNE REQUÊTE, FICHIER PAR FICHIER

**Objectifs :** suivre `curl -s http://127.0.0.1:8848/v1/embeddings -H "Content-Type: application/json" -d '{"input": "DeepSeek 鲸"}'` depuis la frappe de la commande jusqu'au JSON contenant les 1 024 nombres, en nommant chaque fichier et chaque méthode ; lire ligne à ligne les deux fichiers de maths ; et savoir ce qui se passe quand ça va mal.

## Étape 0 — Ce qui s'est passé AVANT ta commande (le démarrage)

**Analogie :** un restaurant ouvre à 8 h : avant le premier client, les livraisons sont arrivées, le frigo est plein, la cuisine est chaude. Ton serveur fait pareil au démarrage — et il est HONNÊTE : si quelque chose manque, il refuse d'ouvrir au lieu de servir n'importe quoi.

Dans l'ordre exact du code :
1. `config/StartupChecks.java` — le gardien vérifie la porte : l'hôte par défaut est `127.0.0.1` (= « cette machine-ci », appelé **loopback**) ; tout autre hôte (= écouter le monde) est refusé au démarrage, sauf si `jingembed.allow-remote=true` ET un `jingembed.api-token` est configuré. Jamais d'exposition nue.
2. `embedding/DelegatingEmbeddingEngine.java`, méthode `init()` — le maître d'hôtel valide les 12 réglages (**fail-fast** = échouer tout de suite, avec un message précis, plutôt que plus tard sans explication), puis les garde-fous de `model/ModelConfig.java` (chemins sûrs, hub limité), puis construit le moteur :
   - `OnnxEmbeddingEngine.load(...)` — le cœur démarre :
     - l'environnement ONNX Runtime se lance ;
     - les réglages de session : optimisation maximale, un seul run à la fois avec (nombre de cœurs − 1) threads — le commentaire dit pourquoi : « Le parallélisme vient du batching : un run à la fois avec (cœurs - 1), un cœur laissé à Vert.x [le moteur réseau de Quarkus] / au tokenizer / au GC [le ramasse-miettes, le nettoyeur de mémoire] » ;
     - le **livreur** (`model/ModelDownloader.java`) télécharge le modèle si besoin (HuggingFace par défaut, ModelScope pour la Chine) : 3 tentatives, progression toutes les 64 Mo, fichier provisoire `.part` puis renommage atomique (= d'un coup, jamais à moitié) ;
     - la **vérification d'intégrité** (`ModelConfig.verifyFileIntegrity`) : chaque fichier du modèle doit correspondre à son empreinte SHA-256 épinglée, sinon REFUS de démarrer — anti-empoisonnement du modèle ;
     - la **session** se crée : le modèle (~570 Mo, 592 Mo mesurés, int8) est chargé EN MÉMOIRE une seule fois, puis réutilisé pour chaque requête (guide partie-07 §4) ;
     - le **tokenizer** se charge (`tokenizer.json`, un catalogue de 250 002 entrées) ;
     - les **noms d'entrées/sorties sont découverts** sur le graphe (pas codés en dur) : entrées `input_ids` et `attention_mask` ; sortie `dense_vecs` (sinon `sentence_embedding`, sinon `last_hidden_state`) — c'est ce qui rend le code compatible avec l'export int8 ET l'export officiel fp32 ;
     - la **dimension** est lue sur le graphe, avec un repli avoué dans le code : `return 1024; // bge-m3` ;
     - le **warmup** : un lot de 64 textes (des « Jing-Embed warmup » et des « w » × 2 048) est calculé avant l'ouverture — le cuisinier s'échauffe (ça amortit l'initialisation, et ça préchauffe même le pire cas du padding).
   - puis le tout est enveloppé dans `DynamicBatchingEngine` (le passe-plat), qui démarre son **thread ouvrier unique** nommé `jing-embed-batcher`. Un **thread**, c'est un ouvrier qui exécute du code en parallèle ; ici un seul ouvrier cuisine à la fois, exprès.
3. La ligne « **Jing-Embed ready** » s'affiche — c'est celle que le README dit d'attendre avant de faire ton premier curl.

## Étape 1 — La commande que tu envoies (le client)

**Analogie :** une lettre recommandée. L'enveloppe (le **HTTP**) porte : la méthode POST (= « je dépose quelque chose »), l'adresse `127.0.0.1:8848` (= cette machine, porte 8 848), le chemin `/v1/embeddings`, et l'étiquette `Content-Type: application/json` (= « le contenu est du JSON »). La lettre elle-même, c'est le **JSON** : `{"input": "DeepSeek 鲸"}` — une paire nom/valeur : le champ `input` vaut le texte.

`curl` est simplement l'outil qui envoie cette lettre depuis ton terminal. Ta porte d'entrée (leçons 2-3) raconte déjà ce voyage en 6 étapes côté produit ; ici on descend DANS le code.

## Étape 2 — La porte s'ouvre : `EmbeddingsResource` (`api/EmbeddingsResource.java`)

Le framework **Quarkus** est le standard de l'aéroport : il gère les formalités (ouvrir le port, lire HTTP, appeler la bonne méthode, renvoyer la réponse), toi tu écris les méthodes. C'est lui qui lit les **annotations** :

- `@Path("/v1")` sur la classe + `@POST @Path("/embeddings")` sur la méthode = le panneau « ici, POST /v1/embeddings » ;
- `@Consumes(APPLICATION_JSON)` / `@Produces(APPLICATION_JSON)` = on parle JSON à l'entrée et à la sortie ;
- `@RunOnVirtualThread` = chaque requête arrive sur un **thread virtuel** : un fil léger et quasi gratuit (guide partie-09 §6). C'est crucial, tu vas voir pourquoi à l'étape 5.

Puis la méthode `embeddings(EmbeddingsRequest request)` fait le travail du portier — la **validation manuelle** (aucune magie, quatre `if`) :
- `input` absent → **400** ;
- liste vide → **400** ;
- plus de 64 textes (`jingembed.max-batch`) → **400** — jamais découpé, jamais « débrouillé » ;
- un texte de plus de 16 384 caractères (`jingembed.max-chars`) → **400**.

Les codes HTTP en une ligne chacun : **400** = la commande est mal formée (faute du client) ; **503** = la cuisine est saturée, réessaie plus tard ; **500** = panne interne. Le portier refuse ici ; la cuisine, elle, ne refuse jamais (elle tronque) — c'est une **séparation des rôles** écrite noir sur blanc dans le contrat (étape 4).

Enfin, une seule ligne déclenche tout le reste : `engine.embedBatch(texts)`. Le champ `engine` est branché par `@Inject EmbeddingEngine engine` — **l'injection (CDI)** est le régisseur du restaurant : où que tu demandes « le moteur », on te donne le MÊME objet (celui construit au démarrage) ; jamais de `new`. C'est un des grands changements d'habitude par rapport à tes classes Java de gestion : le framework fabrique et relie les objets.

Au passage, la même classe ouvre trois autres portes : `/v1/models` (la liste des modèles — un seul), `/v1/health` (status/model/dimension), et `/v1/healthz` + `/v1/ready` (la santé détaillée du passe-plat : file, délai depuis le dernier lot… — 200 `ok` ou 503 `degraded`).

## Étape 3 — Le carnet de commande : `EmbeddingsRequest` (`api/EmbeddingsRequest.java`)

Ta lettre JSON devient un objet Java — c'est la **désérialisation**, faite automatiquement par **Jackson** (le traducteur JSON ↔ Java).

`public record EmbeddingsRequest(Object input, String model)` — un **record** est une classe-boîte immuable en une ligne. Deux détails qui en disent long :
- `input` est de type `Object` exprès : l'API accepte une chaîne OU une liste de chaînes (comme l'API OpenAI). `model` est **ignoré** — un seul moteur local à la fois : « compatible OpenAI » veut dire « même forme de requête et de réponse », pas « tous les modèles du monde ».
- `@JsonIgnoreProperties(ignoreUnknown = true)` : un client OpenAI qui envoie `encoding_format` ou n'importe quel champ inconnu ne reçoit pas d'erreur — tolérance volontaire.

La méthode `texts()` normalise : une chaîne → une liste d'un élément ; une liste → chaque élément doit être un texte (les tableaux de tokens OpenAI sont refusés avec un message clair) ; null ou vide → 400.

## Étape 4 — Le chef d'orchestre : `DelegatingEmbeddingEngine` (`embedding/DelegatingEmbeddingEngine.java`)

Un seul objet pour tout le restaurant (`@ApplicationScoped`), qui a choisi le moteur au démarrage et qui se contente de : `return delegate.embedBatch(texts);` — c'est de la **délégation** : le maître d'hôtel ne cuisine pas, il transmet. Pourquoi cette couche ? Pour que le choix `onnx`/`hash` reste une affaire de configuration, pas de code.

Le contrat que tous les moteurs signent : `embedding/EmbeddingEngine.java`, une **interface** — `name()`, `dimension()`, `embedBatch(List<String> texts)` (+ `embed(texte)` en confort). Sa documentation est une leçon de discipline, à lire en entier : « les implémentations TRONQUENT les textes trop longs et ne rejettent jamais — les rejets restent la responsabilité de la couche API (HTTP 400). Le défaut n'est pas le contrat. »

## Étape 5 — Le passe-plat : `DynamicBatchingEngine` (`embedding/DynamicBatchingEngine.java`)

**Analogie :** le bus contre le taxi. 16 personnes arrivent en même temps à l'aéroport : 16 taxis (16 trajets, 16 moteurs qui tournent) ou 1 bus (un seul trajet). Le commentaire d'ouverture du fichier le dit avec les vrais chiffres : « 16 requêtes concurrentes d'un texte deviennent *un* run de 16 textes au lieu de 16 runs sérialisés (ou de 503 comme avec un simple sémaphore). »

**Avant** ce passe-plat, la même charge était refusée à 89 % (16 requêtes simultanées) et 95 % (32) — mesuré 2026-11-30. **Après** : 0 rejet jusqu'à 64 requêtes simultanées (mesuré 2026-11-30 et 2026-12-06). C'est LE morceau de code qui a fait passer le produit de « ça plante sous charge » à « ça encaisse ».

Comment ça marche, dans le code :

*Côté client* (la méthode `embedBatch`, exécutée sur ton thread virtuel) :
1. **Admission sous budget** : d'abord un budget en CARACTÈRES (33 554 432 = 2²⁵ ≈ 64 Mio de texte en file — le pire cas 256 × 64 × 16 k caractères a été mesuré à 4,4 Go, cette borne le divise par 8), puis une **file d'attente bornée** de 256 places. Dépassement → 503 immédiat (étape 12).
2. **Le ticket** : la requête est déposée avec un `CompletableFuture` — un **reçu** : « je te promets le résultat, voici le ticket ».
3. `future.get(60 secondes)` — ton thread virtuel ATTEND (bloqué, mais ça ne coûte presque rien : c'est tout l'intérêt du thread virtuel). Au-delà de 60 s : 503 `wait_timeout`.

*Côté ouvrier* (le thread `jing-embed-batcher`, méthode `runLoop`) :
1. vider la file, jusqu'à 64 textes au total ;
2. file vide → il dort (zéro coût) ;
3. **fenêtre de 2 ms** : il laisse les arrivées quasi simultanées monter dans le même bus ;
4. `execute(batch)` : **UN SEUL** `delegate.embedBatch(allTexts)` pour toutes les requêtes du lot — puis il découpe le résultat par requête dans l'ordre d'arrivée et complète chaque reçu (`future.complete(slice)`).

**Calcul à la main sur les vrais chiffres du README :** 1 texte seul ≈ 134 ms (p50, mesuré 2026-11-30, texte court ~29 tokens) ; 16 textes d'un coup ≈ 1,7 s → **1,7 s ÷ 16 ≈ 106 ms par texte** — le bus divise le coût par texte. Et le profil des 134 ms (mesuré 2026-12-08) : le run ONNX ≈ 87 %, la tokenisation ≈ 0,2 %, le reste (HTTP + JSON + fenêtre) ≈ 12 % — le calcul du modèle est le goulot, pas l'emballage.

Les commentaires français de ce fichier sont des mines d'or — trois exemples à lire dans le code : les requêtes trop grosses sont « reportées au tour suivant — jamais ré-enfilées » (sinon l'ouvrier mourait en silence) ; « JAMAIS laisser mourir l'ouvrier » ; et une panne interne devient un 500, « jamais déguisé en “busy” » (un 503 ferait retenter le client pour rien).

## Étape 6 — La cuisine : `OnnxEmbeddingEngine` (`embedding/OnnxEmbeddingEngine.java`)

Un **sémaphore** = un jeton unique qui garantit « un seul cuisinier à la fois » : `inferenceSlots` vaut 1 par défaut (le parallélisme vient du batching, pas de cuisiniers qui se disputent les cœurs). Si le jeton n'est pas libre en 200 ms → 503 `slots_full`.

La méthode `doEmbedBatch` découpe encore en paquets de `maxBatch` (64) — oui, c'est la TROISIÈME couche qui borne à 64 (la porte refuse, le passe-plat plafonne, la cuisine re-découpe). Ce n'est pas de la redondance : chaque couche est indépendante et testable — de la **défense en profondeur**.

## Étape 7 — La découpe : le tokenizer (`doEmbedBatch` + `BatchMath.java`)

**Analogie :** le modèle ne lit pas des lettres, il lit des **briques LEGO** déjà présentes dans son catalogue. Une brique = un **token** : un mot, un bout de mot, un symbole. « DeepSeek 鲸 » ≈ 3 tokens (porte d'entrée, leçon 3). Le catalogue s'appelle le **vocabulaire** : 250 002 briques (guide partie-04b §10.1), et chaque brique porte un **numéro d'identité** (id).

Dans le code, pour chaque texte :
1. texte vide → `ids = {0}` : le token spécial `<s>` (début de phrase) tout seul — « la requête vide reste calculable » ;
2. pré-coupe à 512 × 8 = 4 096 caractères AVANT tokenisation (borne de coût : pourquoi tokeniser un texte énorme pour le jeter ensuite ?) ;
3. `tokenizer.encode(text)` (bibliothèque DJL) → les ids + le **masque d'attention** (la liste des cases « vrai texte » par opposition aux cases de remplissage) ;
4. **troncature** réelle : au-delà de 512 tokens (`jingembed.max-tokens`), on garde les 512 premiers ;
5. **padding** (`BatchMath.pad`) : tous les textes d'un paquet sont alignés sur la longueur du plus long ; les trous sont remplis avec 1 pour les ids (1 = le token « remplissage ») et 0 pour le masque (« ceci n'est pas du vrai texte »). Résultat : une matrice (un tableau à deux dimensions) `long[n][maxLen]` — n ≤ 64 textes, maxLen ≤ 512.

Et juste avant le padding, le code retient le vrai compte : `counts[i] = ids.length` — c'est CE nombre qui deviendra `usage.prompt_tokens` (le README : « usage rapporte les vrais comptes de tokens »).

## Étape 8 — Le calcul : ONNX Runtime et bge-m3 (`doEmbedBatch`)

**ONNX = « le PDF des modèles IA »** (l'analogie de ton guide, partie-02 ch.6) : un format standard pour transporter un modèle entre outils ; **ONNX Runtime = le lecteur de PDF**, qui exécute le modèle. **bge-m3** est le modèle précis (guide partie-02 ch.4) : un réseau de 24 couches et 16 têtes d'attention (l'attention = le mécanisme qui fait se regarder les tokens entre eux — guide partie-06 ch.4), large de 1 024 — il a appris à donner des nombres proches aux textes qui se ressemblent. La version par défaut est **int8** (~570 Mo) : le même modèle « compressé » (la **quantification**, guide partie-02 ch.5) ; la version officielle fp32 pèse 2,3 Go.

Dans le code, l'appel tient en un bloc :
- `OnnxTensor.createTensor(...)` × 2 : un **tenseur** = le tableau de nombres mis dans le format qu'ONNX sait lire (les ids et le masque) ;
- `session.run(entrées, sortiesDemandées)` : **l'inférence** (= faire tourner le modèle ; ici un simple calcul en avant, aucun apprentissage) ;
- le détail malin : on ne demande QUE la sortie dense (`Set.of(outputName)`) — sinon le modèle calculerait aussi les sorties sparse et ColBERT (les deux autres sorties de bge-m3 : mots-clés pondérés et vecteurs fins — pas encore servies par l'API) pour les jeter (~128 Mio d'arène économisés par lot de 64, mesuré 2026-12-07).

Le résultat est un `FloatBuffer` : un long ruban de nombres. Sa **forme** décide de la suite :
- `[n, seq, dim]` = un vecteur PAR TOKEN (les « états cachés » = la flèche de chaque token à la sortie du réseau) → il faut choisir (étape 9) ;
- `[n, dim]` = déjà condensé (`dense_vecs`) → on lit direct.

Le 1 024, lui, vient du graphe (`inferDim` lit la forme, avec le repli avoué `return 1024; // bge-m3`).

## Étape 9 — Le pooling : de N flèches à UNE flèche (`BatchMath.java` — lien maths N1)

**Le problème :** le modèle a produit une flèche par token (3 tokens → 3 flèches de 1 024 nombres) ; l'API doit rendre UNE flèche par texte. **Le pooling** (au programme N1 : « moyenne/pooling ») = fusionner plusieurs flèches en une seule, représentante du texte.

**La vérité du code (à retenir — elle affine ta porte d'entrée) :**
- **Chemin par défaut** (modèle int8) : la sortie `dense_vecs` est DÉJÀ poolée et DÉJÀ normalisée par le modèle lui-même → `readPooledRows` lit les lignes telles quelles. Le code re-normalise ensuite « par sécurité » — un no-op assumé, le commentaire le dit.
- **Chemin de repli** (export officiel fp32 brut, sortie `last_hidden_state`) : **pooling CLS** → `readClsRows` garde le vecteur du PREMIER token de chaque ligne : le token spécial `[CLS]` (position 0), « le secrétaire de séance » (analogie du guide, partie-06 ch.6) — placé en tête, son rôle est de résumer toute la phrase.

**Honnêteté de lecture :** ton guide vol. 1 simplifie (« le serveur fait CLS + L2 ») ; le vol. 2 (partie-06 ch.6) et le CODE disent la vraie histoire : par défaut, le pooling et la normalisation sont DÉJÀ dans le modèle. C'est ton premier exemple concret de la règle « quand doc et code divergent, le code a raison » — et le réflexe d'ingénieur à garder : toujours relire le code.

Lire `readClsRows` ligne à ligne : `base = i × seq × dim` (l'adresse du début de la ligne i) ; on prend les `dim` premières valeurs = le token 0 = CLS. Un simple parcours de tableau — du Java que tu sais déjà lire.

## Étape 10 — La normalisation L2 : la longueur standard (`Vectors.java` — ton fichier maths)

**Analogie :** deux textes au même sens donnent deux flèches dans la même DIRECTION, mais de longueurs différentes (l'un est plus long que l'autre). Pour comparer des directions, on ramène tout le monde à la longueur 1 — comme si toutes les flèches devenaient des baguettes d'un mètre. C'est la **normalisation L2** ; la **norme**, c'est la longueur de la flèche.

Le code complet (à savoir lire ligne à ligne) :
```java
public static float[] l2Normalize(float[] v) {
    double norm = 0;
    for (float x : v) { norm += (double) x * x; }   // somme des carrés
    norm = Math.sqrt(norm);                          // racine carrée → la longueur
    if (norm > 0) {
        for (int i = 0; i < v.length; i++) {
            v[i] = (float) (v[i] / norm);            // chaque composante ÷ longueur
        }
    }
    return v;
}
```
**Calcul à la main sur les vrais chiffres de ton guide** (partie-02 ch.3, l'exemple du guide lui-même) : v = (3, 4). Norme = √(3² + 4²) = √25 = **5**. Normalisé : (3/5, 4/5) = (**0,6**, **0,8**). Vérification : √(0,6² + 0,8²) = √(0,36 + 0,64) = √1 = **1** : une baguette d'un mètre. Tes vrais vecteurs font la même recette avec 1 024 nombres (1 024 × 4 octets = 4 Ko par vecteur — guide partie-06, exercices).

**Le cadeau** (guide partie-06 ch.6) : une fois normalisés, le cosinus se réduit au produit scalaire. Pourquoi : cos(u, v) = (u·v) / (‖u‖ × ‖v‖) ; si ‖u‖ = ‖v‖ = 1, le dénominateur vaut 1. Ce « cadeau » est la raison d'être de l'étape : comparer devient une simple somme de produits.

## Étape 11 — Le retour : l'addition (`EmbeddingBatch` → `EmbeddingsResponse` → JSON)

La remontée inverse : le moteur rend un `EmbeddingBatch` (vecteurs + compteurs, profondément immuable — chaque tableau est cloné à la construction) ; le passe-plat découpe par requête et complète le reçu ; la porte reçoit le lot et fabrique la réponse — **sans écrire une seule ligne de JSON à la main** : le record EST la réponse, Jackson traduit :

```json
{"object":"list","data":[{"object":"embedding","index":0,"embedding":[0.023,-0.041,…]}],
 "model":"gpahal/bge-m3-onnx-int8/model_quantized.onnx",
 "usage":{"prompt_tokens":3,"total_tokens":3}}
```
(exemple illustratif : le vrai `embedding` contient 1 024 nombres, et `prompt_tokens` = `total_tokens` = le vrai compte de l'étape 7 — normal : on ne génère pas de texte, on encode.)

**Et à quoi sert cette flèche ?** À comparer des textes par l'ANGLE : le **cosinus**, un nombre entre −1 et 1. `Vectors.cosine`, ligne à ligne : `dot += a[i]*b[i]` (le **produit scalaire**, la somme des produits composante par composante) ; `na` et `nb` (les carrés, pour les deux normes) ; `dot / (√na × √nb)` (la formule du cosinus) ; borné à [0, 1] pour l'usage similarité.

**Calcul à la main (les vrais chiffres du guide, partie-02 ch.3) :** u = (3, 4), v = (4, 3). u·v = 3×4 + 4×3 = **24**. ‖u‖ = 5, ‖v‖ = 5. cos = 24 / 25 = **0,96** → presque la même direction. Les mesures réelles du projet : cos(fr ≈ en) = **0,81**, cos(fr ≈ pain) = **0,41** (smoke de référence, bge-m3 int8).

**Le lien avec ton programme N1, dit en une phrase :** vecteur → produit scalaire → norme → cosinus : TOUTE la chaîne tient dans les 42 lignes de `Vectors.java` — c'est le premier fichier du projet que tu sauras expliquer à 100 %.

Bonus : l'outil MCP `similarity` (`mcp/EmbeddingMcpTools.java`) fait exactement ce calcul pour toi — un seul passage d'inférence pour les deux textes (`engine.embedBatch(List.of(a, b))` + `Vectors.cosine`) — et l'outil `embed` est la même cuisine par la porte de service `/mcp`.

## Étape 12 — Quand ça va mal : `ErrorMappers` et le 503 honnête (`api/ErrorMappers.java`, `embedding/InferenceBusyException.java`)

Un format d'erreur unique, compatible OpenAI : `{"error": {"message", "type", "code"}}` — les détails techniques restent dans les logs, jamais dans la réponse (pas de fuite d'information).
- **400** (`invalid_request_error` / `invalid_input`) : la commande est mal formée — la porte a refusé (étape 2).
- **503** (`server_error` / `overloaded`) : la cuisine est saturée. Le corps porte la CAUSE : `queue_full` (file pleine), `wait_timeout` (60 s dépassées), `shutting_down` (arrêt en cours), `slots_full` (cuisinier occupé) — et l'en-tête `Retry-After` : « réessaie dans X secondes ». C'est de la **backpressure** : dire non proprement plutôt que s'effondrer (guide partie-10 ch.3).
- **500** (`internal_error`) : panne interne — jamais déguisée en « busy » (un 503 ferait retenter le client pour rien).

**Le Retry-After est DYNAMIQUE — calcul à la main :** « combien de temps pour vider la file ? » = (textes en file + en vol) ÷ 64, arrondi au lot supérieur, × le temps récent d'un lot, borné entre 7 et 60 s. Exemple chiffré : 100 textes en attente, un lot prend ≈ 8 s (7-9 s mesurés en saturation) → 100 ÷ 64 = 1,56 → 2 lots → 2 × 8 = **16 s**. (Le « temps récent d'un lot » est une moyenne glissante mise à jour après chaque lot.) Le commentaire du fichier raconte pourquoi : un 7 s fixe faisait retenter le client docile en pleine vidange (mesuré : 277 rejets à 20 req/s → 90/277 retentées OK).

**Piège de lecture assumé :** le commentaire d'`InferenceBusyException` annonce encore « queue_full 7 s » alors que le code fait mieux (dynamique) — deuxième preuve de la règle : le code gagne sur le commentaire.

**Le discriminateur documenté** (STRATEGIE §6) : 503 AVEC `Retry-After` = serveur saturé ; 503 SANS = le rate-limiter nginx devant le serveur (10 req/s, rafale 30). Les clients peuvent ainsi décider de monter en charge ou pas.

**Parenthèse sécurité (pour mémoire, à creuser dans le guide partie-11) :** jeton `Authorization: Bearer` obligatoire dès que le serveur écoute au-delà de la machine (comparaison en temps constant, anti-chronométrage) ; empreintes SHA-256 du modèle (anti-empoisonnement) ; révision du repo épinglée (= fixée à un commit précis, anti tags mouvants) ; aucune télémétrie, les textes ne sont jamais journalisés.

**> À retenir (Partie 2) :**
1. Le voyage tient en une chaîne : Resource → Delegating → DynamicBatching → Onnx → (BatchMath, Vectors) → réponse.
2. Le batching est le bus : 2 ms de patience, un seul passage réseau, 0 rejet là où l'ancien système refusait 89-95 %.
3. Par défaut, le pooling et la L2 sont déjà faits par le modèle int8 ; le code garde le chemin CLS pour les exports bruts. Le code est la vérité.
4. `Vectors.java` = tes maths N1 en 42 lignes : norme (√somme des carrés) et cosinus (produit scalaire ÷ produit des normes).
5. Les erreurs sont une fonctionnalité : 400 = ta faute ; 503 = patience (Retry-After causal) ; 500 = panne, jamais déguisée.

**Mini-lexique (Partie 2) :**
- **Thread** : un ouvrier qui exécute du code ; **thread virtuel** : un ouvrier léger et quasi gratuit, parfait pour ATTENDRE sans gaspiller.
- **Sémaphore** : un jeton unique qui garantit « un seul à la fois ».
- **CompletableFuture** : un reçu promettant un résultat futur.
- **Délégation** : transmettre le travail plutôt que le faire soi-même.
- **Défense en profondeur** : la même limite vérifiée par plusieurs couches indépendantes.
- **Token** : une brique du vocabulaire du modèle (~1 brique ≈ 4 caractères ; ≈ ¾ de mot en anglais — guide partie-05).
- **Vocabulaire** : le catalogue des briques connues du modèle (250 002 ici).
- **Padding** : compléter les textes courts jusqu'à la longueur du plus long ; **masque d'attention** : dire « ces cases sont du remplissage ».
- **Tenseur** : un tableau de nombres au format qu'ONNX sait lire.
- **Inférence** : faire tourner le modèle (calcul en avant) ; **session ONNX** : le modèle chargé en mémoire, réutilisé pour chaque requête.
- **Quantification int8** : la version « compressée » du modèle (~570 Mo au lieu de 2,3 Go).
- **Pooling** : fusionner les flèches des tokens en une seule flèche par texte ; **CLS** : le token spécial de tête qui résume la phrase.
- **Norme** : la longueur de la flèche ; **produit scalaire** : la somme des produits composante par composante ; **cosinus** : l'angle entre deux flèches (−1 à 1).
- **Normalisation L2** : ramener la flèche à la longueur 1 (diviser par la norme).
- **Backpressure** : dire non proprement (503) plutôt que s'effondrer.
- **Fail-fast** : échouer tout de suite, avec un message précis, plutôt que plus tard sans explication.

---

# PARTIE 3 — TES EXERCICES DE REFORMULATION (la charte, non négociable)

**Mode d'emploi :** demain matin, lis la Partie 1 puis réponds aux exercices 1-4 AVEC TES MOTS, directement dans cette discussion (interdiction de copier-coller). Ensuite la Partie 2 et les exercices 5-10. Chaque exercice a un critère de réussite — « un exercice sans critère de réussite n'est pas un exercice » (ton guide, partie-07 §8). On ne passe au suivant que quand la reformulation est juste. « Si tu ne reformules pas, on n'a pas fini. »

1. **Ton image à toi.** Je t'ai donné le restaurant : invente la TIENNE (usine ? hôpital ? gare ?) et fais correspondre les quatre rôles de la chaîne : porte (`EmbeddingsResource`), chef d'orchestre (`DelegatingEmbeddingEngine`), passe-plat (`DynamicBatchingEngine`), cuisine (`OnnxEmbeddingEngine`). *Critère : les 4 rôles sont là, et ce que chacun fait est juste avec tes mots.*
2. **« Compatible OpenAI » honnêtement.** Reformule pourquoi `model` est ignoré et ce que « compatible » veut vraiment dire (même forme, pas tous les modèles). *Critère : tu cites le champ `input` (chaîne OU liste) et la tolérance aux champs inconnus — sans employer un terme que tu ne saurais pas définir.*
3. **Le bus.** Explique pourquoi 16 requêtes × 1 texte font UN seul run, et refais le calcul 1,7 s ÷ 16 ≈ 106 ms par texte — avec tes chiffres et tes mots. *Critère : tu sais dire pourquoi « avant le passe-plat, 89 % de 503 » et « après, 0 rejet ».*
4. **Les maths à la main.** Sans regarder le cours : norme de (3, 4), normalisation → (0,6, 0,8), puis cosinus de (3,4) et (4,3) = 24/25 = 0,96. *Critère : les trois calculs justes, posés à la main, et tu sais dire ce que 0,96 signifie.*
5. **Le padding.** Pourquoi remplit-on les trous, et pourquoi le masque vaut 0 dans les trous ? *Critère : tu expliques « aligner sur le plus long » et « ceci n'est pas du vrai texte » avec tes mots.*
6. **Le piège du pooling.** Reformule la différence entre `dense_vecs` (déjà poolé) et `last_hidden_state` (CLS), et pourquoi le code garde les deux chemins. *Critère : tu dis pourquoi ta porte d'entrée simplifie et pourquoi le code est la vérité.*
7. **Le voyage à voix haute.** Raconte les 12 étapes dans l'ordre, chaque fichier nommé. *Critère : 10 noms de fichiers sans aide.*
8. **Le 503 honnête.** Les 4 causes + refais le calcul du Retry-After dynamique (100 textes, lot de 8 s → 16 s). *Critère : tu sais dire pourquoi « fixe à 7 s » était faux et pourquoi on borne entre 7 et 60 s.*
9. *(Niveau 2)* Ouvre `Vectors.java` et explique CHAQUE ligne de `cosine` à voix haute. *Critère : tu expliques `na`, `nb`, `denom` et le bornage [0, 1].*
10. *(Niveau 2)* Question piège : on veut passer la limite de 512 à 1 024 tokens — quel fichier modifie-t-on, et pourquoi est-ce un RÉGLAGE et pas une constante du code ? *Critère : tu cites `application.properties` (ou la variable `JINGEMBED_MAX_TOKENS`) et tu expliques le voyage du réglage jusqu'à `OnnxEmbeddingEngine`.*

Je corrigerai chacune de tes reformulations avec toi, avec exigence et sans condescendance. Prends ton temps : 30-60 min par séance, jamais plus d'une Partie par jour si c'est plus confortable.

---

# PARTIE 4 — TA FEUILLE DE ROUTE (du camp de base au sommet)

- **Demain matin :** ce cours + tes reformulations ici. C'est déjà le camp de base installé.
- **Séance suivante : IntelliJ.** Ouvrir le projet par `pom.xml` (projet Maven), puis naviguer classe par classe AVEC la carte en main : retrouver dans l'IDE chaque étape du voyage (Ctrl+Clic de `engine.embedBatch` jusqu'à `session.run`). Toujours en lecture : on ne lancera le serveur que quand tu le décideras (570 Mo à télécharger au premier démarrage).
- **Ensuite, dans ton ordre :** maths N1 dans Le Grand Guide, partie-02 ch.3 (vecteurs → produit scalaire → norme → cosinus, avec le calcul à la main 24/25 = 0,96) ; puis partie-04b (la lecture du code version guide — compare avec ce cours : tu verras où le guide simplifie et où il précise).
- **Les camps d'altitude** (un à la fois, une notion par séance) : partie-06 (l'intérieur de bge-m3), partie-07 (ONNX en profondeur), partie-09 (la JVM — la machine virtuelle Java, l'environnement qui exécute ton code), partie-10 (performance), partie-11 (sécurité), partie-12 (le benchmark).
- **Le sommet :** relire n'importe quel fichier du projet et l'expliquer à quelqu'un d'autre avec tes mots. L'épilogue de ton guide le dit : rien ne révèle mieux une incompréhension que d'essayer d'expliquer.

Bonne lecture, Thomas. À demain matin — je t'attends avec tes reformulations.

---

*Fichier créé le 2026-12-10 (~02h30) pendant la séance « cours de lecture du code ». À committer avec la prochaine fournée de docs, et à lier depuis le README/docs si on le publie.*
