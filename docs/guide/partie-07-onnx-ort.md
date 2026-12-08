# Partie VII — ONNX et ONNX Runtime en profondeur

Poto, bienvenue dans la partie la plus mécanique du volume. Tu sais déjà que Jing-Embed exécute bge-m3 « via ONNX Runtime » ; cette partie ouvre le capot. Tu vas découvrir pourquoi le modèle vit dans un format appelé ONNX, pourquoi il peut occuper deux fichiers, comment la version int8 tient en ~570 Mo au lieu de 2,3 Go, ce que sont les execution providers et les threads intra-op, et où partent réellement les 134 ms d'une requête solo. Au passage, tu vas acquérir une compétence qui sépare les amateurs des ingénieurs : lire un graphe de calcul, le comprendre, le profiler. Quand quelqu'un te dira « ONNX, c'est juste un format de fichier », tu sauras sourire : c'est un format, un graphe, un système de versionnage, un écosystème. On démonte. 🐋

---

## 1. Pourquoi ONNX existe

**Objectifs :** comprendre le problème réel qu'ONNX résout ; saisir « entraîner une fois, exécuter partout » ; savoir qu'ONNX est un standard de la Linux Foundation ; et situer son rôle exact dans Jing-Embed — BAAI exporte, nous exécutons.

### 1.1 La tour de Babel des frameworks

Quand un chercheur entraîne un modèle, il travaille dans un framework : PyTorch, TensorFlow, JAX, XGBoost, et d'autres. Chacun range ses modèles dans son propre format, et exige son propre environnement d'exécution : faire tourner un modèle PyTorch, c'est embarquer PyTorch, donc Python. Or la production n'est pas un laboratoire : un modèle doit tourner sur un téléphone, dans un navigateur, sur un serveur écrit en Java ou en C++, là où Python n'a rien à faire. Comme un restaurant où chaque plat ne pourrait être mangé que dans la cuisine qui l'a préparé : la tour de Babel des frameworks.

### 1.2 Entraîner une fois, exécuter partout

La réponse tient en une idée : un format d'échange neutre. On entraîne avec l'outil de son choix, on exporte le modèle dans un format standard, et n'importe quel moteur compatible l'exécute, partout, dans n'importe quel langage. Le monde de l'entraînement — chercheurs, GPU, Python — produit les modèles ; le monde du service — ingénieurs, serveurs, Java, mobile — les exécute. L'analogie parfaite : le PDF des modèles d'IA — on écrit dans son logiciel préféré, on exporte, tout le monde lit. L'export n'est pas toujours parfait, mais c'est le standard de fait de l'échange de modèles.

### 1.3 ONNX, un standard de la Linux Foundation

ONNX signifie Open Neural Network Exchange. Le format est né en 2017 d'une collaboration entre Microsoft et Facebook (devenu Meta), et a été confié en 2019 à la Linux Foundation, au sein de sa branche dédiée à l'intelligence artificielle (LF AI & Data). ONNX n'appartient donc à aucune entreprise : la spécification est publique, la communauté la gouverne, et plusieurs moteurs indépendants l'implémentent — le plus connu étant ONNX Runtime, que ton serveur utilise. Pour toi : pas de verrouillage chez un fournisseur, une norme stable et lisible, un écosystème qui survit aux modes.

### 1.4 Le rôle exact d'ONNX dans Jing-Embed

Dans notre projet, trois acteurs se partagent la chaîne. BAAI, qui a entraîné bge-m3, publie un export ONNX officiel en fp32 (~2,3 Go). La communauté, par le dépôt gpahal, fournit la version int8 (~570 Mo) que Jing-Embed embarque par défaut. Et nous, nous sommes les exécutants : notre moteur charge le fichier ONNX, le confie à ONNX Runtime et l'interroge depuis du Java, sans une ligne de Python. C'est la division du travail pour laquelle ONNX a été conçu : nous n'entraînons rien, nous n'exportons rien, nous servons un graphe déjà prêt.

> À retenir : chaque framework exigeait son format et son runtime — la tour de Babel des modèles ; ONNX est le format d'échange neutre qui sépare l'entraînement du service ; standard ouvert de la Linux Foundation, gouverné par une communauté ; dans Jing-Embed, BAAI et la communauté exportent, nous exécutons en Java.

Mini-lexique :
- framework : bibliothèque d'entraînement (PyTorch, TensorFlow…) avec son propre format de modèle
- format d'échange : format neutre pensé pour transporter des données entre outils différents
- exporter : convertir un modèle entraîné dans un format standard, ici ONNX
- runtime d'inférence : programme qui exécute un modèle déjà entraîné
- verrouillage : dépendance à un fournisseur qui rend difficile de changer d'outil

---

## 2. Le format ONNX, pièce par pièce

**Objectifs :** savoir qu'un .onnx est un message protobuf contenant un graphe ; distinguer nœuds, arêtes, entrées, sorties et value_info ; comprendre opsets, types et shapes ; expliquer pourquoi un modèle peut vivre dans deux fichiers ; et lister le contenu réel de notre export.

### 2.1 Le protobuf : la boîte de rangement

Un fichier .onnx n'est pas du texte lisible : c'est un message binaire au format protobuf — protocol buffers — un format de sérialisation conçu par Google : un schéma public décrit la structure, les fichiers sont compacts, et des lecteurs existent dans presque tous les langages. Que contient la boîte ? Les métadonnées (qui a produit le fichier), les références d'opsets, et surtout le graphe de calcul. C'est lui, le modèle.

### 2.2 Le graphe : nœuds et arêtes

Un graphe, c'est des nœuds reliés par des arêtes. Ici, les nœuds sont des opérations — MatMul, Add, LayerNormalization, Attention, QuantizeLinear… — et les arêtes sont des tenseurs : des tableaux de nombres nommés. Chaque nœud consomme des tenseurs et en produit d'autres. Règle d'or : chaque tenseur est produit exactement une fois, par un seul nœud — une discipline appelée SSA, héritée des compilateurs. Deux propriétés : le graphe est acyclique (les données avancent, jamais en boucle), et l'ordre d'exécution se déduit tout seul (un nœud tourne dès que ses entrées sont disponibles). L'analogie : la recette de cuisine — les nœuds sont les gestes, les arêtes les ingrédients, et « acyclique » signifie qu'aucun plat ne peut dépendre de lui-même.

### 2.3 Les entrées, les sorties et les value_info

