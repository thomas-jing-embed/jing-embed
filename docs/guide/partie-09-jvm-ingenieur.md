# Partie IX — La JVM pour l'ingénieur

Poto, tu sais lancer `java -jar` et ça marche ; cette partie est ton passage du « ça marche » au « je justifie chaque octet et chaque milliseconde ». On ouvre la machine virtuelle Java — la JVM — comme le moteur d'une voiture de course : le tas, les piles, le metaspace, la mémoire native où vit ONNX Runtime, le ramasse-miettes G1 et son cousin ZGC, le compilateur à la volée, les virtual threads du JDK 21, et nos six flags JVM, chacun justifié par une mesure. Le fil rouge tient en une énigme mesurée : le processus affiche ~1,1 Go dans le Gestionnaire des tâches, alors que le tas Java n'en utilise que ~200 Mo. Où sont passés les ~900 Mo manquants ? C'est ce que tu vas apprendre à expliquer. 🐋

---

## 1. Pourquoi un serveur doit connaître sa JVM

**Objectifs :** comprendre que la JVM est une machine complète avec ses propres choix de mémoire, de vitesse et de threads ; situer notre configuration réelle (JDK 25 Temurin en développement, Java 21 en cible, Quarkus 3.40.1.2) ; et formuler l'énigme des ~1,1 Go contre ~200 Mo que la partie va résoudre.

### 1.1 La JVM : un traducteur qui décide tout

Tu l'as rencontrée au volume 1 : la JVM est la machine virtuelle qui exécute le bytecode sur ta vraie machine. Mais « exécuter » cache un monde de décisions. D'abord, la JVM interprète : elle lit le bytecode instruction par instruction, comme un interprète simultané. Ensuite, elle repère les chemins empruntés en boucle et les compile à la volée en code machine — c'est le JIT, sujet du chapitre 5. Enfin, en arrière-plan, elle gère la mémoire : elle alloue, libère, réorganise — c'est le ramasse-miettes, sujet du chapitre 3.

Le point crucial : ces décisions suivent des défauts pensés pour un ordinateur lambda, pas pour ton serveur. La JVM ne sait pas que tu es Jing-Embed ; si tu ne dis rien, elle suppose le pire — le chapitre 7 montrera jusqu'où : 3,8 Go réservés pour rien.

### 1.2 Notre situation réelle, sans flou

Pose les faits, ils cadrent toute la partie. Nous développons sur un JDK 25 Temurin, mais nous ciblons Java 21 : le niveau de bytecode exigé par notre programme, et la référence des runtimes modernes — le JDK 25 sait parfaitement exécuter du bytecode Java 21. Notre serveur est construit avec Quarkus 3.40.1.2, le framework Java pensé pour les serveurs web. Et notre travail d'ingénieurs, c'est de dire à la JVM ce qu'elle ne peut pas deviner : combien de mémoire notre métier exige, où elle vit, et comment réagir quand elle manque — des consignes que nous gravons aussi dans l'image livrée aux utilisateurs, tu le verras au chapitre 7.

### 1.3 L'énigme qui ouvre la partie

Voici la mesure qui a tout déclenché : quand Jing-Embed tourne, l'empreinte mémoire totale du processus — le RSS — pèse ~1,1 Go à froid. Mais quand on interroge la JVM sur son tas, la zone des objets Java, elle répond : ~200 Mo réellement utilisés, presque un rapport de un à cinq. Les ~900 Mo manquants sont occupés par des choses précises et légitimes — les piles des threads, les métadonnées des classes, et surtout la mémoire native où ONNX Runtime loge bge-m3. Cette partie t'apprend à lire cette facture, puis à la plafonner avec des flags justifiés par la mesure, pas par la superstition.

> À retenir : la JVM interprète d'abord, compile à la volée ensuite, et gère la mémoire en permanence ; ses défauts visent un ordinateur lambda, pas ton serveur ; nous développons sur JDK 25 Temurin, ciblons Java 21, tournons sur Quarkus 3.40.1.2 ; et l'énigme fondatrice est mesurée : ~1,1 Go de RSS pour ~200 Mo de tas réel — l'écart, c'est le reste de la carte.

Mini-lexique :
- JVM : la machine virtuelle Java — elle interprète, compile à la volée et gère la mémoire du bytecode
- bytecode : le code intermédiaire compilé, indépendant de la machine, que la JVM exécute
- JIT : just-in-time, la compilation à la volée des chemins chauds du programme
- RSS : l'empreinte mémoire totale du processus, telle que le système la mesure
- tas (heap) : la zone mémoire où vivent les objets Java, gérée par le ramasse-miettes

---

## 2. La mémoire d'un processus Java : la carte complète

**Objectifs :** dessiner la carte complète de la mémoire d'un processus Java — tas, piles, metaspace, mémoire native et buffers directs ; comprendre qui vit où et qui le gère ; et lire le RSS comme une somme de parts.

### 2.1 Le tas : le territoire des objets, géré par le GC

Le tas — heap en anglais — est la grande plaine où la JVM pose les objets que ton programme crée : les chaînes des requêtes, les listes de nombres des embeddings, les réponses JSON en cours d'assemblage. C'est la seule zone dont le programmeur ne s'occupe pas : le ramasse-miettes la surveille, récupère la place des objets morts, la réorganise (chapitre 3). Chez nous, le tas réel est de ~200 Mo : modeste, car notre métier fabrique peu d'objets durables — un texte entre, 1024 nombres sortent, le reste est jetable.

### 2.2 Les piles : une par thread, pour les variables locales

Chaque thread possède sa pile, qui fonctionne comme une pile d'assiettes : quand une méthode est appelée, elle pose son « cadre » sur le dessus, avec ses variables locales ; quand elle se termine, on retire l'assiette. La pile vit hors du tas. Détail d'ordre de grandeur qui compte (générique, pas universel) : chaque thread de plateforme se réserve une pile de l'ordre du mégaoctet — le chapitre 6 dira pourquoi cela limite les threads classiques. Notre serveur ne lance que quelques dizaines de threads : sa facture de piles est minuscule.

### 2.3 Le metaspace : les classes et leurs métadonnées

Quand la JVM charge une classe — EmbeddingsResource, OnnxEmbeddingEngine, et des milliers de classes de Quarkus — elle range sa définition dans une zone appelée metaspace : le nom, les méthodes, les constantes, les champs. Cette zone vit hors du tas, en natif, avec une particularité sournoise : par défaut, elle peut grandir presque sans limite. Nous lui avons posé un plafond — lequel, tu le verras au chapitre 7.

