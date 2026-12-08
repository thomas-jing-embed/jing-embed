# Partie V — La boîte à outils du binôme

Poto, bienvenue dans la partie la plus concrète de tout le guide. Jusqu'ici, tu as découvert des idées ; maintenant, on remplit ta caisse à outils : les mots, les commandes, les pièges que l'on a déjà traversés à deux, et les exercices qui vont transformer la théorie en réflexes.

Un développeur ne retient pas tout par cœur : il sait où chercher. Cette partie, c'est ton « où chercher ». Tu y trouveras cinq chapitres : un glossaire alphabétique de plus de 160 termes pour ne plus jamais hocher la tête en silence devant un mot inconnu, les commandes essentielles du quotidien, notre journal de bord des pièges (des erreurs déjà payées une fois, pour que tu n'aies pas à les payer deux fois), des exercices progressifs à faire avec ton assistant, et un plan de travail sur quatre semaines. Garde ce chapitre sous la main, et laisse-toi le droit de ne pas tout comprendre du premier coup : c'est normal, et c'est même le signe que tu apprends.

---

## Chapitre 1 — Le glossaire A→Z

Voici ton filet de sécurité : plus de 160 termes, classés de A à Z. Chaque définition tient en une ou deux phrases, volontairement simples. Personne ne te demande de tout mémoriser : reviens-y chaque fois qu'un mot te résiste, et le glossaire t'attrape.