Trois listes structurent le graphe. Les entrées : les tenseurs que l'appelant fournit à chaque exécution. Les sorties : ce que le graphe rend. Les value_info : les types et shapes des tenseurs intermédiaires, utiles au débogage et à la planification mémoire. Notre export déclare deux entrées — input_ids et attention_mask — et trois sorties : dense_vecs, sparse_vecs, colbert_vecs. Détail qui compte : notre code découvre ces noms dynamiquement au chargement, car l'export officiel et l'export int8 ne portent pas les mêmes noms internes — un moteur robuste lit le graphe au lieu de supposer.

### 2.4 Les opsets : le dictionnaire des opérations

Quand un nœud dit « MatMul », que signifie exactement MatMul ? Réponse : l'opset — operator set — le dictionnaire versionné des opérations. Chaque modèle déclare dans ses métadonnées les opsets qu'il utilise, avec leurs numéros de version : la définition d'une opération évolue entre deux éditions, et le moteur doit savoir dans laquelle le modèle a été écrit — comme les éditions d'un dictionnaire. Les opsets ont été révisés de nombreuses fois depuis 2017 ; la version courante avance régulièrement — vérifie-la dans la spécification le jour où tu en auras besoin.

### 2.5 Les types de données et les shapes

Chaque tenseur a un type et une shape : le type dit comment chaque nombre est rangé, la shape dit les dimensions, comme [lot, longueur, dimension] — certaines restant symboliques, par exemple la taille du lot. Les types qui comptent chez nous :

| Type | Bits par nombre | Usage dans notre graphe |
|---|---|---|
| float32 | 32 | les calculs et la sortie dense_vecs |
| int64 | 64 | les entrées input_ids et attention_mask |
| int8 | 8 | les poids quantifiés, le sujet du chapitre 3 |

Nos entrées sont des int64 de shape [lot, longueur] ; la sortie dense est un float32 de shape [lot, 1024] — nos fameuses 1 024 dimensions. Le chapitre 3 expliquera pourquoi les poids, eux, préfèrent l'int8.

### 2.6 Deux fichiers pour un modèle : les tenseurs externes

Le format protobuf impose une limite dure : un message ne peut pas dépasser 2 Go. Or bge-m3 en fp32, c'est ~2,3 Go de poids : impossible dans un seul .onnx. La spécification a donc prévu les tenseurs externes : le .onnx garde le graphe et, pour les gros tenseurs, un simple pointeur — nom du fichier voisin, position, longueur — tandis que les octets vivent dans un fichier séparé. C'est ce qu'on observe dans l'export officiel : onnx/model.onnx, le petit fichier de structure, et onnx/model.onnx_data, les ~2,3 Go de poids. Notre téléchargeur récupère les fichiers compagnons ; l'export int8 (~570 Mo) est assez léger pour s'en passer — la fiche de lecture dans le livre, le contenu dans l'entrepôt.

### 2.7 Ouvrir le capot avec Netron

Cette théorie devient concrète avec Netron, le visualiseur de modèles — en ligne ou en application locale. Il ouvre un .onnx et dessine le graphe : un clic sur un nœud montre ses attributs, un clic sur une arête montre le type et la shape. Pour un ingénieur qui sert un modèle qu'il n'a pas entraîné, Netron est le réflexe numéro un : ouvrir le graphe avant de le servir. Les exercices du chapitre 8 t'y enverront.

### 2.8 Ce que contient vraiment notre export

Terminons par l'inventaire honnête de l'export que Jing-Embed exécute. Entrées : input_ids et attention_mask, deux int64 [lot, longueur]. Sorties : dense_vecs, un float32 [lot, 1024] — et c'est le point clé : ce vecteur sort déjà poolé CLS et normalisé L2, le pooling et la normalisation du volume 1 étant ici des nœuds du graphe. S'ajoutent sparse_vecs, les poids lexicaux par token, et colbert_vecs, les vecteurs par token. Et l'absent compte : pas de last_hidden_state — l'état brut de la dernière couche ne sort plus, déjà transformé en vecteur final. Double leçon : un exporteur peut pousser de la logique dans le graphe, et un moteur prudent découvre les noms au chargement plutôt que de supposer.

> À retenir : un .onnx est un message protobuf qui contient un graphe de calcul acyclique ; les nœuds sont des opérations, les arêtes des tenseurs, et chaque tenseur est produit une seule fois ; les opsets sont les éditions du dictionnaire des opérations — le modèle déclare les siennes ; au-delà de 2 Go, protobuf oblige à ranger les poids dans un fichier externe, d'où onnx/model.onnx + onnx/model.onnx_data ; notre export sort dense_vecs déjà poolé et normalisé, plus sparse_vecs et colbert_vecs — pas de last_hidden_state.

Mini-lexique :
- protobuf : format binaire de sérialisation conçu par Google
- graphe acyclique : réseau de nœuds reliés sans boucle possible
- SSA : règle selon laquelle chaque tenseur est produit une seule fois
- opset : version du dictionnaire des opérateurs
- shape : liste des dimensions d'un tenseur
- tenseur externe : poids rangés dans un fichier séparé du .onnx

---

## 3. La quantification int8, le vrai sujet

**Objectifs :** comprendre le mécanisme échelle + zero-point avec un exemple chiffré ; distinguer symétrique et asymétrique, per-tensor et per-channel ; reconnaître les nœuds QDQ dans un graphe ; expliquer le passage de 2,3 Go à ~570 Mo par la mécanique ; et savoir ce qu'on perd — et pourquoi, pour les embeddings, l'ordre de grandeur tient.

### 3.1 Le problème : 4 octets par nombre

Le volume 1 t'a appris le résultat : le même modèle pèse 2,3 Go en fp32 et ~570 Mo en int8. Ici, on ouvre la mécanique. En fp32, chaque poids occupe 4 octets, avec environ sept chiffres significatifs. En int8, chaque poids occupe 1 octet : 256 valeurs possibles seulement, de -128 à 127 ou de 0 à 255. Un réseau entier en int8 pèse donc quatre fois moins. Mais un poids comme -0,0137 n'est pas un entier : comment ranger des décimales dans 256 cases ? C'est toute la question de ce chapitre.

### 3.2 Échelle et zero-point : la règle graduée

La réponse est une transformation affine, la même qui relie Celsius et Fahrenheit. On choisit deux nombres : une échelle (scale) et un décalage (zero-point). Pour quantifier une valeur réelle x : q = round(x / scale) + zero-point ; pour la relire : x ≈ scale × (q − zero-point). L'échelle fixe le pas de la règle graduée ; le zero-point décale l'origine.

