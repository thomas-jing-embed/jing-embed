# Partie I — Les fondations : ordinateurs, Internet et programmes

Bienvenue, poto. Te voilà au tout début d'une aventure : comprendre, de zéro, comment marche le monde des ordinateurs. Récemment encore, tu ne savais peut-être pas ce qu'était un « serveur » ; aujourd'hui, tu as co-créé avec ton assistant un vrai programme — Jing-Embed, 鲸维 — qui tourne sur ta propre machine et répond à des questions sur des textes. Tu as vu défiler des mots étranges : port 8848, API, JSON, Java, Quarkus, git, licence... et tu as décidé, bravo, de ne pas te contenter de « ça marche ». Tu veux comprendre pourquoi.

Cette première partie pose les fondations, sans rien supposer : chaque mot technique sera expliqué la première fois qu'on le croisera. À la fin, tu sauras ce qu'est un ordinateur, un programme et un fichier ; comment deux programmes se parlent, même quand ils habitent la même machine ; ce que signifie exactement l'adresse http://127.0.0.1:8848 de ton serveur ; lire une commande et une réponse JSON sans paniquer ; piloter ta machine au clavier ; et comprendre pourquoi tes décisions techniques — Java, Quarkus, le fichier de 217 Mo, la licence — tiennent debout.

Chaque chapitre s'ouvre sur ses objectifs et se referme sur un résumé (« À retenir ») puis un mini-lexique. Notre fil rouge : Jing-Embed, ton propre serveur, qui écoute sur ta machine — la même mécanique que le grand Internet, en plus petit et en plus proche. C'est parti.

---

## Chapitre 1 — L'ordinateur, le programme et le fichier (et les dossiers)

Objectifs : découvrir les grandes pièces d'un ordinateur et le rôle de chacune, comprendre ce qu'est un programme et ce qui le distingue des données, savoir ce qu'est un fichier et à quoi servent les extensions, et te repérer dans les dossiers sans froncer les sourcils.

### Un ordinateur, ce n'est pas de la magie : c'est une cuisine

Oublie deux minutes l'idée d'une « machine intelligente ». Un ordinateur est plus proche d'une cuisine équipée que d'un cerveau. Imagine : un cuisinier, un grand plan de travail, un garde-manger avec des étagères, et des portes vers l'extérieur.

Le cuisinier, c'est le processeur — on dit aussi CPU. C'est la pièce qui exécute les instructions des programmes, une par une, à une vitesse ahurissante. Mais il ne fait que des choses simples : additionner, comparer, copier, sauter d'une instruction à une autre. Toute la « magie » d'un ordinateur, c'est l'accumulation d'un nombre colossal de petites opérations simples, enchaînées très vite. Le cuisinier ne sait pas faire un gâteau : il sait battre, mélanger, enfourner. C'est la recette qui transforme ces gestes simples en dessert.

Le plan de travail, c'est la mémoire vive — on dit RAM. Le cuisinier y pose les ingrédients du plat en cours. Elle est rapide, mais elle s'efface dès qu'on coupe le courant : comme un plan de travail qu'on débarrasse à la fermeture. Le garde-manger, c'est le disque (disque dur ou SSD) : plus lent, mais il garde tout, même machine éteinte. Tout ce que tu « enregistres » finit sur le disque ; tout ce que la machine est en train de manipuler vit, au moins un moment, dans la mémoire vive.

Retiens l'image, elle va nous servir tout au long du guide : le disque range, la RAM travaille, le processeur exécute.

### Le programme : une recette que la machine exécute

Un programme — on dit aussi logiciel ou application — est une suite d'instructions, écrite à l'avance, que la machine sait exécuter. Word, ton navigateur, ton jeu préféré : autant de programmes. Et Jing-Embed, notre serveur, est un programme : une suite d'instructions qui dit « écoute sur la porte 8848, et quand on te demande quelque chose, répond comme ceci » — mais n'allons pas trop vite, les portes, c'est pour le chapitre 3.

Deux idées à graver. Premièrement : un programme est inerte tant qu'on ne le lance pas. La recette ne nourrit personne tant que le cuisinier ne l'exécute pas. Quand tu « ouvres » Word, l'ordinateur charge le programme du disque vers la mémoire vive, et le processeur se met à exécuter ses instructions, une par une.

Deuxièmement : la machine exécute les instructions à la lettre, sans intuition. Si la recette dit « coupe trois carottes » alors que la soupe demandait des poireaux, le cuisinier coupera trois carottes. C'est pour ça qu'écrire un programme est un exercice de précision : la machine ne devine jamais ce que tu voulais dire, elle fait ce que tu as écrit.

Et voici la distinction la plus utile de tout ce guide : le programme dit comment faire, les données disent sur quoi. Word est un programme ; la lettre que tu écris est une donnée. Ton lecteur de musique est un programme ; tes chansons sont des données. Jing-Embed est un programme ; les textes qu'on lui confie sont des données. Tu retrouveras cette distinction partout : programmes et données sont deux mondes qui se nourrissent l'un l'autre.

### Le fichier : une boîte avec une étiquette

Sur le disque, tout est rangé sous forme de fichiers. Un fichier, c'est un paquet d'informations qui porte un nom. Une photo de vacances, une chanson, une lettre, un programme : autant de fichiers. Un fichier a deux parties : son contenu (ce qu'il y a dedans) et son nom (l'étiquette sur la boîte).

La plupart des noms portent une extension : la petite fin après le point — lettre.txt, photo.jpg, chanson.mp3. L'extension est une indication de la nature probable du contenu. C'est elle qui permet à Windows de décider quel programme ouvrir quand tu double-cliques : un .txt s'ouvre dans un éditeur de texte, un .jpg dans une visionneuse d'images. Mais l'extension n'est qu'une étiquette : renommer photo.jpg en photo.txt ne transforme pas l'image en texte. C'est comme écrire « pâtes » sur une boîte qui contient du riz : l'étiquette ment, le riz reste du riz.

On mesure la taille d'un fichier en octets. Un octet est la brique de base de l'information : à peu près ce qu'il faut pour coder un caractère — une lettre, un chiffre, un signe. Mais un octet, c'est minuscule, alors on utilise des multiples : le kilooctet (Ko, environ mille octets), le mégaoctet (Mo, environ un million), le gigaoctet (Go, environ un milliard). En vrai, l'informatique compte par paquets de 1024 plutôt que de 1000 — le chapitre 7 dira pourquoi ; retiens les ordres de grandeur. Un petit texte, c'est quelques Ko. Une photo de téléphone, quelques Mo. Un film, quelques Go. Et notre installeur Jing-Embed ? 217 Mo : un peu plus lourd qu'un album de musique de bonne qualité, infiniment plus léger qu'un film. Tu comprendras au chapitre 7 ce qui lui donne ce poids — et pourquoi c'est une bonne nouvelle.

Notre projet, comme tout projet logiciel, est un sac de fichiers : des fichiers de code source (le texte des instructions, chapitre 6), des fichiers de documentation — oui, celui que tu lis en est un —, des fichiers de configuration, des images. Des centaines de boîtes, et donc forcément des étagères pour les ranger.

### Les dossiers : des boîtes dans des boîtes

Un dossier — on dit aussi répertoire — est un conteneur qui range des fichiers et d'autres dossiers. Et un dossier peut en contenir un autre, qui en contient un autre... L'ensemble forme une arborescence : un arbre à l'envers, dont le tronc est en haut. Ta maison est le dossier racine, les pièces sont des sous-dossiers, les placards des sous-sous-dossiers, et les boîtes à chaussures contiennent les fichiers.