### 2.4 La mémoire native et les buffers directs : ici vit ONNX Runtime

Voici la zone la plus importante de notre carte, et la moins connue. Notre programme n'est pas que du Java : il dialogue avec ONNX Runtime, une bibliothèque native en C/C++ qui exécute le réseau de neurones. Or le natif n'habite pas le tas : il alloue sa propre mémoire dans le processus. Deux mécanismes se côtoient. Les buffers directs : des zones hors tas que Java alloue pour échanger avec le natif — nos tenseurs voyagent par là. Les allocations propres d'ONNX Runtime : c'est là que vit le modèle lui-même, le bge-m3 int8 de ~570 Mo, plus les structures internes du moteur. Ajoute le code machine du JIT (chapitre 5), lui aussi rangé en natif. Tout ce monde, le ramasse-miettes ne le voit pas.

### 2.5 La phrase clé : le RSS est la somme de tout ça

Tu peux maintenant répondre à l'énigme du chapitre 1. Le RSS, c'est la somme de toutes les parts — et le tas n'en est qu'une :

| Zone | Qui y vit | Gérée par | Chez Jing-Embed |
|---|---|---|---|
| Tas (heap) | objets Java : chaînes, listes, réponses | le ramasse-miettes | ~200 Mo réels, plafond 1 Go |
| Piles | variables locales, une par thread | la JVM, taille par thread | petite : peu de threads |
| Metaspace | classes et métadonnées | la JVM | plafonnée à 256 Mo |
| Buffers directs | zones hors tas pour échanger avec le natif | la JVM, plafond dédié | les tenseurs ONNX |
| Natif (ORT, code JIT) | poids du modèle, moteur ONNX, code compilé | les bibliothèques natives | l'essentiel du RSS |

Additionne : ~200 Mo de tas, quelques dizaines de mégaoctets de piles et de métadonnées (ordre de grandeur), et la part du lion — le natif, dominé par ONNX Runtime et son modèle. Tu obtiens nos ~1,1 Go à froid, qui montent vers ~1,3 Go sous charge, quand les tenseurs d'un gros lot occupent le moteur. L'écart du chapitre 1 n'est pas une fuite : c'est une carte. Et c'est pour cela que nos six flags, au chapitre 7, posent un plafond sur chaque zone contrôlée par la JVM — jamais sur le natif.

> À retenir : un processus Java, c'est plusieurs zones — le tas pour les objets, les piles pour les threads, le metaspace pour les classes, le natif pour les bibliothèques comme ONNX Runtime ; le ramasse-miettes ne gère que le tas, le reste est hors de sa vue ; le RSS est la somme des parts, et le tas n'en est qu'une ; chez nous, le natif ORT domine largement.

Mini-lexique :
- tas (heap) : la zone des objets Java, gérée par le ramasse-miettes
- pile (stack) : la zone de chaque thread pour ses variables locales et ses appels en cours
- metaspace : la zone native où vivent les définitions des classes et leurs métadonnées
- buffer direct : zone hors tas allouée par Java pour échanger avec des bibliothèques natives
- mémoire native : toute la mémoire du processus qui n'est pas le tas — bibliothèques, code JIT, piles

---

## 3. Le ramasse-miettes : de l'idée à G1

**Objectifs :** comprendre pourquoi on collecte, comment marche mark-sweep, ce qu'est une pause stop-the-world, pourquoi le générationnel sépare jeunes et vieux objets, comment G1 découpe le tas en régions et vise un objectif de pause ; lire un log GC de base ; et constater, mesure à l'appui, pourquoi notre serveur n'a pas de problème de GC.

### 3.1 Pourquoi collecter : des objets qui naissent et meurent

À chaque requête, Jing-Embed crée des objets : le texte reçu, les tableaux de tokens, les tenseurs, les 1024 nombres. Beaucoup ne servent plus dès la réponse envoyée : des déchets. Sans ramasse-miettes, il faudrait libérer chaque objet à la main, et l'histoire a montré ce que ça donne : des programmes qui oublient de libérer (la mémoire enfle) ou qui libèrent deux fois (plantage). Le GC délègue ce ménage à la machine : la JVM observe le tas, repère ce qui ne sert plus, récupère la place. Le prix : parfois, tout le monde doit s'arrêter un instant pendant le ménage.

### 3.2 Mark-sweep : l'algorithme de base, en deux gestes

L'idée mère de presque tous les collecteurs tient en deux phases : mark-sweep, marquer puis balayer. Marquer : la JVM part des racines — les variables des piles, les variables statiques — et suit toutes les références, comme les fils d'une pelote, en marquant chaque objet atteint : un objet atteint est vivant. Balayer : le reste est du déchet, et sa mémoire redevient disponible. L'analogie du déménagement : on étiquette « je garde » tout ce qui est relié au camion par une ficelle ; ce qui n'a pas d'étiquette part à la benne. Simple et juste — sauf que marquer exige que personne ne déplace les ficelles pendant l'inventaire.

### 3.3 Stop-the-world : le prix de la cohérence

Cette pause où tous les threads s'immobilisent pendant que le collecteur travaille s'appelle, sans poésie, le stop-the-world. C'est LE chiffre que tout ingénieur JVM surveille : la durée des pauses. Trop longues, des requêtes « gèlent » — des à-coups ressentis par les utilisateurs. L'histoire du GC est une longue guerre contre la pause : la rendre plus courte, plus rare, moins dépendante de la taille du tas. La première arme s'appelle le générationnel.

### 3.4 Le générationnel : la plupart des objets meurent jeunes

L'observation qui a tout changé, vérifiée sur des décennies : la grande majorité des objets meurent jeunes. Nos chaînes de requête, nos tableaux de tokens : créés, utilisés, jetés en quelques millisecondes. Quelques-uns survivent : la session ONNX, la configuration, les caches. Le générationnel sépare le tas en deux mondes. La jeune génération, où naissent les objets : petite, collectée souvent et vite — une collecte mineure. Les survivants de plusieurs collectes sont promus dans la vieille génération, collectée moins souvent — une collecte majeure. L'analogie de l'école : on range d'abord la cour de récréation, petit espace au ménage fréquent, avant de toucher au bâtiment principal.