Exemple chiffré, avec scale = 0,01 et zero-point = 0. x = 0,5 devient q = round(0,5 / 0,01) = 50 ; à la relecture, 50 × 0,01 = 0,50, exact. x = 0,834 devient q = round(83,4) = 83 ; à la relecture, 0,83 — une erreur de 0,004, négligeable. Voilà toute la quantification : chaque décimal devient le cran le plus proche d'une règle graduée, en gardant la graduation et l'origine pour relire. L'analogie Fahrenheit : °F = °C × 9/5 + 32 — quantifier, c'est changer de thermomètre pour gagner de la place.

### 3.3 Symétrique ou asymétrique

Deux familles de réglages. La symétrique impose zero-point = 0 : le zéro réel reste le zéro entier, la gamme s'étend symétriquement, par exemple de -127 à 127 — simple, rapide, parfaite pour les poids, qui se répartissent autour de zéro.

L'asymétrique exploite toute la gamme de 0 à 255 : on décale l'origine pour épouser l'intervalle réel des valeurs. Exemple : des valeurs entre -0,5 et 2,05. La gamme fait 2,55, donc scale = 0,01 ; le zero-point vaut round(0,5 / 0,01) = 50. x = 1,0 devient q = round(100) + 50 = 150, et se relit (150 − 50) × 0,01 = 1,0. Les valeurs jamais négatives — typiquement les activations d'une couche ReLU — profitent à plein de cette gamme décalée : aucun cran gaspillé.

Le compromis : le symétrique gaspille la moitié de la gamme quand les valeurs sont toutes du même côté, mais il est plus simple ; l'asymétrique exploite chaque cran, au prix du décalage. Certains noyaux optimisés ne connaissent que le symétrique — à vérifier dans la doc de l'outil, le jour où tu quantifieras.

### 3.4 Per-tensor ou per-channel

Deuxième choix : la portée de la règle. Per-tensor : une seule échelle et un seul zero-point pour tout le tenseur. Per-channel : une règle par canal — par ligne de la matrice de poids. Pourquoi ? Les canaux peuvent avoir des étendues très différentes : un canal qui varie entre -0,01 et 0,01 et un autre entre -0,5 et 0,5 ne méritent pas la même graduation ; une règle unique écrase le premier. L'analogie : la même règle pour toute la classe, ou une règle par élève. Le per-channel est plus précis pour les poids, au prix d'un peu de comptabilité ; les deux coexistent dans les modèles quantifiés du marché.

### 3.5 Les nœuds QDQ dans le graphe

À quoi ressemble un modèle quantifié, vu du chapitre 2 ? On y trouve des nœuds spécialisés : QuantizeLinear, qui convertit des float32 en int8 en appliquant échelle et zero-point, et DequantizeLinear, qui fait le chemin inverse. Le motif classique s'appelle QDQ : un QuantizeLinear avant une opération lourde, un DequantizeLinear après. Le graphe « parle int8 » là où le calcul est le plus gros — les multiplications de matrices — et reste en float32 ailleurs. Dans Netron, ces noms sont la signature immédiate d'un modèle quantifié.

### 3.6 Pourquoi 2,3 Go devient ~570 Mo

Refaisons le calcul du volume 1, mécanique en main. La quantification ne compresse pas : elle range les mêmes paramètres dans des cases plus petites. En fp32, un poids occupe 4 octets ; en int8, 1 octet — un rapport de 4 pour 1, et 2,3 Go divisé par 4 donne environ 570 Mo : le compte est bon. Ajoutons-y les échelles et les zero-points, minuscules face aux poids. Le modèle n'est pas plus petit : il est le même, rangé différemment — le même livre en édition condensée.

### 3.7 Ce qu'on perd : la précision

Soyons honnêtes : chaque poids est arrondi au cran le plus proche, avec une erreur d'au plus un demi-cran. Mais les erreurs se propagent à travers les 24 couches du modèle : chaque multiplication répercute les arrondis de la couche précédente. La question n'est pas « est-ce qu'on perd ? » — oui, toujours — mais « est-ce que la perte se voit dans l'usage ? ».

Pour les embeddings, l'usage, c'est comparer des similarités : ce qui compte n'est pas la valeur exacte d'un vecteur, mais l'ordre des proximités. Or des erreurs petites et réparties déplacent les vecteurs bien moins qu'elles ne changent leurs distances relatives. Deux preuves mesurées de notre côté. La première : le smoke de référence — cosinus 0,81 entre une phrase française et sa traduction anglaise, 0,41 avec « pain » — a été mesuré sur la version int8 : le modèle compressé distingue parfaitement le sens du hors-sujet. La seconde : la normalisation L2, en fin de graphe, absorbe mécaniquement toute erreur d'échelle uniforme — seule survit la part qui déforme les directions, et elle reste faible.

L'honnêteté exige de dire ce qu'on n'a pas mesuré : pas de comparaison systématique fp32 contre int8 sur un corpus dans le projet — à vérifier si la qualité int8 devient un enjeu. Ce qu'on sait : l'ordre de grandeur tient, et le smoke en est la preuve reproductible.

### 3.8 Calibration et QAT : les deux écoles

Comment choisit-on les échelles ? Deux écoles. La calibration post-entraînement : on fait traverser quelques textes d'exemple au modèle fp32, on observe les étendues de valeurs de chaque couche, on en déduit les échelles — rapide, c'est l'approche des outils d'ONNX Runtime. La QAT, quantization-aware training, simule l'arrondi pendant l'entraînement lui-même, pour que le modèle apprenne à vivre avec la perte — plus exigeante, souvent plus précise.

Quelle méthode a servi à produire notre export int8 communautaire ? Nous ne le savons pas précisément : la recette exacte du dépôt gpahal est à vérifier. Ce que nous savons, lui, est mesuré : le résultat tient la route sur notre smoke.

> À retenir : quantifier, c'est poser une règle graduée — q = round(x / scale) + zero-point — et garder de quoi relire ; le symétrique centre le zéro, l'asymétrique exploite toute la gamme de 0 à 255 ; le per-channel donne une règle par canal, plus précise que le per-tensor ; les nœuds QuantizeLinear/DequantizeLinear entourent les opérations lourdes — c'est la signature QDQ ; on perd des décimales, pas la structure : le smoke 0,81/0,41 a été mesuré sur la version int8.