Pour retrouver un fichier, on décrit le trajet à parcourir depuis la racine : c'est le chemin d'accès, ou simplement le chemin. Sur Windows, on sépare les niveaux par des barres obliques inversées — le caractère `\`. Regarde ce chemin, il ne t'est pas inconnu :

`C:\Users\thoma\Projets\DeepSeekHarness\AppliDeFolie\docs\guide\partie-01-fondations.md`

C'est exactement l'adresse du fichier que tu es en train de lire. Lis-le de gauche à droite : `C:\` est le disque, la racine ; puis le dossier Users, puis thoma, puis Projets, puis DeepSeekHarness, puis AppliDeFolie — le dossier racine de notre projet — puis docs, puis guide, et enfin le fichier lui-même. Chaque barre `\` est un pas de plus dans l'armoire.

Deux détails pratiques. Le dossier de notre projet s'appelle AppliDeFolie : le nom de code des débuts ; le nom public est arrivé ensuite — Jing-Embed. Et d'autres systèmes que Windows (macOS, Linux) utilisent la barre oblique `/` au lieu de `\` : la logique est la même, seule la barre change — le chapitre 6 montrera que cette différence est l'une des raisons d'être de Java.

Rassure-toi : personne ne naît en sachant lire un chemin, et ça se muscle vite. Dès le chapitre 5, tu navigueras dans ces dossiers au clavier comme dans ta propre maison.

À retenir :

- Un ordinateur exécute des programmes : le disque range, la mémoire vive travaille, le processeur exécute — et rien ne « devine ».
- Un programme dit comment faire ; les données disent sur quoi. Jing-Embed est un programme, les textes qu'on lui confie sont des données.
- Tout ce qui est rangé sur le disque l'est en fichiers, organisés en dossiers imbriqués.
- L'extension d'un fichier est une étiquette, pas une vérité : elle oriente, elle ne transforme pas.
- Un chemin décrit le trajet jusqu'à un fichier ; sur Windows, les niveaux sont séparés par des `\`.

Mini-lexique :

- processeur (CPU) : la pièce qui exécute les instructions des programmes, une par une, très vite
- mémoire vive (RAM) : l'espace de travail temporaire, effacé à l'extinction
- disque : le stockage permanent, qui garde les fichiers même machine éteinte
- programme : une suite d'instructions qu'une machine sait exécuter (logiciel, application)
- fichier : un paquet d'informations rangé sur le disque, portant un nom
- dossier : un conteneur qui range des fichiers et d'autres dossiers (répertoire)
- extension : la fin d'un nom de fichier (.txt, .jpg) qui indique sa nature probable
- chemin : la suite des dossiers à traverser pour atteindre un fichier

---

## Chapitre 2 — Internet : clients, serveurs, requêtes et réponses

Objectifs : comprendre ce qu'est un réseau et ce qu'Internet a de particulier, saisir les deux rôles d'un échange (client et serveur), savoir ce que contiennent une requête et une réponse, et comprendre pourquoi notre petit serveur Jing-Embed, même seul sur ta machine, parle exactement la même langue que le grand Internet.

### Un réseau, c'est des machines qui se parlent

Un réseau, c'est un groupe de machines reliées entre elles pour échanger des informations. L'idée est la même que pour un quartier : des maisons, des routes, et un accord sur la façon de se rendre visite. Chez toi, il y a déjà un petit réseau : la box relie ton ordinateur, ton téléphone, peut-être la télévision. C'est un réseau local.

Internet, c'est l'idée poussée à l'échelle de la planète : un réseau de réseaux. Ta box se branche au réseau de ton fournisseur d'accès, qui se branche à d'autres réseaux, et ainsi de suite, jusqu'à relier des milliards de machines entre elles — ordinateurs, téléphones, serveurs. Le chiffre exact des échanges quotidiens est vertigineux et difficile à citer précisément (à vérifier) ; retiens l'image : un maillage mondial où chaque machine peut, en principe, joindre n'importe quelle autre.

Mais relier des machines ne suffit pas : encore faut-il qu'elles se comprennent — des règles communes, l'idée de protocole, sur laquelle on revient tout à l'heure.

### Clients et serveurs : les deux rôles d'un dialogue

Quand deux programmes se parlent, ils ne jouent presque jamais le même rôle. L'un demande, l'autre répond. Imagine un restaurant. Toi, tu es le client : tu consultes le menu, tu passes commande. La cuisine, elle, est le serveur : elle attend les commandes, les prépare, les sert. Remarque au passage : en français, le serveur de restaurant et le serveur informatique portent le même mot — et ce n'est pas un hasard, c'est exactement la même logique.

En informatique donc : le client est le programme qui envoie une demande. Ton navigateur est un client : quand tu ouvres un site, il demande des pages, et un serveur, quelque part dans le monde, les lui envoie. Le serveur est le programme qui attend qu'on lui demande quelque chose et qui répond. Un vrai serveur ne « dort » jamais : il est lancé en permanence, à l'écoute, comme un standard téléphonique de nuit.

Petit piège de vocabulaire : on appelle parfois « serveur » la machine entière qui héberge des programmes serveurs. Abus de langage commode ; dans ce guide, « serveur » désigne le programme qui répond.

Et devine quoi : Jing-Embed est un serveur. Quand tu le lances, il s'installe dans sa cuisine, allume la lumière, et attend. Il ne fait rien de lui-même : il répond quand un client l'appelle. Ce client peut être ton navigateur, un outil en ligne de commande (tu le rencontreras au chapitre 4 : curl), ou un autre programme.

### Deux programmes qui habitent la même machine

Dernière subtilité, et elle est délicieuse : client et serveur peuvent très bien vivre sur la même machine. Quand Jing-Embed tourne sur ton ordinateur et que ton navigateur — sur ce même ordinateur — lui pose une question, tu as un client et un serveur qui partagent le même toit. C'est parfaitement normal, et c'est même notre quotidien de développement : pas besoin du grand Internet pour s'entraîner, la mécanique complète tient dans une seule machine. Nous verrons au chapitre 3 comment la machine fait pour se parler à elle-même sans se perdre.

### La requête et la réponse : un échange en deux temps

Chaque conversation entre client et serveur suit le même schéma, en deux temps : le client envoie une requête — sa demande —, le serveur renvoie une réponse. C'est tout. Des milliards de fois par jour, sur tout Internet, il ne se passe rien d'autre : des requêtes, des réponses.

Une requête digne de ce nom contient au moins trois choses : qui je suis (pour que la réponse revienne au bon endroit), ce que je veux (l'action demandée), et souvent des précisions (des données, des réglages). La réponse, elle, contient toujours deux choses : un état — est-ce que ça a marché ? — et, si tout va bien, le contenu demandé. Le contenu peut être une page web, une image, ou, dans notre cas, des informations sur des textes.

Exemple maison : tu demandes à Jing-Embed « tu es là ? ». Sa réponse commence par « oui, tout va bien » — l'état — puis te donne les détails demandés. C'est le rôle du point de contrôle de santé que nous avons bâti (chapitre 3) : vérifier, sans rien casser, que le serveur respire.

### Le protocole : les règles du jeu

Pour que l'échange marche, client et serveur doivent respecter les mêmes conventions : qui parle en premier, sous quelle forme, comment dire « j'ai fini ». Cet ensemble de règles s'appelle un protocole. Retour au restaurant : « le client lève la main, le serveur s'approche, le client commande, le serveur confirme » — c'est un protocole de restaurant. Si tu commandes en criant depuis la rue, le protocole est rompu, et le repas n'arrive pas.

Sur Internet, plusieurs protocoles travaillent en couches, chacun à son étage. Le plus célèbre pour les échanges du web s'appelle HTTP, et c'est lui que parle notre Jing-Embed. Nous le décortiquons au chapitre 3. Retiens pour l'instant l'idée maîtresse : Internet fonctionne parce que tout le monde joue selon les mêmes règles — pas parce que les machines sont intelligentes. Une machine qui parle HTTP peut échanger avec n'importe quelle autre machine qui parle HTTP, qu'elle soit dans la pièce d'à côté ou à l'autre bout du monde.

C'est la morale du chapitre, et la raison de l'étudier si tôt : ton petit serveur local et le plus grand site du monde parlent la même langue. Comprendre l'échange entre ton navigateur et Jing-Embed, c'est comprendre en miniature ce que fait Internet à chaque seconde. Le trajet change, le dialogue est identique — comme appeler ton voisin de palier ou l'autre bout du monde : même téléphone, même conversation.

À retenir :

- Un réseau relie des machines ; Internet est le réseau des réseaux, à l'échelle du monde.
- Dans tout dialogue : un client demande, un serveur attend et répond. Jing-Embed est un serveur.
- Un échange complet, c'est une requête suivie d'une réponse ; la réponse indique toujours si ça a marché.
- Client et serveur peuvent partager la même machine : c'est notre quotidien avec Jing-Embed.
- Les protocoles sont les règles communes qui rendent tout échange possible ; HTTP est celui du web.

Mini-lexique :

- réseau : un ensemble de machines reliées pour échanger des informations
- Internet : le réseau mondial, maillage de réseaux interconnectés
- client : le programme qui envoie une demande
- serveur : le programme qui attend les demandes et y répond
- requête : le message de demande envoyé par le client
- réponse : le message renvoyé par le serveur, avec un état et du contenu
- protocole : l'ensemble des règles qui permettent à deux machines de se comprendre
- état : la partie d'une réponse qui dit si la demande a réussi

---

## Chapitre 3 — URL, HTTP et ports

Objectifs : décomposer l'adresse http://127.0.0.1:8848/v1/healthz morceau par morceau, comprendre ce qu'est une adresse IP et ce que 127.0.0.1 a de spécial, saisir ce que sont les ports et pourquoi un serveur en choisit un, et découvrir les bases du protocole HTTP : méthodes, codes de statut, en-têtes.

### Une adresse pour chaque machine : l'adresse IP

Pour livrer un colis, il faut une adresse ; pour joindre une machine aussi : c'est l'adresse IP. Dans sa version la plus répandue (la version 4), elle ressemble à quatre nombres séparés par des points, chacun entre 0 et 255 — par exemple 192.168.1.12. C'est le numéro qui identifie une machine sur un réseau. L'image est simplifiée — les détails du routage mondial rempliraient un guide à eux seuls — mais elle suffit pour tout ce qui suit.

Le problème, c'est que retenir des suites de nombres, c'est pénible pour un humain. Alors on a inventé les noms de domaine : des étiquettes lisibles, comme exemple.com. Un service d'annuaire mondial — qu'on appelle DNS — fait la traduction entre le nom et l'adresse IP, un peu comme l'annuaire qui relie le nom d'un restaurant à ses coordonnées GPS. Tu tapes un nom, la machine consulte l'annuaire, et le colis part vers la bonne adresse.

### 127.0.0.1 : l'adresse de ta propre machine

Parmi toutes les adresses possibles, il en est une très spéciale : 127.0.0.1. Elle désigne toujours la machine sur laquelle on se trouve, quelle qu'elle soit. Sur ton ordinateur, 127.0.0.1, c'est ton ordinateur. Sur un serveur de Shanghai, 127.0.0.1, c'est ce serveur de Shanghai. C'est le mot « moi » : chacun le prononce, et il désigne celui qui parle. On lui donne aussi le surnom localhost — littéralement, « l'hôte local ». Quand une machine parle à 127.0.0.1, elle se parle à elle-même, sans sortir de chez elle : la boucle reste interne, les techniciens parlent de bouclage.

Pourquoi c'est génial pour nous ? Parce que Jing-Embed, quand il tourne sur ta machine, est joignable à l'adresse http://127.0.0.1:8848. Ton navigateur, à cette adresse, ne part pas sur Internet : la demande reste dans la maison, de ton navigateur jusqu'à ton serveur, sans passer par aucun réseau extérieur. C'est le cœur de notre projet : un outil local et privé. La conversation se déroule entièrement sur ta machine — et c'est précisément pour ça qu'on peut la promettre « sans quota, sans connexion, sans espionnage » : le trafic ne part jamais.

### L'URL : l'adresse complète d'une ressource

Une URL, c'est l'adresse complète d'une ressource — une page, une image, un service. « Ressource » est le mot élégant pour dire « tout ce qui peut être demandé ». Regardons une URL de notre projet, celle du point de contrôle de santé :

`http://127.0.0.1:8848/v1/healthz`