- API : le contrat qui permet à deux logiciels de se parler. Ton serveur en expose une, avec des règles précises.
- API REST : un style d'API fondé sur le protocole HTTP et des URL. Celle de ton serveur en est une.
- application.properties : le fichier de configuration de Quarkus. On y règle le port, le moteur d'embeddings, etc.
- argument : une valeur donnée à une commande ou à une fonction. Dans « cd docs », « docs » est l'argument.
- artefact : le fichier produit par un build, par exemple le jar de ton projet.
- assistant IA : un logiciel qui dialogue et t'aide à réfléchir, écrire ou coder. Ton binôme dans ce projet.
- attention : un mécanisme des modèles modernes qui leur permet de se concentrer sur les mots importants d'une phrase.
- BAAI : la Beijing Academy of Artificial Intelligence, l'organisation chinoise qui a publié bge-m3.
- batch : un lot de données traitées d'un coup. Envoyer plusieurs textes dans une requête, c'est traiter par batch.
- bge-m3 : le modèle d'embeddings multilingue de BAAI utilisé par ton serveur. « m3 » veut dire multilingue, multi-granularité, multi-fonction.
- bibliothèque : un ensemble de code réutilisable que l'on ajoute à son projet au lieu de tout réécrire.
- binaire : composé de 0 et de 1. Un fichier binaire est illisible pour un humain, parfait pour la machine.
- bit : la plus petite unité d'information : un 0 ou un 1.
- blob : un gros objet binaire, comme un fichier de modèle téléchargé.
- BOM : Bill of Materials. En Maven, un fichier qui liste les versions compatibles d'un ensemble de bibliothèques.
- booléen : une valeur qui vaut vrai ou faux. Les conditions des programmes reposent dessus.
- build : la construction du projet, la transformation du code source en programme exécutable.
- bytecode : le code intermédiaire de Java, exécuté par la JVM plutôt que directement par la machine.
- cache : une mémoire temporaire qui garde un résultat pour éviter de le recalculer. Ton serveur met le modèle en cache sur le disque.
- CDI : Contexts and Dependency Injection. Un mécanisme Java qui fournit automatiquement à une classe les objets dont elle a besoin.
- CDN : Content Delivery Network. Un réseau de serveurs qui distribue les fichiers lourds au plus près des utilisateurs.
- chaîne de caractères : du texte, une suite de caractères. « Bonjour » est une chaîne.
- checksum : l'empreinte d'un fichier, pour vérifier qu'il n'a pas été corrompu au téléchargement.
- classe : en programmation orientée objet, le plan de construction d'un objet, avec ses données et ses actions.
- CLI : Command Line Interface. Un programme piloté en tapant des commandes dans un terminal, comme curl ou git.
- client : un programme qui envoie des requêtes à un serveur. Ton navigateur et curl sont des clients.
- cloud : des services informatiques loués à distance, au lieu de machines à soi.
- CLS (token) : un token spécial placé au début de chaque phrase par le tokenizer. Pour bge-m3, il porte souvent le sens du texte entier.
- CLS pooling : la méthode qui prend le vecteur du token CLS comme représentation de toute la phrase.
- commit : un instantané des modifications enregistré dans l'historique de git, avec un message.
- compilateur : le programme qui traduit un langage lisible par un humain en langage exécutable par la machine.
- console : la surface de texte où s'affichent les sorties d'un programme. On dit aussi terminal.
- conteneur : une boîte logicielle autonome qui embarque une application et ses dépendances. Docker en est l'outil le plus connu.
- corpus : un ensemble de textes utilisé pour entraîner ou évaluer un modèle.
- CORS : Cross-Origin Resource Sharing. Le mécanisme qui autorise ou non une page web à appeler un serveur.
- cosinus : une fonction mathématique qui mesure l'angle entre deux directions. La similarité cosinus compare la direction de deux vecteurs.
- CPU : le processeur principal de la machine, son cerveau généraliste. L'inférence de bge-m3 tourne sur le CPU.
- CSV : un format de fichier texte où les valeurs sont séparées par des virgules.
- curl : un outil en ligne de commande pour envoyer des requêtes HTTP. Le couteau suisse pour tester une API.
- débogage : la chasse aux erreurs. Comprendre pourquoi un programme ne fait pas ce que l'on attend.
- dépendance : une bibliothèque externe dont ton projet a besoin. Maven les télécharge et les gère.
- déploiement : la mise en service d'un logiciel là où il doit servir. Publier ton installateur sur Gitee, c'est du déploiement.
- dépôt : un dossier versionné par git. On dit aussi repository ou repo.
- dimension : la taille d'un vecteur, son nombre de nombres. bge-m3 produit des vecteurs de 1024 dimensions.
- distribution : le paquet prêt à installer que l'on donne aux utilisateurs. Ton image jpackage en est une.
- DJL : Deep Java Library. Une bibliothèque Java qui simplifie l'usage des modèles de deep learning.
- Docker : un outil qui crée et lance des conteneurs. Ton projet s'en passe, et c'est un argument de vente.
- documentation : les textes qui expliquent comment utiliser un logiciel. Ce guide en fait partie.
- driver : un pilote. Un petit logiciel qui fait le lien entre un système et un matériel ou une bibliothèque.
- embedding : un vecteur de nombres qui représente le sens d'un texte. Deux textes proches par le sens donnent des vecteurs proches.
- encodage : la façon de représenter les caractères par des nombres. UTF-8 est l'encodage le plus répandu.
- endpoint : l'adresse précise d'une API, comme /v1/embeddings. Chaque endpoint a un rôle défini.
- environnement : l'ensemble des outils et réglages autour d'un logiciel. Ton poste est ton environnement de développement.
- erreur : un problème qui empêche un programme de faire ce que l'on attend de lui.
- exception : un signal que Java lève quand un imprévu arrive à l'exécution. On peut l'attraper et décider quoi faire.
- extension : en Quarkus, un module ajouté au projet pour lui donner un pouvoir, comme parler JSON ou REST.
- fat-jar : un jar qui contient tout, ton code et toutes les bibliothèques. Il se lance avec java -jar.
- firewall : un pare-feu. Un filtre qui autorise ou bloque les communications réseau d'une machine.
- flux : un courant de données que l'on lit ou écrit petit à petit, sans tout charger d'un coup.
- fonction : un morceau de code nommé qui fait une chose précise et que l'on peut appeler à volonté.
- fork : la copie d'un dépôt git pour le développer de son côté. Un projet né d'un autre est aussi un fork.
- fp16 : des nombres à virgule en demi-précision, sur 16 bits. Moins précis, mais plus légers et rapides.
- fp32 : des nombres à virgule en simple précision, sur 32 bits. Plus précis, mais des fichiers plus gros.
- framework : un cadre de travail qui structure ton code et fournit des services tout faits. Quarkus est un framework.
- git : l'outil de gestion de versions le plus répandu. Il photographie l'état de ton code à chaque commit.
- GitCode : une plateforme chinoise d'hébergement de code, une des destinations de ton projet.
- Gitee : une plateforme chinoise d'hébergement de code, où ton projet trouvera son public.
- GPU : le processeur graphique, très fort en calculs parallèles, roi de l'entraînement des modèles. Ton serveur sait s'en passer.
- GraalVM : une version spéciale de la JVM capable de compiler Java en exécutable natif. Une piste pour la version 2.
- hash : une fonction qui transforme n'importe quelle donnée en une suite de caractères de taille fixe. Le mode hash de ton serveur fabrique des vecteurs fictifs pour tester sans modèle.
- heap : le tas. La zone de mémoire où la JVM range les objets de ton programme.
- hôte : la machine qui héberge un service. 127.0.0.1 désigne ton propre hôte.
- HTTP : le protocole de communication du web. La langue que parlent navigateurs et serveurs.
- HTTPS : du HTTP chiffré avec TLS. La version sécurisée du web.
- IDE : Integrated Development Environment. Un éditeur de code enrichi d'outils, comme IntelliJ IDEA ou VS Code.
- inférence : la phase où un modèle déjà entraîné produit une réponse. Ton serveur fait de l'inférence d'embeddings.
- int8 : des entiers sur 8 bits. Une quantification qui divise la taille d'un modèle par quatre.
- interface : en programmation, un contrat qui dit ce qu'un objet doit savoir faire, sans dire comment. EmbeddingEngine est une interface.
- I/O : les entrées-sorties. Tout ce qui entre ou sort d'un programme : fichiers, réseau, clavier, écran.
- JAR : Java ARchive. Un fichier au format zip qui regroupe les classes Java compilées.
- Java : un langage de programmation robuste et très répandu en entreprise. Celui de ton serveur.
- JDK : Java Development Kit. Le kit du développeur Java : compilateur, outils et machine virtuelle.
- jlink : un outil du JDK qui fabrique un mini-runtime Java sur mesure, avec seulement le nécessaire.
- jpackage : l'outil du JDK qui transforme ton application en dossier autonome ou en installateur. C'est lui qui fabrique ton image de 217 Mo.
- JSON : un format de texte pour échanger des données structurées, à base de paires clé-valeur. La langue des API modernes.
- JSON Lines : une variante de JSON où chaque ligne est un JSON complet. Pratique pour les gros volumes.
- JVM : Java Virtual Machine. La machine virtuelle qui exécute le bytecode Java sur n'importe quel système.
- L2 (norme) : la longueur d'un vecteur au sens géométrique. Normaliser en L2, c'est ramener cette longueur à 1.
- latence : le temps de réponse entre une requête et sa réponse. Un serveur local a une latence minuscule.
- LFS : Git Large File Storage. Une extension de git pour stocker les gros fichiers, comme les poids des modèles.
- licence : le contrat juridique qui dit ce que l'on a le droit de faire avec un logiciel. MIT est une licence.
- ligne de commande : l'interface où l'on tape des commandes au clavier, dans un terminal. Tout le chapitre 2 s'y passe.
- Linux : une famille de systèmes d'exploitation libres, très présente sur les serveurs du monde.
- LLM : Large Language Model. Un grand modèle de langage, entraîné sur des quantités massives de textes.
- localhost : le nom qui désigne ta propre machine, synonyme de 127.0.0.1.
- Maven : l'outil de construction de ton projet. Il compile, teste, télécharge les dépendances et empaquette.
- MCP : Model Context Protocol. Le standard qui permet aux assistants IA de se brancher sur des outils externes. Ton serveur le parle.
- mémoire : le composant où la machine range ce qu'elle est en train d'utiliser. Le modèle doit y tenir pendant l'inférence.
- MIT : une licence open source très permissive. bge-m3 est publié sous licence MIT.
- ModelScope : une plateforme chinoise d'hébergement de modèles, où tu publieras les poids pour ton public.
- modèle : le fichier qui contient ce qu'un réseau de neurones a appris à l'entraînement. bge-m3 est un modèle.
- modèle de langage : un modèle entraîné à comprendre et produire du langage, comme les LLM.
- module : une unité de code autonome. En Java moderne, les modules découpent une application.
- mvn : la commande qui lance Maven dans le terminal.
- natif : compilé directement pour une machine, sans machine virtuelle. GraalVM produit des exécutables natifs.
- Node.js : un environnement JavaScript côté serveur. Pas utilisé ici, mais très courant.
- normalisation : la remise à l'échelle d'un vecteur, souvent pour lui donner une longueur de 1. Indispensable avant de comparer.
- octet : un groupe de 8 bits. L'unité de mesure des fichiers.
- ONNX : Open Neural Network Exchange. Un format ouvert pour échanger des modèles de machine learning entre outils.
- ONNX Runtime : le moteur qui exécute les modèles au format ONNX. C'est le moteur de ton serveur.
- OpenAI-compatible : qui imite le format d'API d'OpenAI, pour que les outils existants marchent sans modification.
- open source : dont le code est visible par tous, modifiable et redistribuable selon la licence. Ton projet l'est.
- open weights : dont les poids du modèle sont publiés librement, même si les données d'entraînement restent privées.
- optimisation : l'amélioration de la vitesse, de la taille ou de la qualité d'un programme. La quantification en est une.
- paquet : un ensemble de fichiers regroupés pour être distribués d'un bloc.
- paramètre : un réglage d'un programme. Les poids d'un modèle sont aussi des paramètres.
- parser : un analyseur. Un programme qui découpe un texte selon une grammaire pour en extraire la structure.
- patch : une petite correction appliquée à un code existant, sans tout réécrire.
- path : le chemin d'accès à un fichier ou un dossier sur le disque.
- performance : la vitesse et l'efficacité d'un programme. Un bon serveur local répond en quelques millisecondes.
- pipeline : une chaîne d'étapes qui transforment des données. Du texte au vecteur : tokenizer, modèle, pooling.
- poids : les nombres appris par un modèle pendant l'entraînement. « Open weights » veut dire que ces nombres sont publics.
- pool de threads : une réserve de threads prêts à l'emploi, pour traiter des tâches en parallèle.
- pooling : l'opération qui résume plusieurs vecteurs en un seul. CLS pooling et mean pooling en sont deux méthodes.
- port : un numéro qui identifie un service sur une machine. Ton serveur écoute sur le port 8848.
- prétraitement : la préparation des données avant de les donner au modèle : nettoyage, découpage, mise en forme.
- processus : un programme en cours d'exécution dans la mémoire de la machine.
- prompt : le texte donné à un modèle pour obtenir une réponse. C'est aussi le nom de l'invite du terminal.
- protocole : un ensemble de règles de communication. HTTP et MCP sont des protocoles.
- proxy : un intermédiaire qui relaie les requêtes entre un client et un serveur.
- quantification : la conversion des poids d'un modèle en nombres moins précis mais plus légers. int8 en est un exemple.
- Quarkus : le framework Java de ton serveur. Moderne, rapide au démarrage, frugal, taillé pour le cloud.
- RAG : Retrieval-Augmented Generation. Une technique qui cherche des documents pertinents avant de faire répondre un modèle. Les embeddings en sont la brique de base.
- RAM : la mémoire vive, la mémoire de travail de la machine. Elle s'efface à l'extinction.
- registre : un annuaire de paquets. Maven Central est le grand registre des bibliothèques Java.
- release : une version publiée d'un logiciel, numérotée et annoncée.
- repo : l'abréviation de repository, un dépôt de code ou de paquets.
- réponse : ce que le serveur renvoie après avoir traité une requête.
- requête : la demande qu'un client envoie à un serveur.
- réseau : l'ensemble des machines connectées qui échangent des données.
- REST : un style d'architecture d'API fondé sur HTTP et sur des URL qui désignent des ressources.
- route : l'association entre une URL et le code qui la traite. /v1/healthz est une route de ton serveur.
- runtime : l'environnement d'exécution, ce qui fait tourner un programme. La JVM et ONNX Runtime sont des runtimes.
- sandbox : un bac à sable de sécurité qui limite ce qu'un programme a le droit de faire. Ton assistant y travaille.
- sémantique : le sens, par opposition à la forme. Les embeddings capturent la sémantique des textes.
- sérialisation : la transformation d'un objet en texte, souvent en JSON, pour l'envoyer ou le stocker.
- serveur : un programme qui attend des requêtes et y répond. Jing-Embed est un serveur.
- shell : le programme qui lit tes commandes et les exécute. PowerShell est le shell de ton Windows.
- similarité : une mesure de ressemblance. Entre vecteurs, on utilise la similarité cosinus.
- sortie standard : le canal par lequel un programme écrit ses messages. Le terminal l'affiche.
- stdio : l'entrée et la sortie standard d'un processus. Un des transports possibles du protocole MCP.
- Streamable HTTP : un transport MCP qui passe par des requêtes HTTP continues. Ton serveur l'expose sur /mcp.
- streaming : la lecture ou l'envoi de données au fur et à mesure, sans tout charger d'un coup.
- système d'exploitation : le grand chef de la machine, qui gère fichiers, mémoire et programmes. Windows et Linux en sont.
- terminal : la fenêtre de texte où l'on tape des commandes. On dit aussi console.
- test unitaire : un petit test qui vérifie un morceau précis de code. Ton projet en compte dix, tous verts.
- thread : un fil d'exécution. La machine exécute plusieurs threads en parallèle ou en alternance rapide.
- timeout : le délai maximal au bout duquel on abandonne une attente.
- TLS : le protocole de chiffrement des communications. C'est lui qui transforme HTTP en HTTPS.
- token : le morceau de texte que le modèle traite comme une unité. Un mot français vaut souvent un ou deux tokens.
- tokenizer : l'outil qui découpe le texte en tokens avant de le donner au modèle.
- Transformer : l'architecture de réseaux de neurones qui a révolutionné le traitement du langage. bge-m3 en est un.
- TUI : Text User Interface. Une interface en mode texte, plus confortable qu'une ligne de commande brute.
- type : la catégorie d'une donnée : texte, nombre, booléen. Java vérifie les types dès la compilation.
- URL : l'adresse complète d'une ressource sur le réseau, comme http://127.0.0.1:8848/v1/healthz.
- UTF-8 : l'encodage de caractères le plus répandu, capable de représenter toutes les langues.
- V2EX : un forum technique chinois très actif, où tu annonceras ton projet au bon moment.
- variable : une boîte nommée qui contient une valeur que le programme peut lire et modifier.
- variable d'environnement : une variable définie hors du programme, qui influence son comportement. MAVEN_OPTS en est une.
- vecteur : une liste de nombres qui représente une donnée. Les embeddings sont des vecteurs.
- version : l'état numéroté d'un logiciel. 0.1.0 et 3.40.1.2 sont des versions.
- versionnage : la gestion des versions d'un code. git est l'outil de versionnage du projet.
- virtual threads : les threads légers de Java 21, qui gèrent des millions de connexions avec peu de mémoire. Quarkus en profite.
- WeChat : l'application de messagerie incontournable en Chine, un canal possible pour ta communauté.
- Xinference : une plateforme d'inférence locale qui sert des modèles variés. Un de tes concurrents.
- YAML : un format de configuration lisible, à base d'indentation. Un cousin de JSON.