Mini-lexique :
- facteur d'échelle : le pas de la règle graduée entre réels et entiers
- zero-point : le décalage de l'origine, comme le 32 du Fahrenheit
- symétrique : quantification centrée sur zéro, sans décalage
- asymétrique : quantification qui exploite toute la gamme de 0 à 255
- per-tensor / per-channel : une règle pour tout le tenseur / une règle par canal
- QDQ : le motif Quantize → opération lourde → Dequantize
- calibration : mesure des étendues de valeurs sur des exemples pour choisir les échelles
- QAT : entraînement avec simulation de la quantification

---

## 4. ONNX Runtime, l'architecture

**Objectifs :** comprendre ce qu'est une session ; saisir le rôle de l'arène mémoire ; connaître les optimisations de graphe ; situer le binding Java onnxruntime 1.32.0 ; et comprendre pourquoi notre moteur garde une seule session — un choix validé par la mesure.

### 4.1 La session : le modèle chargé

ONNX Runtime — ORT pour les intimes — est le moteur d'inférence open source de Microsoft : un cœur en C++, épaulé par des bindings officiels pour Java, Python, C# et d'autres langages. Son unité centrale s'appelle la session : le modèle chargé et préparé — graphe lu, opset vérifié, poids en mémoire, noyaux choisis, provider branché — prêt avant la première requête. L'analogie de la cuisine montée : au service, les casseroles sont déjà au feu, on ne remonte pas la cuisine à chaque client. Notre moteur crée sa session une seule fois, au démarrage, et la réutilise pour chaque requête.

### 4.2 L'arène mémoire

Chaque exécution a besoin de tampons : les résultats intermédiaires des couches. L'approche naïve — demander et rendre de la mémoire à chaque appel — est lente et fragmente. L'arène fait l'inverse : un grand espace pré-alloué, découpé puis réutilisé d'une exécution à l'autre. C'est l'option d'arène des options de session, active par défaut. Le compromis est assumé : l'arène garde la mémoire du pic, le RSS monte une fois et reste haut — une part des ~1,1 Go du chapitre 7.

### 4.3 Les optimisations de graphe

Avant la première exécution, ORT réécrit le graphe pour le simplifier. Trois gestes : le repli de constantes (tout calcul qui ne dépend que des poids est fait une fois pour toutes), l'élimination des nœuds redondants, la fusion d'opérateurs (plusieurs nœuds adjacents regroupés dans un seul noyau). Le résultat : un graphe différent dans la forme, identique dans le fond — aux arrondis près. Ces optimisations se règlent par niveau — Basic, Extended, All — dans les options de session, le niveau complet étant le défaut. L'analogie : l'élève qui simplifie l'exercice au brouillon avant de le recopier.

### 4.4 Le binding Java : onnxruntime 1.32.0

Côté Java, tout passe par la dépendance Maven com.microsoft.onnxruntime:onnxruntime, épinglée en 1.32.0 dans notre pom — la même version que le moteur C++. L'artefact embarque les bibliothèques natives de chaque plateforme : c'est ce qui alourdit notre image d'installation, comme le volume 1 l'a raconté. L'architecture est celle d'un pont JNI : les objets Java — OrtEnvironment, OrtSession, OnnxTensor, OrtSession.Result — enveloppent des ressources natives et se ferment avec try-with-resources. Ce pont a un coût : chaque traversée vers le natif est rapide mais pas gratuite — une raison de plus de regrouper les textes en lots. Version choisie après l'audit des dépendances : épinglée, à jour, sans faille exploitable connue à la date de l'audit.

### 4.5 Une session, pas deux : le choix mesuré

Pourquoi ne pas créer une session par thread worker ? Réponse en un mot : la mémoire. Chaque session porte sa propre copie des poids et sa propre arène — multiplier les sessions, c'est multiplier les ~570 Mo et les tampons. L'équipe a exploré la piste de l'arène multi-sessions, qui partage les ressources entre sessions pour gagner en débit. Verdict mesuré sur notre machine : aucun levier — une seule session sature déjà le processeur, en ajouter n'ajoute que de la mémoire, pas de la vitesse. La décision est restée : une session unique, partagée par toutes les requêtes, sérialisée par un sémaphore — le chapitre 5 raconte pourquoi — et nourrie par lots. La théorie propose, la mesure dispose.

> À retenir : une session, c'est le modèle chargé et préparé, créé une seule fois au démarrage ; l'arène recycle les tampons entre exécutions, au prix d'un RSS qui monte une fois ; avant la première exécution, ORT réécrit le graphe — constantes repliées, nœuds fusionnés ; le binding Java 1.32.0 traverse un pont JNI à chaque appel, d'où l'intérêt des lots ; une seule session a été gardée parce que la mesure n'a montré aucun levier multi-sessions sur machine unique.

Mini-lexique :
- session : modèle chargé en mémoire et prêt à exécuter
- arène : pool mémoire pré-alloué et réutilisé entre exécutions
- fusion d'opérateurs : regroupement de plusieurs nœuds en un seul noyau
- JNI : le pont entre Java et les bibliothèques natives
- AutoCloseable : ressource Java qui se ferme avec try-with-resources

---

## 5. Execution providers et threads

**Objectifs :** comprendre ce qu'est un execution provider et ce que font CPU/MLAS, CUDA, DirectML et OpenVINO ; distinguer intra-op et inter-op ; savoir où ça se règle ; et revivre le piège réel du projet — 20 workers × tous les threads — jusqu'à la solution mesurée.

### 5.1 Un branchement, pas une trahison

Le graphe dit ce qu'il faut calculer ; l'execution provider dit qui le calcule. ORT est bâti sur une architecture enfichable : la session relie chaque nœud à un noyau fourni par le provider actif. Le même graphe tourne ainsi sur un processeur ou sur une carte graphique sans changer une virgule.

### 5.2 Les quatre grands

CPU, le provider par défaut, s'appuie sur MLAS — Microsoft Linear Algebra Subprograms — une bibliothèque d'algèbre linéaire optimisée à la main, avec des instructions SIMD qui traitent plusieurs nombres d'un coup. Il tourne partout, sans carte graphique : c'est notre choix, le poste de référence n'ayant que son processeur. CUDA, le provider de NVIDIA, exploite les milliers de cœurs des GPU NVIDIA : imbattable sur les gros lots, à condition d'avoir le matériel et ses pilotes. DirectML, le provider de Microsoft bâti sur DirectX 12, fait tourner le graphe sur n'importe quelle carte graphique sous Windows — NVIDIA, AMD, Intel — idéal pour un poste de jeu. OpenVINO, le provider d'Intel, fournit des noyaux taillés pour le matériel Intel : le choix naturel sur l'embarqué et l'edge Intel. En résumé :

