# Partie IV — Notre projet Jing-Embed, de l'idée au binaire

---

## 1. L'histoire vraie : du pitch de Gemini au choix du rabat-joie

Objectifs : comprendre comment ce projet est né, quelles décisions ont été prises et pourquoi — et en tirer une méthode de travail que tu pourras réutiliser partout.

### 1.1 Le point de départ : une conversation avec Gemini

Tout a commencé par une discussion que tu as eue avec Gemini, l'assistant de Google. Tu cherchais « une application pour DeepSeek et pour sa communauté ». Gemini a d'abord raconté l'histoire de Hunter Bound, un Américain surnommé « Frère Baleine » (Jing Yu Ge) par les développeurs chinois : ex-étudiant en droit et chef d'orchestre, il avait créé CodeWhale, un terminal ultra-rapide pour les modèles DeepSeek, et avait conquis la communauté chinoise en traduisant sa documentation en mandarin, en créant des miroirs de téléchargement accessibles depuis la Chine et en discutant directement sur WeChat.

Gemini t'a alors proposé un plan : construire « Jing-Flow » (鲸流, « courant de baleine »), un proxy MCP intelligent en Java qui filtrerait les outils MCP inutiles pour économiser des tokens, et routerait les requêtes vers le modèle le moins cher. Son argument : « personne ne l'a encore fait proprement, la voie est libre ».

### 1.2 Le réflexe qui a tout changé : vérifier avant de coder

Et là, tu as fait le geste le plus important de toute la journée. Tu n'as pas dit « super, allons-y ». Tu as dit : **« tu peux vérifier qu'un tel outil n'existe pas avant ? »**

C'est LE réflexe du métier. Écrire du code sans vérifier que le terrain est libre, c'est construire un immeuble sans regarder si le terrain appartient déjà à quelqu'un. Gemini avait vérifié en surface. Moi, j'ai creusé — et le terrain n'était PAS libre :

- **smartmcp-router** (Python) : routage d'outils MCP selon le prompt, exactement le concept du pitch.
- **mcp-spine** (Python) : minification des schémas d'outils, budgets de tokens.
- **mcpproxy-go** (Go) : très actif, déjà à la version 0.70, avec profils et politiques de filtrage.
- **solon-ai-talent-gateway** (Java, Chine) : une passerelle MCP chinoise en Java.
- **New API** : la passerelle dominante en Chine, 52 000 étoiles, qui gère déjà des relais d'embeddings.

Leçon n°1 de cette partie, et peut-être du guide entier : **l'optimisme commercial d'un plan n'est pas une preuve que le terrain est libre.** « La voie est libre » se vérifie, ça ne se décrète pas. Et un bon binôme, c'est quelqu'un qui demande la vérification — comme tu l'as fait.

### 1.3 La découverte qui a retourné la partie

En creusant, j'ai trouvé un fait bien plus intéressant que le créneau du proxy MCP : **DeepSeek n'a pas d'API d'embeddings**. Concrètement : si un développeur veut construire de la recherche sémantique, du RAG ou du routage intelligent d'outils avec DeepSeek, il est obligé de sortir de l'écosystème DeepSeek — appeler un fournisseur tiers (SiliconFlow, Gitee AI), ou faire tourner un modèle local lourd (Ollama, Xinference). Il n'existait pas de brique légère, locale, Chine-first, « un fichier à installer », pour ça.

Et surtout : même les concurrents du proxy MCP en avaient besoin. mcpproxy-go, par exemple, fait son routage en BM25 (une méthode lexicale, sans sémantique) et a le « vector search » dans sa feuille de route. La brique embeddings manquait À TOUT LE MONDE, pas seulement à nous.

### 1.4 La bascule stratégique

C'est là qu'on a inversé le plan de Gemini. Plutôt que d'être le cinquième proxy MCP d'un marché encombré, on a choisi de construire **la brique qui manquait à tous les autres** : un serveur d'embeddings local. Et le plus beau : si un jour on veut faire le routeur « Jing-Flow », il aura déjà son moteur sémantique — notre propre brique. On construit la fondation d'abord, la maison ensuite.