---

## Chapitre 2 — Les commandes essentielles

Les commandes font peur tant qu'on croit que ce sont des formules magiques. Ce ne sont que des verbes : regarder, aller, construire, tester, envoyer. On va les apprendre par familles, avec les vraies commandes de ton projet. Une règle d'or avant de commencer : ne tape jamais une commande que tu ne comprends pas. Mais sache aussi qu'une commande de lecture, comme pwd ou git status, ne peut rien casser : elle ne fait que regarder.

### Apprivoiser le terminal

Le terminal est une fenêtre de texte où tu donnes des ordres à la machine. Sur ton Windows, le terminal moderne s'appelle PowerShell ; tu croiseras peut-être aussi « cmd », son ancêtre. Tout se ressemble : tu tapes, tu valides avec Entrée, la machine répond.

Trois réflexes qui te sauveront la vie dès le premier jour. Premièrement, Ctrl+C interrompt la commande en cours : si le serveur tourne et que tu veux l'arrêter, c'est lui. Deuxièmement, les flèches haut et bas du clavier font défiler tes commandes précédentes : inutile de retaper. Troisièmement, la touche Tab complète le nom d'un fichier ou d'un dossier commencé : tape « do », appuie sur Tab, et la machine propose « docs ». C'est bête, mais c'est ça, le confort d'un pro.

Une mise en garde honnête pour commencer : à la souris, on clique et on espère ; au terminal, on ordonne et la machine exécute exactement ce qu'on a dit, ni plus ni moins. C'est déroutant au début, parce qu'une commande mal écrite échoue sans ménagement. Mais c'est aussi une force : avec de l'habitude, tu sauras toujours exactement ce qu'un ordre a fait, et pourquoi. La précision du terminal n'est pas de la sévérité, c'est de la franchise.

### PowerShell de base

Quatre commandes suffisent pour te déplacer dans ta machine comme chez toi. La première, pwd, affiche le dossier où tu te trouves. La deuxième, Get-ChildItem, liste le contenu de ce dossier ; les habitués tapent ls ou dir, qui sont des surnoms de la même commande. La troisième, cd (ou son vrai nom, Set-Location), te fait entrer dans un dossier. La quatrième, cd .., te fait remonter d'un niveau : le point simple désigne le dossier courant, le double point son parent.

```powershell
pwd
Get-ChildItem
cd docs
cd ..
Set-Location .\docs\guide
```

Voici le résumé en tableau, à garder sous les yeux :

| Commande | Ce qu'elle fait |
|---|---|
| pwd | Affiche le dossier où tu te trouves |
| Get-ChildItem | Liste le contenu du dossier courant |
| cd docs | Entre dans le dossier docs |
| cd .. | Remonte d'un niveau |
| Set-Location .\docs\guide | Va directement dans le dossier docs\guide |

Sur Windows, les dossiers s'écrivent avec des barres obliques inversées : docs\guide. PowerShell accepte aussi la barre normale, mais garde l'habitude de la barre inversée, tu la verras partout. Une distinction à connaître tôt : un chemin relatif part de l'endroit où tu te trouves (docs\guide, tout court), tandis qu'un chemin absolu part de la racine du disque (C:\Users\thoma\Projets\DeepSeekHarness\AppliDeFolie\docs\guide). Le chemin absolu marche d'où que tu sois ; le chemin relatif, seulement depuis le bon dossier. Et si tu te perds, pwd et Get-ChildItem sont tes boussoles : regarder n'a jamais cassé quoi que ce soit.

### Maven, le chef d'orchestre

Maven est l'outil de construction de ton projet. Son métier tient en quatre verbes : lire le plan du projet (le fichier pom.xml), télécharger les bibliothèques nécessaires (les dépendances), compiler ton code, et l'empaqueter en un fichier exécutable. Trois commandes couvrent tout ton quotidien :

| Commande | Effet |
|---|---|
| mvn test | Compile le projet et lance tous les tests |
| mvn package | Compile, teste et fabrique le fat-jar dans le dossier target |
| mvn quarkus:dev | Lance le serveur en mode développement, avec rechargement automatique |