| Provider | Matériel visé | Quand il sert |
|---|---|---|
| CPU (MLAS) | tout processeur | partout, zéro matériel spécial |
| CUDA | GPU NVIDIA | gros lots sur des serveurs NVIDIA |
| DirectML | tout GPU sous Windows | poste Windows avec une carte graphique |
| OpenVINO | matériel Intel | embarqué et edge Intel |

Nous restons sur CPU seul : la promesse de Jing-Embed est de tourner sur une machine ordinaire, et le chapitre 6 montrera que même là, le processeur est le plafond.

### 5.3 Intra-op et inter-op : deux parallélismes différents

Il existe deux façons de paralléliser un graphe, à ne jamais confondre. Le parallélisme intra-op, c'est le travail d'équipe à l'intérieur d'une opération : une grosse multiplication de matrices est découpée en tranches, et chaque cœur du processeur calcule la sienne. Le parallélisme inter-op, c'est la répartition entre nœuds indépendants : deux branches sans dépendance peuvent s'exécuter en même temps. L'analogie de la brigade : intra-op, c'est toute la brigade sur un seul grand plat ; inter-op, c'est plusieurs plats indépendants préparés en parallèle. Un transformeur est une longue chaîne presque séquentielle : le parallélisme inter-op y est limité, tout le gain vient de l'intra-op — lui seul fait travailler tous les cœurs sur un matmul.

### 5.4 Comment ça se règle

Ces deux parallélismes se règlent dans les options de session, avant de créer la session : setIntraOpNumThreads et setInterOpNumThreads — vérifie les signatures exactes dans le Javadoc de la 1.32.0. Chez nous : intra-op = cœurs − 1 (un cœur laissé à Vert.x, au tokenizer et au GC), chaque inférence devant aller le plus vite possible ; inter-op = 1, une seule inférence tournant à la fois — plus d'inter-op ne ferait que multiplier le problème qui suit. Le jour où l'on brancherait un provider GPU avec plusieurs sessions concurrentes, tout serait à reprendre : les threads ne se règlent pas dans l'absolu, ils se règlent pour un modèle de concurrence donné.

### 5.5 Le piège vécu : 20 workers × tous les threads

Voici l'histoire vraie, celle qui a fait transpirer le serveur. Quarkus traite les requêtes HTTP sur un pool de threads worker — une vingtaine chez nous. Avant l'arrivée du sémaphore, chaque worker pouvait lancer sa propre inférence, et chaque inférence, réglée en intra-op sur tous les cœurs, mobilisait l'ensemble du processeur. Résultat : 20 inférences × tous les cœurs, vingt matmuls avides qui se disputaient les mêmes cœurs. Le processeur ne calculait plus : il basculait sans cesse d'un travail à l'autre. C'est la sursouscription — quand tout le monde prend tous les cœurs, personne ne va vite.

La solution qui a tout calmé tient en une ligne : un sémaphore à un seul jeton, slots=1. Une seule inférence à la fois, avec tous les cœurs pour elle seule — le processeur s'est tu, les latences sont redevenues saines. Mais un sémaphore qui refuse est un pansement : sous 16 à 32 requêtes concurrentes, les excédentaires recevaient un 503 — mesuré : 89 % à 16 concurrentes, 95 % à 32. La vraie fin de l'histoire, tu la connais : le dynamic batching fusionne les requêtes en attente en un seul passage, et les 503 disparaissent — 0 rejet — tandis que le débit monte jusqu'au plafond du chapitre 6, ~9,4 textes/s. La leçon : threads et modèle de concurrence doivent être cohérents ; le sémaphore a sauvé la machine, la file d'attente a sauvé les requêtes.

> À retenir : l'execution provider choisit qui exécute les nœuds — MLAS/CPU partout, CUDA sur NVIDIA, DirectML sous Windows, OpenVINO chez Intel ; intra-op = parallélisme dans une opération, inter-op = entre nœuds indépendants ; chez nous : intra-op = cœurs − 1, une seule inférence à la fois ; le piège mesuré : 20 workers × tous les threads = surcharge, calmée par le sémaphore slots=1 ; le dénouement, c'est le dynamic batching : 0 rejet au lieu de 89-95 % de 503.

Mini-lexique :
- execution provider : backend enfichable qui exécute les nœuds du graphe
- SIMD : instructions processeur qui traitent plusieurs nombres d'un coup
- intra-op / inter-op : parallélisme dans une opération / entre opérations indépendantes
- sursouscription : plus de threads avides que de cœurs disponibles
- sémaphore : jeton unique qui n'autorise qu'une exécution à la fois
- 503 : code HTTP « service indisponible », utilisé ici comme signal de refus

---

## 6. Le cycle d'une inférence, minute par minute

**Objectifs :** dérouler le voyage complet d'un texte, du JSON HTTP au vecteur de 1 024 nombres ; savoir où partent les 134 ms d'une requête solo ; comprendre le batch explicite de 16 et son 1,7 s ; et formuler pourquoi un seul passage réseau vaut mieux que N passages.

### 6.1 La chaîne complète

Suivons un texte pas à pas. Quarkus reçoit le JSON HTTP, valide l'entrée — pas de texte vide, pas de dépassement de longueur — et appelle le moteur. Le tokenizer entre en scène : la bibliothèque DJL, version 0.40.0, avec son découpeur XLM-R et son vocabulaire de 250 002 entrées, transforme le texte en input_ids — les numéros de tokens — et en attention_mask, qui dit quels tokens sont réels. Puis viennent les tenseurs Java : deux tableaux int64 de shape [1, longueur], emballés par OnnxTensor.

Vient le grand moment : session.run, avec la correspondance entre les noms découverts au chargement et les tenseurs. ORT exécute le graphe — 24 couches, 16 têtes d'attention, les matmuls du chapitre 5 — et rend trois tenseurs : dense_vecs [1, 1024], déjà poolé CLS et normalisé par les nœuds du graphe ; sparse_vecs, les poids lexicaux ; colbert_vecs, les vecteurs par token. Le post-traitement se résume à lire le buffer des 1 024 flottants et à renormaliser par sécurité — quasi sans effet ici, puisque le graphe l'a déjà fait, mais cela garantit une norme exacte de 1. Le vecteur repart en JSON. La chaîne tient dans cette phrase : tokenizer, tenseurs, run, lecture, réponse.

### 6.2 Où vont les 134 millisecondes