### 3.5 G1 : des régions et un objectif de pause

G1 — Garbage-First, « les déchets d'abord » — est le collecteur par défaut de la JVM moderne, celui que notre serveur utilise. Il pousse le générationnel plus loin : au lieu de deux grandes zones, il découpe le tas en milliers de régions égales, chacune pouvant jouer le rôle de jeune ou de vieille génération ; le collecteur nettoie en priorité celles qui contiennent le plus de déchets — d'où son nom. Une collecte young ne touche que les régions jeunes ; une collecte mixed y ajoute un sous-ensemble des régions vieilles les plus rentables. Et G1 travaille sous contrat : il vise un objectif de pause — de l'ordre de quelques centaines de millisecondes par défaut dans le JDK — et adapte son travail pour le tenir, quitte à étaler le ménage des vieilles régions sur plusieurs pauses. C'est la grande idée du papier fondateur de 2004 : prédictible d'abord.

### 3.6 Lire un log GC de base

Le meilleur outil pour apprendre le GC, c'est son journal. On l'active avec la journalisation unifiée `-Xlog:gc` (ou `-Xlog:gc*:file=gc.log` pour l'écrire dans un fichier) — un extrait typique pour apprendre à lire, pas notre log à nous :

```
[info][gc] GC(0) Pause Young (Normal) (G1 Evacuation Pause) 18M->12M(256M) 3,8ms
[info][gc] GC(5) Pause Young (Normal) (G1 Evacuation Pause) 96M->88M(256M) 6,1ms
[info][gc] GC(10) Pause Young (Mixed) (G1 Evacuation Pause) 148M->96M(256M) 12,7ms
```

Lecture : GC(n) est le numéro de la collecte ; Pause Young annonce une collecte de la jeune génération, et Mixed signale qu'un lot de régions vieilles a aussi été nettoyé ; 18M->12M veut dire « 18 Mo occupés avant, 12 Mo après » ; (256M) est la capacité du tas ; le dernier nombre, la durée de la pause. Trois chiffres à retenir : combien on récupère, quelle capacité, combien de temps — à surveiller au chapitre 8.

### 3.7 Pourquoi nous n'avons pas de problème de GC

Conclusion mesurée, et elle est délicieuse : notre serveur n'a pas de problème de GC, parce qu'il n'a pas de pression mémoire. Tas réel ~200 Mo pour un plafond de 1 Go : cinq fois plus de place qu'utilisé, collectes jeunes rares et courtes, collectes mixed occasionnelles — les pauses se mesurent en millisecondes sans qu'on s'en soucie. Leçon générale : un problème de GC est, dans neuf cas sur dix, un problème de pression — trop d'objets vivants pour la place disponible.

> À retenir : le GC récupère la place des objets morts — mark-sweep marque les vivants depuis les racines puis balaie le reste ; le prix est la pause stop-the-world ; le générationnel exploite le fait que la plupart des objets meurent jeunes ; G1 découpe le tas en régions, nettoie les déchets d'abord et travaille sous objectif de pause ; chez nous, ~200 Mo de tas réel sur 1 Go de plafond = aucune pression, pauses négligeables — mesuré.

Mini-lexique :
- ramasse-miettes (GC) : le gestionnaire automatique du tas — il récupère la mémoire des objets morts
- mark-sweep : l'algorithme de base — marquer les objets vivants, balayer le reste
- stop-the-world : la pause pendant laquelle tous les threads s'arrêtent pour laisser collecter
- jeune / vieille génération : les deux mondes du tas générationnel — les objets naissent jeunes, survivent et sont promus
- région : l'unité de découpage du tas dans G1
- objectif de pause : la durée de pause que le collecteur s'engage à viser

---

## 4. ZGC et les pauses courtes

**Objectifs :** comprendre la promesse de ZGC — des pauses de l'ordre de la milliseconde sur de très gros tas ; saisir l'idée des pointeurs colorés et des barrières de lecture sans se perdre dans l'implémentation ; savoir quand ZGC brille et quand il n'apporte rien ; et conclure que pour Jing-Embed, le G1 par défaut est le bon choix.

### 4.1 Le problème : quand le tas devient une montagne

G1 est excellent jusqu'à une certaine échelle. Mais imagine un tas de plusieurs dizaines de gigaoctets — des machines qui indexent des catalogues entiers en mémoire. Plus le tas grandit, plus le ménage pèse : marquer des milliards d'objets, déplacer des régions entières, et les pauses finissent par se compter en fractions de seconde — une éternité pour un service financier ou un jeu en ligne. C'est ce problème que ZGC attaque : des pauses de l'ordre de la milliseconde, presque indépendantes de la taille du tas.

### 4.2 L'idée : pointeurs colorés et barrières de lecture

Comment ? Sans plonger dans l'implémentation — les références te donneront l'échelle réelle — retiens deux idées. Les pointeurs colorés : ZGC range des informations de « couleur » dans les bits inutilisés de chaque pointeur, et sait ainsi où en est chaque objet sans comptabilité séparée. Les barrières de lecture : au lieu d'arrêter le monde pour tout vérifier d'un coup, ZGC glisse de petites vérifications au moment où ton programme lit un objet — si la couleur cloche, une correction minuscule est faite sur place. Le gros du travail se fait en parallèle de l'application : la pause ne sert qu'à un instant de synchronisation.

### 4.3 Quand ZGC brille

Deux situations font briller ZGC. Les très gros tas — dizaines, voire centaines de gigaoctets — où les pauses de G1 deviennent gênantes alors que celles de ZGC restent de l'ordre de la milliseconde. Les exigences de latence serrées : les systèmes où un gel de 200 millisecondes casse une promesse — trading, jeux, téléphonie, streaming. Là, ZGC transforme la question : stocker énormément sans trembler à chaque collecte. Son coût : un peu de débit consommé par la machinerie parallèle.

### 4.4 Quand il n'apporte rien — notre cas

Maintenant, pose ZGC sur Jing-Embed, et mesure ce qu'il changerait. Tas réel ~200 Mo, plafond 1 Go, aucune pression : les pauses de G1 y sont déjà négligeables. ZGC n'a rien à raccourcir — on ne gagne pas de millisecondes sur des pauses inexistantes, et on paierait la machinerie en plus. Réflexe d'ingénieur : choisir un outil pour le problème qu'on a, pas pour celui qu'on admire. Le G1 par défaut est le bon choix pour nous, tant que notre tas reste petit et paisible. Un mot pour compléter : Shenandoah, intégré à OpenJDK, poursuit le même objectif par des mécanismes différents — un concurrent de la même famille.

> À retenir : ZGC promet des pauses de l'ordre de la milliseconde, presque indépendantes de la taille du tas ; ses deux idées portantes sont les pointeurs colorés et les barrières de lecture ; ZGC brille sur les tas de dizaines de gigaoctets et les exigences de latence serrées ; pour nous — ~200 Mo de tas réel, aucune pression — il n'apporte rien : G1 par défaut est le bon choix ; Shenandoah poursuit le même but par d'autres moyens.

Mini-lexique :
- ZGC : le Z Garbage Collector — pauses de l'ordre de la milliseconde sur de très gros tas
- pointeur coloré : un pointeur qui transporte des informations de gestion dans ses bits inutilisés
- barrière de lecture : une petite vérification faite au moment de lire un objet, au lieu d'une pause globale
- latence : le temps de réponse — ici, la durée des gels subis par l'application
- collecteur par défaut : l'algorithme de GC utilisé quand on ne précise rien — G1 dans la JVM moderne

---

## 5. Le JIT : pourquoi le serveur devient plus rapide en tournant

**Objectifs :** comprendre le chemin interpréteur puis compilateur (C1, C2) de la tiered compilation, le rôle des profils d'exécution et le warmup ; relier tout cela au préchauffage de Jing-Embed au démarrage et à la stabilité de nos ~134 ms mesurés ; et saisir en une phrase chacun l'inlining et l'escape analysis.

### 5.1 L'interpréteur d'abord : simple, mais lent

Quand ton serveur démarre, la JVM ne compile rien : elle interprète, chaque instruction étant relue puis exécutée une par une, comme un cuisinier qui relirait sa recette à chaque geste. C'est immédiat, mais ça gaspille : les mêmes instructions sont relues des millions de fois. Très bien pour un programme qui démarre, calcule, s'arrête ; inacceptable pour un serveur. Alors la JVM observe, compte, sélectionne.

### 5.2 La tiered compilation : C1 vite fait, C2 bien fait

C'est là qu'intervient la compilation à la volée, en étages — la tiered compilation. Dès qu'une méthode est appelée un certain nombre de fois, le compilateur C1 la traduit en code machine : rapide à compiler, optimisations simples — le sprint. Si la méthode est vraiment chaude — appelée des milliers de fois — C2 prend le relais : plus lent à compiler, mais optimisations lourdes et code nettement plus rapide — le marathon. Et C2 ne travaille pas en aveugle : il compile selon les profils d'exécution — quels types circulent, quelles branches sont prises. Il optimise pour la réalité observée, pas pour une hypothèse ; si elle change, la JVM sait recompiler — la désoptimisation.

### 5.3 Deux optimisations stars, en une phrase chacune

Deux noms à connaître, chacun en une phrase. L'inlining : quand une méthode en appelle une autre très souvent, le compilateur recopie le corps de l'appelée dans l'appelante, supprimant le coût de l'appel. L'escape analysis : si un objet ne sort jamais de la méthode qui le crée, le compilateur s'évite de le poser sur le tas — et le GC a un déchet de moins.

### 5.4 Le warmup : pourquoi nos ~134 ms sont stables

Toute cette machinerie a une conséquence que tu as déjà vécue sans le savoir : un serveur Java n'est pas à pleine vitesse à la première requête. Les premières secondes, les chemins chauds sont encore interprétés ou fraîchement compilés par C1 ; ce n'est qu'après un peu de trafic que C2 a fini et que les profils sont mûrs. C'est le warmup, le temps de chauffe. Les ingénieurs sérieux ne mesurent jamais un serveur Java à froid, et les serveurs sérieux se préchauffent avant d'ouvrir leurs guichets. C'est exactement ce que fait Jing-Embed : au démarrage, avant d'accepter les requêtes, il exécute une passe de préchauffage — la première inférence sert à chauffer, pas à servir. Résultat mesuré : un p50 solo de ~134 ms, stable et reproductible avec scripts/bench.js.

> À retenir : la JVM interprète d'abord, puis compile à la volée — C1 vite fait pour les méthodes chaudes, C2 avec optimisations lourdes pour les très chaudes, guidé par les profils d'exécution ; le warmup est le temps de chauffe ; l'inlining supprime le coût des appels, l'escape analysis évite des allocations ; Jing-Embed se préchauffe au démarrage — d'où un p50 solo stable de ~134 ms, mesuré.

Mini-lexique :
- interpréteur : l'exécution du bytecode instruction par instruction, sans compilation
- tiered compilation : la montée en étages — interpréteur, puis C1, puis C2
- C1 / C2 : le compilateur rapide aux optimisations simples / le compilateur lent aux optimisations lourdes
- profils d'exécution : les statistiques de ce que le programme fait vraiment, qui guident C2
- warmup : le temps de chauffe avant que le code compilé soit en place
- inlining : recopier le corps d'une méthode appelée dans l'appelante
- escape analysis : détecter qu'un objet ne s'échappe pas, et lui éviter le tas

---

## 6. Virtual threads : la révolution raisonnable

**Objectifs :** comprendre ce qu'est un thread de plateforme ; saisir ce que changent les virtual threads du projet Loom (JDK 21) ; savoir pourquoi ils sont faits pour le I/O-bound ; et mesurer pourquoi ils ne déplacent pas notre plafond — Jing-Embed est CPU-bound, plafonné à ~9,4 textes/s par le CPU, et mille threads virtuels n'ajoutent pas un cœur.

### 6.1 Le thread de plateforme : un fil d'exécution sur le système

Un thread, c'est un fil d'exécution qui avance en parallèle des autres. Le thread classique de Java, dit de plateforme, est l'image directe d'un thread du système : un pour un. Et le système facture chaque thread : pile réservée en mémoire native — de l'ordre du mégaoctet, un ordre de grandeur générique — et gestion lourde. Conséquence : des milliers de threads de plateforme, ce sont des gigaoctets de piles réservées et un système essoufflé — on en fait des centaines, rarement des centaines de milliers.

### 6.2 Les virtual threads : des millions de fils légers

C'est exactement le mur que le projet Loom, intégré au JDK 21, a fait tomber. Le virtual thread est un thread écrit en Java, léger comme une plume : pas de pile réservée dans le natif, presque rien à créer ni à détruire — on peut en lancer des millions sans sourciller. Le secret, c'est le montage : les virtual threads sont montés sur un petit nombre de threads de plateforme, les threads porteurs — des porteurs qui transportent des passagers. Et voici la magie : quand un virtual thread se bloque — une réponse réseau, un fichier, une base de données — la JVM le détache de son porteur, qui part transporter un autre passager ; l'attente finie, il remonte sur un porteur libre et reprend où il s'était arrêté. L'attente ne coûte plus un thread entier.

### 6.3 L'idéal : le I/O-bound

Tu devines le terrain de jeu : les programmes I/O-bound, dont le goulot est l'attente, pas le calcul. L'analogie du restaurant : si tes mille clients passent leur temps à attendre leurs plats, tu n'as pas besoin de mille cuisiniers — quelques-uns suffisent, pourvu qu'on garde un œil sur chaque table. Un serveur qui interroge dix bases de données à la fois : autant de passagers qui attendent, transportés pour une bouchée de pain. Des millions de connexions tenues par une poignée de porteurs : la promesse, tenue. À noter : les virtual threads rendent l'attente bon marché, ils ne rendent pas le calcul plus rapide — le piège dans lequel nous avons refusé de tomber.

### 6.4 Inutile pour notre goulot : nous sommes CPU-bound

Maintenant, applique la mesure, et tu verras pourquoi Jing-Embed n'a pas sauté sur la nouveauté. Notre serveur n'est pas I/O-bound : il est CPU-bound. Son goulot mesuré, c'est le processeur qui exécute le réseau — le débit plafonne à ~9,4 textes/s, exactement le débit du batch explicite. Or les threads virtuels n'ajoutent pas de cœurs : mille passagers virtuels ne transforment pas quatre cuisiniers en huit — et c'est le calcul qui sature. La preuve, tu l'as : à 64 requêtes concurrentes, notre serveur tient sans aucun rejet — 0 rejet mesuré — non grâce à des threads, mais grâce au batching dynamique, qui regroupe les requêtes en lots de calcul. La bonne réponse à la concurrence n'était pas plus de fils : c'était mieux remplir chaque passage au four.

### 6.5 Quarkus et les virtual threads, en deux phrases

Deux phrases pour situer Quarkus. Quarkus repose sur Netty, qui tient déjà des milliers de connexions avec très peu de threads — notre I/O est déjà économique. Et Quarkus sait faire tourner le traitement des requêtes sur des threads virtuels via sa configuration ; nous l'activons précisément là où c'est juste : l'endpoint d'embeddings tourne sur un thread virtuel (@RunOnVirtualThread), pour que l'ATTENTE en file du batching coûte une plume — le calcul, lui, reste sur le worker unique du batching. Notre plafond mesuré est le CPU, et les threads virtuels n'y ajoutent pas un cœur.

> À retenir : le thread de plateforme est un thread du système, avec une pile native réservée de l'ordre du mégaoctet ; les virtual threads (Loom, JDK 21) sont légers, montés sur des threads porteurs, et se détachent quand ils attendent — des millions possibles ; ils brillent sur le I/O-bound ; Jing-Embed est CPU-bound, plafonné à ~9,4 textes/s par le CPU — les virtual threads n'ajoutent pas un cœur, et notre 0 rejet à 64 concurrents vient du batching, pas des threads ; Quarkus tient déjà l'I/O via Netty, et nous activons les virtual threads exactement là où l'on attend — l'endpoint HTTP (@RunOnVirtualThread) — jamais sur le calcul.

Mini-lexique :
- thread de plateforme : le thread Java classique, un pour un avec un thread du système
- virtual thread : le thread léger du projet Loom, monté sur un thread porteur
- thread porteur : le thread de plateforme qui transporte des virtual threads
- I/O-bound : dont le goulot est l'attente d'entrées-sorties, pas le calcul
- CPU-bound : dont le goulot est le processeur, comme notre inférence
- batching dynamique : le regroupement des requêtes en lots de calcul, notre vraie réponse à la concurrence

---

## 7. Nos six flags JVM, un par un, avec la mesure derrière

**Objectifs :** découvrir le défaut caché de la JVM — 25 % de la RAM réservés au tas sans consigne — et notre besoin réel ; justifier chacun de nos six flags par sa mesure ; comprendre la vérité mesurée — les flags bornent les plafonds, pas le natif ; et retrouver ces mêmes flags dans la commande jpackage du README.

### 7.1 Le défaut caché : 3,8 Go réservés pour ~200 Mo de besoin

Voici le point de départ de notre politique mémoire. Si tu lances Jing-Embed sans consigne — le simple `java -jar` de tes débuts — la JVM applique son défaut pour le tas : réserver 25 % de la mémoire vive de la machine. Sur notre poste de 16 Go : 3,8 Go réservés au tas, pour ~200 Mo réellement utilisés — un rapport de dix-neuf pour un. Sur une petite machine de 8 à 16 Go, le même défaut pique d'autant plus fort. La leçon : les défauts de la JVM sont des paris raisonnables pour un ordinateur lambda, des gaspillages pour un serveur dont on connaît le métier.

### 7.2 -Xms256m et -Xmx1g : le plancher et le plafond du tas

Les deux premiers flags se lisent ensemble, comme les deux bornes du tas. `-Xmx1g` fixe le plafond : le tas ne dépassera jamais 1 Go au lieu des 3,8 Go du défaut. `-Xms256m` fixe le plancher : la JVM démarre avec 256 Mo de tas, juste au-dessus de nos ~200 Mo réels, au lieu de démarrer petit puis de s'agrandir par à-coups — un coût qu'un serveur n'a pas besoin de payer. Pourquoi 1 Go de plafond quand 200 Mo suffisent ? Parce qu'un plafond n'est pas un budget : c'est une marge. Un lot de 64 textes avec ses tenseurs et ses réponses JSON mérite de respirer — 1 Go, c'est cinq fois le besoin mesuré. Plancher honnête, plafond généreux, les deux justifiés par la mesure.

### 7.3 -XX:MaxDirectMemorySize=512m : les buffers directs d'ONNX Runtime

Ce flag concerne une zone précise de la carte : les buffers directs, cette mémoire hors tas que Java alloue pour échanger avec le natif — c'est par là que voyagent nos tenseurs. Le flag plafonne ces allocations à 512 Mo : il protège d'un emballement des buffers sans gêner notre trafic. Et c'est ici qu'il faut être chirurgicalement honnête, car c'est LA leçon mémoire du projet : ce plafond ne borne que les buffers directs alloués côté Java. Les allocations natives propres d'ONNX Runtime — le modèle int8 de ~570 Mo, les structures internes du moteur — vivent en dehors de ce budget, gérées par la bibliothèque elle-même. Les flags bornent les plafonds ; ils ne bornent pas le natif.

### 7.4 -XX:MaxMetaspaceSize=256m : les classes sous contrôle

Le metaspace a un défaut dangereux : par défaut, il peut grandir sans limite dure, jusqu'à épuiser la machine. Pour un serveur qui charge des milliers de classes au démarrage et ne bouge plus ensuite, c'est une corde au cou sans raison. `-XX:MaxMetaspaceSize=256m` pose le plafond : 256 Mo pour les métadonnées, largement au-dessus de notre usage réel — de l'ordre de quelques dizaines de mégaoctets — mais fermement borné. Si une dépendance chargeait des classes en boucle, le serveur s'arrêterait net au lieu d'avaler la machine.

### 7.5 -XX:+ExitOnOutOfMemoryError : mourir vite plutôt que se figer

Quand la mémoire manque, une JVM a deux attitudes. Sans ce flag, elle peut survivre à l'erreur : elle lève une exception, essaie de continuer — et le résultat, dans un serveur, est souvent le pire des mondes : un processus à moitié mort, qui répond mal, qui se fige, qui laisse croire qu'il va — le coureur qui finit le marathon sur une cheville cassée. Avec `-XX:+ExitOnOutOfMemoryError`, le contrat est clair : la première erreur fatale de mémoire tue le processus, immédiatement et proprement. Il meurt vite, visiblement, et un superviseur peut le relancer : une mort franche vaut mille agonies silencieuses.

### 7.6 -Djava.awt.headless=true : pas d'interface graphique

Le dernier flag est le plus discret. Java embarque des bibliothèques d'interface graphique — AWT — qui, sur certaines machines, cherchent un écran au démarrage. Un serveur n'a pas d'écran, et ne doit pas en vouloir : `-Djava.awt.headless=true` déclare « pas d'affichage ici, merci ». C'est une propriété système — tu te souviens des `-D` du volume 1 — qui écarte toute tentative d'interface graphique. Un flag de bon sens, coût zéro.

### 7.7 La vérité mesurée : les flags bornent les plafonds, pas le natif

Voici la synthèse mesurée. Avec les six flags, le RSS est de ~1,1 Go à froid et monte vers ~1,3 Go sous charge — quand un lot de 64 textes occupe le moteur. La répartition est sans appel : la part dominante est la mémoire native d'ONNX Runtime, devant laquelle le tas de ~200 Mo fait figure de figurant. Les flags ne réduisent donc pas le natif — ils ne le peuvent pas, il appartient à la bibliothèque. Ce qu'ils font, c'est borner tout ce que la JVM contrôle : le tas (1 Go), les buffers directs (512 Mo), le metaspace (256 Mo), le comportement en cas de pénurie (mort franche).

### 7.8 Les mêmes flags dans la commande jpackage

Ils sont gravés dans l'image livrée à l'utilisateur — le packaging jpackage du README les embarque un par un, pour que l'installeur de 217 Mo porte la même politique mémoire que nos mesures :

```
jpackage --type app-image --name jing-embed --app-version 0.2.0 \
  --input target/quarkus-app --main-jar quarkus-run.jar --dest target/dist \
  --win-console \
  --java-options "-Xms256m" --java-options "-Xmx1g" \
  --java-options "-XX:MaxDirectMemorySize=512m" --java-options "-XX:MaxMetaspaceSize=256m" \
  --java-options "-XX:+ExitOnOutOfMemoryError" --java-options "-Djava.awt.headless=true"
```

L'utilisateur qui double-clique sur jing-embed.exe n'a pas à connaître la JVM : les flags y sont déjà, mesurés, justifiés, remplaçables par les siens — la définition d'un bon défaut.

> À retenir : sans consigne, la JVM réserve 25 % de la RAM au tas — 3,8 Go sur notre poste de 16 Go, pour ~200 Mo de besoin réel ; -Xms256m et -Xmx1g posent le plancher et le plafond du tas ; -XX:MaxDirectMemorySize=512m borne les buffers directs d'ORT — les flags bornent les plafonds, pas le natif ; -XX:MaxMetaspaceSize=256m borne les classes, -XX:+ExitOnOutOfMemoryError impose la mort franche, -Djava.awt.headless=true interdit l'écran ; mesuré : RSS ~1,1 Go à froid et ~1,3 Go sous charge, dominé par ORT ; ces mêmes flags sont gravés dans la commande jpackage du README.

Mini-lexique :
- flag JVM : une option passée à la machine virtuelle pour régler son comportement (-X…, -XX:…)
- plancher / plafond : la taille de départ et la taille maximale d'une zone mémoire
- réserver : promettre une taille mémoire sans forcément l'utiliser
- buffer direct : la zone hors tas allouée côté Java pour échanger avec le natif
- métadonnées de classes : les descriptions des classes, rangées dans le metaspace
- propriété système : un réglage nommé, passé avec -D, lu par le programme et la JVM

---

## 8. La boîte à outils de l'ingénieur JVM

**Objectifs :** connaître les outils d'observation du JDK — jps, jcmd, jstat, jmap, jfr et les logs GC ; comprendre la méthode qui a produit nos mesures — le heap par la comptabilité de la JVM, le RSS par le système ; et savoir ce qu'on surveille en production : heap, RSS, pauses GC, 503.

### 8.1 Les six instruments, et la question de chacun

Le JDK embarque une trousse d'observation complète et gratuite. Le réflexe de l'ingénieur : ne pas sortir l'outil au hasard, mais partir de la question.

| Outil | La question qu'il répond |
|---|---|
| jps | quels processus Java tournent, et avec quel numéro (PID) ? |
| jcmd | quelles commandes de diagnostic la JVM accepte-t-elle, et que disent-elles ? |
| jstat | comment évoluent le tas et les collectes, seconde par seconde ? |
| jmap | à quoi ressemble le tas en ce moment — et peut-on le photographier ? |
| jfr | que s'est-il passé, événement par événement, avec un surcoût minimal ? |
| logs GC | quelle a été la vie des collectes — durées, récupérations, fréquences ? |

jps est la porte d'entrée : il donne le PID, indispensable à tout le reste. jcmd est le couteau suisse : `jcmd <pid> GC.heap_info` donne l'état du tas, `jcmd <pid> VM.flags` liste les flags en vigueur, `jcmd <pid> VM.native_memory` détaille la mémoire native — un regard direct sur la carte du chapitre 2. jstat affiche les compteurs du GC en continu — parfait pour voir les pauses sans relancer le serveur. jmap photographie le tas pour analyse différée. jfr — Java Flight Recorder — enregistre des événements fins avec un surcoût de l'ordre du pourcent : l'outil des enquêtes sérieuses. Et les logs GC (`-Xlog:gc`) racontent les collectes au fil de l'eau.

### 8.2 Comment on a mesuré ~200 Mo et ~1,1 Go : la méthode

Nos deux mesures fondatrices — ~200 Mo de tas, ~1,1 Go de RSS — reposent sur une méthode qui vaut plus que n'importe quel outil : interroger chaque monde dans sa propre langue. Pour le tas, on demande à la JVM sa comptabilité — `jcmd <pid> GC.heap_info` ou `jstat -gcutil` — parce qu'elle seule sait ce qu'elle utilise vraiment ; le système, lui, ne voit pas la frontière du tas. Pour le RSS, on demande au système — le Gestionnaire des tâches, ou `(Get-Process java).WorkingSet64 / 1GB` sous PowerShell — parce que lui seul voit tout le processus, natif compris. Et l'écart entre les deux réponses raconte l'histoire : 200 Mo côté tas, 1,1 Go côté système — la différence, c'est le natif d'ORT. Maxime : croiser les deux points de vue, jamais une seule source.

### 8.3 Surveiller en production : quatre cadrans, pas quarante

Un serveur en production n'a pas un ingénieur derrière chaque seconde : il a des cadrans, peu nombreux et bien choisis — les nôtres sont quatre. Le heap : s'il approche du plafond de 1 Go, une pression monte, à comprendre avant la pénurie. Le RSS : s'il dérive au-delà des ~1,1 à ~1,3 Go connus, le natif ou les buffers ont changé de régime — la sonnette la plus fine pour notre profil. Les pauses GC : une pause qui s'allonge, c'est une latence qui s'installe — à relier aux logs GC. Et les 503 : notre signal de surcharge est mesuré — 0 rejet en régime normal grâce au batching dynamique, donc tout 503 en production mérite enquête immédiate. Ces quatre cadrans, plus les endpoints /v1/health et /v1/healthz, forment une surveillance complète sans usine à gaz.

> À retenir : jps donne le PID, jcmd interroge la JVM (tas, flags, mémoire native), jstat suit le GC en continu, jmap photographie le tas, jfr enregistre les événements fins, les logs GC racontent les collectes ; la méthode de nos mesures : le heap par la comptabilité de la JVM, le RSS par le système, et l'écart entre les deux désigne le natif ; en production, quatre cadrans — heap, RSS, pauses GC, 503 ; un 503 chez nous est un signal d'enquête, puisque le régime normal est à 0 rejet.

Mini-lexique :
- PID : le numéro du processus, clé d'accès à tous les outils de diagnostic
- comptabilité de la JVM : les chiffres que la JVM tient elle-même sur sa propre mémoire
- photographie du tas (heap dump) : une image complète du tas à un instant, pour analyse différée
- surcoût : la part de ressources que l'outil de mesure consomme lui-même
- cadran : un indicateur surveillé en continu en production
- endpoint de santé : le guichet /v1/health qui répond « je vais bien »

---

## 9. Exercices progressifs

**Objectifs :** vérifier la compréhension sur papier ; manipuler le vrai projet — lancement sans flags, mesure de la réservation, RSS, logs GC ; et mener une expérience contrôlée — baisser -Xmx à 128m, observer la mort franche, restaurer. Chaque exercice a son critère de réussite.

### 9.1 Niveau 1 — sur papier : ranger les objets dans la bonne zone

Pour chaque élément ci-dessous, écris dans quelle zone de la carte du chapitre 2 il vit — tas, pile, metaspace, buffer direct, ou natif — et justifie en une ligne.

1. La chaîne de caractères du texte reçu dans une requête /v1/embeddings.
2. La variable locale qui compte la boucle des tokens.
3. La définition de la classe EmbeddingsResource.
4. Le buffer qui transporte les tenseurs d'entrée vers ONNX Runtime.
5. Les poids int8 du modèle bge-m3, chargés par ONNX Runtime.
6. La pile du thread qui traite la requête.
7. Le code machine produit par le JIT pour une méthode chaude.

Réponses : 1. tas — objet Java ordinaire ; 2. pile — variable locale en cours ; 3. metaspace — les classes vivent hors du tas ; 4. buffer direct — la zone d'échange avec le natif ; 5. natif — allocation propre d'ORT, hors de tout flag JVM ; 6. natif — les piles vivent hors du tas ; 7. natif — le code compilé se range hors du tas. Critère de réussite : sept réponses justes sur sept, chacune avec une justification qui nomme le responsable de la zone (GC, JVM ou bibliothèque native).

### 9.2 Niveau 2 — sur le vrai projet : mesurer la différence, avec et sans flags

Refais toi-même la mesure qui a fondé nos flags. Prépare deux fenêtres PowerShell dans le dossier du projet, et lance le serveur sans flags :

```
java -jar target\quarkus-app\quarkus-run.jar
```

Pendant qu'il tourne, trouve son PID avec `jps`, puis interroge le tas : `jcmd <pid> GC.heap_info`. Note la taille maximale — sur une machine de 16 Go, attends-toi à 3,8 Go de tas autorisé : les fameux 25 % de la RAM. Vérifie aussi les flags en vigueur avec `jcmd <pid> VM.flags`. Mesure ensuite le RSS : `(Get-Process java).WorkingSet64 / 1GB` — de l'ordre de 1,1 Go, preuve que le plafond du tas ne crée pas la mémoire native. Arrête le serveur (Ctrl+C), relance-le avec les six flags mesurés :

```
java -Xms256m -Xmx1g -XX:MaxDirectMemorySize=512m -XX:MaxMetaspaceSize=256m -XX:+ExitOnOutOfMemoryError -Djava.awt.headless=true -jar target\quarkus-app\quarkus-run.jar
```

Recommence les trois mesures : `jcmd <pid> GC.heap_info` doit montrer un plafond de 1 Go, et le RSS reste de l'ordre de 1,1 Go. Pour voir le GC vivre, relance encore avec `-Xlog:gc*:file=gc.log`, envoie quelques requêtes avec curl, arrête le serveur, et ouvre gc.log : tu dois y reconnaître des lignes Pause Young avec leurs trois nombres et leur durée. Critère de réussite : 3,8 Go de tas autorisé sans flags contre 1 Go avec, un RSS de l'ordre de 1,1 Go dans les deux cas — l'écart est ta preuve que les flags bornent la JVM, pas le natif — et tu lis chaque champ d'une ligne de gc.log. Piège vécu : un chemin passé en propriété -D sous PowerShell peut être avalé par l'interpréteur — utilise `java --%` devant les options si un -D te joue des tours.

### 9.3 Niveau 3 — l'expérience : -Xmx128m et la mort franche

L'expérience qui fait ressentir le chapitre 7. Relance le serveur avec un plafond de tas volontairement insuffisant — 128 Mo, sous le besoin réel de ~200 Mo — et le flag de mort franche :

```
java -Xms128m -Xmx128m -XX:+ExitOnOutOfMemoryError -Djava.awt.headless=true -jar target\quarkus-app\quarkus-run.jar
```

Observe : le plus probable est que le serveur meure au démarrage ou à la première grosse requête, avec une erreur OutOfMemoryError dans la console — et surtout, le processus s'arrête net au lieu de se figer à moitié vivant : c'est -XX:+ExitOnOutOfMemoryError qui travaille. Comportement voulu : un plafond sous le besoin réel doit faire mal, et vite. Puis restaure : relance avec les six flags du niveau 2, vérifie que /v1/healthz répond, refais un smoke — « la baleine explore les profondeurs » contre « the whale explores the deep ocean » doit rester proche de 0,81, contre « j'achète du pain » proche de 0,41 — et confirme avec `node scripts/bench.js` que le 0 rejet est revenu. Critère de réussite : mort franche observée (processus terminé, erreur visible), flags restaurés, smoke et bench revenus aux références — 0,81 contre 0,41, 0 rejet. Bonus d'expert : refais l'expérience sans -XX:+ExitOnOutOfMemoryError, note la différence, et explique en deux phrases pourquoi la mort franche est l'amie d'un serveur surveillé.

> À retenir : le niveau 1 vérifie la carte mémoire — sept objets, sept zones ; le niveau 2 refait la mesure fondatrice — 3,8 Go de tas autorisé sans flags contre 1 Go avec, pour un RSS de ~1,1 Go inchangé, et des logs GC lus champ par champ ; le niveau 3 provoque la mort franche avec -Xmx128m, puis restaure et revérifie le smoke et le 0 rejet ; chaque niveau a un critère chiffré et observable, sinon ce n'est pas un exercice, c'est une lecture.

Mini-lexique :
- PID : le numéro du processus Java, obtenu avec jps, utilisé par jcmd
- tas autorisé : la taille maximale du tas en vigueur — 3,8 Go sans flags, 1 Go avec
- mort franche : l'arrêt immédiat du processus sur erreur fatale de mémoire, au lieu de l'agonie silencieuse
- smoke : la vérification rapide que le serveur répond et que le modèle comprend encore le sens

---

## 10. Pistes bibliographiques

**Objectifs :** repartir avec sept références réelles et vérifiables, sans URL, chacune avec son apport — pour approfondir GC, JIT, threads et méthode sans t'égarer sur le web.

1. The Garbage-First Garbage Collector, Detlefs, Flood, Heller et Printezis, 2004, ISMM. Apport : le papier fondateur de G1 — régions, « déchets d'abord », obsession de la prédictibilité.

2. ZGC: A Scalable Low-Latency Garbage Collector (JEP 333) et le talk Oracle Code One 2018 de Per Liden. Apport : la référence sur ZGC — pointeurs colorés, barrières de lecture, et l'objectif de pauses de l'ordre de la milliseconde du chapitre 4.

3. Optimizing Java, Evans, Gough et Newland, O'Reilly, 2018. Apport : la méthode pratique de l'ajustement JVM — lire les logs GC, raisonner sur les pauses, choisir un collecteur.

4. Java Performance, Hunt et Johns, 2e édition, Addison-Wesley. Apport : l'art de mesurer avant d'optimiser — profilage, JIT, warmup — la discipline qui sous-tend nos six flags.

5. The Well-Grounded Java Developer, Evans et Verburg, 2e édition, Manning, 2022. Apport : le tour d'horizon du Java moderne — JDK 21, Loom et les virtual threads, racontés par des praticiens.

6. Effective Java, Bloch, 3e édition, Addison-Wesley, 2018. Apport : les règles du Java bien écrit — gestion des ressources, durée de vie des objets — qui nourrissent un tas sain avant même de parler de flags.

7. Java Concurrency in Practice, Goetz et al., Addison-Wesley, 2006. Apport : les fondations de la concurrence Java — threads, piles, partage d'état — l'étage sous les virtual threads.

Hors de cette liste — blogs de tuning GC, benchmarks de collecteurs tiers, chiffres de latence non sourcés — tout est à vérifier avant d'être cité : au niveau expert, une référence introuvable se paie toujours. Toutes se trouvent par leur titre et leurs auteurs, sans URL : chercher est une partie du travail de l'expert.

> À retenir : Detlefs 2004 fonde G1 ; la JEP 333 et le talk de Liden fondent ZGC ; Evans et Hunt & Johns couvrent la méthode — mesurer, lire les logs, ajuster ; Evans & Verburg couvrent le Java moderne et Loom ; Bloch et Goetz couvrent les fondations du code et de la concurrence ; hors liste blanche, chaque référence se marque « à vérifier ».

Mini-lexique :
- papier fondateur : l'article qui a introduit une technique devenue standard
- JEP : JDK Enhancement Proposal — le document officiel qui propose une évolution du JDK
- référence vérifiable : un ouvrage ou un papier réel, que tu peux trouver et lire toi-même

---
