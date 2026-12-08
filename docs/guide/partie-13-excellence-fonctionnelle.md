# Partie XIII — Le 5e axe : l'excellence fonctionnelle

Poto, voici la partie qui ferme le volume — et ce n'est pas un hasard si elle parle le moins de code. Les Parties VI à XII t'ont mis à l'intérieur de la machine. Tu sais maintenant construire un serveur techniquement excellent. Il te manque la question qui sépare le « bon » du « mondial » : **est-ce que quelqu'un, quelque part, a besoin de ce que je construis ?** Cette partie t'apprend à juger un produit sur le réel — anticiper le besoin, regarder le marché en face, mesurer les signaux, Chine d'abord puis monde ensuite — avec la franchise qui fait la culture du projet : dire ce qui existe déjà, pourquoi notre plan peut échouer, ce qui reste à prouver. En sortant, tu démonteras un argument commercial creux comme un benchmark truqué — le même muscle, appliqué au marché.

---

## 1. Les cinq axes de l'excellence

**Objectifs :** poser le cadre complet des cinq axes ; voir où chacun vit dans le corpus ; comprendre pourquoi le fonctionnel relie tout le reste au réel.

### 1.1 L'audit des quatre axes, et le cinquième qui manquait

L'audit du 30 novembre 2026, raconté en Partie XI, a passé Jing-Embed au crible sur quatre axes — **performance, design, sécurité, scalabilité** — avec des corrections réelles, mesurées, committées. Mais regarde la liste avec un œil de marché : les quatre axes décrivent **la qualité de la machine**. Aucun ne répond à « qui s'en sert, et pourquoi ? ». Un serveur peut être rapide, solide, blindé et élégant — et ne servir personne. D'où le cinquième axe du cadre, le plus décisif en pratique : **l'excellence fonctionnelle** — anticiper le besoin, et vérifier par le marché que le produit attire.

### 1.2 La voiture parfaite que personne n'achète

L'analogie qui porte le chapitre : imagine une voiture au moteur le plus rapide du monde, aux freins certifiés, au cockpit dessiné par les meilleurs. Sur le papier, parfaite. Sauf qu'elle est rouge dans un pays où le rouge est interdit, qu'elle roule à droite là où tout le monde roule à gauche, et qu'aucune station-service compatible n'existe. Résultat : personne ne l'achète. **Un moteur parfait dans une voiture que personne ne veut acheter n'est pas une voiture parfaite — c'est une voiture inutile.**

Les quatre axes techniques, c'est la mécanique : performance = le moteur, scalabilité = la route, sécurité = freins et ceintures, design = le cockpit. Le fonctionnel, c'est tout le reste : y a-t-il un conducteur, un itinéraire qui a du sens pour lui, une station-service sur sa route — et a-t-il envie de monter dedans, avec son argent ou son temps ? La mécanique se mesure au banc d'essai ; l'envie d'acheter, seulement sur le marché.

### 1.3 La carte des cinq axes

Voici le cadre complet : pour chaque axe, sa définition en une ligne et l'endroit du corpus où il est traité. Garde ce tableau : c'est la carte de tout ce que tu as appris, et de la partie que tu lis.

| Axe | Définition en une ligne | Où le corpus le traite |
|---|---|---|
| Performance | Répondre vite : la latence minimale mesurée, sans affirmation non prouvée | Volume 1, Partie IV (le moteur et le code) ; Volume 2, Parties VI, VII, X et XII (chiffres mesurés) |
| Scalabilité | Encaisser la charge : de la machine unique à la flotte, sans effondrement | Volume 2, Partie X (multi-instances, Kubernetes, dimensionnement) |
| Sécurité | Protéger ce qu'on a : textes, modèle et service, contre les menaces réelles | Volume 2, Partie XI (sécurité défensive, audit réel) |
| Design | Soigner la forme : API propres, erreurs claires, code lisible, usage agréable | Volume 1, Partie IV (API et code) ; Volume 2, Partie VIII (design du protocole MCP) |
| Fonctionnel | Servir un besoin réel : des utilisateurs qui viennent, restent et en parlent | Volume 1, Partie IV (histoire du positionnement) ; cette Partie XIII |

Regarde la colonne de droite : le fonctionnel n'apparaît qu'en deux endroits — l'histoire du positionnement racontée dans le volume 1, et cette partie. Le cinquième axe ferme le volume : le plus court à énoncer, le plus long à prouver.

### 1.4 Pourquoi le fonctionnel relie tout le reste au réel

Les quatre axes techniques se répondent entre eux : tout se tient à l'intérieur de la machine. Le fonctionnel, lui, pointe **vers l'extérieur** : ce serveur rapide, solide, blindé et élégant — quel humain, quel problème, quelle contrainte ? C'est lui qui transforme les quatre autres d'exercice en produit : sans besoin réel, la performance n'est qu'un record de salle de sport, la scalabilité une dépense inutile, la sécurité une forteresse vide, le design une belle coquille ; avec un besoin réel, les quatre deviennent des arguments vérifiés dans les mains de quelqu'un. D'où la phrase qui court jusqu'à la fin : **le marché est le seul banc d'essai qui ne ment pas**.

> À retenir :

- Les cinq axes : performance, scalabilité, sécurité, design, fonctionnel.
- Les quatre premiers décrivent la qualité de la machine ; le cinquième décide si quelqu'un s'en sert.
- Un moteur parfait dans une voiture que personne ne veut acheter n'est pas une voiture parfaite.
- Le fonctionnel relie la mécanique au réel — et c'est lui qui ferme le volume.

**Mini-lexique :**