La mesure de référence : une requête solo avec un texte court, c'est ~134 ms de latence médiane. Où part ce temps ? Raisonnons d'abord, nous profilerons ensuite. La tokenisation d'un texte court est négligeable, la création des tenseurs est une copie de petits tableaux, et la réponse JSON comme le réseau local pèsent des fractions de milliseconde. L'écrasante majorité est dans session.run — la traversée des 24 couches, dominée par les multiplications de matrices.

Attention, discipline d'expert : ce raisonnement donne la carte, pas le cadastre. Le partage exact, nœud par nœud, se mesure — c'est l'objet du chapitre 7. À la question « combien exactement pour la couche 12 ? », la bonne réponse d'ingénieur est : « je ne sais pas encore, je vais profiler. »

### 6.3 Le batch de 16 : 1,7 s et le plafond CPU

Deuxième mesure de référence : une seule requête avec un lot de 16 textes, c'est ~1,7 s. Faisons l'arithmétique. Par texte : 1,7 s divisé par 16, soit environ 106 ms — contre 134 ms en solo. En débit : 16 textes en 1,7 s, c'est ~9,4 textes/s — le plafond CPU observé : sous charge soutenue, le débit sature exactement là, processeur sans relâche.

Pourquoi le lot est-il plus efficace par texte ? Deux raisons. Les coûts fixes — lancement du graphe, préparation des tenseurs, traversées du pont JNI — sont payés une fois pour 16 textes au lieu de 16 fois. Et les grosses matrices remplissent mieux le processeur : le SIMD adore les calculs larges et réguliers, et le cache garde plus de données chaudes. Le batching n'accélère pas la physique — chaque token demande toujours son matmul — mais il supprime le gaspillage autour.

### 6.4 Un passage réseau vaut mieux que N passages

Ce principe a changé l'architecture du serveur. Plutôt que de lancer N inférences pour N requêtes en attente, le dynamic batching rassemble leurs textes en un seul lot et ne fait qu'un passage. Les gains sont ceux du paragraphe précédent, appliqués au serveur entier : coûts fixes mutualisés, débit au plafond ~9,4 textes/s, et — le plus visible — le refus par 503 disparaît au profit d'une file : 0 rejet, aux mesures du README.

Le coût est assumé et connu : la latence individuelle grandit avec la file, puisque chaque requête attend son tour dans le lot. C'est le choix explicite du projet — l'équité avant la latence brute : personne n'est jeté dehors, tout le monde passe. La morale pour un serveur où le CPU est le goulot : l'unité d'optimisation n'est pas la requête, c'est le passage.

> À retenir : le cycle complet — tokenizer DJL, tenseurs int64, session.run, lecture du dense_vecs déjà poolé, réponse JSON ; l'essentiel des 134 ms est dans session.run — le profileur le prouvera nœud par nœud ; le lot de 16 fait 1,7 s, soit ~106 ms par texte, et ~9,4 textes/s — le plafond CPU observé ; mutualiser N requêtes en un seul passage mutualise les coûts fixes et a remplacé les 503 par une file : 0 rejet.

Mini-lexique :
- encodage : la sortie du tokenizer — les ids et le masque d'attention
- tenseur d'entrée : le tableau int64 [1, longueur] créé pour chaque appel
- passage : une exécution complète du graphe sur un lot
- coût fixe : le travail payé une fois par appel, quelle que soit la taille du lot
- plafond CPU : le débit maximal quand le processeur travaille sans relâche

---

## 7. Profiler et déchiffrer la mémoire

**Objectifs :** activer le profiling d'ORT et lire une chrome trace ; décomposer les ~1,1 Go de RSS à froid et les ~1,3 Go sous charge ; comprendre pourquoi -XX:MaxDirectMemorySize=512m ne borne pas la mémoire du modèle ; et connaître la liste courte de ce qu'on surveille en production.

### 7.1 Activer le profiling d'ORT

ORT sait se chronométrer lui-même : les options de session exposent un interrupteur de profiling — côté Java, une méthode de type enableProfiling, dont tu vérifieras la signature exacte dans le Javadoc de la 1.32.0. Quand il est actif, chaque exécution de nœud est horodatée, et ORT écrit un fichier JSON au format chrome trace, lisible dans le visualiseur chrome://tracing de ton navigateur ou dans l'outil Perfetto.

Le mode d'emploi tient en quatre gestes : active le profiling, lance une requête ou un lot, désactive-le, ouvre la trace. Précaution d'expert : profiler perturbe un peu — la mesure des temps ajoute son propre coût. Utilise le profiling pour comprendre, jamais pour établir tes chiffres officiels ; les benchmarks tournent sans profiling.

### 7.2 Lire une chrome trace

Une chrome trace, c'est une frise chronologique : des bandes par thread, des événements avec début et durée. La lecture suit un ordre : la vue d'ensemble — où sont les grosses bandes ? — puis le zoom sur le nœud le plus long — souvent un matmul — puis la comparaison entre un appel solo et un lot. Les questions : quels nœuds dominent ? Combien de threads sont réellement occupés — des bandes plates trahissent des cœurs qui attendent ? Y a-t-il de longues copies mémoire ?

Le but est de transformer le raisonnement du chapitre 6 en preuve : mettre des millisecondes derrière « l'essentiel des 134 ms est dans session.run », nœud par nœud, couche par couche. C'est le geste du plombier qui ouvre le mur pour voir où fuit l'eau — sauf que le mur, ici, est transparent.

### 7.3 Les ~1,1 Go à froid : d'où ils viennent

Déchiffrons la facture mémoire mesurée au volume 1 : ~1,1 Go de RSS à froid, ~1,3 Go sous charge. Le RSS, c'est la mémoire physique réellement occupée par le processus, toutes zones confondues — contrairement au heap, qui n'est que la part Java. La décomposition, par ordres de grandeur génériques : d'abord le modèle lui-même, les ~570 Mo de poids int8 en mémoire native ; puis le runtime — l'arène du chapitre 4, les pools de threads, le code natif ; enfin la JVM — un heap réel de ~200 Mo, plus le métaspace, le cache du compilateur et les buffers directs. L'addition retombe sur ~1,1 Go à froid.

Sous charge, la différence de ~200 Mo vient des tampons d'activation du lot et de la croissance de l'arène : les résultats intermédiaires occupent de la place pendant le passage. C'est cohérent avec les ordres de grandeur — la décomposition fine, tampon par tampon, reste à mesurer : à vérifier. Le guide donne la carte ; le profileur donne le cadastre.

### 7.4 MaxDirectMemorySize et le mythe du plafond