Quatre morceaux, comme une adresse postale complète :

- `http://` — le protocole : la langue de la conversation. On y revient dans un instant.
- `127.0.0.1` — la machine visée. Ici : la nôtre.
- `:8848` — le port : la porte précise de la machine. Le morceau d'après.
- `/v1/healthz` — le chemin : ce qu'on demande précisément, une fois arrivé.

Avec l'analogie postale : « lettre recommandée » (protocole), « 12 rue des Lilas » (machine), « appartement 3B » (port), « à l'attention du service santé » (chemin). Chaque morceau joue son rôle, et aucun n'est facultatif pour arriver au bon endroit.

Petite note : quand tu tapes l'adresse d'un site dans ton navigateur, tu ne précises jamais de port. C'est que le navigateur en utilise un par défaut selon le protocole : 80 pour http, 443 pour https — des conventions que tout le monde respecte.

### Les ports : les portes d'un même immeuble

Une machine a une seule adresse IP, mais elle peut héberger des dizaines de programmes serveurs en même temps. Comment les distinguer ? Grâce aux ports : des portes numérotées, de 0 à 65535. Chaque programme serveur « écoute » sur un port précis — le standard téléphonique du chapitre 2, mais avec un numéro de poste. Et sur une machine donnée, un port ne peut être occupé que par un seul programme à la fois : deux serveurs qui réclament la même porte, c'est comme deux familles dans le même appartement — l'un des deux se fait refuser, et tu vois apparaître une erreur du genre « port déjà utilisé ». Si un jour tu lances deux copies de Jing-Embed sans précaution, c'est exactement ce message que tu rencontreras.

Certains numéros sont des conventions : 80 pour le web, 443 pour le web sécurisé, et d'autres pour d'autres métiers. Le nôtre, 8848, n'a rien de réservé : c'est un numéro que nous avons choisi, comme on choisit un numéro de chambre d'hôtel. L'important n'est pas le numéro, c'est que le client et le serveur soient d'accord. D'ailleurs, 8848 mètres, c'est l'altitude de l'Everest — peut-être un clin d'œil des fondateurs du projet (à vérifier) ; techniquement, c'est juste un port, et tu peux parfaitement en changer si un autre programme te le dispute.

### HTTP : la langue du web — et de notre serveur

HTTP, c'est le protocole des échanges du web : la langue des requêtes et des réponses du chapitre 2. Son nom complet, HyperText Transfer Protocol, est intimidant ; le principe est simple. Chaque requête commence par une méthode, c'est-à-dire un verbe qui dit ce qu'on veut faire. Les deux grandes :

- GET : « donne-moi quelque chose ». Lire, consulter, afficher. Un GET ne doit rien casser : c'est regarder le menu.
- POST : « voici des données, traite-les ». Envoyer un texte à analyser, soumettre un formulaire. C'est passer commande.

Il en existe d'autres (PUT, DELETE...), mais avec GET et POST, tu couvres déjà l'essentiel du quotidien — et la totalité de ce qu'on utilise pour l'instant dans Jing-Embed.

Chaque réponse commence par un code de statut : un petit nombre à trois chiffres qui résume le résultat. 200, c'est « tout va bien, voici ta réponse ». 404, c'est « introuvable » : tu as demandé un chemin qui n'existe pas — tout le monde connaît la page 404 des sites web, c'est elle. 500, c'est « le serveur a un problème interne » : la cuisine est en panne. Les familles se retiennent par le premier chiffre : 2 pour les succès, 4 pour les erreurs du côté de la demande (c'est toi qui t'es trompé de chemin), 5 pour les erreurs du côté du serveur (c'est la cuisine qui a brûlé). Analogie de restaurant, encore : 200 = « voilà votre plat », 404 = « désolé, ce plat n'est pas à la carte », 500 = « oups, la gazinière vient de rendre l'âme ».

Enfin, les requêtes et les réponses transportent des en-têtes : de petites étiquettes qui précisent les choses — le format du contenu, la langue, la date. Nous en verrons un vrai au chapitre 4. Pour l'instant, retiens que les en-têtes sont les étiquettes du colis, pendant que le corps est le colis lui-même.

### Notre adresse en pratique

Voici comment tout s'assemble. Jing-Embed est lancé, il écoute sur le port 8848 de ta machine. Ouvre ton navigateur et tape :

`http://127.0.0.1:8848/v1/healthz`

Ton navigateur envoie un GET — « donne-moi l'état de santé » — à 127.0.0.1, porte 8848, chemin /v1/healthz. Le serveur répond 200 et un petit texte qui confirme qu'il va bien. Tape maintenant :

`http://127.0.0.1:8848/v1/models`

Nouveau GET, nouveau chemin : le serveur répond la liste de ce qu'il sait faire (sa forme, au chapitre 4). Et le /v1 au début des chemins ? C'est la version 1 de notre interface : on se réserve ainsi la possibilité de faire évoluer le serveur sans casser les programmes qui lui parlent déjà — une précaution typique des bons projets.

Une dernière chose : tu croises parfois https au lieu de http. Le s ajouté veut dire « sécurisé » : la conversation est chiffrée pendant le trajet — indispensable sur Internet. En local, sur 127.0.0.1, la conversation ne quitte jamais ta machine : http suffit pour nos tests. Si un jour nous ouvrons notre serveur à d'autres machines, il faudra du https.

À retenir :

- Chaque machine a une adresse IP ; 127.0.0.1 (alias localhost) désigne toujours « ma propre machine ».
- Une URL s'assemble ainsi : protocole + machine + port + chemin — http://127.0.0.1:8848/v1/healthz.
- Les ports sont des portes numérotées de 0 à 65535 ; un seul programme peut écouter sur un port donné.
- HTTP est la langue du web : GET pour lire, POST pour envoyer, et des codes de statut pour dire si ça a marché (200, 404, 500...).
- Avec Jing-Embed, tout l'échange reste sur ta machine : local, privé, et pourtant exactement la même mécanique que le grand web.

Mini-lexique :

- adresse IP : le numéro qui identifie une machine sur un réseau
- localhost : le surnom de 127.0.0.1, l'adresse « moi-même »
- URL : l'adresse complète d'une ressource (protocole + machine + port + chemin)
- port : une porte numérotée de la machine, sur laquelle un programme serveur écoute
- méthode HTTP : le verbe d'une requête — GET pour lire, POST pour envoyer
- code de statut : le petit numéro (200, 404, 500...) qui résume le résultat d'une réponse
- en-tête : une étiquette transportée avec une requête ou une réponse (format, langue...)
- chemin : la partie d'une URL qui dit quelle ressource précise on demande

---

## Chapitre 4 — Les API et le JSON

Objectifs : comprendre ce qu'est une API et pourquoi c'est le guichet de tout programme moderne, lire du JSON sans paniquer, décortiquer ligne par ligne une vraie commande envoyée à Jing-Embed, et décortiquer la réponse champ après champ.

### L'API : un guichet pour parler à un programme

Prends un restaurant : tu n'entres pas dans la cuisine, tu commandes à partir de la carte — et la carte te dit ce qui est possible, sous quelle forme. La cuisine, elle, ne s'occupe pas de savoir qui tu es : elle reçoit la commande et rend le plat. La carte, c'est l'API.

API vient de l'anglais Application Programming Interface — « interface de programmation d'application ». Derrière ce nom de juron, une idée simple : c'est la façade officielle par laquelle on dialogue avec un programme, la liste de ce qu'il accepte de faire et la façon de le demander. Une API bien faite, c'est un menu clair ; le programme, c'est la cuisine.