- axe d'excellence : une dimension de qualité qu'on évalue séparément, avec ses propres critères
- cadre : l'ensemble organisé des axes et de leurs critères, qui sert de grille de lecture
- fonctionnel : qui concerne l'usage réel et le besoin, par opposition au technique
- corpus : l'ensemble des textes du guide — volume 1 et volume 2 réunis

---

## 2. Anticiper le besoin, le métier du fonctionnel

**Objectifs :** comprendre les jobs-to-be-done ; connaître les usages réels des embeddings dans la stack DeepSeek ; apprendre les questions du Mom Test ; voir pourquoi « Chine d'abord » est un ordre de résolution des contraintes, pas un slogan.

### 2.1 La perceuse et le trou : les jobs-to-be-done

Première idée du métier, et la plus libératrice : **on n'achète pas une perceuse, on achète un trou dans le mur**. Personne ne se réveille en voulant un outil électroportatif de 800 watts : on se réveille avec une étagère à fixer. La perceuse n'est qu'un moyen ; le trou est le but.

C'est le regard des jobs-to-be-done, popularisé par Clayton Christensen et ses collègues : un « job » est ce que la personne essaie d'accomplir dans sa vie réelle, formulé en trois morceaux — **« quand je suis dans la situation X, je veux faire Y, pour obtenir Z »**. Exemple : quand un appel d'offres de 200 pages arrive, un juriste veut retrouver la clause sur les pénalités de retard, pour ne pas signer un contrat piégé. La phrase ne contient ni « embeddings » ni « serveur » : le job est le trou, le produit est la perceuse.

### 2.2 Les quatre usages réels des embeddings dans la stack DeepSeek

Appliquons la méthode à nos utilisateurs : les développeurs de la stack DeepSeek, surtout en Chine. Quels sont leurs trous ?

Premier trou : **le RAG sur documents chinois**. Le développeur a une pile de documents — règlements, manuels, contrats — et veut que son assistant réponde en s'appuyant dessus, pas de mémoire ; pour lui montrer les bons passages avant qu'il réponde, il faut transformer les documents en vecteurs. Deuxième trou : **la recherche sémantique**. Le moteur par mots exacts ne trouve pas « congés payés » quand la doc dit « repos annuel rémunéré » ; les embeddings rapprochent les sens, pas les orthographes — le cos(fr≈en) = 0,81 de notre smoke de référence. Troisième trou : **le routage d'outils MCP**. Quand un assistant a quarante outils branchés, comparer l'intention de l'utilisateur aux descriptions par similarité ne montre que les outils pertinents — l'idée du routeur Jing-Flow de la Partie IV. Quatrième trou : **le dédoublonnage** — tickets, fiches, questions de forum : on compare le nouveau texte à ce qui existe et on évite le doublon.

Quatre trous, une seule perceuse : un serveur qui transforme du texte en vecteurs, vite, en local, sans que les textes partent. Le développeur ne veut pas le vecteur ; il veut le RAG qui marche, la recherche qui comprend, le routeur qui économise, la base qui ne double pas.

### 2.3 The Mom Test : les questions qui révèlent sans vendre

Comment savoir si un trou existe ? En interrogeant des gens — pas n'importe comment. Le piège classique, c'est de pitcher : « tu trouves ça génial, hein ? » — et l'interlocuteur, poli, dit oui. Rob Fitzpatrick a donné un nom à ce piège dans « The Mom Test » : ta mère te dirait que ton idée est géniale, parce qu'elle t'aime. **Un compliment n'est pas un besoin.**

Le Mom Test, c'est une discipline d'entretien : ne parle pas de ton idée, parle de leur vie. Trois règles. Un : **le passé, pas le futur** — « comment fais-tu ça aujourd'hui ? » est une question en or ; « est-ce que tu utiliserais un truc qui… » est une question pourrie, l'avenir est gratuit, tout le monde y dit oui. Deux : **les faits, pas les opinions** — « à quand remonte la dernière fois ? », « combien de temps ça t'a coûté ? » produisent des souvenirs précis, donc fiables. Trois : **cherche l'engagement, pas l'enthousiasme** — s'engager, c'est donner son temps, son budget ou sa réputation. Applique-le : « tu utilises quoi pour les embeddings aujourd'hui ? » vaut mieux que « tu installerais un serveur local ? ».

### 2.4 La spécificité chinoise : quatre contraintes

Maintenant, la géographie du besoin : le développeur chinois vit avec des contraintes que le Parisien ne connaît pas, et elles font partie du besoin. Première : **HuggingFace est lent ou inaccessible depuis la Chine continentale sans VPN** — c'est pour ça que la checklist de lancement interdit tout lien vers un domaine lent ou indisponible là-bas, et que les poids passent par ModelScope. Deuxième : **GitHub est lent** — d'où les miroirs Gitee et GitCode, le geste n°1 de tout projet qui veut des utilisateurs chinois. Troisième : **la conformité des données et le goût du privé** — la réglementation chinoise sur les données existe et se durcit, et beaucoup d'équipes préfèrent que leurs textes restent sur place ; le détail selon ton secteur reste à vérifier, la direction est stable. Quatrième : **WeChat est la place de marché de la réputation** — les projets s'y recommandent entre développeurs. Quatre contraintes qui déterminent ce qu'un produit doit faire pour être utilisable : miroirs, mandarin, local par défaut, présence WeChat.

### 2.5 « Chine d'abord » : un ordre de résolution, pas un slogan

C'est là que « Chine d'abord » prend son vrai sens. Ce n'est ni du marketing ni du patriotisme : **c'est un ordre de résolution des contraintes**. Un produit qui marche en Chine a déjà résolu les problèmes les plus durs — réseau lent, distribution hors GitHub, langue, confiance. Un produit qui marche à Paris n'a rien résolu de tout ça. Concevoir pour la Chine, c'est concevoir pour le cas le plus exigeant ; si ça tient là-bas, ça tient partout. L'inverse ne marche jamais : un serveur qui exige HuggingFace et GitHub au premier démarrage est mort-né en Chine, quelle que soit sa qualité technique. C'est la logique d'un test de charge au pire cas, appliquée au marché.