Le mode développement mérite une explication : avec mvn quarkus:dev, Quarkus surveille tes fichiers et relance tout seul le serveur dès que tu modifies le code. Tu n'as pas à redémarrer à la main : tu changes une ligne, tu sauvegardes, et c'est reparti. Pour apprendre, c'est le mode roi, parce que le cycle essai-erreur devient presque instantané.

Deux habitudes à prendre dès maintenant. D'abord, lance toujours Maven depuis la racine du projet, le dossier qui contient pom.xml : c'est là que Maven cherche son plan, et lancé ailleurs, il te répondra qu'il n'en trouve pas. Ensuite, sache que les commandes s'emboîtent : mvn package lance aussi les tests avant d'empaqueter, donc si un test casse, le package échoue. C'est voulu : Maven refuse de livrer un projet dont les tests ne sont pas verts.

Le dossier target, lui, est le fruit de tout ça : c'est là que Maven dépose le résultat de son travail. Ne le modifie jamais à la main ; c'est la machine qui le remplit, et elle peut le vider et le reconstruire quand elle veut.

### La recette spéciale de ce projet

Poto, voici la commande la plus importante de ce chapitre, celle qui fait tourner ton projet chez toi. Elle mérite une section entière, parce qu'elle raconte une histoire vraie, et que comprendre le pourquoi vaut mieux que copier le comment.

Par défaut, Maven range tout ce qu'il télécharge dans un dossier caché de ton profil utilisateur, que l'on note ~/.m2 (sur ton Windows, c'est C:\Users\tonnom\.m2). C'est là qu'il met les bibliothèques, ses réglages et ses extensions. Or, l'assistant travaille dans une sandbox : une cage de sécurité qui lui interdit d'écrire en dehors du dossier du projet. Maven ne peut donc pas écrire dans ~/.m2, et le build casse.

Première idée, naturelle : lui dire d'utiliser un autre dossier, avec l'option -Dmaven.repo.local. Ça règle le dépôt des bibliothèques... presque. Car Maven 3.9 a un comportement sournois : il ignore cette option pour la résolution des extensions de build, des plugins très spéciaux qu'il charge avant même de lire la configuration du dépôt. Résultat : ces extensions repartent écrire dans ~/.m2, et ça casse quand même.

Deuxième idée, la bonne : rediriger user.home. C'est la propriété qui dit à Java où se trouve ton dossier personnel ; Maven en déduit l'emplacement de son .m2 par défaut, de ses réglages et de ses extensions. En la pointant vers un dossier du projet, tout part au bon endroit d'un coup. On garde en plus -Dmaven.repo.local pour le dépôt d'artefacts, par précaution et pour la lisibilité. Voici la recette complète :

```powershell
$env:MAVEN_OPTS='-Duser.home=<chemin-du-projet>/.mvn-home'
mvn -B -ntp "-Dmaven.repo.local=<chemin-du-projet>/.m2repo" package
```

Remplace chemin-du-projet par le vrai chemin de ton projet, par exemple C:\Users\thoma\Projets\DeepSeekHarness\AppliDeFolie. Décortiquons. La première ligne définit une variable d'environnement nommée MAVEN_OPTS : elle donne à Maven, qui est lancé par Java, l'option -Duser.home pointant vers le dossier .mvn-home du projet. La deuxième ligne lance le build : -B veut dire « batch », c'est-à-dire aucune question interactive (l'assistant ne peut pas répondre à une question posée par Maven) ; -ntp veut dire « no transfer progress », pour une sortie propre sans barres de progression ; -Dmaven.repo.local pointe le dépôt de bibliothèques vers .m2repo. Et package, tu peux le remplacer par test ou quarkus:dev selon ton besoin du moment.

Les dossiers .mvn-home et .m2repo vont se remplir au premier build : ce sont des caches, ignore-les (et pense à ne jamais les versionner dans git). La preuve que la recette marche, tu peux la voir de tes yeux : lance le build, puis ouvre ces deux dossiers dans l'Explorateur ; s'ils se sont remplis, la redirection fonctionne, et le dossier ~/.m2 de ton profil utilisateur est resté intact. Retiens surtout l'idée : un outil qui se plaint d'un dossier qu'il ne peut pas écrire se soigne en lui donnant un dossier qu'il peut écrire, pas en cassant sa cage.

### Git, la machine à remonter le temps

Git est la machine à remonter le temps de ton code. À chaque commit, il photographie l'état complet du projet ; tu peux ensuite revenir à n'importe quelle photo, comparer deux époques, ou annuler une bêtise. C'est pour ça qu'aucune erreur n'est grave tant que git veille.

Le cycle de travail tient en cinq commandes, toujours dans le même ordre. Tu modifies des fichiers, puis git status te montre ce qui a changé. Tu choisis ce qui entrera dans la photo avec git add. Tu prends la photo avec git commit et son message. Tu consultes l'album avec git log. Et tu envoies tes photos vers le dépôt distant, sur Gitee ou GitCode, avec git push.

```powershell
git status
git add docs/guide/partie-05-boite-a-outils.md
git commit -m "Ajout de la partie V du guide"
git log --oneline
git push
```

Détail par détail. git status : l'état des lieux, à taper sans crainte n'importe quand, il ne modifie rien. git add : la mise en scène ; tu peux ajouter un fichier précis, comme ici, ou tout ajouter d'un coup avec git add . (le point veut dire « tout le dossier courant »). git commit -m "..." : la photo, avec un message qui dit ce qui a changé ; écris-le comme une note à toi-même dans six mois. git log --oneline : l'album, une ligne par photo, la plus récente en haut. git push : l'envoi vers le dépôt distant, pour que ton travail soit en sécurité ailleurs que sur ta machine.

Il reste trois commandes à connaître. git init crée un dépôt git dans un dossier qui n'en a pas encore : si tu démarres un projet de zéro un jour, ce sera ton tout premier geste. git clone copie un dépôt distant sur ta machine : c'est par elle que tu as récupéré le projet, et c'est par elle qu'un inconnu en Chine le récupérera un jour. Et puis il y a un fichier discret mais essentiel : .gitignore. Il liste ce que git doit ignorer, comme le dossier target ou tes caches .mvn-home et .m2repo. Versionner du code, jamais du résultat de compilation : le .gitignore veille sur cette frontière.

Pour l'instant, ton projet a déjà son dépôt : contente-toi du cycle status, add, commit, push, et commite souvent, avec des messages clairs.

### curl, le couteau suisse des requêtes

curl est un client HTTP en ligne de commande : il envoie une requête à un serveur et affiche la réponse brute dans le terminal. C'est ton outil de confiance pour tester ton API, sans navigateur, sans rien d'autre.

Le cas simple, une requête GET : on demande une page, ou ici l'état de santé du serveur.

```powershell
curl http://127.0.0.1:8848/v1/healthz
```

Le cas complet, une requête POST avec du JSON : on envoie des données au serveur, ici un texte à transformer en vecteur. Selon la configuration, l'API peut exiger un champ model ; dans ce cas, demande d'abord à /v1/models quel nom utiliser, et ajoute-le comme dans cet exemple.

```powershell
curl -X POST http://127.0.0.1:8848/v1/embeddings -H "Content-Type: application/json" -d '{"model": "bge-m3", "input": "Bonjour le monde"}'
```

Décodons les drapeaux. -X POST choisit la méthode : GET demande, POST envoie. -H ajoute un en-tête : ici, on annonce au serveur que le corps de la requête est du JSON. -d fournit les données, entre guillemets simples. La réponse s'affiche en dessous : c'est le JSON brut du serveur, celui que tu verras dans l'exercice de niveau 0. Essaie aussi la variante GET sur /v1/models : la même commande, sans -X ni -d, te montre la liste des modèles que le serveur annonce.