Le positionnement a aussi changé d'argument. Gemini disait « il manque une brique ». C'était à moitié faux : les API gratuites (SiliconFlow, Gitee AI) comblent déjà ce besoin pour beaucoup de monde. Notre vrai marché, c'est : **offline, privé, sans quota, sans Docker** — le développeur qui ne veut pas que ses textes partent sur le cloud, qui ne veut pas dépendre d'un quota gratuit qui peut disparaître, qui veut un seul fichier et zéro installation.

> À retenir : un projet ne naît pas d'une bonne idée ; il naît d'une bonne idée APRÈS avoir vérifié que le terrain est libre et que l'argument tient debout.

Mini-lexique :
- proxy MCP : programme intermédiaire qui intercepte et filtre les échanges entre un assistant et ses outils
- BM25 : méthode de recherche lexicale (sur les mots exacts), sans comprendre le sens
- vector search : recherche par similarité sémantique (grâce aux embeddings)
- RAG : technique qui récupère des documents pertinents avant de laisser le modèle répondre
- quota : limite d'utilisation imposée par un service (gratuit ou payant)

---

## 2. Le positionnement final, mot par mot

Objectifs : comprendre la phrase qui résume tout le projet, et pourquoi chaque mot a été pesé.

Notre positionnement tient en une phrase, écrite après le rapport de recherche :

> « Le serveur d'embeddings local en un seul binaire que la stack DeepSeek installe depuis Gitee en une commande — zéro Python, zéro Docker, MCP + OpenAI-compatible, modèles miroirs sur ModelScope. »

Décortiquons chaque morceau :