> À retenir :

- On n'achète pas une perceuse, on achète un trou dans le mur : le job à faire est le but, le produit n'est que le moyen.
- Les quatre usages réels des embeddings dans la stack DeepSeek : RAG, recherche sémantique, routage d'outils MCP, dédoublonnage.
- Le Mom Test interroge le passé et les faits, jamais l'idée ni le futur — un compliment n'est pas un besoin.
- La Chine impose quatre contraintes : HuggingFace lent, GitHub lent, conformité et goût du privé, WeChat comme place de marché de la réputation.
- « Chine d'abord » est un ordre de résolution des contraintes : le cas le plus exigeant d'abord, le monde ensuite.

**Mini-lexique :**

- job-to-be-done (JTBD) : ce que la personne essaie d'accomplir, formulé situation → action → résultat
- RAG : génération augmentée par récupération — montrer les bons passages au modèle avant qu'il réponde
- recherche sémantique : recherche par le sens, grâce aux vecteurs, par opposition aux mots exacts
- Mom Test : méthode d'entretien qui révèle le besoin réel en parlant du passé de l'interlocuteur, pas de ton idée

---

## 3. L'analyse de marché honnête — les concurrents

**Objectifs :** comprendre la règle du projet — dire ce qui existe déjà, jamais prétendre qu'on est seul ; dresser le tableau comparatif réel ; tirer la leçon des API gratuites : notre positionnement n'est pas « la brique manquante ».

### 3.1 La règle du projet : dire ce qui existe, jamais « on est seul »

Souviens-toi du début de l'histoire, Partie IV : Gemini avait pitché un routeur MCP en affirmant « la voie est libre ». Tu avais exigé de vérifier le terrain avant d'écrire une seule ligne de code. Et la vérification avait trouvé smartmcp-router, mcp-spine, mcpproxy-go, solon-ai-talent-gateway, et New API — la passerelle dominante en Chine à l'époque de la vérification (environ 52 000 étoiles à cette date, un chiffre périssable à revérifier) — qui relaye déjà des embeddings. La voie n'était pas libre. Ce réflexe est devenu une règle du projet : **dire ce qui existe déjà, nommer les concurrents, ne jamais prétendre qu'on est seul**. Prétendre qu'on est seul, c'est de l'ignorance — on n'a pas cherché — ou du mensonge — on a cherché et on cache. Les deux tuent la crédibilité au premier utilisateur qui connaît le terrain.

### 3.2 Le tableau des concurrents

Voici le tableau réel, celui de `docs/POSITIONNEMENT.md`, dressé après recherche du terrain le 23 novembre 2026 : pour chaque concurrent, ce qu'il fait bien, et ce qu'il coûte à l'utilisateur — installation, dépendances, données qui partent.

| Concurrent | Ce qu'il fait bien | Ce qu'il coûte à l'utilisateur |
|---|---|---|
| Ollama | Leader par défaut, binaire local facile, fait tourner des modèles dont bge-m3 | Généraliste ; bge-m3 servi en dense seulement (demande sparse sans mouvement depuis août 2024) ; pas Chine-first ; pas de MCP |
| TEI (HuggingFace Text Embeddings Inference) | Mono-binaire Rust de référence pour les embeddings | Écosystème 100 % occidental ; pas de MCP ; bge-m3 en dense seulement — sparse/ColBERT via vLLM ou FlagEmbedding (Python) |
| Xinference | Le standard local chinois, connu et adopté | Lourd : exige un environnement Python + PyTorch ; pas de serveur MCP natif officiel constaté — MCP via tiers |
| local-embed | Le même pitch que nous, en Python | Zéro étoile, installation douloureuse — il prouve que le créneau existe |
| SiliconFlow | API gratuite qui sert déjà bge-m3, sans rien installer | Les textes partent sur leur cloud ; quota gratuit sans durée garantie ; réseau requis |
| Gitee AI | API gratuite qui sert déjà bge-m3, ancrée dans l'écosystème chinois | Même coût : données qui partent, quota révocable, réseau requis |

Lis le tableau comme un vétéran, pas comme un commercial : chaque concurrent est bon quelque part — Ollama sur la simplicité, TEI sur la qualité, Xinference sur l'implantation chinoise, les API sur la gratuité immédiate. Il est meilleur que toi sur une dimension, et c'est exactement ce qu'il faut dire pour trouver sa place.

Vérification terrain du 30 novembre 2026 — faits datés, sources multiples, à reproduire : TEI sert bge-m3 en dense seulement, le sparse et le ColBERT passent par vLLM ou FlagEmbedding (donc Python), et certaines adaptations de TEI ne peuvent même pas servir deux types de vecteurs à la fois ; Ollama n'expose que le dense de bge-m3 (une demande de support sparse est ouverte depuis août 2024, ~46 votes, sans mouvement) ; Xinference n'affiche pas de serveur MCP natif officiel, l'accès MCP passant par des plateformes tierces. Ces trois faits fondent le chapitre 4 : notre delta n'est pas « être local », c'est « être le seul à livrer les trois sorties et le MCP dans un seul exécutable sans Python ».

### 3.3 Le créneau déjà comblé : la leçon des API gratuites

