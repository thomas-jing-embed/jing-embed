# Jing-Embed face aux concurrents — panorama franc et plan (séance du 2026-12-09/10)

*Écrit pendant la séance licence du 2026-12-09/10 (le « cours de minuit », partie 2), pour
Thomas. Complète [STRATEGIE.md](STRATEGIE.md) et [POSITIONNEMENT.md](POSITIONNEMENT.md) —
c'est la version pédagogique de la stratégie, pas un document officiel de remplacement.
Tous les chiffres sont datés et mesurés : primauté au réel, rien sans mesure.*

---

## 1. Le tableau des concurrents (état vérifié au 2026-12-09, complété Vespa le 2026-12-10)

| Concurrent | Ce que c'est | Leur force | Où on les bat (vérifié) |
|---|---|---|---|
| **Ollama** | le leader local généraliste (Go) | installé partout, marque, communauté | bge-m3 en **dense seulement** (leur issue sparse dort depuis août 2024) ; pas de MCP ; pas Chine-first ; plus lourd (daemon + Modelfile) ; **mesuré plus lent** : 273-280 ms vs nos 174-179 ms (S1, 2026-12-09) |
| **TEI** (HuggingFace, Rust) | le serveur d'embeddings de référence | ultra-rapide (Rust), crédibilité HF | bge-m3 **dense only** (sparse/ColBERT exigent vLLM/FlagEmbedding en Python) ; pas de MCP ; 100 % occidental, déploiement Docker ; ⚠️ **pas encore mesuré face à nous** — le trou n°1 de notre preuve |
| **Xinference** | le standard local chinois | riche, grosse communauté | lourd (PyTorch) ; pas de MCP natif constaté |
| **CrispEmbed** | le plus proche de notre delta (bge-m3 GGUF, 3 sorties) | léger | bibliothèque C à intégrer soi-même ; pas de MCP ; pas d'auth ; **mesuré ×3-6 plus lent** sur notre machine (2026-12-08) |
| **fastembed** (Qdrant) | bibliothèque Python | simple | ce n'est **pas un serveur** ; mesuré plus lent (383-901 ms) |
| **SiliconFlow / Gitee AI** | API cloud bge-m3 | gratuites / très bon marché | les données partent ; quotas + 实名认证 durcis (vérifié 2026-12-07 : rate limits, ¥0,07/M tokens en gros lots) → ils érodent l'argument « local », mais durcissent le nôtre |
| **local-embed** | notre jumeau Python, 0 étoile | — | install douloureuse, pas de distribution |
| **Vespa** (recherche/ranking, ex-Yahoo) | couche stockage + classement, pas un moteur d'inférence | scalabilité en prod revendiquée (Perplexity/Spotify/Yahoo, 100k QPS — source vespa.ai) | hybride M3 **oui, en plateforme lourde** : Docker + cluster JVM, 4-6 Go min ; son exemple officiel encode en **Python** ; fusion = somme pondérée (pas RRF) ; MCP = observabilité Cloud ; pas Chine-first (ajouté 2026-12-10) |