- **« serveur d'embeddings »** : notre produit ne fait qu'une chose, mais il la fait bien. Transformer du texte en vecteurs. Pas de base de données, pas de chatbot, pas d'interface compliquée. Une chose, faite proprement.
- **« local »** : tout se passe sur la machine de l'utilisateur. C'est notre argument n°1 : la vie privée. Aucun texte ne quitte la machine.
- **« en un seul binaire »** : l'utilisateur télécharge UN fichier (notre app packagée de 217 Mo), le lance, et ça marche. Pas besoin d'installer Java, Python, Docker, rien. C'est ce qu'on appelle « un fichier à installer » — la promesse de simplicité absolue.
- **« que la stack DeepSeek installe depuis Gitee »** : on vise précisément les utilisateurs de DeepSeek, et on est distribués là où ils sont : Gitee (le GitHub chinois), GitCode, et ModelScope pour les poids des modèles. Pas de VPN requis.
- **« zéro Python, zéro Docker »** : la plupart des solutions locales sont en Python (environnement à installer) ou en conteneurs Docker (usine à gaz). Nous, c'est du Java compilé : rien à installer.
- **« MCP + OpenAI-compatible »** : on parle DEUX langues. Le langage MCP (pour les assistants IA comme Cline) et le langage de l'API d'OpenAI (pour tout le reste de l'écosystème). Double compatibilité = double public.

Et l'argument honnête, celui qu'on assume dans la documentation : **offline / privé / sans quota**. On ne promet pas « -70 % de tokens » ni « 30 millisecondes ». On promet ce qu'on mesure.

> À retenir : une phrase de positionnement n'est pas un slogan publicitaire ; c'est un contrat. Chaque mot doit être vrai et vérifiable.

Mini-lexique :
- binaire : fichier exécutable prêt à lancer, sans étape intermédiaire
- stack : l'ensemble des technologies d'un projet
- VPN : réseau privé virtuel, souvent nécessaire en Chine pour accéder à certains sites étrangers
- miroir : copie d'un dépôt ou de fichiers hébergée ailleurs, pour accélérer/permettre l'accès

---

## 3. L'architecture : le plan de la maison

Objectifs : visualiser les grandes briques de Jing-Embed et comprendre qui parle à qui.

Voici le schéma complet, en texte. Lis-le de haut en bas : c'est le chemin d'une requête.

```
                          ┌─────────────────────────────┐
   ton terminal ─────────►│  API REST (HTTP, JSON)      │
   (curl)                 │  POST /v1/embeddings        │
                          │  GET  /v1/models            │
                          │  GET  /v1/healthz           │
                          └──────────────┬──────────────┘
                                         │
   ton assistant IA ─────►│  Serveur MCP (/mcp)         │
   (Cline, Trae…)         │  outils : embed, similarity │
                          └──────────────┬──────────────┘
                                         │
                          ┌──────────────▼──────────────┐
                          │  DelegatingEmbeddingEngine  │  ← choisit le moteur
                          │  (le chef d'orchestre)      │
                          └──────┬──────────────┬───────┘
                                 │              │
              ┌──────────────────▼───┐   ┌──────▼──────────────────┐
              │ OnnxEmbeddingEngine  │   │ HashEmbeddingEngine     │
              │ (le vrai moteur)     │   │ (le moteur d'entraînement│
              └──────────┬───────────┘   │  pour les tests)        │
                         │               └─────────────────────────┘
              ┌──────────▼───────────┐
              │ ONNX Runtime (CPU)   │  ← exécute le réseau de neurones
              │ + tokenizer DJL      │
              └──────────┬───────────┘
                         │
              ┌──────────▼───────────┐
              │ Modèle bge-m3        │  ← 570 Mo (int8) ou 2,3 Go (fp32)
              │ (dans le cache local)│     téléchargé par ModelDownloader
              └──────────────────────┘     depuis HuggingFace ou ModelScope
```

Chaque brique, en une phrase :

- **L'API REST** : la porte d'entrée « standard ». N'importe quel programme sait parler HTTP + JSON ; c'est la langue universelle du web.
- **Le serveur MCP** : la porte d'entrée « assistants IA ». Un assistant branché en MCP peut appeler nos outils embed et similarity sans configuration spéciale.
- **DelegatingEmbeddingEngine** : le chef d'orchestre. Selon la configuration (`jingembed.engine=onnx` ou `hash`), il choisit le vrai moteur ou le moteur d'entraînement. Et si le vrai moteur ne peut pas charger son modèle, il fait ÉCHOUER le démarrage — jamais de mensonge silencieux.
- **OnnxEmbeddingEngine** : le cœur. Il découpe le texte en tokens, fait tourner le réseau de neurones, récupère le vecteur et le normalise.
- **ONNX Runtime** : le moteur d'exécution des modèles au format ONNX — comme Adobe Reader pour les PDF, mais pour les réseaux de neurones.
- **bge-m3** : le modèle lui-même, les « connaissances » figées dans des millions de nombres.
- **ModelDownloader** : le livreur. Au premier démarrage, il télécharge le modèle depuis HuggingFace (le monde entier) ou ModelScope (la Chine), et le range dans un cache.
- **HashEmbeddingEngine** : un moteur bidon mais déterministe, sans modèle. Il ne comprend rien au sens des textes, mais il permet de tester toute la tuyauterie sans télécharger 570 Mo. C'est notre mannequin d'entraînement.

> À retenir : une bonne architecture sépare les responsabilités. Chaque brique fait UNE chose ; remplacer une brique (le moteur, le modèle, le hub de téléchargement) ne casse pas les autres.

Mini-lexique :
- architecture : la manière dont les morceaux d'un logiciel sont organisés et se parlent
- REST : style d'API basé sur HTTP (les URL représentent des ressources)
- token : unité de découpage d'un texte (souvent un morceau de mot)
- normaliser : ramener un vecteur à une longueur de 1, pour pouvoir les comparer
- cache : emplacement local où l'on garde des fichiers pour ne pas les re-télécharger

---

## 4. Les choix techniques et leur raison (les « pourquoi »)

Objectifs : comprendre les grandes décisions techniques — et retenir que chaque choix est un arbitrage, jamais une évidence.

### 4.1 Pourquoi Java + Quarkus plutôt que Rust ou Go ?

Gemini avait raison sur un point : Java est la langue des grandes entreprises chinoises (Alibaba, l'éditeur du modèle Qwen, est massivement Java). Et grâce à Quarkus, on garde la simplicité de Java avec un démarrage rapide. Rust ou Go auraient donné des binaires plus petits, mais auraient demandé de réapprendre un langage entier — et toi, tu connaissais déjà Java. **Le meilleur outil est celui que l'équipe sait utiliser.**

### 4.2 Pourquoi fat-jar d'abord, GraalVM natif ensuite ?

GraalVM compile Java en binaire natif (30-40 Mo, démarrage instantané) — le rêve. Sauf que le combiner avec ONNX Runtime est documenté comme douloureux (bibliothèques natives, réflexion, configurations spéciales). On a donc livré la v1 en « jar + JRE embarqué » (jpackage, 217 Mo, aucune installation requise) et on tentera le natif en v2. **Livrer quelque chose de correct aujourd'hui vaut mieux qu'un idéal parfait dans trois mois.**

### 4.3 Pourquoi bge-m3 int8 par défaut ?

Le modèle officiel fp32 pèse 2,3 Go ; la version quantifiée int8 (mêmes connaissances, nombres compressés, comme un JPEG) pèse 570 Mo. La qualité baisse un peu, l'installation devient acceptable. En Chine, où l'int8 n'est pas hébergé sur ModelScope, on bascule sur le fp32 officiel : c'est configurable. **Le bon défaut dépend du pays de l'utilisateur.**

### 4.4 Pourquoi l'échec franc plutôt que le repli silencieux ?

Si le modèle ne se charge pas, notre serveur REFUSE de démarrer avec un message clair. L'alternative (replier silencieusement sur le moteur hash) aurait été un mensonge : l'utilisateur croirait avoir des embeddings sémantiques alors qu'il n'a que des nombres aléatoires déterministes. **En informatique, échouer bruyamment et clairement vaut mieux que réussir à moitié en silence.**

### 4.5 Pourquoi Apache-2.0 ?

Notre code est sous licence Apache-2.0 : tout le monde peut l'utiliser, le modifier, même commercialement, avec une protection juridique contre les procès en brevet. Le modèle bge-m3 est sous MIT : encore plus permissif. **Une licence libre, c'est la porte d'entrée de l'adoption en open source.**

> À retenir : un choix technique se défend toujours par un arbitrage (coût / bénéfice / risque), jamais par « c'est la mode ». Écrire POURQUOI on a choisi est aussi important que choisir.

Mini-lexique :
- GraalVM : outil qui compile du Java en binaire natif autonome
- fat-jar : fichier unique contenant le programme et toutes ses dépendances
- quantification : compression des nombres d'un modèle (fp32 → int8), comme le JPEG
- licence : texte juridique qui définit ce qu'on a le droit de faire avec un logiciel
- open source : code source public, librement consultable et modifiable

---

## 5. La feuille de route : où l'on va ensuite

Objectifs : savoir ce que la suite réserve, pour comprendre que ce projet est une rampe de lancement, pas une fin.

- **v0.2 — Le routeur « Jing-Flow »** : le plan initial de Gemini, mais bâti SUR notre brique. Un proxy MCP qui utilise nos embeddings locaux pour ne montrer à l'assistant que les outils pertinents. On aura le seul routeur avec son propre moteur sémantique embarqué.
- **v0.2 — Le mode équipe** : une mini-interface web pour partager le serveur dans une petite équipe (statistiques, clés, profils).
- **v0.3 — Plus de modèles** : Qwen3-Embedding-0.6B (Apache-2.0, contexte 32 000 tokens), gte-multilingual-base, etc. Le moteur est déjà prévu pour : changer de modèle = changer deux lignes de configuration.
- **v2 — GraalVM natif** : le binaire de 30-40 Mo, quand on aura le temps d'affronter la configuration ONNX + natif.
- **Et toi** : tester, rapporter des bugs, écrire de la doc, faire connaître le projet — chaque contribution compte, même (surtout) les questions.

> À retenir : un MVP n'est pas une fin, c'est la première brique d'un édifice. Chaque étape suivante a été pensée dès aujourd'hui.

Mini-lexique :
- MVP : version minimale viable — le plus petit produit qui apporte déjà de la valeur
- feuille de route : la liste ordonnée des évolutions prévues
- Qwen3-Embedding : modèle d'embeddings d'Alibaba, alternative à bge-m3

---