Notre Jing-Embed expose une API web : on l'interroge en HTTP (chapitre 3), et on reçoit des réponses. Ses guichets actuels :

- /v1/healthz — le point de contrôle : « tu es là ? » — « oui, tout va bien ».
- /v1/models — la carte des modèles : « qu'est-ce que tu sais faire ? ».
- /v1/embeddings — le guichet principal : « voici un texte, décris-le moi ». Ce qu'il répond exactement, et à quoi ça sert, ce sera l'objet des prochaines parties ; aujourd'hui, on regarde la mécanique.

Un détail qui compte : notre API reprend le vocabulaire d'un format devenu une référence du métier — mêmes noms de champs, même forme — pour que les outils existants se branchent sur nous sans adaptation. C'est adopter les mêmes formulaires administratifs que tout le monde : chacun sait déjà les remplir.

Pourquoi cette histoire de guichet change tout ? Parce qu'elle sépare le « quoi » du « comment ». N'importe quel programme — navigateur, script, application mobile, autre serveur — peut devenir client de Jing-Embed, du moment qu'il parle HTTP et JSON. C'est la même idée que la prise électrique : elle ne sait pas si tu branches une lampe ou un grille-pain ; elle offre un contrat simple, et chacun s'y conforme.

### Le JSON : la langue des données structurées

Pour transporter des données dans une requête ou une réponse, il faut un format : une façon d'écrire les informations pour qu'elles soient à la fois lisibles par un humain et compréhensibles par une machine. Le format devenu universel s'appelle JSON. Son nom vient de JavaScript Object Notation — « notation d'objets JavaScript » — mais ne te laisse pas tromper : ce n'est pas un langage de programmation, c'est un format de texte, un simple moyen d'écrire des données.

Ses règles tiennent en quatre lignes :

- les accolades { } délimitent un objet : un ensemble d'informations regroupées ;
- chaque information s'écrit « étiquette » : valeur — l'étiquette entre guillemets, puis deux-points, puis la valeur ;
- les paires sont séparées par des virgules ;
- les valeurs peuvent être un texte entre guillemets, un nombre, vrai ou faux (true / false), rien (null), une liste entre crochets [ ], ou un objet imbriqué.

Les espaces et retours à la ligne sont facultatifs : pure lisibilité humaine. Un exemple minuscule, rien à voir avec notre projet :

```json
{
  "nom": "Jing-Embed",
  "port": 8848,
  "actif": true,
  "langues": ["français", "chinois", "anglais"]
}
```

Lisons-le : un objet (accolades) avec quatre paires étiquette-valeur — nom est un texte, port un nombre, actif un « vrai », langues une liste de trois textes. C'est tout : si tu sais lire ça, tu sais lire la grande majorité du JSON que tu croiseras. Pense à une fiche cartonnée avec des cases étiquetées — nom, prénom, date de naissance — sauf qu'ici les cases peuvent contenir des listes et d'autres fiches.

### La commande : demander à notre serveur, ligne par ligne