Maintenant, la leçon la plus importante du chapitre, celle que l'argument « DeepSeek n'a pas d'API embeddings, donc il manque une brique » aurait voulu nous faire rater : ce créneau est **déjà comblé**. SiliconFlow et Gitee AI servent bge-m3 gratuitement aujourd'hui ; New API relaye déjà les embeddings. Pour le développeur qui veut juste un vecteur sans rien installer, la brique existe, et elle est gratuite.

C'est l'argument honnête du projet, celui que la Partie IV a raconté : le positionnement n'est pas « la brique manquante », il est chez les développeurs qui veulent **offline, privé, sans quota, sans Docker**, sur la stack DeepSeek et MCP. La différence ne tient pas dans « ça existe ou pas » — ça existe — mais dans « où passent les textes, et qui garantit quoi ». Et même cette place doit se prouver sur le terrain.

### 3.4 Où est notre place, honnêtement

Faisons le compte avec franchise. Face aux API gratuites, nous perdons sur le zéro-installation : taper un endpoint coûte moins d'effort que télécharger notre image. Face à Ollama, nous perdons sur la notoriété ; face à TEI, sur la réputation de qualité. Où gagnons-nous ? Sur la combinaison que personne ne propose en un seul paquet : le local sans Python ni Docker, avec MCP natif et les trois sorties de bge-m3, conçu Chine d'abord — miroirs, ModelScope, mandarin. Une place étroite, honnête, et c'est la nôtre. Le chapitre 4 la détaille, le chapitre 5 dit comment on saura si elle existe vraiment.

> À retenir :

- La règle du projet : dire ce qui existe déjà, nommer les concurrents, jamais prétendre qu'on est seul.
- Ollama, TEI, Xinference, local-embed, SiliconFlow et Gitee AI occupent chacun une partie du terrain — chacun est bon quelque part.
- Le créneau « DeepSeek n'a pas d'API embeddings » est déjà comblé par les API cloud gratuites : notre positionnement n'est pas « la brique manquante ».
- Notre place est étroite : offline, privé, sans quota, sans Docker, MCP natif, Chine-first — et elle reste à prouver.

**Mini-lexique :**

- concurrent : produit qui résout le même job à faire, en tout ou en partie
- créneau : portion du marché qu'on vise précisément, par opposition au marché entier
- quota : limite d'utilisation imposée par un service, gratuite ou payante
- terrain : l'état réel du marché, vérifié par recherche, par opposition à l'impression qu'on en a

---

## 4. Ce que Jing-Embed offre de plus — et ce qu'il n'offre pas

**Objectifs :** examiner les cinq différenciateurs un par un, avec preuves et limites ; assumer la franchise obligatoire — « local » n'est pas unique ; lister ce que le projet ne fait pas, parce que c'est un choix.

### 4.1 Différenciateur 1 : privé et offline, sans quota

Le premier argument, le plus fort sur le papier : **les textes ne quittent jamais la machine**. Contre les API cloud — SiliconFlow, Gitee AI — où chaque texte part sur un serveur tiers, Jing-Embed tourne en local, écoute sur la boucle locale par défaut, et ne pratique aucune télémétrie : les textes ne sont jamais logués. Tu connais ces mécanismes depuis la Partie XI — réels et testés. Corollaire économique : pas de quota, puisqu'il n'y a pas de service distant à rationner. La limite, aussi réelle : l'argument ne vaut que pour ceux qui ont quelque chose à protéger ou à garder. Pour le développeur qui traite des données publiques et veut juste un vecteur, le cloud gratuit gagne. Le privé n'est pas un avantage universel — c'est un avantage pour un public précis, et c'est à ce public qu'on parle.

### 4.2 Différenciateur 2 : la simplicité radicale

Le deuxième : **un fichier à installer, et c'est tout**. L'image jpackage embarque un JRE complet — 217 Mo, zéro installation de Java requise — et le modèle se télécharge une fois au premier démarrage. Ni Python ni Docker : c'est le contraste assumé avec l'écosystème occidental du conteneur et avec Xinference, qui exige Python + PyTorch. Un développeur chinois télécharge l'app-image depuis Gitee, la lance, et fait son premier curl. Le prix honnête : 217 Mo, c'est lourd face à un endpoint cloud qui pèse zéro octet ; et « un fichier » est vrai sur Windows aujourd'hui. La simplicité n'est pas une supériorité absolue, c'est une supériorité d'effort.

### 4.3 Différenciateur 3 : MCP natif

Le troisième : **les outils embed et similarity sont intégrés au serveur**, exposés sur /mcp — pas un bridge à brancher à côté. Pour un assistant configuré en MCP, Jing-Embed est un outil de plus qui apparaît tout seul : embedder un texte et comparer des similarités sans code d'intégration. C'est ce qui manque à Ollama et TEI ; et MCP, tu le connais depuis les Parties III et VIII : la langue commune des assistants. La limite : MCP est jeune, ses versions bougent, et un standard jeune est un public jeune — moins de monde qu'OpenAI, mais un monde qui construit exactement ce que nous construisons.

### 4.4 Différenciateur 4 : les trois sorties de bge-m3

Le quatrième est technique, et c'est l'héritage de la Partie VI : bge-m3 sort **trois vecteurs par texte — dense, sparse et ColBERT — dans un seul endpoint**. Le dense pour la similarité sémantique ; le sparse pour le rapprochement lexical ; le ColBERT pour la comparaison fine token par token. Ensemble, ils ouvrent la voie vers la recherche hybride, celle qui combine le sens et les mots exacts. Sois précis sur la promesse : le serveur fournit les trois sorties ; la recherche hybride elle-même reste à construire du côté de l'utilisateur ou d'une future brique. On ne vend pas la recherche, on vend ses trois ingrédients dans un seul endpoint. Et cet endpoint, personne d'autre ne le sert aujourd'hui sans Python : TEI et Ollama restent au dense seul, les API cloud aussi — vérifié le 30 novembre 2026, chapitre 3.