Une confusion classique à tuer dans l'œuf : le flag -XX:MaxDirectMemorySize=512m plafonne les buffers directs Java — les zones hors tas allouées par l'API NIO du langage. Or ONNX Runtime n'est pas du Java : il alloue sa mémoire native avec son propre allocateur C++, hors de la comptabilité de la JVM. Le modèle et son arène n'obéissent donc pas à ce plafond — et c'est précisément pourquoi le RSS (~1,1 Go) dépasse le heap (~200 Mo) : la différence est native, et elle est attendue.

L'analogie : la limite de la carte bleue ne plafonne pas le compte d'épargne de la maison. Les flags JVM mesurés bornent les plafonds du monde Java — le tas, le métaspace, les buffers directs — mais pas la mémoire native. Leur vrai gain est ailleurs : sans eux, la JVM réserve d'office un quart de la RAM physique pour le heap, un gaspillage pur sur une grosse machine quand le heap réel est de ~200 Mo. Les flags empêchent le gaspillage ; ils ne rétrécissent pas le modèle.

### 7.5 Ce qu'on surveille en production

Terminons par la liste courte du tableau de bord. La latence p50 : l'expérience de l'utilisateur, et sa dérive quand la file s'allonge. Le débit : des textes par seconde, à comparer au plafond ~9,4 — s'en rapprocher en charge, c'est bien ; le dépasser, c'est suspect. Le RSS : une dérive loin de la fourchette ~1,1/~1,3 Go signale une anomalie — une fuite, un rechargement sauvage. Et le taux de 503 : s'il réapparaît, la file est pleine — direction le chapitre du reverse proxy.

La règle du volume 1 couronne le tout : on surveille des tendances, pas des points isolés, et l'on n'affirme jamais un chiffre qu'on n'a pas mesuré soi-même. Le profiling est l'outil du comprendre ; le tableau de bord, celui du veiller.

> À retenir : le profiling d'ORT s'active par les options de session et écrit une chrome trace lisible dans chrome://tracing ou Perfetto ; la lecture commence par le nœud le plus long, souvent un matmul ; RSS ~1,1 Go à froid = poids int8 en natif + arène + JVM (heap ~200 Mo), ~1,3 Go sous charge avec les tampons du lot ; MaxDirectMemorySize borne les buffers directs Java, pas la mémoire native d'ORT — le décalage heap/RSS est attendu ; en production, on surveille p50, débit, RSS et 503, sur des tendances.

Mini-lexique :
- chrome trace : format JSON d'événements horodatés lisible par des visualiseurs
- RSS : la mémoire physique réellement occupée par le processus
- mémoire native : la mémoire allouée hors du tas Java, par du code C/C++
- buffer direct : zone Java hors tas, plafonnée par MaxDirectMemorySize
- tendance : l'évolution d'une métrique dans le temps, opposée au point isolé

---

## 8. Exercices progressifs

**Objectifs :** vérifier la compréhension sur papier ; manipuler le vrai projet — cache modèle, export, smoke, RSS, bench ; et créer un mini-graphe ONNX exécuté par ONNX Runtime. Chaque exercice a son critère de réussite : pas de « j'ai l'impression d'avoir compris ».

### 8.1 Niveau 1 — sur papier

1. Explique en trois phrases à un ami pourquoi ONNX existe, en citant PyTorch, TensorFlow et XGBoost. Réussite : ta phrase centrale est « entraîner une fois, exécuter partout », et ton ami comprend sans question supplémentaire.
2. Refais le calcul du chapitre 3, avec scale = 0,01 et zero-point = 50 : quantifie x = 1,0 puis x = -0,3, et déquantifie tes deux résultats. Réussite : tu retrouves q = 150 et q = 20, puis 1,0 et -0,3 exactement.
3. Dans cette liste de nœuds, identifie le motif QDQ et explique ce qu'il signale : Add, QuantizeLinear, MatMul, DequantizeLinear, Relu. Réussite : tu isoles QuantizeLinear → MatMul → DequantizeLinear et tu dis pourquoi le MatMul reste entouré.
4. Vérifie l'arithmétique du chapitre 6 : 16 × 134 ms, puis 1,7 s divisé par 16, puis 16 divisé par 1,7. Réussite : tu obtiens 2,1 s, ~106 ms et ~9,4 — et tu cites deux raisons pour lesquelles le lot gagne.
5. De mémoire, liste le contenu réel de notre export ONNX : ses entrées, ses sorties, et ce qui en est absent. Réussite : input_ids, attention_mask, dense_vecs déjà poolé et normalisé, sparse_vecs, colbert_vecs — et pas de last_hidden_state.

### 8.2 Niveau 2 — sur le vrai projet

1. Explore le cache modèle : dans PowerShell, tape `Get-ChildItem $HOME\.jing-embed\models`. Réussite : tu vois le dossier du modèle et le fichier du graphe, et tu retrouves l'ordre de grandeur ~570 Mo.
2. Passe temporairement sur l'export officiel : décommente la ligne `jingembed.model.repo=BAAI/bge-m3` dans application.properties et relance le serveur. Regarde de nouveau le cache. Réussite : tu vois deux fichiers, onnx/model.onnx (la structure, minuscule) et onnx/model.onnx_data (les ~2,3 Go de poids), et tu expliques en une phrase pourquoi ils sont deux.
3. Refais le smoke : envoie trois textes à POST /v1/embeddings sur le port 8848 — « la baleine explore les profondeurs », « the whale explores the deep ocean », « j'achète du pain » — et calcule les deux cosinus avec le script Python ci-dessous, bibliothèque standard uniquement. Réussite : cos(fr~en) > 0,7 et cos(fr~pain) < 0,5 — tu encadres ainsi les 0,81 et 0,41 de référence.

```python
import json, math, urllib.request
def embed(texte):
    corps = json.dumps({"input": texte}).encode()
    req = urllib.request.Request("http://127.0.0.1:8848/v1/embeddings",
        data=corps, headers={"Content-Type": "application/json"})
    return json.load(urllib.request.urlopen(req))["data"][0]["embedding"]
def cos(a, b):
    num = sum(x * y for x, y in zip(a, b))
    return num / (math.sqrt(sum(x * x for x in a)) * math.sqrt(sum(y * y for y in b)))
fr = embed("la baleine explore les profondeurs")
en = embed("the whale explores the deep ocean")
pain = embed("j'achète du pain")
print("fr~en  :", round(cos(fr, en), 3))
print("fr~pain:", round(cos(fr, pain), 3))
```