Pour envoyer une requête HTTP, ton navigateur n'est pas toujours le plus pratique : quand on veut voir précisément ce qui se passe, on utilise un client en ligne de commande. Le plus répandu s'appelle curl, et il est fourni avec les versions récentes de Windows. (Le terminal et la ligne de commande, c'est le chapitre 5 : ici, concentrons-nous sur la requête elle-même.)

Voici la commande qui demande à Jing-Embed de décrire le texte « DeepSeek 鲸 » :

```powershell
curl -s http://127.0.0.1:8848/v1/embeddings -H "Content-Type: application/json" -d '{"input": "DeepSeek 鲸"}'
```

Décortiquons-la mot à mot, poto.

- curl : le nom du programme que l'on lance. C'est lui, le client HTTP.
- -s : une option, c'est-à-dire un réglage. Ici, s pour « silencieux » : pas de barre de progression, juste la réponse, toute nue.
- http://127.0.0.1:8848/v1/embeddings : l'adresse complète — protocole http, machine 127.0.0.1, port 8848, chemin /v1/embeddings. C'est le guichet « décris-moi un texte ».
- -H "Content-Type: application/json" : -H annonce « voici un en-tête ». Celui-ci déclare : « le contenu que je t'envoie est du JSON ». Souviens-toi des étiquettes de colis du chapitre 3 : c'en est une.
- -d '{"input": "DeepSeek 鲸"}' : -d annonce « voici les données ». Ce qui suit, c'est le corps de la requête : un objet JSON avec une étiquette input — « entrée » — dont la valeur est le texte à décrire. Les apostrophes qui entourent le JSON sont là pour que le terminal transmette le texte tel quel, sans le découper.

Deux remarques. D'abord, le texte envoyé : DeepSeek, le nom de l'écosystème auquel notre projet se rattache, et 鲸 — qui se prononce « jing » et signifie « baleine » en chinois, le symbole de notre projet. Ensuite, une subtilité technique : quand curl transporte des données avec -d, il utilise automatiquement la méthode POST — cohérent, puisque « voici des données, traite-les » est un POST (chapitre 3). Pour un simple GET, pas besoin de données : `curl -s http://127.0.0.1:8848/v1/models` suffit.

### La réponse, ligne par ligne

Le serveur répond. D'abord, un code de statut : 200, tout va bien. Ensuite, un corps en JSON. Voici une réponse typique, simplifiée — les vraies listes de nombres sont bien plus longues ; ceci est une maquette pour lire la structure :

```json
{
  "object": "list",
  "data": [
    {
      "object": "embedding",
      "index": 0,
      "embedding": [ 0.0123, -0.0456, 0.0789 ]
    }
  ],
  "model": "bge-m3",
  "usage": {
    "prompt_tokens": 5,
    "total_tokens": 5
  }
}
```

Lisons champ par champ, avec le réflexe du chapitre : repérer les accolades, lire les étiquettes.

- object : "list" — la nature de l'enveloppe. Ici : une liste. C'est la première étiquette, et elle annonce la couleur de tout le reste.
- data : le contenu utile — littéralement, « les données ». Une liste (crochets), qui contient ici un seul élément : on n'a envoyé qu'un seul texte. Si on en avait envoyé trois, la liste aurait eu trois éléments.
- À l'intérieur de cet élément : object : "embedding" (la nature de l'élément — un mot du vocabulaire de l'API, dont le sens complet viendra avec les prochaines parties) ; index : 0 (la position de l'élément dans la liste — et oui, les informaticiens comptent à partir de zéro : le premier élément porte le numéro 0, tu t'y feras) ; embedding : une liste de nombres. Ces nombres sont la description chiffrée du texte que tu as envoyé. Le comment et le pourquoi de ces nombres, c'est toute l'histoire des prochaines parties. Aujourd'hui, retiens juste qu'ils sont rangés proprement, dans une boîte JSON, prêts à être lus par n'importe quel programme.
- model : "bge-m3" — le nom du modèle qui a produit la réponse : la version du savoir-faire utilisée. Notre serveur en propose au moins un, et /v1/models en donne la liste. Si un jour nous ajoutons d'autres modèles, ce champ permettra de savoir lequel a répondu.
- usage : le livre de comptes de l'opération. prompt_tokens : 5 — le texte envoyé compte cinq morceaux ; total_tokens : 5 — au total, cinq morceaux ont été traités. Un morceau s'appelle un token : un petit bout de texte, parfois un mot entier, parfois une partie de mot. Ces compteurs mesurent la consommation d'un service — crucial chez les fournisseurs qui facturent à l'usage. Chez nous, tout est local et gratuit, mais nous gardons le format standard : c'est le prix d'être compatible avec les outils du métier.

> Lire du JSON, c'est toujours le même réflexe : repérer les accolades, lire les étiquettes, suivre les virgules comme des panneaux. Le reste, c'est de la patience.

### Pourquoi cette mécanique change tout

Remets les pièces ensemble : un client envoie une requête HTTP avec un en-tête qui annonce du JSON et un corps en JSON ; le serveur répond un code de statut et un corps en JSON. C'est tout le contrat, et c'est pour ça qu'il est devenu universel : la prise électrique du monde des programmes.

Et voilà pourquoi ton projet a de l'avenir, poto : puisque son API parle HTTP et JSON, n'importe quel autre programme — script, application, futur site — peut le questionner à ta place. Le jour où tu voudras brancher Jing-Embed à autre chose, pas besoin de casser la cuisine : le guichet est déjà là, et tu sais lire ses tickets.

À retenir :

- Une API est le guichet officiel d'un programme : la liste de ce qu'on peut demander, et comment.
- JSON est un format de texte pour transporter des données : étiquettes, valeurs, accolades, crochets.
- curl est un client HTTP en ligne de commande : -s règle l'affichage, -H pose un en-tête, -d fournit les données.
- Chaque réponse combine un code de statut et un corps JSON : object, data, model et usage pour la nôtre.
- Parce que tout le monde parle HTTP + JSON, n'importe quel programme peut devenir client de Jing-Embed.

Mini-lexique :

- API : la façade officielle par laquelle on dialogue avec un programme
- JSON : un format de texte structuré, lisible par les humains et les machines
- clé (ou étiquette) : le nom d'une information dans un objet JSON
- valeur : le contenu associé à une clé (texte, nombre, liste...)
- liste : une suite de valeurs entre crochets
- en-tête : une étiquette transportée avec une requête ou une réponse HTTP
- corps : le contenu utile d'une requête ou d'une réponse — souvent du JSON
- token : un petit morceau de texte, l'unité de comptage de l'API

---

## Chapitre 5 — Le terminal et la ligne de commande (PowerShell sous Windows)

Objectifs : comprendre pourquoi le terminal vaut le détour même quand on aime les fenêtres, savoir ouvrir PowerShell et lire l'invite, te déplacer (pwd, cd) et lister un dossier (Get-ChildItem), et exécuter un programme avec ses arguments — puis l'arrêter proprement.

### Pourquoi parler à la machine en texte quand on a des icônes ?

Depuis toujours, tu pilotes l'ordinateur à la souris : tu pointes, tu cliques, des fenêtres s'ouvrent. C'est l'interface graphique — rassurante, mais c'est une traductrice : chaque clic est transformé, en coulisses, en commandes données à la machine. Le terminal, lui, c'est parler directement à la machine, sans traductrice.

L'image du restaurant fonctionne encore : l'interface graphique, c'est le menu avec photos ; le terminal, c'est donner ta commande de vive voix au serveur. Avec le menu, tout le monde peut commander. Mais quand tu sais exactement ce que tu veux, la commande verbale est plus directe, plus précise, plus rapide — et tu peux la répéter à volonté, la noter, l'automatiser.

Concrètement, trois raisons de t'y mettre. La précision : une commande dit exactement ce qu'elle veut, sans ambiguïté de menu. L'automatisation : une fois que tu sais écrire une commande, tu peux en enchaîner dix, les enregistrer dans un fichier et les rejouer — c'est le principe des scripts. Et surtout : les serveurs n'ont souvent pas d'écran. Jing-Embed tourne aujourd'hui sur ton Windows ; mais sur une machine distante, ou sur un serveur Linux sans écran, le terminal sera le seul moyen de lui parler. Apprendre la ligne de commande, c'est garder les clés de ton projet.

### Ouvrir PowerShell

Sous Windows, le terminal moderne s'appelle PowerShell. (Il existe aussi un ancêtre plus rustique, l'« invite de commandes », cmd — tu peux l'ignorer.) Pour l'ouvrir : menu Démarrer, tape « PowerShell », valide. Tu obtiens une fenêtre sombre avec une ligne qui ressemble à :

```
PS C:\Users\thoma\Projets\DeepSeekHarness\AppliDeFolie>
```

Cette ligne s'appelle l'invite de commande — le prompt, disent les anglophones. Lis-la : PS annonce PowerShell ; le texte qui suit est le dossier courant (chapitre 1) ; le signe > veut dire « je t'écoute ». Tout ce que tu taperas après le > sera lu quand tu appuieras sur Entrée — l'invite, c'est ta position sur la carte et ta porte de dialogue à la fois.

### Où suis-je ? pwd — et comment me déplacer : cd

Deux commandes suffisent pour te déplacer. pwd affiche le dossier courant — l'équivalent de « montre-moi sur la carte où je suis ». cd, suivi d'un nom de dossier, t'y emmène. Essaie, en t'inspirant de notre projet :

```
pwd
cd docs
pwd
cd ..
pwd
```

Que se passe-t-il ? Le premier pwd affiche le dossier courant ; cd docs descend dans le sous-dossier docs ; le deuxième pwd le confirme ; cd .. (les deux points veulent dire « le dossier parent ») te fait remonter d'un cran ; le dernier pwd te montre le retour au point de départ. Descendre, remonter : c'est tout le jeu.

Reste la question des chemins (chapitre 1) : un chemin absolu part de la racine, un chemin relatif part de là où tu es. C:\Users\thoma\Projets\DeepSeekHarness\AppliDeFolie est absolu : valable d'où que tu sois ; docs est relatif : il ne mène quelque part que depuis le dossier qui contient docs. Même logique que les itinéraires : « 12 rue des Lilas » marche depuis n'importe où, « deuxième à droite » ne marche que depuis ici. Sur Windows, les niveaux se séparent par des \ — sur macOS et Linux, par des /.

Pour rejoindre notre projet depuis n'importe où :

```
cd C:\Users\thoma\Projets\DeepSeekHarness\AppliDeFolie
```

Et deux réflexes qui changent la vie : la touche Tab complète le nom du dossier que tu as commencé à taper, et la flèche du haut rappelle tes commandes précédentes — l'historique. Teste-les tout de suite, c'est gratuit.

### Voir ce qu'il y a : Get-ChildItem

Pour lister le contenu du dossier courant, la commande est Get-ChildItem — littéralement « obtenir les éléments enfants ». Elle affiche les fichiers et dossiers avec quelques renseignements. Voici à quoi ressemble sa sortie, en illustration (les dates et tailles varient chez toi) :

```
    Répertoire : C:\Users\thoma\Projets\DeepSeekHarness\AppliDeFolie

Mode                 LastWriteTime         Length Name
----                 -------------         ------ ----
d----          23/11/2026     09:30                docs
d----          23/11/2026     09:30                src
-a---          23/11/2026     09:30           1234 pom.xml
```

Trois lectures utiles : la colonne Mode commence par d pour les dossiers et par - pour les fichiers ; LastWriteTime est la date de dernière modification ; Name est le nom. Les ancêtres de Windows disaient dir, et le monde Linux dit ls : les deux fonctionnent aussi dans PowerShell, comme raccourcis — on appelle ça des alias — de Get-ChildItem. Utilise le nom complet pour apprendre, puis le raccourci si tu veux faire comme les anciens.

### Exécuter un programme

Depuis le terminal, lancer un programme, c'est taper son nom et valider. Pour un programme bien installé, le nom suffit : tape notepad, et le Bloc-notes s'ouvre. Pour un fichier exécutable qui se trouve dans le dossier courant, Windows exige une précision : le préfixe .\ — « ici, dans ce dossier » :

```
.\jing-embed.exe
```

Ce préfixe est une sécurité : il t'évite de lancer sans le vouloir un programme du dossier courant qui porterait le même nom qu'un programme connu.

Et notre serveur, en développement, se lance ainsi :

```
java -jar target\quarkus-app\quarkus-run.jar
```

Décortique : java est le programme que l'on lance — la machine virtuelle Java, que tu rencontreras au chapitre 6. -jar est une option qui lui dit « je te passe un fichier .jar, c'est-à-dire un paquet de programme Java ». target\quarkus-app\quarkus-run.jar est le chemin du fichier — l'argument. Le terminal affiche alors des messages de démarrage, puis... plus rien. C'est bon signe : le serveur écoute, en silence, comme un standard téléphonique.

Et maintenant, le réflexe numéro un du terminal : pour arrêter un programme qui tourne, on appuie sur Ctrl+C — les deux touches ensemble. C'est l'interruption, le « stop ». Teste-le avec Jing-Embed : il s'arrête proprement et te rend la main. Apprends-le par cœur, il te sauvera la vie dix fois par semaine.

### Les arguments : donner des consignes

Un argument, c'est un mot (ou une phrase) passé à un programme pour régler son comportement. Commander un café : « un café » — c'est le programme ; « allongé, sans sucre, à emporter » — ce sont les arguments. La commande echo, qui affiche ce qu'on lui donne, le montre bien :

```
echo bonjour poto
```

echo est le programme, bonjour et poto sont ses deux arguments : la machine les affiche. Quant aux réglages préfixés d'un tiret — -s, -jar — on les appelle des options : des arguments qui allument ou éteignent des comportements.

Notre lancement Java accepte aussi des réglages. Par exemple, pour indiquer où trouver le modèle de texte :

```
java -Djingembed.model.dir=C:\Users\thoma\Projets\DeepSeekHarness\AppliDeFolie\.models -jar target\quarkus-app\quarkus-run.jar
```

Le -D... est une option de réglage (les techniciens parlent de « propriété système ») : ici, l'emplacement du dossier des modèles. Programme, options, arguments : tu sais maintenant lire n'importe quelle ligne de commande.

### Les bons réflexes du débutant

Quatre conseils pour commencer sereinement. Terminal qui semble bloqué ? Un programme tourne encore : Ctrl+C libère la main. Doute sur l'endroit où tu es ? pwd. Erreur ? Lis le message avant de paniquer : PowerShell dit en général ce qui manque — commande inconnue, fichier introuvable, port occupé. Et surtout : ne colle jamais une commande trouvée sur Internet sans la comprendre — la ligne de commande est puissante, c'est sa beauté et son danger.

À retenir :

- Le terminal, c'est piloter la machine en texte, sans traductrice : précis, automatisable, indispensable pour les serveurs.
- pwd dit où tu es ; cd te déplace ; cd .. remonte ; Get-ChildItem (alias dir, ls) liste le contenu.
- On lance un programme en tapant son nom (ou .\chemin pour un fichier local) puis Entrée.
- Arguments et options règlent le programme : java -jar target\quarkus-app\quarkus-run.jar, par exemple.
- Ctrl+C arrête le programme en cours : le réflexe numéro un du terminal.

Mini-lexique :

- terminal : la fenêtre où l'on tape des commandes texte (console)
- invite de commande (prompt) : la ligne qui affiche le dossier courant et attend tes ordres
- commande : un ordre tapé puis validé avec Entrée
- argument : un mot passé à un programme pour lui donner une consigne
- option : un argument de réglage, souvent préfixé d'un tiret (-s, -jar)
- chemin absolu : un chemin décrit depuis la racine (C:\...)
- chemin relatif : un chemin décrit depuis le dossier courant
- alias : un nom raccourci pour une commande (dir et ls remplacent Get-ChildItem)

---

## Chapitre 6 — Les langages de programmation — et pourquoi Java

Objectifs : comprendre ce qu'est un langage de programmation et ce qu'est le code source, distinguer langages compilés et langages interprétés, saisir le rôle de la machine virtuelle Java, et voir pourquoi Java + Quarkus est un choix cohérent pour Jing-Embed.

### Un langage de programmation, c'est quoi au juste ?

Souviens-toi du chapitre 1 : un programme est une suite d'instructions, exécutées à la lettre. Mais voici le hic : une machine ne comprend, au fond, que des 0 et des 1 (le chapitre 7 dira pourquoi). Écrire un serveur directement en 0 et en 1 serait un cauchemar — imagine rédiger un livre de cuisine en morse. C'est pour cela qu'existent les langages de programmation : des langues intermédiaires, conçues pour les humains, à la grammaire stricte, et qu'on sait traduire vers ce que la machine comprend.

Le texte que l'on écrit dans l'un de ces langages s'appelle le code source. C'est la recette du chapitre 1, couchée par écrit. Notre projet, c'est des milliers de lignes de code source, rangées dans des fichiers .java — nous y reviendrons. Et ce code source a une exigence que n'a aucune langue humaine : la grammaire y est intraitable. En français, une faute d'accord n'empêche pas de comprendre ; en programmation, une parenthèse manquante arrête tout. Écrire du code, c'est écrire pour un lecteur maniaque : toi-même dans six mois, et une machine sans indulgence.

Il existe des centaines de langages, chacun avec ses forces. En voici quelques-uns, pour situer le paysage :

| Langage | Réputation | Usage typique |
|---|---|---|
| Python | Lisible, doux à apprendre | Scripts, données, automatisation |
| JavaScript | Le langage des pages web | Sites et interfaces |
| C | Proche de la machine, exigeant | Systèmes d'exploitation |
| C++ | Puissant et complexe | Jeux vidéo, logiciels exigeants |
| Java | Robuste et portable | Serveurs, applications d'entreprise |
| Go | Simple et efficace | Services web modernes |
| Rust | Moderne et très sûr | Systèmes où la fiabilité prime |

Aucun n'est « le meilleur » dans l'absolu. Choisir un langage, c'est choisir ses avantages et accepter ses compromis — exactement comme choisir un véhicule : le camion, le vélo et la berline sont parfaits, chacun pour son usage.

### Compilé ou interprété : deux façons de traduire

Puisque la machine ne lit que du 0/1, tout code source doit être traduit avant d'être exécuté. Deux grandes écoles.

Les langages interprétés, comme Python : un programme spécial — l'interpréteur — lit le code source et l'exécute au fur et à mesure, à chaque lancement. C'est l'interprète simultané : il traduit phrase par phrase, à chaque conversation. Avantages : la souplesse — on modifie, on relance, pas d'étape intermédiaire — et des essais rapides. Inconvénients : l'exécution est moins rapide, et certaines erreurs ne se révèlent qu'en plein discours.

Les langages compilés, comme C : on traduit tout le code source une fois pour toutes, avant toute exécution, en un fichier de code machine prêt à l'emploi. C'est la traduction complète d'un livre avant impression. Avantages : une exécution rapide. Inconvénient majeur : le fichier produit est lié à un type de machine. Un programme compilé pour Windows ne tourne pas sur Mac, et inversement. C'est le problème de la portabilité : il faudrait une traduction par type de lecteur.

### Java : la troisième voie, la machine virtuelle

Java a choisi une route médiane, et c'est toute sa personnalité. D'abord, le code source est compilé — mais pas en code machine : en bytecode, un code intermédiaire qui ne dépend d'aucune machine particulière. Ensuite, au moment de l'exécution, un programme installé sur la machine — la machine virtuelle Java, la JVM — lit ce bytecode et le fait exécuter.

L'analogie : au lieu de traduire ton livre en français ou en chinois, tu l'écris en espéranto ; chaque lecteur possède chez lui un petit traducteur d'espéranto (la JVM) ; le livre circule partout tel quel. Autre image, plus moderne : le PDF. Un même fichier PDF s'ouvre sur Windows, sur Mac, sur Linux — pourvu qu'un lecteur de PDF soit installé. Le bytecode est le PDF, la JVM est le lecteur.

La portabilité : le même programme Java tourne partout où une JVM existe — Windows, macOS, Linux, serveurs. C'est exactement notre situation : tu développes Jing-Embed sur ton Windows ; le jour venu, le même programme pourra tourner sur un serveur Linux, sans réécrire une ligne. Le coût, soyons honnêtes : la JVM est une couche intermédiaire, et une couche se paie — démarrage un peu moins instantané qu'un programme compilé pour la machine exacte. Mais les JVM modernes rattrapent largement ce retard une fois lancées, et pour un serveur qui tourne des heures, le compromis est excellent.

### Pourquoi Java pour Jing-Embed ?

Quatre raisons, sans langue de bois.

1. **La robustesse.** Java vérifie énormément de choses dès l'écriture du code — on parle de typage fort. Beaucoup d'erreurs sont attrapées avant même que le programme ne tourne, comme un correcteur tatillon qui refuse d'imprimer un texte fautif. Pour un serveur qui doit tourner des jours sans surveillance, c'est de l'or.

2. **L'écosystème.** Java existe depuis des décennies, et l'immense communauté qui l'entoure a construit des bibliothèques pour presque tout : lire des fichiers, parler au réseau, gérer du JSON... Une bibliothèque, c'est un ensemble de morceaux de code tout prêts, des briques Lego que l'on assemble au lieu de tout réinventer. On ne réécrit pas ce qui existe déjà et qui est testé par des milliers d'autres projets.

3. **La longévité.** Des serveurs Java tournent depuis des années dans des banques, des administrations, des entreprises de toute taille. La technologie est éprouvée, abondamment documentée, et la communauté capable de la reprendre est immense — pour un projet ouvert et destiné à être repris, un gage de continuité.

4. **La gestion automatique de la mémoire.** Dans la cuisine du chapitre 1, Java s'occupe tout seul du ménage : il récupère les espaces de travail devenus inutiles, sans qu'on ait à y penser. Les programmeurs appellent ça le ramasse-miettes. Cela évite une famille entière d'erreurs sournoises, celles qui font planter les programmes au bout de trois jours — précisément le genre de défaut qu'un serveur local ne doit pas avoir.

Et Quarkus, dans tout ça ? Quarkus est un framework — un cadre de travail — Java pensé pour les serveurs web modernes : il fournit les briques toutes faites du métier (serveur HTTP, gestion des requêtes, lecture et écriture du JSON) et se distingue par un démarrage rapide et une consommation de mémoire réduite — deux qualités précieuses pour un serveur local qui doit se faire oublier sur ta machine. Java, c'est la langue ; Quarkus, c'est le mobilier de cuisine, déjà monté.

Un mot d'honnêteté pour finir : Java n'est pas parfait. Sa syntaxe est parfois verbeuse, et des langages plus récents comme Go ou Rust font des choses remarquables. Java + Quarkus est un choix d'équilibre : un peu plus de rigueur à l'écriture, beaucoup de fiabilité et d'outillage en retour. Pour un serveur destiné à être installé, audité, compris et maintenu, ce pari tient debout — les chapitres 7 et 8 vont te montrer qu'il tient même très bien.

À retenir :

- Un langage de programmation est une langue stricte, faite pour les humains et traduite pour les machines ; le code source en est le texte.
- Interprété = traduit à la volée à chaque lancement ; compilé = traduit une fois en code machine, lié à un type de machine.
- Java compile en bytecode, exécuté partout par la JVM : d'où sa portabilité — le même programme partout.
- Java apporte robustesse, écosystème et gestion automatique de la mémoire ; Quarkus ajoute un démarrage rapide et léger.
- Aucun langage n'est parfait : Java + Quarkus est un compromis solide pour un serveur local comme le nôtre.

Mini-lexique :

- langage de programmation : une langue structurée pour écrire des instructions compréhensibles par les machines
- code source : le texte du programme, écrit dans un langage, avant toute traduction
- compilation : la traduction du code source en une forme exécutable (code machine ou bytecode)
- interpréteur : le programme qui lit et exécute le code source à la volée
- JVM : la machine virtuelle Java, qui exécute le bytecode sur chaque machine
- bibliothèque : un ensemble de morceaux de code tout prêts, réutilisables (des briques Lego)
- framework : un cadre de travail complet qui fournit la structure et les outils d'un type d'application
- typage fort : la vérification stricte, par le langage, de la cohérence du code avant exécution

---

## Chapitre 7 — Binaire, runtime, JRE embarqué

Objectifs : comprendre pourquoi tout, dans une machine, finit en 0 et en 1, relier code source, compilation et exécution en une chaîne, comprendre ce qu'un programme exige pour tourner (le runtime), et comprendre pourquoi notre installeur de 217 Mo n'exige pas d'installer Java — et ce que ça coûte.

### Les 0 et les 1 : la seule langue de la machine

Pourquoi binaire ? Parce que l'électronique excelle à distinguer deux états : le courant passe, ou ne passe pas. Un interrupteur est ouvert ou fermé — jamais « un peu fermé ». Alors la machine compte avec deux chiffres, 0 et 1 : c'est la base du langage des machines, le binaire. Vois une rangée d'interrupteurs, ou le morse, avec ses points et ses traits : avec seulement deux signes, on code tout.

On appelle bit chaque position binaire — un 0 ou un 1. Huit bits forment un octet : c'est l'octet du chapitre 1, la brique de base pour mesurer l'information. Huit interrupteurs, ça fait 256 combinaisons possibles — de quoi coder les nombres de 0 à 255. Le lien avec nos tailles de fichiers devient clair : un Ko, c'est environ mille octets, donc environ huit mille interrupteurs — rien que ça, poto.

Compter en binaire n'est pas sorcier, et ça vaut le coup d'œil :

| Nombre (décimal) | En binaire |
|---|---|
| 0 | 0 |
| 1 | 1 |
| 2 | 10 |
| 3 | 11 |
| 4 | 100 |
| 5 | 101 |
| 10 | 1010 |

Quand le compteur n'a que deux chiffres, après 1 vient 10, puis 11, puis 100 — comme un compteur kilométrique qui passerait de 99 à 100, sauf que sa limite est 1 au lieu de 9. Et voilà pourquoi l'informatique compte en paquets de 1024 plutôt que de 1000 (chapitre 1) : 1024 est une puissance de deux, un chiffre « rond » en binaire.

Tout, absolument tout, finit codé en nombres. Un caractère est un numéro dans une table de correspondance : les premières tables codaient une centaine de caractères ; aujourd'hui, un standard appelé Unicode couvre toutes les écritures du monde — c'est comme ça que 鲸, notre baleine chinoise, voyage sans encombre dans nos JSON du chapitre 4. Une image est une grille de nombres, un son est une suite de nombres, et un programme lui-même est une suite d'instructions numériques. D'où une distinction pratique : un fichier « binaire » est fait pour la machine, illisible à l'œil nu ; un fichier « texte » contient des caractères lisibles — même si, en dessous, tout est nombres.

### De la recette au plat : la chaîne de traduction de Java

Relie maintenant les chapitres 1 et 6 en une seule chaîne. Notre recette — le code source, des fichiers .java, lisible par toi — est traduite par un compilateur en bytecode : des fichiers .class, illisibles pour toi, mais compréhensibles par la machine virtuelle Java. La JVM, au moment de l'exécution, traduit ce bytecode en instructions machine — le 0/1 du processeur. Trois langues, deux traductions :

code source (.java) → compilateur → bytecode (.class) → JVM → code machine (0/1)

L'analogie du livre : la recette en français, traduite une fois en espéranto, puis traduite en direct dans la langue de chaque cuisinier par son traducteur personnel. Et bonne nouvelle : nous ne faisons pas ces traductions à la main. Des outils de construction — dans notre projet, Maven — automatisent toute la chaîne, de la vérification du code à l'assemblage du programme fini.

### Le runtime : tout ce qu'un programme exige pour tourner

Voici une vérité que personne ne t'a peut-être dite : un programme ne suffit jamais à lui-même. Imagine une pièce de théâtre : le texte ne fait pas le spectacle. Il faut des acteurs, un décor, des lumières, une salle. Un programme Java a pareillement besoin d'un environnement : la machine virtuelle pour exécuter son bytecode, et les bibliothèques standard — des centaines de briques fournies avec Java, pour lire des fichiers, parler au réseau, gérer le temps... Cet environnement complet s'appelle le runtime ; pour Java, il a un nom précis : le JRE, Java Runtime Environment — « environnement d'exécution Java ».

Distinguons bien deux sigles qui se ressemblent. Le JDK — Java Development Kit — est le kit du développeur : le compilateur, les outils, et un runtime pour tester. Le JRE est le strict nécessaire pour faire tourner un programme déjà écrit. La confusion classique du débutant : « il faut installer Java pour utiliser ce logiciel ». En vérité, il faut un runtime ; installer le JDK complet, avec compilateur et outils, c'est apporter la boulangerie entière pour réchauffer un croissant.

Et c'est là que les choses deviennent intéressantes pour nous. Demander à chaque utilisateur d'installer Java soi-même, c'est une barrière : quelle version choisir, où la télécharger, comment la mettre à jour — pour un débutant, un parcours du combattant. Or notre projet vise exactement ces utilisateurs-là. La solution a un nom : le JRE embarqué.

### Le JRE embarqué : la valise complète

L'idée tient en une phrase : livrer le runtime avec le programme. Au lieu de demander « installez d'abord Java », nous emballons tout dans un seul fichier. C'est le restaurant qui livre le repas avec assiettes et couverts, ou le voyageur prudent qui part avec une valise complète plutôt que de compter sur les placards de l'hôtel. Chaque étape d'installation en moins est une barrière en moins — et notre promesse tient en quatre mots : « un fichier à installer ».

Comment fait-on ? Le JDK fournit des outils dédiés : jlink découpe un JRE sur mesure — on ne garde que ce dont notre programme a besoin : la machine virtuelle et les bibliothèques utiles — puis jpackage assemble ce JRE allégé, notre programme et des fichiers de lancement dans un installeur. Résultat : l'utilisateur télécharge un fichier de 217 Mo, double-clique, et le serveur tourne — pas de Java à installer, pas de version à choisir. Sa machine n'a même pas besoin de savoir que notre programme est écrit en Java, et c'est très bien ainsi.

D'où viennent ces 217 Mo, alors ? Pour l'essentiel : notre programme (le bytecode emballé), ses bibliothèques, et le JRE allégé — le prix d'emporter sa cuisine. Pour donner l'échelle : notre modèle de texte pèse bien plus lourd que l'installeur tout entier ; il n'est donc pas embarqué dedans, et vit dans un dossier à part sur la machine (nous en reparlerons dans la partie consacrée au projet).

Soyons francs sur le revers de la médaille. Embarquer le runtime, c'est alourdir le fichier ; et si une faille de sécurité est corrigée dans Java, c'est à nous — pas à l'utilisateur — de republier une version de l'installeur : la responsabilité du runtime nous revient. C'est le prix du confort, payé volontiers. Et cela illustre une leçon générale : on ne supprime jamais un problème, on le déplace vers l'endroit où il gêne le moins — ici, la complexité reste chez les constructeurs, pas chez toi.

### Au fait : que fait « installer », exactement ?

Un installeur n'a rien de magique : c'est un programme qui range des fichiers — il les copie aux bons endroits, crée des raccourcis, et parfois s'enregistre auprès du système pour être proprement désinstallable. Installer, c'est ranger ; tu le fais toi-même à la main depuis le chapitre 5. Notre installeur fait ce rangement à ta place et dépose tout ce qu'il faut : programme, bibliothèques, runtime, fichiers de lancement. Un fichier, une installation, un serveur local qui écoute sur le port 8848 — la boucle de ces sept chapitres est bouclée.

À retenir :

- Tout, dans une machine, est codé en 0 et en 1 ; un octet = 8 bits = 256 combinaisons.
- Java suit une chaîne de traductions : code source → compilation → bytecode → JVM → code machine.
- Le runtime (JRE) est l'environnement dont un programme Java a besoin pour tourner : machine virtuelle + bibliothèques.
- Embarquer un JRE allégé dans l'installeur (jlink, jpackage) supprime l'installation de Java : d'où nos 217 Mo.
- Le confort a un prix : fichier plus lourd, et c'est à nous de suivre les mises à jour du runtime.

Mini-lexique :

- bit : la plus petite unité d'information, un 0 ou un 1
- octet : un groupe de 8 bits, de quoi coder 256 valeurs (environ un caractère)
- binaire : la numérotation à deux chiffres (0 et 1), langue des machines
- code machine : les instructions directement exécutables par le processeur
- runtime : tout l'environnement nécessaire à l'exécution d'un programme
- JRE : le runtime Java — machine virtuelle plus bibliothèques
- JDK : le kit de développement Java — compilateur, outils et JRE
- embarqué : fourni avec le produit, plutôt que réclamé à l'utilisateur

---

## Chapitre 8 — L'open source, les licences — et git en cinq minutes

Objectifs : comprendre ce qu'est l'open source et pourquoi c'est un pilier de notre projet, distinguer les grandes licences (MIT, Apache-2.0, GPL) et expliquer notre choix, saisir l'idée de git et de ses photographies horodatées, et connaître les commandes du quotidien (clone, status, add, commit, push) ainsi que le rôle de GitHub et de Gitee.

### L'open source : une recette publiée, pas une sauce secrète

La plupart des logiciels que tu utilises sont comme un plat de restaurant gastronomique : tu reçois le résultat, jamais la recette. Le code source (chapitre 6) reste secret, enfermé chez son éditeur. L'open source — « code source ouvert » — prend le parti inverse : la recette est publiée. Tout le monde peut lire le code, le copier, le modifier, et le redistribuer, dans les conditions fixées par la licence (on y vient). C'est la différence entre la sauce secrète du chef et le livre de cuisine offert au public.

Pourquoi c'est décisif pour Jing-Embed ? Parce que notre projet manipule des textes sur la machine de l'utilisateur. Un utilisateur a parfaitement le droit de demander : « que fait exactement ce programme de mes données ? » Avec le code source public, la réponse tient en trois mots : regarde toi-même. La transparence est notre meilleur argument : un serveur local et privé auquel on ne peut pas faire confiance ne vaut rien — et rien ne construit la confiance comme une recette ouverte à tous.

L'open source apporte aussi d'autres cadeaux. D'autres yeux peuvent repérer des erreurs que nous avons manquées, et proposer des corrections. Des débutants peuvent apprendre en lisant notre code, comme toi en lisant ce guide. Et le projet peut survivre à ses créateurs : puisque le code est public, n'importe qui peut en reprendre une copie et continuer l'aventure — on appelle ça un fork, une « fourche ». Restons honnêtes : l'open source ne promet ni garantie ni assistance téléphonique, et « ouvert » ne veut pas dire « sans règles » — c'est justement le rôle des licences.

### Les licences : les règles du jeu

Sans licence, un code publié reste juridiquement fermé : par défaut, tous droits réservés, personne n'a le droit de le copier. Une licence est le texte qui fixe ce que les autres peuvent faire du code. Deux grandes familles se partagent le monde.

Les licences permissives autorisent presque tout : utiliser, modifier, intégrer dans un autre logiciel — même fermé — à condition de conserver la mention d'origine. Les licences copyleft posent une condition de plus : si tu redistribues ta version modifiée, elle doit rester ouverte à son tour — le copyleft « contamine » les versions dérivées pour que les améliorations profitent à tous ; le permissif laisse chacun faire ce qu'il veut.

| Licence | Famille | En deux mots |
|---|---|---|
| MIT | Permissive | Très courte : fais ce que tu veux, garde la mention. |
| Apache-2.0 | Permissive | Comme MIT, en plus complet : brevets et nom protégés. |
| GPL | Copyleft | Modifie, mais redistribue ouvert à ton tour. |
| BSD | Permissive | Proche de MIT, en quelques variantes. |
| Propriétaire | Fermée | Code non publié, usage encadré par contrat. |

Le choix de Jing-Embed : la licence Apache-2.0. Quatre raisons.

1. **La cohérence d'écosystème.** Apache-2.0 est la licence du monde Java et de Quarkus : nous parlons le même langage juridique que nos voisins, et les mélanges se font sans friction.

2. **La protection des brevets.** La licence règle explicitement la question : elle accorde des droits sur les éventuels brevets liés au code, ce qui protège utilisateurs et contributeurs de mauvaises surprises.

3. **La protection du nom.** Personne ne peut reprendre notre code et se faire passer pour Jing-Embed : la licence encadre l'usage de la marque.

4. **L'adoption sans friction.** Apache-2.0 reste permissive : une entreprise peut adopter notre serveur sans crainte juridique — essentiel pour un outil que nous voulons voir utilisé partout.

Un détail de cohérence : le modèle bge-m3 que nous utilisons est sous licence MIT, parfaitement compatible avec Apache-2.0 — l'ensemble est juridiquement propre. MIT aurait d'ailleurs fait l'affaire aussi, en plus court ; nous avons choisi la version complète, avec ses garde-fous — un choix de sécurité juridique, pas d'idéologie.

### git : la machine à remonter le temps de ton projet

Imagine que tu écris un roman, et qu'au chapitre douze tu te dis : « au fond, le chapitre trois était mieux avant mes corrections ». Sans outil, bonne chance. git est l'outil qui résout ce problème pour les projets logiciels : il enregistre l'historique complet des modifications — qui a changé quoi, quand, avec quel message. C'est une machine à remonter le temps, ou un carnet de bord de capitaine : chaque étape y est consignée, et on peut revenir à n'importe laquelle.

Le vocabulaire de base. Un dépôt — repository en anglais — est un dossier de projet dont git surveille l'évolution. Quand on le décide, on enregistre l'état complet du projet : c'est un commit — littéralement, un « dépôt » dans le journal. L'analogie de l'album photo est la bonne : tu choisis quels changements photographier (git add), puis tu prends la photo avec une légende (git commit) — un message court qui décrit ce que tu as changé, et idéalement pourquoi.

Un mot d'encouragement : c'est très probablement ainsi que tu as co-construit Jing-Embed avec ton assistant — chaque avancée (un guichet ajouté, une erreur corrigée, une phrase de documentation) a pu être enregistrée comme un commit. Rien ne s'est perdu en route : l'historique raconte l'histoire du projet, et tu peux la relire avec git log.

### Les commandes du quotidien, en cinq minutes

Voici le petit répertoire qui couvre l'essentiel :

```
git clone <adresse-du-dépôt>     # copie un projet existant sur ta machine
git status                       # montre ce qui a changé depuis le dernier commit
git add .                        # sélectionne toutes les modifications du dossier
git commit -m "mon message"      # photographie l'état, avec sa légende
git push                         # envoie tes commits vers le dépôt partagé
```

Lisons-les. git clone copie un dépôt distant sur ta machine, avec tout son historique — l'album photo complet. git status fait l'état des lieux : quels fichiers ont changé depuis la dernière photo. git add sélectionne les changements à photographier (le point veut dire « tout ce qui est ici »). git commit prend la photo et l'archive, avec sa légende. Enfin, git push envoie tes photos vers le dépôt partagé en ligne ; le mouvement inverse — récupérer les commits des autres — s'appelle git pull. Six commandes, et tu couvres l'essentiel du quotidien d'un projet.

Le cycle complet, appliqué à ta vie réelle : tu clones le dépôt, tu modifies quelque chose — par exemple, tu ajoutes un chapitre à ce guide — puis :

```
git status
git add .
git commit -m "Ajout du chapitre 8 au guide"
git push
```

Quatre lignes, et ton travail est dans l'histoire du projet, partagé avec tous. C'est le geste le plus rentable que tu puisses apprendre cette année, poto.

### GitHub et Gitee : les albums photo en ligne

Attention à une confusion classique : git n'est pas GitHub. git est l'outil, installé sur ta machine, qui gère l'historique. GitHub est un site web qui héberge des dépôts git et ajoute la collaboration par-dessus : des tickets pour signaler les problèmes, des propositions de modifications publiques, des discussions. C'est la bibliothèque municipale où l'on dépose ses albums photo, avec un cahier de doléances à l'entrée.

GitHub est la plateforme de référence mondiale ; Gitee est son équivalent chinois, massivement utilisé en Chine. Pour Jing-Embed, la question n'est pas théorique : notre projet est tourné vers la Chine — son nom chinois, 鲸维, son écosystème — et le publier sur Gitee le rend accessible à ceux pour qui GitHub est lent ou indisponible. Un même projet peut être hébergé à plusieurs endroits à la fois, comme des photocopies d'un même livre déposées dans plusieurs bibliothèques : des miroirs. C'est exactement notre stratégie de distribution : le code vit sur Gitee (et ses cousins), l'utilisateur télécharge un seul fichier — celui du chapitre 7.

La boucle est bouclée : l'open source rend le code public, les licences fixent les règles, git enregistre l'histoire, les plateformes la partagent. Ton serveur local, né dans un dossier de ton ordinateur, peut voyager jusqu'aux machines d'utilisateurs que tu ne rencontreras jamais — chacun pourra lire la recette, vérifier ce que fait le programme, et contribuer à son tour. C'est exactement ce que « co-créer un projet open source » veut dire.

> Un bon message de commit, c'est une légende qui explique pourquoi : dans six mois, c'est toi qui la reliras.

À retenir :

- L'open source publie la recette : transparence, confiance, collaboration — un pilier de notre positionnement local et privé.
- Une licence fixe les droits des autres : MIT et Apache-2.0 sont permissives ; la GPL est copyleft.
- Nous avons choisi Apache-2.0 : cohérence avec l'écosystème Java, protection des brevets et du nom, adoption sans friction.
- git enregistre l'historique : add sélectionne, commit photographie, push partage, pull récupère.
- GitHub et Gitee hébergent les dépôts : git est l'outil, la plateforme est le lieu de rencontre — et Gitee est notre porte vers la Chine.

Mini-lexique :

- open source : un logiciel dont le code source est public et réutilisable selon sa licence
- licence : le texte juridique qui définit ce que les autres peuvent faire du code
- permissive : une licence qui autorise presque tout, y compris la réutilisation dans du code fermé
- copyleft : une famille de licences qui exige que les versions modifiées restent ouvertes
- dépôt (repository) : un dossier de projet dont git enregistre l'historique
- commit : une photographie enregistrée de l'état du projet, avec un message
- push : l'envoi de tes commits vers le dépôt partagé en ligne
- pull : la récupération des commits publiés par les autres