### 4.5 Différenciateur 5 : Chine-first par conception

Le cinquième relie tout aux contraintes du chapitre 2 : **Chine-first par conception**. Les miroirs Gitee et GitCode sont prévus dans la checklist de lancement ; le modèle est sur ModelScope — le miroir BAAI/bge-m3 y est vérifié depuis le 23 novembre 2026 ; le README en mandarin, `README_ZH.md`, est prêt et destiné à être en tête de repo. L'export int8 étant hébergé seulement sur HuggingFace, la configuration documentée pour la Chine bascule sur le fp32 officiel de 2,3 Go depuis ModelScope — sans VPN. C'est le différenciateur le plus rare : la plupart des concurrents sont pensés depuis l'Ouest, et ajouter la Chine après coup coûte plus cher que la prévoir dès le départ. La limite : tout cela est **conçu et vérifié sur le papier**, pas encore prouvé par des utilisateurs réels depuis un réseau chinois.

### 4.6 La franchise obligatoire : ce que « local » n'est pas

La franchise que le projet s'impose — et que tu dois t'imposer sur n'importe quel produit : **« local » n'est pas unique**. Ollama est aussi un binaire local, facile à installer, déjà présent partout. Nos différenciateurs sont des combinaisons — privé + simple + MCP + trois sorties + Chine-first — et une combinaison est plus fragile qu'un monopole : il suffit qu'un concurrent ajoute une pièce pour la rattraper. Deuxième franchise : **la promesse doit se prouver sur le terrain** — aucun des cinq arguments ne vaut tant qu'un utilisateur chinois n'a pas installé, démarré et recommandé. Troisième : **les API gratuites captent ceux qui ne veulent rien installer** — un fait structurel, et la gratuité durable de SiliconFlow et Gitee AI est consignée comme risque du projet, parce qu'elle érode l'argument local. Un positionnement honnête vit avec ses risques écrits noir sur blanc.

### 4.7 Ce qu'on ne fait pas — et c'est assumé

Enfin, la liste de ce que Jing-Embed **ne fait pas**, et qui n'est pas un manque mais un choix : pas de GPU — le serveur est pensé CPU d'abord, mesuré sur CPU ; pas d'entraînement de modèle maison — le coût de recherche est hors de portée, et la stratégie validée est d'exploiter bge-m3 et ses sorties plutôt que de le battre, la valeur du projet étant l'architecture autour du modèle — distribution, batching, sécurité — pas le modèle lui-même ; pas de cloud — pas de service managé, pas de compte, pas de facture. Ces trois « non » sont le revers des cinq « oui ». Un produit qui dit ce qu'il ne fait pas inspire plus de confiance qu'un produit qui promet tout.

Note datée (2026-12-06) : « pas de GPU » vaut pour le lancement v0.2. Un chemin CUDA expérimental a été ajouté depuis — config jingembed.execution-provider=cuda + profil Maven gpu, fail-fast sans repli silencieux, prérequis complets documentés (pilote R580 + runtime CUDA 13 + cuDNN 9, vérifiés par DT_NEEDED du jar GPU). Non benchmarké à ce jour : rien ne s'affirme sans mesure, le positionnement CPU reste la référence tant que la mesure GPU n'existe pas.

> À retenir :

- Les cinq différenciateurs : privé et offline sans quota, simplicité radicale, MCP natif, les trois sorties de bge-m3, Chine-first par conception.
- « Local » n'est pas unique : Ollama est aussi un binaire local facile — nos arguments sont des combinaisons, pas des monopoles.
- La promesse doit se prouver sur le terrain ; les API gratuites captent ceux qui ne veulent rien installer.
- Pas de GPU, pas d'entraînement, pas de cloud : trois renoncements assumés, revers des cinq arguments — le « pas de GPU » est un renoncement de lancement : un chemin CUDA expérimental non benchmarké existe depuis 2026-12-06.

**Mini-lexique :**

- différenciateur : caractéristique qui distingue le produit des concurrents, avec sa preuve et sa limite
- app-image : répertoire packagé contenant le programme et son runtime embarqué, prêt à lancer
- recherche hybride : recherche qui combine similarité sémantique (dense) et correspondance lexicale (sparse)
- télémétrie : collecte automatique de données d'usage renvoyées au producteur du logiciel

---

## 5. Les signaux qui ne mentent pas

**Objectifs :** connaître les quatre signaux qui disent si le produit attire ; dérouler la checklist de lancement Chine ; savoir ce qui reste à faire ; retenir la leçon de Frère Baleine.

### 5.1 Les quatre signaux

Comment saura-t-on que Jing-Embed attire ? Quatre signaux, dans l'ordre de dureté. Premier : **les téléchargements** — la release v0.1 publiera un jar et une app-image avec leurs sommes SHA-256 ; un téléchargement est un geste qui coûte du temps, il pèse plus lourd qu'un like. Deuxième : **les étoiles, mais honnêtes** — gagnées une à une par des gens qui ont vu le projet, jamais de star-farming, l'anti-pattern documenté sur V2EX qui tue la crédibilité. Troisième : **les issues et les retours** — un projet qui attire reçoit des questions, des bugs, des demandes ; et la règle est d'y répondre en mandarin, toutes, les deux premières semaines. Quatrième : **le bouche à oreille WeChat** — les recommandations privées entre développeurs, le signal le plus lent et le plus décisif en Chine.

Remarque ce qui n'y figure pas : les compliments, les articles flatteurs, les « ça a l'air super ». Ce sont des métriques vaniteuses, pour reprendre le mot du Lean Startup — elles gonflent l'ego et ne prédisent rien. Les quatre signaux, eux, sont des métriques actionnables : chacun correspond à un geste réel d'un humain réel.