Deux remarques pour la route. D'abord, 127.0.0.1, c'est ta propre machine : tout reste chez toi, curl n'a pas besoin d'Internet pour parler à ton serveur. Ensuite, lis toujours la réponse en entier avant de conclure : un serveur qui répond « 404 » ou un message d'erreur te parle, et apprendre à l'écouter, c'est la moitié du métier.

### jpackage, l'emballage final

Quand le fat-jar est prêt, jpackage le transforme en dossier autonome avec un JRE embarqué : l'utilisateur n'a même pas besoin d'installer Java. C'est la dernière étape de la chaîne, celle qui transforme ton code en « un fichier à installer ». Voici la commande exacte du README de ton projet (mise à jour du 30 novembre 2026, version 0.2) :

```powershell
jpackage --type app-image --name jing-embed --app-version 0.2.0 `
  --input target/quarkus-app --main-jar quarkus-run.jar --dest target/dist `
  --win-console `
  --java-options "-Xms256m" --java-options "-Xmx1g" `
  --java-options "-XX:MaxDirectMemorySize=512m" --java-options "-XX:MaxMetaspaceSize=256m" `
  --java-options "-XX:+ExitOnOutOfMemoryError" --java-options "-Djava.awt.headless=true"
```

Chaque drapeau raconte une décision :

| Drapeau | Signification |
|---|---|
| --type app-image | Produit un dossier d'application autonome, pas un installateur |
| --name jing-embed | Le nom de l'application |
| --app-version 0.2.0 | La version affichée — la v0.1 est gelée, son tag v0.1.0 est posé |
| --input target/quarkus-app | Le dossier d'entrée qui contient le jar et ses fichiers |
| --main-jar quarkus-run.jar | Le jar principal à lancer |
| --dest target/dist | Le dossier de sortie |
| --win-console | Sous Windows : garde la console visible. Le launcher par défaut est sans console et meurt en silence en cas de problème — pour un serveur, les logs doivent se voir |
| --java-options (six drapeaux) | Les plafonds mémoire **mesurés** : heap, mémoire native directe, metaspace, et l'ordre de sortir net si la mémoire s'épuise |

Les six drapeaux --java-options ne sont pas décoratifs : ce sont des chiffres mesurés sur notre serveur, le 30 novembre 2026. Le heap ne dépasse jamais ~200 Mo en réalité ; pourtant, sans consigne, la JVM réserve par défaut 25 % de la RAM de la machine — sur un poste de 16 Go, cela aurait gaspillé 3,8 Go pour rien. Les plafonds disent : heap jusqu'à 1 Go, mémoire native directe (celle d'ONNX Runtime) jusqu'à 512 Mo, metaspace jusqu'à 256 Mo — et si la mémoire vient à manquer, la JVM s'arrête net plutôt que de se figer. La mémoire native du modèle ONNX, elle, n'obéit pas à ces plafonds : c'est elle le gros de la facture réelle (~1,1 Go à froid, ~1,3 Go sous charge). Le Guide Avancé (volume 2) décortique ces chiffres un par un.

Le résultat tient dans un dossier : target/dist/jing-embed, environ 217 Mo, avec son lanceur jing-embed.exe à l'intérieur. Ces 217 Mo racontent une histoire : l'application elle-même est minuscule, mais jpackage a embarqué avec elle un JRE complet, c'est-à-dire une machine Java sur mesure, fabriquée en interne par jlink avec seulement le nécessaire. Un utilisateur double-clique sur le lanceur, le serveur démarre, et il n'a jamais entendu parler de Maven ni de JDK. C'est exactement ce que tu vérifieras toi-même à l'exercice de niveau 3.

---

## Chapitre 3 — Notre journal de bord des pièges

Voici le trésor du binôme : le journal des pièges que l'on a réellement traversés en construisant Jing-Embed. Chaque entrée suit la même structure, Symptôme, Cause, Leçon, et chacune nous a coûté du temps une fois pour toutes. Lis-les toutes, même si tu ne comprends pas encore chaque terme technique : quand tu tomberas dans l'un de ces trous, tu te souviendras qu'il était déjà cartographié, et tu sortiras en dix minutes au lieu de deux heures. C'est ça, l'expérience : des erreurs déjà payées.

### Le piège (a) — Le dossier qui « n'existe pas » alors qu'il est sous tes yeux

Ce premier piège s'est déclenché au moment le plus symbolique du projet : le tout premier téléchargement du modèle, celui où le serveur allait enfin devenir intelligent. L'erreur est arrivée, et on a tous les deux relu le message trois fois en se demandant qui se moquait de qui.

**Symptôme** : le programme s'arrête net avec une exception « non-existent directory ». Sauf que le dossier existe : tu viens de le créer, tu l'as vérifié de tes propres yeux.

**Cause** : un bug du JDK dans la méthode HttpResponse.BodyHandlers.ofFileDownload. Cette méthode pratique, qui télécharge un fichier directement sur le disque, se trompe dans sa vérification interne et prétend que le dossier manque. Le pire, c'est qu'elle ne se trompe pas toujours : sur certaines configurations, elle marche très bien, ce qui rend le bug encore plus sournois.

**Leçon** : on l'a remplacée par une combinaison plus rustique mais fiable : ofInputStream, qui ouvre un flux sur le contenu, puis Files.copy, qui écrit ce flux dans le fichier. C'est deux lignes au lieu d'une, mais ça ne ment jamais. Et la leçon générale vaut de l'or : quand un message d'erreur contredit ce que tu vois, le coupable peut être la bibliothèque, pas toi. Vérifie tes faits une fois, puis contourne sans remords.

### Le piège (b) — L'outil MCP qui refuse un nombre

Ce piège-là est tombé au moment d'écrire l'outil similarity, la petite calculatrice qui compare deux textes. Tout semblait logique, le code était court, et pourtant l'extension le refusait.

**Symptôme** : un outil annoté @Tool qui renvoie un double primitif (un nombre à virgule tout nu) est refusé par l'extension MCP, avec une erreur sur le type de retour. Pourtant, un nombre, ça semble inoffensif.

**Cause** : le protocole MCP échange du JSON, et uniquement du JSON. Un double Java brut n'est pas une donnée JSON bien formée, et l'extension refuse de faire la conversion à ta place. Le contrat est strict, et c'est une bonne chose : il évite les ambiguïtés entre les outils et les clients.

**Leçon** : renvoyer une String contenant du JSON, par exemple {"similarite": 0.81}. La conversion devient explicite : c'est toi qui décides du format, et le client MCP reçoit toujours du JSON propre. Retiens la règle mentale : ce qui sort d'un outil MCP doit toujours être du JSON valide, quoi qu'il arrive. Ce réflexe te resservira directement dans l'exercice de niveau 3.

### Le piège (c) — La valeur par défaut qui n'en est pas une

Celui-ci est vexant, parce que la solution semble écrite noir sur blanc dans le code : on fournit une valeur par défaut, et le framework répond qu'elle manque. De quoi douter de sa propre lecture.

**Symptôme** : une propriété annotée @ConfigProperty(defaultValue="") déclenche une erreur « propriété requise » au démarrage, alors que tu as bel et bien fourni une valeur par défaut.

**Cause** : SmallRye Config, le moteur de configuration de Quarkus, traite une chaîne vide comme une absence de valeur. Pour lui, defaultValue="" revient à dire « cette propriété n'a pas de défaut », donc « elle est requise ». Ce qui est logique pour un humain (une chaîne vide, c'est une valeur) ne l'est pas pour lui.

**Leçon** : pour une propriété facultative, utiliser `Optional<String>`. Le code dit alors explicitement « cette valeur peut manquer », et Quarkus l'accepte. Traduction pour la vie : quand un outil offre deux façons d'exprimer la même chose, choisis celle qui dit le plus clairement ton intention. Un code qui exprime bien l'intention se débogue presque tout seul.

### Le piège (d) — Le dossier « pas inscriptible » qui l'était très bien

Celui-ci est le roi des pièges, celui qui rend fou si on n'a pas de méthode. Deux vérités se contredisent : l'outil dit que le dossier est verrouillé, et pourtant l'écriture passe.

**Symptôme** : au moment du packaging, jpackage refuse de créer l'image, avec un « not writable » sans appel. Java confirme : Files.isWritable(destination) renvoie false. Pourtant, si on essaie réellement d'écrire un fichier de test dans ce dossier, ça fonctionne.

**Cause** : la sandbox de l'assistant bride la vue que Java a des permissions du système de fichiers. Le contrôle d'écriture se trompe, alors que l'écriture elle-même passe sans problème. La cage de sécurité filtre ce que le programme croit voir, pas seulement ce qu'il fait.

**Leçon** : on a appliqué la méthode scientifique : isoler la variable. On a lancé jpackage une fois sans sandbox, avec l'accord de l'utilisateur, et on a vérifié les ACL (les permissions réelles du dossier) avec un script de diagnostic : elles étaient saines, et l'image s'est construite sans encombre. Leçon générale : sous une sandbox, un contrôle de permission peut mentir. Avant d'accuser ton disque ou ton dossier, teste l'écriture réelle, et garde en tête que l'outil de vérification peut être le fautif.

### Le piège (e) — L'option que Maven ignore poliment

Ce piège est déroutant parce que la documentation présente -Dmaven.repo.local comme la solution officielle au problème, et que la solution officielle ne marche qu'à moitié. On a mis du temps à admettre qu'une option documentée pouvait être ignorée.

**Symptôme** : tu lances le build avec -Dmaven.repo.local pour rediriger le dépôt de bibliothèques... et Maven continue d'écrire dans ~/.m2, ou échoue en essayant d'y accéder. L'option semble purement ignorée.

**Cause** : Maven 3.9 n'applique pas -Dmaven.repo.local à la résolution des extensions de build. Ces extensions sont chargées très tôt, avant que le dépôt local configuré ne soit pris en compte ; elles repartent donc vers le .m2 du dossier utilisateur. L'option marche pour les bibliothèques normales, mais pas pour ce petit cercle d'extensions privilégiées.

**Leçon** : la recette à deux étages du chapitre 2. On redirige user.home via MAVEN_OPTS, ce qui déplace d'un coup le .m2 par défaut, les réglages et les extensions dans le dossier du projet ; et on ajoute -Dmaven.repo.local pour le dépôt des bibliothèques. Les deux ensemble rendent le build hermétique : tout reste dans le projet, rien ne touche au dossier utilisateur. Si tu ne retiens qu'une idée de tout ce chapitre, retiens celle-là : quand une option est ignorée, cherche ce qui se charge avant elle.

### Le piège (f) — Les extensions qui changent de nom

Celui-ci nous a appris une vérité d'écosystème : dans un framework vivant, les noms sont des meubles que l'on déplace à chaque grande version.

**Symptôme** : après le passage à Quarkus 3.40, le build échoue : l'extension quarkus-resteasy-reactive-jackson est introuvable. Même chose pour quarkus-junit5. Le pom.xml pointe pourtant vers des noms qui ont longtemps fonctionné, et rien d'autre n'a changé.

**Cause** : Quarkus a renommé ces extensions. quarkus-resteasy-reactive-jackson est devenue quarkus-rest-jackson, et quarkus-junit5 est devenue quarkus-junit. Le BOM, qui fixe les versions des extensions, ne connaît plus les anciens noms, et Maven ne trouve donc plus rien à télécharger.

**Leçon** : quand on change de version majeure d'un framework, on lit son guide de migration avant de crier. Et quand on cherche une extension, on vérifie son nom actuel dans la documentation, pas celui d'un vieux tutoriel : les tutoriels, eux, ne sont presque jamais mis à jour. Les noms évoluent, la logique reste.

### Le piège (g) — L'avertissement CORS au démarrage

Le dernier piège est le plus insidieux de tous, parce que rien ne casse : un simple avertissement dans les logs, facile à ignorer, et qui revient te mordre des semaines plus tard.

**Symptôme** : au démarrage, le transport MCP HTTP affiche un avertissement CORS dans les logs. Rien ne casse, les tests passent, mais un client web (une page ouverte dans un navigateur) ne pourrait pas appeler ton serveur.

**Cause** : par défaut, Quarkus n'autorise pas les requêtes dites cross-origin, celles qui viennent d'un autre site que le serveur. Les navigateurs appliquent cette règle de sécurité par défaut, et les clients web ont donc besoin d'une autorisation explicite pour parler à /mcp.

**Leçon** : si tu veux brancher des clients web sur ton serveur, ajoute quarkus.http.cors.enabled=true dans application.properties. Pour un usage local en ligne de commande, tu peux ignorer l'avertissement : curl ne passe pas par un navigateur. Savoir lire un avertissement, comprendre pourquoi il est là, et décider s'il te concerne, c'est ça, l'expérience. Et c'est exactement ce que ce journal de bord veut t'apprendre.

**Et maintenant, ton journal à toi** : ce chapitre était le nôtre ; le tien commence aujourd'hui. À chaque erreur que tu rencontreras, note trois lignes : le symptôme, la cause que tu as fini par trouver, et la leçon. Dans six mois, ton journal sera ton meilleur professeur, parce qu'il parlera exactement de tes erreurs, pas de celles des autres. Et si une entrée t'a fait gagner du temps, pense à la partager : c'est comme ça que naissent les documentations qui valent de l'or.

---

## Chapitre 4 — Les exercices progressifs

Les exercices sont le cœur de ce guide, parce que lire c'est 20 % de l'apprentissage et faire, c'est 80 %. La règle du binôme est simple : ton assistant répond à tes questions, mais c'est toi qui tapes les commandes, qui lis les erreurs et qui réfléchis. Ne copie jamais une solution sans la comprendre. Si tu es bloqué plus de vingt minutes, demande une piste plutôt que la réponse complète ; et si tu as vraiment besoin de la réponse complète, demande-la sans honte, ce n'est jamais un échec.

Utilise ton assistant aux trois bons moments : avant, pour préparer la séance (une question sur le vocabulaire, un rappel de commande) ; pendant, pour débloquer une étape ; après, pour faire le point et corriger ce que tu as mal compris. Il ne se fatigue jamais, et les questions « pourquoi » sont toujours les meilleures.

Un mot encore sur les erreurs : elles ne sont pas un jugement, elles sont une conversation. Quand une commande échoue, lis le message en entier, de la première ligne à la dernière ; la première ligne contient presque toujours la vraie cause, et le reste n'est que la cascade. Note dans ton journal chaque erreur que tu as comprise : dans un mois, tu seras étonné du nombre de fois où tu la reconnaîtras au premier coup d'œil.

Chaque exercice suit la même trame : Objectif, Prérequis, Étapes, Critère de réussite.

### Niveau 0 — Faire parler la machine

Cet exercice est un rite de passage : la première fois que tu lances un serveur de tes propres mains. Tout le reste du guide en découle, alors prends ton temps, savoure chaque ligne de log, et ne saute aucune étape.

**Objectif** : lancer le serveur en mode hash et obtenir de vraies réponses de /v1/healthz et /v1/embeddings.

**Prérequis** : le JDK installé, le code du projet récupéré, et le chapitre 2 sous la main.

**Étapes** :

1. Ouvre PowerShell dans le dossier du projet. Astuce : dans l'Explorateur de fichiers, tape « powershell » dans la barre d'adresse du dossier et valide, le terminal s'ouvre directement au bon endroit.
2. Ouvre src/main/resources/application.properties et vérifie que jingembed.engine=hash. Le mode hash fabrique des vecteurs fictifs à partir d'une fonction de hachage : parfait pour apprendre sans télécharger le vrai modèle.
3. Lance le serveur en mode développement avec la recette du chapitre 2, en remplaçant package par quarkus:dev. Le premier lancement télécharge les dépendances : c'est long la première fois, c'est normal, et c'est justement le cache qui se remplit.
4. Lis les logs pendant le démarrage, de haut en bas, lentement. Cherche quatre choses : la bannière de Quarkus avec son numéro de version, la ligne qui annonce le port d'écoute, la liste des routes installées, et le temps de démarrage. Un log, ça se lit comme un journal de bord, pas comme un roman.
5. Ouvre un deuxième terminal et envoie une requête GET : curl http://127.0.0.1:8848/v1/healthz. Regarde la réponse : c'est l'état de santé du serveur.
6. Envoie ensuite un POST sur /v1/embeddings avec un texte de ton choix. Si l'API demande un nom de modèle, demande d'abord à /v1/models quel nom elle accepte, et utilise-le.
7. Regarde la réponse : un JSON avec une liste de nombres entre crochets, séparés par des virgules. La longueur de cette liste, c'est la dimension du vecteur ; avec le vrai modèle bge-m3, elle vaut 1024. En mode hash, ces nombres sortent de la fonction de hachage, pas d'un vrai modèle : tu verras la différence le jour où le moteur ONNX s'activera.

**Critère de réussite** : /v1/healthz répond avec un statut sain ; /v1/embeddings renvoie un JSON contenant une liste de nombres ; et tu sais dire en une phrase ce que fait chacun des deux endpoints. Si tu en es là, félicitations, poto : tu viens de piloter ton propre serveur.

**À demander au binôme** : pourquoi le mode hash existe-t-il, au lieu de charger directement le vrai modèle ? Et pourquoi le serveur parle-t-il sur 127.0.0.1 plutôt que sur une adresse publique ?

### Niveau 1 — Déménager le serveur

Après avoir lancé ton premier serveur, tu vas maintenant le déménager. C'est l'exercice qui transforme la configuration en quelque chose de concret : un fichier texte que tu modifies, et le monde obéit.

**Objectif** : changer le port d'écoute du serveur et vérifier le résultat par toi-même.

**Prérequis** : le niveau 0 réussi.

**Étapes** :

1. Arrête le serveur avec Ctrl+C dans son terminal.
2. Ouvre application.properties, repère la propriété quarkus.http.port, et change sa valeur : 9999, par exemple.
3. Relance le serveur avec la recette.
4. Observe les logs : retrouve la ligne qui annonce le port d'écoute. Compare-la avec celle du niveau 0, et note aussi le temps de démarrage : un serveur Quarkus démarre en une seconde ou deux, c'est l'un de ses arguments de vente.
5. Teste /v1/healthz sur le nouveau port : curl http://127.0.0.1:9999/v1/healthz.
6. Vérifie que l'ancien port ne répond plus : curl http://127.0.0.1:8848/v1/healthz doit échouer. Ce n'est pas un échec, c'est une preuve que ta configuration a été prise en compte.
7. Explore GET /v1/models : curl http://127.0.0.1:9999/v1/models, et lis le JSON renvoyé : quels modèles le serveur annonce-t-il, et sous quels noms ?
8. Remets le port d'origine, ou garde le nouveau en sachant expliquer ton choix. Indice : certains outils attendent 8848, le port du README.

Au passage, tu viens de toucher du doigt ce qu'est un port : une sorte de boîte aux lettres numérotée sur ta machine. Deux programmes ne peuvent pas occuper le même numéro en même temps ; changer de port, c'est simplement changer de boîte aux lettres, et c'est pour ça que deux serveurs peuvent cohabiter sur le même ordinateur.

**Critère de réussite** : le serveur répond sur le nouveau port ; tu as retrouvé la ligne de log qui l'annonce ; tu sais décrire le contenu de /v1/models. Tu viens de découvrir que la configuration n'est pas de la magie : c'est un fichier texte, et toi, tu sais le modifier.

**À demander au binôme** : pourquoi le README a-t-il choisi 8848, et pas un autre numéro ? Et qu'est-ce qui se passe si deux programmes réclament le même port ?

### Niveau 2 — Ta première route à toi

C'est l'exercice le plus important des quatre : le moment où le projet cesse d'être celui de l'assistant pour devenir le vôtre. Tu vas écrire du code qui vivra dans le vrai serveur, et un test qui le surveillera pour toujours.

**Objectif** : ajouter un endpoint GET /v1/ping qui répond « pong », écrire le test correspondant, et toucher à la propriété jingembed.max-tokens.

**Prérequis** : les niveaux 0 et 1 réussis, et la partie IV du guide, qui présente le code fichier par fichier.

**Étapes** :

1. Repère les routes existantes : cherche l'annotation @Path dans src/main/java pour voir comment /v1/embeddings et /v1/healthz sont déclarées. Observe aussi l'annotation @GET et la façon dont une méthode annonce ce qu'elle renvoie : c'est ton modèle à imiter, ligne par ligne.
2. Ajoute ta route dans une classe du même genre, ou crée une nouvelle classe : une méthode annotée @GET sur le chemin /v1/ping, qui renvoie la chaîne « pong ». Si tu hésites sur l'endroit où créer la classe, demande une piste au binôme.
3. Relance le serveur en mode dev et teste : curl http://127.0.0.1:8848/v1/ping. Tu dois lire « pong » en retour.
4. Ouvre src/test/java et observe comment les tests existants sont écrits. Un test, c'est un petit programme qui vérifie un morceau précis du tien : il lance le serveur, envoie une requête, et compare la réponse à ce qu'il attend. Ajoute un test qui appelle /v1/ping et vérifie que la réponse contient « pong ».
5. Lance mvn test avec la recette. Avant ton ajout, le projet comptait dix tests ; vise onze tests verts. Si un test échoue, ne panique pas : lis la sortie de haut en bas, la première ligne d'erreur est presque toujours la vraie cause, et le reste n'est que la cascade.
6. Ouvre application.properties, repère jingembed.max-tokens. Fais d'abord une prédiction : que va-t-il se passer si tu changes cette valeur ? Écris-la, puis change la valeur, relance mvn test, et compare avec ta prédiction. Ensuite, remets l'ancienne valeur ou garde la nouvelle, mais surtout : demande-toi ce que cette propriété contrôle. Si tu ne sais pas, c'est une excellente question pour le binôme.
7. Termine par trois lignes dans ton journal : ce que tu as ajouté, ce que tu as appris, ce qui t'a bloqué.

**Critère de réussite** : curl renvoie « pong » ; tous les tests passent, y compris le tien ; tu sais expliquer jingembed.max-tokens en une phrase. Tu as écrit du code qui vit dans le vrai projet : ce n'est plus le projet de l'assistant, c'est le vôtre.

**À demander au binôme** : à quoi servent les tests, concrètement, quand on modifie un projet des mois plus tard ? Et pourquoi « pong » : d'où vient cette blague du ping-pong dans l'histoire d'Internet ?

### Niveau 3 — Un outil MCP signé de ta main

L'exercice final, celui qui rassemble tout le guide : écrire un outil MCP, recompiler, repackager, et vérifier l'image que l'on distribuera au monde entier. C'est le cycle complet du métier, du code au binaire, en un seul exercice.

**Objectif** : ajouter un outil MCP « longueur » qui estime le nombre de tokens d'un texte, recompiler, repackager avec jpackage, et vérifier l'image finale.

**Prérequis** : le niveau 2 réussi, et le journal des pièges relu, surtout les pièges (b) et (d).

**Étapes** :

1. Trouve la classe où les outils MCP existants sont déclarés : cherche l'annotation @Tool ; les outils embed et similarity y sont déjà. Observe comment ils décrivent leurs paramètres et leur retour : c'est ta grammaire de référence.
2. Ajoute un outil annoté @Tool(name = "longueur") qui prend un texte en entrée et renvoie une estimation du nombre de tokens. Une règle simple et honnête : un token vaut environ quatre caractères (c'est la règle empirique des modèles de langage, surtout vraie en anglais) ; renvoie donc la longueur du texte divisée par quatre, arrondie. N'oublie pas la description de l'outil : c'est elle que les assistants liront pour décider de l'utiliser.
3. Souviens-toi du piège (b) : renvoie une String contenant du JSON, par exemple {"tokens": 12}, jamais un nombre primitif tout nu.
4. Recompile avec la recette : mvn package. Vérifie que les tests passent toujours : ton ajout ne doit rien casser d'existant.
5. Lance le serveur et vérifie que /mcp est bien exposé, et que l'outil longueur apparaît dans la liste des outils. Pour l'appeler, choisis ton moyen : un client MCP, une page de test, ou demande au binôme la façon la plus simple de vérifier.
6. Teste ton outil avec deux textes : un très court, un long. L'estimation doit grossir avec le texte, c'est tout ce qu'on lui demande. Compare tes deux résultats : le rapport entre eux a-t-il l'air cohérent avec la taille des textes ?
7. Repackager : lance la commande jpackage exacte du chapitre 2. Vérifie que target/dist/jing-embed existe, avec sa taille d'environ 217 Mo.
8. Lance l'image produite (le lanceur jing-embed.exe dans le dossier) et vérifie que /v1/healthz répond. Souviens-toi du piège (d) : si le packaging refuse « not writable » sous la sandbox, fais une pause et discutes-en avec l'assistant.

**Critère de réussite** : l'outil longueur répond une estimation raisonnable pour deux textes de tailles différentes ; l'image jpackage démarre et répond sur /v1/healthz. Tu viens de livrer ta première version à toi, de bout en bout : du code au binaire. C'est exactement le métier.

**À demander au binôme** : quelle est la différence entre mvn package et jpackage, dans la vie réelle de l'utilisateur ? Et comment un vrai comptage de tokens ferait-il mieux que ta règle des quatre caractères ?

**Après les quatre niveaux** : si tu as terminé les quatre exercices, tu as déjà un réflexe que beaucoup n'acquièrent jamais : lancer, tester, modifier, recompiler, repackager, vérifier. Les prochaines pistes, à ton rythme : activer le vrai moteur ONNX et regarder les embeddings de bge-m3 apparaître, relire le README du projet en comprenant désormais chaque ligne, et partager ton retour d'expérience avec ton binôme. Le serveur est à toi : fais-en ce que tu veux.

---

## Chapitre 5 — Le plan d'apprentissage sur 4 semaines

La régularité bat l'intensité, toujours. Deux heures par jour pendant quatre semaines valent mieux que deux week-ends de marathon ; ton cerveau consolide pendant le sommeil, pas pendant les nuits blanches. Voici le plan, semaine par semaine, avec la séance type qui va avec.

### La séance type de deux heures

| Moment | Activité | Durée |
|---|---|---|
| Début | Relire les notes de la veille et la question restée en suspens | 10 minutes |
| Milieu 1 | Étudier la partie du jour, glossaire à portée de main | 50 minutes |
| Milieu 2 | Manipuler : les exercices, casser, réparer | 50 minutes |
| Fin | Écrire trois lignes dans ton journal | 10 minutes |

Les trois lignes du journal sont non négociables : ce que j'ai appris, ce qui m'a bloqué, la question de demain. C'est ce journal qui transforme vingt séances séparées en une seule progression continue.

### Le programme semaine par semaine

| Semaine | Contenu | Manipulation |
|---|---|---|
| Semaine 1 | Partie I — Les fondations | Exercices niveau 0 et 1 |
| Semaine 2 | Partie II + le glossaire | Le jeu de cartes de révision |
| Semaine 3 | Partie III — MCP | Exercice niveau 2 |
| Semaine 4 | Partie IV — le projet | Exercice niveau 3 |

**Semaine 1** : poser les fondations. Lis la partie I à ton rythme : elle présente l'univers (l'ordinateur, Internet, les API, le terminal, les langages), sans aucun prérequis. Puis enchaîne sur les exercices de niveau 0 et 1 : lancer le serveur, le faire répondre, changer le port. Objectif de la semaine : ne plus avoir peur du terminal. Si tu finis la partie I en avance, passe le temps gagné à manipuler davantage, pas à lire la suite.

**Semaine 2** : le vocabulaire. Lis la partie II, sur l'IA, DeepSeek et les embeddings. Et surtout, fabrique le jeu de cartes du glossaire : une carte par terme, la définition au dos. Chaque jour, tire dix cartes et trie-les en trois tas : « je sais », « presque », « à revoir ». Le tas « à revoir » repasse le lendemain, c'est la répétition espacée. Ne cherche pas à tout mémoriser : vise une cinquantaine de termes solides sur la semaine ; le reste viendra par l'usage. Cette semaine muscle ta capacité à lire de la documentation sans te noyer.

**Semaine 3** : le code. Lis la partie III, sur le protocole MCP, puis attaque l'exercice de niveau 2 : ta première route, ton premier test. Objectif : toucher au code sans trembler, et découvrir que « casser » se répare en une commande. Les tests sont ton filet de sécurité : tant qu'ils sont verts, tu peux tout essayer.

**Semaine 4** : le projet dans le vrai monde. Lis la partie IV, l'histoire de Jing-Embed, son positionnement et son code, puis termine par l'exercice de niveau 3 : ton outil MCP et l'image jpackage finale. Objectif : finir la semaine avec une image fonctionnelle de 217 Mo et la sensation très concrète d'avoir livré quelque chose. C'est cette sensation-là qui te rendra accro.

### Les ressources

Aucune ressource ne remplace la manipulation : elles servent à débloquer, pas à remplacer. Cela dit, voici tes cinq refuges, à chercher par leur nom sur ton moteur de recherche :

- **OpenClassrooms** : des cours en français pour les bases de l'informatique et de la programmation. Cherche « OpenClassrooms » sur ton moteur.
- **Grafikart** : des tutoriels vidéo en français, très clairs, notamment sur le web et les outils. Cherche « Grafikart » sur ton moteur.
- **MDN Web Docs** : la référence du web, en anglais. Indispensable pour HTTP, JSON et tout ce qui touche aux navigateurs. Cherche « MDN Web Docs » sur ton moteur. Ne fuis pas l'anglais : la documentation technique est un excellent professeur d'anglais.
- **La documentation officielle de Quarkus** : la référence de ton framework. Cherche « Quarkus guides » sur ton moteur. À lire par petites touches, au moment précis où tu en as besoin.
- **modelcontextprotocol.io** : le site officiel du standard MCP, pour comprendre les serveurs, les outils et les transports. Cherche « model context protocol » sur ton moteur.

La règle d'or qui relie tout ça : une ressource se consulte avec une question précise. Ouvrir un cours « pour apprendre » sans manipuler, c'est regarder nager sans jamais entrer dans l'eau.

### Si tu décroches

C'est normal, ça arrive à tout le monde, même aux pros. Trois réflexes. D'abord, relire les notes de la veille : souvent, on décroche parce qu'on a perdu le fil, et deux minutes de relecture le renouent. Ensuite, réduire la voilure : une demi-heure de manipulation vaut mieux que zéro. Enfin, poser la question au binôme : un blocage exprimé est un blocage à moitié résolu.

Deux règles de survie. Ne saute jamais deux jours de suite : le plus dur, c'est de rouvrir le dossier. Et fixe-toi un créneau : même heure, même endroit, téléphone dans une autre pièce. Rappelle-toi aussi que tu ne révises pas pour un examen : tu construis ton propre serveur, et chaque séance laisse une trace réelle sur le disque.

Poto, tu as maintenant la boîte à outils complète : les mots pour nommer, les commandes pour agir, les pièges pour ne pas tomber deux fois, les exercices pour ancrer, et un plan pour durer. Le reste appartient à la pratique. Bon courage, et à très vite dans les logs.