**Nos deltas vérifiés (pourquoi on existe) :** un seul binaire sans Python/Docker ; **MCP natif**
(absent partout ailleurs) ; les **trois sorties bge-m3** dans le moteur (le dense est servi
aujourd'hui, sparse/ColBERT en v0.3) ; **Chine-first** (ModelScope, Gitee/GitCode, README_ZH) ;
mesuré **n°1 des serveurs testés** sur notre machine ; sécurité fail-closed + SHA-256 épinglés.
Depuis l'enquête Vespa (2026-12-10), la carte a deux couches : **rivaux** = les moteurs
d'inférence (TEI, Ollama, fastembed, Xinference, CrispEmbed) ; **complémentaires** = le
stockage/ranking (Vespa, Qdrant, Milvus, Weaviate), que nous pouvons alimenter.

## 2. Où Ollama nous bat (et où il ne nous bat pas)

| Secteur | Ollama | Nous | Verdict mesuré |
|---|---|---|---|
| Performance brute (bge-m3) | 273-280 ms | **174-179 ms** | ✅ nous (S1, 2026-12-09) |
| Largeur du catalogue | des milliers de modèles | bge-m3 uniquement | ❌ Ollama (mais c'est un autre métier) |
| Écosystème | intégré partout | rien encore | ❌ Ollama |
| Communauté / marque | énorme | 0 star au lancement | ❌ Ollama (pour l'instant) |
| GPU | mature, benchmarké | non benchmarké | ❌ Ollama (à combler) |
| MCP natif | absent | **présent** | ✅ nous |
| Chine-first | non | **oui** | ✅ nous |

**Conclusion : sur le cœur de métier (servir bge-m3), on est mesurés plus rapides.** Ollama
nous bat sur la généralité, l'écosystème et la marque — pas sur la performance de notre secteur.

## 3. La scalabilité n'est PAS du travail à perte

Trois arguments, dans l'ordre :

1. **« Privé et local » ne veut pas dire « petit ».** Une entreprise qui fait du RAG sur des
   décennies d'archives, un intranet de milliers d'employés, ou des millions d'utilisateurs en
   Chine : c'est du local ET ça scale. Le README chiffre le SLO pour 1 million d'utilisateurs
   (~130 instances, calculé 2026-12-08). Ce calcul est le fruit du travail « scalabilité ».
2. **La charte du projet l'exigeait** : « scalabilité à plusieurs millions d'utilisateurs »
   fait partie des exigences niveau mondial (2026-11-30). Ce n'est pas du sur-travail : c'est
   le standard du projet.
3. **La porte ouverte ce soir — double licence / SaaS hébergé — c'est là que la scalabilité
   devient de l'argent.** Tout ce qui a été mesuré (batching dynamique, file bornée, SLO,
   multi-instances) est le socle de la monétisation future.

Chiffres clés de la scalabilité (mesurés) : plafond boucle fermée ≈ 9,3 textes/s par instance ;
capacité open-loop ≈ 5,3 textes/s ; genou 9,5-10 req/s ; ≥ 12 req/s → 281-315 rejets stables ;
au SLO p99 ≤ 1 s : ≈ 2 req/s/instance ; 2 instances sur une machine ≈ 1,0× (isolation/HA,
pas vitesse). Tout est daté et reproductible — rien n'est affirmé sans mesure.

## 4. TEI : référence, pas imbattable

« Imbattable » est une **hypothèse**, pas un fait. TEI est le serveur de référence (Rust,
crédibilité HuggingFace) — mais :

- bge-m3 en **dense seulement** (sparse/ColBERT exigent vLLM/FlagEmbedding, une stack Python séparée)
- **pas de MCP** ; pas de Chine-first ; déploiement Docker
- **aucun chiffre comparatif face à nous n'existe encore** — c'est le trou n°1 de notre preuve

Nos chiffres actuels (n°1 des 4 serveurs testés) suggèrent que c'est jouable. Rien de plus,
rien de moins : **la première étape du plan est de le mesurer.** On verra les nombres.

## 5. La nouveauté v0.3 : dense + sparse + ColBERT + hybride RRF

Le modèle bge-m3 produit **trois sorties nativement**. Nous n'en servons qu'une aujourd'hui :

- **Dense (v0.2, aujourd'hui)** : une flèche de 1024 nombres → le SENS global. Fort, mais se
  trompe sur les termes exacts (noms propres, codes produit, jargon, mots chinois précis sans espaces).
- **Sparse (v0.3)** : un grand vecteur « clairsemé », style BM25 amélioré — chaque mot du
  vocabulaire a un poids, presque tout est à zéro. Parfait pour les **termes exacts et rares**
  (« E503 », « 鲸维 », un numéro de série).
- **ColBERT (v0.3)** : un vecteur **par token** — comparaison fine mot à mot, utilisée en
  **re-rangement final** pour la précision.
- **Hybride RRF** : on fusionne le classement dense et le classement sparse. RRF = *Reciprocal
  Rank Fusion* : chaque document reçoit un score `1/(k + rang)` dans chacune des deux listes,
  on additionne les deux scores → nouveau classement. Chaque liste compense les faiblesses de
  l'autre ; ColBERT affine ensuite. C'est la **recette complète de bge-m3** — personne ne la
  livre en un seul binaire local sans Python.

**Pour qui est-ce un plus ?** L'utilisateur chinois d'abord, et fort : le chinois n'a pas
d'espaces entre les mots et les recherches y reposent beaucoup sur les termes exacts — le cas
où le dense seul rate. Ensuite tout le monde : toute recherche professionnelle (docs techniques,
juridique, code) gagne au hybride.

**Ollama ou TEI font-ils déjà ça en local ?** En **dense**, oui (c'est pour ça qu'on les a
mesurés). En **hybride dense+sparse+ColBERT sans Python**, **non** : Ollama est dense-only, TEI
dense-only pour bge-m3. C'est notre delta — étroit, mais réel. La fenêtre se fermera : d'où le plan.

**Et Vespa ?** Honnêteté d'abord : Vespa (la plateforme de recherche ex-Yahoo) fait déjà
l'hybride M3 — c'est son exemple officiel (stockage des 3 sorties + classement
`0,4·dense + 0,2·lexicale + 0,4·max_sim` + BM25). Ce qui nous distingue reste **la forme** :
chez eux c'est une plateforme lourde (Docker, cluster JVM, 4-6 Go de RAM minimum) et leur
exemple encode les textes en **Python** (FlagEmbedding). Notre delta « un seul binaire, zéro
Python » tient donc — mais « premier à auto-héberger l'hybride M3 » serait FAUX, Vespa le
fait depuis 2024. Et leur fusion officielle est une somme pondérée, pas du RRF : notre
recette hybride RRF clé en main reste à démontrer.

## 6. Vespa : le poids lourd qui nous avait échappé (enquête du 2026-12-10)

Comment il a pu nous échapper : notre prospection cherchait les **moteurs d'inférence**
(les alternatives à `POST /v1/embeddings`). Vespa est une **plateforme de recherche** — il
n'apparaît que si l'on cherche « bge-m3 hybride colbert », c'est-à-dire notre territoire
v0.3/v0.4. Zéro occurrence de « Vespa » dans nos docs avant cette enquête (vérifié par grep).

Ce qu'il est (faits vérifiés 2026-12-10) :

- Né chez Yahoo (2013), société à Trondheim ; en production chez **Perplexity, Spotify,
  Yahoo** et 100 000 req/s — chiffres **revendiqués par vespa.ai**, non vérifiés
  indépendamment ; AWS ISV Accelerate (09/2025) puis AWS AI Competency (30/09/2026),
  partenariat Voyage AI (MongoDB, 08/2026) : acteur vivant et en croissance.
- Son notebook officiel « BGE-M3 — The Mother of all embedding models » stocke les trois
  représentations (dense, lexicale, ColBERT) et les classe avec `0,4·dense + 0,2·lexicale +
  0,4·max_sim` + BM25. Revendication : « seul moteur de service scalable à gérer les 3
  représentations M3 » — vraie chez eux.
- Mais dans cet exemple, **l'inférence se fait en Python** (FlagEmbedding, côté client) :
  Vespa stocke et classe, il n'infère pas. Déploiement : Docker, 4-6 Go de RAM minimum
  dédiés, cluster JVM multi-processus. Son serveur MCP public sert l'**observabilité** de
  Vespa Cloud, pas les embeddings.
- **Aucune offre ni communauté chinoise** — le créneau Chine d'abord est intact.

Ce que ça change pour nous :

- Le delta « un seul binaire, zéro Python, MCP natif, REST authentifié » **survit tel quel** —
  à condition de ne jamais le reformuler en « premier à auto-héberger l'hybride M3 » (faux).
- Carte en deux couches : **rivaux** = moteurs d'inférence (TEI, Ollama, fastembed,
  Xinference, CrispEmbed) ; **complémentaires** = stockage/ranking (Vespa, Qdrant, Milvus,
  Weaviate) — nous pouvons les alimenter.
- **Opportunité d'écosystème** : leur exemple officiel encode en Python ; remplacer cette
  étape par Jing-Embed (un seul binaire) est un hook crédible, dans l'esprit de l'étape 4
  du plan. Bonus : Vespa est en Java — ses docs nous seront lisibles.

## 7. Le plan en 7 étapes (pour égaler puis battre — sur NOTRE terrain)

1. **Mesurer TEI (+ documenter Vespa)** — boucher le trou de la preuve (TEI : quelques
   jours, pas des mois ; Vespa : comparaison documentée — son déploiement Docker tombe sous
   le même blocage que TEI pour un bench local).
2. **Livrer v0.3** — sparse + ColBERT + hybride RRF : le delta que personne n'a en un binaire.
3. **Lancement Chine 2026-12-14** — premiers vrais utilisateurs, premiers retours (le signal,
   pas les stars).
4. **Verrouiller l'écosystème** — issue/PR mcpproxy-go, intégrations Dify/FastGPT, compatibilité
   LangChain.
5. **Benchmarker le GPU** — notre seule vraie faiblesse face à Ollama (build CUDA existant,
   zéro chiffre publié).
6. **Communauté en mandarin** — HelloGitHub, V2EX, réponses rapides ; jamais de star-farming.
7. **Monétisation** — seulement sur signaux réels : licence commerciale (la porte AGPL est
   ouverte, contact dans le README), puis SaaS hébergé (là où la scalabilité devient de l'argent).

Chaque étape a un risque identifié (consigné dans POSITIONNEMENT.md : la douve est fine, un
concurrent peut copier MCP + sparse en quelques semaines — le beachhead Chine doit se prendre vite).

## 8. Le verdict franc (l'ambition canalisée)

Vouloir « battre Ollama » tout court, c'est viser l'Everest de la généralité avec les jambes
d'un alpiniste solo : irréaliste aujourd'hui. **Vouloir être le meilleur serveur d'embeddings
de la stack DeepSeek/MCP en Chine, puis élargir** : c'est l'Himalaya qu'on peut franchir, et
trois cordes sont déjà posées (les mesures datées, le MCP natif, la Chine-first). L'ambition
reste entière — elle est **canalisée sur la niche d'abord**, conformément au positionnement
du 2026-11-30. Le monde viendra après, sur signaux réels.

---

*Fichier créé le 2026-12-10 (~00h45) pendant la séance licence ; enquête Vespa ajoutée le
2026-12-10 (~03h00) et committée avec POSITIONNEMENT.md et STRATEGIE.md. À relire en regard
de STRATEGIE.md à chaque discussion stratégie.*