4. Mesure le RSS : relance le serveur avec les flags mesurés du volume 1 — `java -Xms256m -Xmx1g -XX:MaxDirectMemorySize=512m -XX:MaxMetaspaceSize=256m -XX:+ExitOnOutOfMemoryError -Djava.awt.headless=true -jar target\quarkus-app\quarkus-run.jar` — puis tape `(Get-Process java).WorkingSet64 / 1GB` à froid, et de nouveau pendant que `node scripts/bench.js` tourne dans une autre fenêtre. Réussite : tu lis de l'ordre de 1,1 Go à froid, et ça monte vers ~1,3 Go sous la charge du bench.
5. Vérifie le 0 rejet : relis la sortie de `node scripts/bench.js`. Réussite : 0 rejet affiché, et tu sais dire où le débit plafonne — autour de ~9,4 textes/s.

### 8.3 Niveau 3 — créer un mini-graphe ONNX

Écris ton propre graphe ONNX avec l'API Python officielle, et exécute-le avec ONNX Runtime. Prérequis : un environnement Python avec les paquets onnx et onnxruntime — la commande d'installation dépend de ton environnement, à vérifier. Le script construit un graphe à un seul nœud, qui ajoute 1 à chaque nombre de son entrée :

```python
import numpy as np
import onnx
from onnx import helper, TensorProto
import onnxruntime as ort
x = helper.make_tensor_value_info("x", TensorProto.FLOAT, [1, 3])
y = helper.make_tensor_value_info("y", TensorProto.FLOAT, [1, 3])
un = helper.make_tensor("un", TensorProto.FLOAT, [3], [1.0, 1.0, 1.0])
noeud = helper.make_node("Add", ["x", "un"], ["y"], name="ajoute_un")
graphe = helper.make_graph([noeud], "mini", [x], [y], [un])
modele = helper.make_model(graphe, opset_imports=[helper.make_opsetid("", 13)])
onnx.checker.check_model(modele)
onnx.save(modele, "mini.onnx")
sess = ort.InferenceSession("mini.onnx", providers=["CPUExecutionProvider"])
sortie = sess.run(None, {"x": np.array([[1.0, 2.0, 3.0]], dtype=np.float32)})
print(sortie[0])
```

Les critères de réussite, dans l'ordre : onnx.checker passe sans erreur ; la sortie affiche [[2. 3. 4.]] ; tu ouvres mini.onnx dans Netron et tu y reconnais le nœud Add, l'entrée x, la sortie y et la constante un. Bonus : ajoute un nœud Relu après le Add et retrouve la chaîne dans Netron. Super-bonus : remplace Add par un MatMul avec une petite matrice 3×3 en constante, et vérifie l'égalité avec le calcul à la main. Le secret : tu viens d'écrire un graphe de tes mains — les nœuds, les arêtes, les entrées et les sorties du chapitre 2 portent maintenant ta signature.

> À retenir : le niveau 1 vérifie la compréhension — chaque réponse a un résultat attendu précis ; le niveau 2 manipule le vrai projet — cache, export, smoke, RSS, bench — avec des critères chiffrés ; le niveau 3 te fait écrire un graphe ONNX de tes mains et le vérifier dans Netron ; la règle commune : un exercice sans critère de réussite n'est pas un exercice, c'est une promenade.

Mini-lexique :
- critère de réussite : la condition mesurable qui prouve qu'un exercice est réussi
- cache modèle : le dossier local où le serveur garde les fichiers téléchargés
- script autonome : un programme qui n'utilise que la bibliothèque standard

---

## 9. Pistes bibliographiques

**Objectifs :** repartir avec dix références réelles et vérifiables, sans URL, chacune avec son apport — pour approfondir format, quantification et mesure sans t'égarer sur le web.

1. Open Neural Network Exchange — la spécification du format (IR, opsets, types de données), Linux Foundation, projet LF AI & Data. Apport : la référence normative du graphe, des opsets et des types décrits au chapitre 2.
2. ONNX Runtime — la documentation officielle du projet (dépôt GitHub de Microsoft) : support des opsets, execution providers, options de session, profiling. Apport : le mode d'emploi exact des providers du chapitre 5 et du profiling du chapitre 7.
3. Quantization and Training of Neural Networks for Efficient Integer-Arithmetic-Only Inference, Jacob et al., 2018, CVPR. Apport : le papier fondateur du schéma échelle + zero-point.
4. LLM.int8(): 8-bit Matrix Multiplication for Transformers at Scale, Dettmers et al., 2022, NeurIPS. Apport : la quantification int8 appliquée aux transformeurs, valeurs extrêmes comprises.
5. Attention Is All You Need, Vaswani et al., 2017, NeurIPS. Apport : l'architecture Transformer dont bge-m3 hérite — relier le graphe ONNX aux couches qu'il exécute.
6. BERT: Pre-training of Deep Bidirectional Transformers, Devlin et al., 2019, NAACL. Apport : l'origine du token [CLS] et du pooling que notre export réalise dans le graphe.
7. BGE M3-Embedding: Multi-Lingual, Multi-Functionality, Multi-Granularity Text Embeddings Through Self-Knowledge Distillation, Chen et al., 2024. Apport : le papier du modèle lui-même — dense, sparse, ColBERT, multilingue.
8. SentencePiece: A simple and language independent subword tokenizer, Kudo et Richardson, 2018, EMNLP. Apport : le découpeur de mots derrière le tokenizer XLM-R.
9. Unsupervised Cross-lingual Representation Learning at Scale (XLM-R), Conneau et al., 2020, ACL. Apport : la base multilingue de bge-m3, entraînée sur une centaine de langues.
10. Systems Performance: Enterprise and the Cloud, Brendan Gregg, 2e édition, 2020, Addison-Wesley. Apport : la méthode pour lire une trace, décomposer une latence et raisonner sur la mémoire — l'esprit du chapitre 7.

Hors de cette liste — articles techniques de Microsoft sur ONNX Runtime, comparaisons de providers, recettes de quantification communautaires — tout est à vérifier avant d'être cité : une référence introuvable se paie toujours.

> À retenir : la spécification ONNX et la documentation d'ORT couvrent le format et le moteur ; Jacob 2018 et Dettmers 2022 couvrent la quantification ; Vaswani, Devlin et Chen couvrent l'architecture et le modèle ; Kudo & Richardson et Conneau couvrent le tokenizer ; Gregg couvre la méthode de mesure ; hors liste blanche, tout se marque « à vérifier ».

Mini-lexique :
- spécification : document normatif qui définit un format ou un protocole
- documentation officielle : le manuel maintenu par le projet lui-même
- papier fondateur : l'article qui a introduit une technique devenue standard

---