### 5.2 La checklist de lancement Chine, étape par étape

La checklist complète vit dans `docs/LANCEMENT-CHINE.md`, à exécuter une fois la v0.1 gelée — build vert et smoke test validés. En une ligne par étape :

| Étape | Le geste |
|---|---|
| Avant de publier | Repo public GitHub (nom vérifié libre le 23 novembre 2026), licence Apache-2.0 posée, README_ZH en tête de repo, release v0.1 (jar + app-image + SHA-256), config Chine documentée en tête du README mandarin |
| Miroirs obligatoires | Gitee (import puis miroir automatique), GitCode (CSDN), ModelScope documenté en tête du README_ZH (poids BAAI/bge-m3 déjà présents ; l'export int8 étant HF-only, la Chine part sur le fp32 officiel de 2,3 Go) |
| Découverte | Soumission HelloGitHub (conditions : repo actif, README bilingue, licence, v0.1 utilisable ; pitch déjà rédigé ; démo de cinq minutes : installation, démarrage, curl, intégration Cline) |
| Le jour J, pas avant | Article OSCHINA (programme « 源计划 »), post V2EX (« 分享创造 », titre honnête), article technique 掘金 sur ONNX Runtime + DJL + Quarkus, groupe WeChat/QQ de seed users avec QR code dans le README_ZH |

Le détail de chaque étape — textes exacts, conditions, avertissements (jamais de lien vers un domaine lent ou indisponible en Chine continentale) — est dans le fichier : c'est lui la source, ce chapitre n'en est que la carte.

### 5.3 Ce qui est prêt, et ce qui reste à faire

Faisons le point avec la même franchise : une partie est **déjà faite**. La v0.1 est gelée ; le tag v0.1.0 est posé localement depuis le 30 novembre 2026 — commit 9005e28 — mais pas encore poussé ; la licence est posée, le README mandarin est écrit, le modèle est vérifié sur ModelScope. Ce qui reste, c'est ce que le code ne peut pas faire tout seul : **les comptes**. Gitee, GitCode, HelloGitHub, V2EX — des comptes à créer par le mainteneur, c'est-à-dire toi, avec une identité humaine derrière. Tout le reste est prêt : les comptes sont le goulot d'étranglement.

### 5.4 La patience de la méthode : des semaines, pas des jours

Et maintenant l'honnêteté de la méthode, celle qui sépare les projets qui durent des feux de paille : **les signaux se lisent en semaines et en mois, pas en jours**. Une soumission HelloGitHub est mensuelle ; un article OSCHINA mûrit ; un groupe WeChat se construit discussion après discussion ; les étoiles honnêtes s'accumulent lentement parce qu'elles sont honnêtes. Vouloir un signal par jour, c'est s'acheminer droit vers le star-farming — et la règle est sans ambiguïté : jamais. Si au bout de quelques semaines il n'y a pas une étoile, pas un téléchargement, pas une issue — c'est un signal aussi, à lire avec le chapitre 6.

### 5.5 La leçon de Frère Baleine

Tu connais l'histoire depuis la Partie IV, qui l'assortit d'une réserve : elle circule dans la communauté, et ses détails biographiques restent à vérifier. Hunter Bound, « Frère Baleine » pour les développeurs chinois, aurait conquis la communauté DeepSeek avec CodeWhale, son terminal rapide. Demande-toi d'où est venue sa popularité. Pas du code seul — son code était bon, mais d'autres avaient du bon code. Elle est venue de **la documentation en mandarin**, des **miroirs de téléchargement accessibles depuis la Chine**, et de la **présence directe sur WeChat**. Traduire la doc, c'est respecter le lecteur ; créer des miroirs, c'est respecter son réseau ; répondre sur WeChat, c'est respecter son temps. C'est la recette exacte que notre checklist encode — jusqu'au chiffre de 80 % : répondre à toutes les issues en mandarin pendant les deux premières semaines, c'est la majeure partie de la recette. La leçon : **la popularité se gagne dans les gestes d'attention, pas dans la beauté du code** — le code est la condition d'entrée, les gestes font la différence.

> À retenir :

- Quatre signaux qui ne mentent pas : téléchargements, étoiles gagnées honnêtement, issues et retours, bouche à oreille WeChat.
- La checklist Chine est prête dans docs/LANCEMENT-CHINE.md : repo GitHub + push, miroirs Gitee/GitCode, HelloGitHub, OSCHINA, V2EX, seed users, réponses en mandarin.
- Le tag v0.1.0 est posé localement depuis le 30 novembre 2026 ; ce qui reste à faire, ce sont les comptes, pas le code.
- Les signaux se lisent en semaines et en mois, jamais en jours — et jamais de star-farming.
- La leçon de Frère Baleine : doc en mandarin, miroirs accessibles, présence WeChat — la popularité vient des gestes, pas du code seul.

**Mini-lexique :**

- signal : fait observable qui indique que le produit attire, par opposition à l'opinion
- star-farming : gonflage artificiel des étoiles — interdit par la checklist, il tue la crédibilité
- seed users : les premiers utilisateurs, recrutés à la main, qui testent et font la réputation
- mainteneur : la personne qui porte le projet, répond aux issues et fait les sorties

---

## 6. De la Chine au monde

**Objectifs :** comprendre pourquoi la Chine d'abord est la validation la plus exigeante ; connaître le chemin vers le monde ; apprendre à pivoter, avec l'exemple réel de mcpproxy-go ; retenir la règle d'or du fonctionnel.

### 6.1 Pourquoi la Chine d'abord : les contraintes maximales

Le chapitre 2 l'a posé, le chapitre 5 l'a montré en action : miroirs, mandarin, ModelScope, WeChat. Formulons la logique une dernière fois : **les contraintes maximales produisent la validation la plus exigeante**. Un serveur qui s'installe sans GitHub ni HuggingFace a déjà résolu les problèmes qui écrasent la moitié des projets du monde ; un serveur qui s'installe seulement avec GitHub n'a rien prouvé d'autre que la normalité. Si Jing-Embed trouve ses premiers utilisateurs chinois malgré notre image à télécharger et un réseau capricieux, l'utilisateur parisien ou new-yorkais ne sera qu'une formalité — ses contraintes sont déjà couvertes par les nôtres. Valide d'abord le pire environnement : le reste en découle.

### 6.2 Le chemin vers le monde

Et le chemin vers le monde est déjà tracé dans le produit tel qu'il est. D'abord, **la licence** : le code est Apache-2.0, le modèle MIT — deux licences qui autorisent l'usage commercial, la modification et la redistribution : l'adoption sans avocat, la porte d'entrée universelle de l'open source. Ensuite, **le README anglais** : `README.md` est déjà complet — statut, stack, performance mesurée, sécurité. Ensuite, **l'API compatible OpenAI** : n'importe quelle stack qui sait parler à un endpoint d'embeddings OpenAI sait parler à Jing-Embed sans code d'intégration — l'adoptabilité par excellence. Enfin, **MCP comme standard mondial** : le protocole des assistants est international par construction — un agent branché en MCP à Berlin parle la même langue qu'à Shanghai. La stratégie est cohérente : on gagne la Chine par la conception, le monde par les standards.

### 6.3 Pivoter quand le marché le dit

Maintenant, la question que personne n'aime poser : et si ça ne prend pas ? Le projet a déjà consigné ses risques et ses pivots dans `docs/POSITIONNEMENT.md`, et c'est la bonne méthode — **les pivots se préparent quand on est lucide, pas quand on est désespéré**. L'exemple le plus instructif est réel : mcpproxy-go, un proxy MCP en Go actif, plus de 400 étoiles, route encore en **BM25 pur** — la recherche lexicale, sans sémantique — et a le vector search dans sa feuille de route. Il existe donc un projet populaire dont la feuille de route contient exactement notre brique. Si notre serveur ne trouve pas son public tout seul, devenir la brique embeddings de mcpproxy-go n'est pas un échec — c'est un pivot guidé par le marché, l'inverse d'un entêtement. D'autres pivots sont consignés : une version « Ollama-embeddings Chine-first, dix fois plus légère » ; des intégrations one-click pour Dify et FastGPT. Tous partagent la même logique : **on écoute où sont les utilisateurs, on ajuste ce qu'on construit, sans changer d'avis sur un coup de tête**.

### 6.4 La règle d'or : le marché tranche, pas l'ego

La règle d'or du fonctionnel tient en une phrase : **le marché tranche, pas l'ego — on mesure, on écoute, on ajuste**. L'ego dit « mon produit est génial, ceux qui ne viennent pas n'ont rien compris ». Le marché dit des choses plus précises : pas de téléchargements — le besoin est peut-être ailleurs ; des issues qui demandent toutes la même chose — c'est une fonctionnalité qui manque ; un concurrent qui copie notre combinaison — c'est une validation et un compte à rebours. Mesurer, c'est lire les quatre signaux du chapitre 5 ; écouter, c'est répondre en mandarin et lire chaque issue comme un job à faire ; ajuster, c'est le droit au pivot — sans drame, parce qu'il était préparé. Les quatre axes techniques t'ont appris à construire la meilleure perceuse ; celui-ci t'apprend à vérifier que les trous existent — et, s'il le faut, à changer de mur.

> À retenir :

- Chine d'abord = valider dans les contraintes maximales ; le pire environnement validé, le reste du monde découle.
- Le chemin vers le monde est déjà en place : Apache-2.0 et modèle MIT, README anglais, API compatible OpenAI, MCP comme standard mondial.
- Les pivots se préparent lucides : mcpproxy-go route en BM25 pur avec le vector search en roadmap — notre brique peut devenir la sienne.
- La règle d'or : le marché tranche, pas l'ego — on mesure, on écoute, on ajuste.

**Mini-lexique :**

- pivot : changement de trajectoire guidé par les signaux du marché, préparé et assumé
- adoptabilité : facilité avec laquelle un produit existant peut intégrer le nôtre, sans réécriture
- standard mondial : protocole ou format adopté partout, indépendant d'un pays ou d'un fournisseur

---

## 7. Exercices progressifs

**Objectifs :** vérifier les jobs-to-be-done sur papier ; manipuler les vrais documents du projet ; créer dix questions Mom Test et un mini-plan de lancement Chine en huit étapes. Chaque exercice a son critère de réussite.

### 7.1 Niveau 1 — sur papier

1. Écris cinq jobs-to-be-done d'un développeur chinois de la stack DeepSeek, chacun au format strict « quand je suis dans la situation X, je veux faire Y, pour obtenir Z », puis, sous chaque job, le besoin qu'il cache — le trou derrière la perceuse. Critère de réussite : cinq jobs complets, cinq besoins distincts, au moins trois des quatre usages du chapitre 2 représentés — RAG, recherche sémantique, routage d'outils MCP, dédoublonnage — et le mot « embedding » n'apparaît dans aucun des cinq jobs.
2. Réécris les trois règles du Mom Test en tes propres mots, chacune avec un exemple de question interdite et un exemple de question permise, appliqués à Jing-Embed. Critère de réussite : six questions, chacune permise portant sur un fait passé ou un geste réel, aucune ne contient « est-ce que tu utiliserais » ni ne mentionne le produit.

### 7.2 Niveau 2 — sur le vrai projet

1. Lis `docs/POSITIONNEMENT.md` et `docs/LANCEMENT-CHINE.md` en entier — les deux documents de marché du projet. Puis, documents fermés, reconstruis le tableau des concurrents du chapitre 3 : six concurrents, une force, un coût pour l'utilisateur. Critère de réussite : six concurrents sans omission — Ollama, TEI, Xinference, local-embed, SiliconFlow, Gitee AI — et aucun « ils sont nuls » : chaque ligne nomme une force réelle.
2. Reprends les cinq différenciateurs du chapitre 4 et, pour chacun, écris deux colonnes : « prouvé » — ce que le code ou les mesures démontrent aujourd'hui — et « à prouver » — ce qui n'existe encore que sur le papier ou chez aucun utilisateur réel. Critère de réussite : cinq lignes, chacune avec au moins un élément dans chaque colonne ; par exemple, pour le différenciateur 1, « prouvé » = textes jamais logués et zéro télémétrie, « à prouver » = qu'un utilisateur réel choisisse le local pour cette raison.
3. Vérifie que le serveur répond, pour ancrer l'analyse dans le réel : lance-le puis envoie :

```
curl -s http://127.0.0.1:8848/v1/embeddings \
  -H "Content-Type: application/json" \
  -d '{"input": "DeepSeek 鲸"}'
```

Critère de réussite : tu reçois un JSON avec un vecteur de dimension 1024 — la matière première des quatre usages du chapitre 2.

### 7.3 Niveau 3 — créer du neuf

1. Rédige dix questions « Mom Test » pour un utilisateur réel — un développeur chinois de la stack DeepSeek que tu connais, ou que tu approcheras. Règle absolue : aucune ne mentionne Jing-Embed, aucune ne parle du futur hypothétique, aucune ne demande un avis. Familles possibles : comment il fait aujourd'hui, combien ça lui coûte, à quand remonte la dernière fois, qui d'autre est concerné, ce qu'il a déjà essayé. Critère de réussite : dix questions ; chacune passe le test suivant — si ta mère pouvait la complimenter, elle est à jeter ; et tu as noté pour chacune quel signal (fait passé, coût, fréquence, tiers) elle cherche à capturer.
2. Esquisse ton mini-plan de lancement Chine en huit étapes ordonnées, inspiré de `docs/LANCEMENT-CHINE.md` mais rédigé par toi : les huit étapes doivent couvrir le repo public et le push, les miroirs Gitee et GitCode, la configuration ModelScope, la soumission HelloGitHub, l'article OSCHINA, le post V2EX, le recrutement des seed users, et la règle des réponses en mandarin. Pour chaque étape, une ligne de « fait » et une ligne de « ce que je dois encore préparer ». Critère de réussite : huit étapes dans un ordre qui respecte la logique du chapitre 5 — rien ne se publie avant la v0.1 prête, aucun lien vers un domaine inaccessible en Chine continentale, aucune étape « acheter des étoiles » — le tout sur une page.

> **À retenir :** le niveau 1 vérifie les jobs-to-be-done et le Mom Test sur papier ; le niveau 2 fait travailler les vrais documents du projet et le vrai serveur ; le niveau 3 te fait produire un questionnaire d'entretien et un plan de lancement en huit étapes — deux artefacts réellement utilisables le jour du lancement.

**Mini-lexique :**

- artefact : document ou outil produit par ton travail, réutilisable ensuite
- critère de réussite : condition observable qui permet de dire qu'un exercice est réussi
- dimension : taille du vecteur renvoyé — 1024 pour bge-m3

---

## 8. Pistes bibliographiques

**Objectifs :** repartir avec les quatre références marché et produit de la liste blanche du volume, sans URL, chacune avec son apport.

1. The Mom Test: How to talk to customers & learn if your business is a good idea when everyone is lying to you, Rob Fitzpatrick, 2013, CreateSpace. Apport : la discipline d'entretien du chapitre 2 — interroger le passé et les faits, jamais ton idée ni le futur, pour révéler le besoin réel.
2. The Lean Startup, Eric Ries, 2011, Crown Business. Apport : la boucle construire-mesurer-apprendre et la distinction entre métriques vaniteuses et métriques actionnables — l'esprit du chapitre 5 sur les signaux.
3. Crossing the Chasm, Geoffrey Moore, 3e édition, 2014, Harper Business. Apport : le fossé entre les adopteurs précoces et la majorité — pourquoi les premiers signaux ne suffisent pas, et ce qu'il faut franchir ensuite.
4. Inspired: How to Create Tech Products Customers Love, Marty Cagan, 2e édition, 2017, Wiley. Apport : le métier de la découverte de produit — trouver le besoin avant de construire, et l'évaluer sans cesse, le fil rouge de toute cette partie.

La liste est volontairement courte : le marché est un domaine où les faux gourous pullulent, et ce guide ne cite que ce qu'il peut vérifier. Toute référence hors liste se marque « à vérifier ».

> **À retenir :** Fitzpatrick donne la discipline d'entretien, Ries la boucle et les métriques honnêtes, Moore le fossé à franchir, Cagan le métier de la découverte de produit ; quatre livres, zéro URL inventée, et tout le reste « à vérifier ».

**Mini-lexique :**

- liste blanche : liste fermée des références vérifiables qu'un texte a le droit de citer
- métrique vaniteuse : chiffre qui flatte mais ne prédit rien — les compliments, les likes
- métrique actionnable : chiffre qui correspond à un geste réel et guide une décision
- adopteur précoce : utilisateur qui essaie un produit neuf malgré ses défauts, par goût du nouveau

---
