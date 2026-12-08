# Partie III — MCP : le Model Context Protocol, de A à Z

Salut, poto. Tu viens de co-créer Jing-Embed, notre serveur d'embeddings local en Java, et tu as sans doute remarqué un détail intrigant : ton serveur a deux visages. D'un côté, une API REST classique sur `/v1/embeddings`, que des programmes appellent avec des requêtes HTTP. De l'autre, un point d'entrée MCP sur `/mcp`, qui parle un langage différent, conçu pour les assistants IA. MCP, c'est le **Model Context Protocol** — littéralement « protocole de contexte pour modèles ». Cette partie du guide est consacrée à ce deuxième visage.

Je te promets une chose : aucun terme technique ne restera dans le noir. Chaque mot barbare sera expliqué à sa première apparition, chaque concept sera accompagné d'une image de la vie courante, et chaque chapitre se terminera par l'essentiel à retenir et un mini-lexique. À la fin, tu sauras non seulement ce qu'est MCP, mais aussi pourquoi ton projet a raison de le parler.

Voici la feuille de route :

| Chapitre | La question à laquelle il répond |
|---|---|
| 1 | Pourquoi brancher une IA à un outil était un cauchemar ? |
| 2 | D'où vient MCP, et sur quelle base technique repose-t-il ? |
| 3 | Qui sont les acteurs du protocole, et qu'échangent-ils ? |
| 4 | Comment une connexion se noue-t-elle, pas à pas ? |
| 5 | Par quels tuyaux les messages circulent-ils ? |
| 6 | Pourquoi le contexte explose, et pourquoi c'est grave ? |
| 7 | Qui utilise MCP en 2026, en Chine et ailleurs ? |
| 8 | Comment Jing-Embed parle-t-il MCP, concrètement ? |

C'est parti.

---

## 1. Le problème M×N : brancher chaque IA à chaque outil était un cauchemar

**Objectifs :** comprendre pourquoi intégrer des assistants IA à des outils était une usine à gaz avant MCP ; visualiser le problème M×N ; poser le vocabulaire de base des intégrations.

### Un monde sans prise universelle

Imagine un instant un monde où chaque appareil électrique aurait sa propre forme de prise. Ton grille-pain exige une fiche ronde, ton ordinateur une fiche carrée, ta lampe une fiche triangulaire. Quand tu voyages, tu trimballes une valise entière d'adaptateurs, et chaque nouvel appareil acheté t'oblige à refaire l'installation électrique. Ce monde a réellement existé : avant la normalisation, les pays, parfois les marques, imposaient leurs fiches et leurs tensions. Puis la prise universelle est arrivée — et plus tard le port USB, qui a remplacé une douzaine de connecteurs incompatibles, du port série au port parallèle. Un seul format, et tout le monde se branche.

Garde cette image en tête, poto : c'est exactement le problème que MCP vient résoudre, mais dans le monde des assistants IA.

Avant d'aller plus loin, deux définitions, sans stress. Un **assistant IA**, c'est un programme qui dialogue avec toi et qui peut agir : ChatGPT, Claude, mais aussi les agents intégrés dans les éditeurs de code, les terminaux ou les applications de bureau. Sous le capot, il y a un **grand modèle de langage** (on dit LLM, pour Large Language Model) : un programme entraîné sur d'énormes quantités de texte, capable de comprendre et de produire du langage. Un **outil**, c'est un programme qui sait faire une action précise : chercher sur le web, lire une base de données, envoyer un e-mail, calculer un embedding (un embedding, c'est une représentation d'un texte sous forme de liste de nombres — nous y reviendrons en détail au chapitre 8). Pour être utilisé, un outil expose une **API** (Application Programming Interface), c'est-à-dire un mode d'emploi technique : « pour me demander ceci, envoie telle requête à telle adresse, avec tels paramètres ».

### Le calcul qui fait mal

À partir de 2023, les modèles sont devenus assez fiables pour utiliser des outils : ChatGPT a lancé ses plugins, le mécanisme de function calling (l'appel de fonctions) s'est généralisé, et les assistants se sont mis à agir sur le monde réel. Problème : chacun avait son propre système de branchement. Les plugins de ChatGPT ne fonctionnaient que dans ChatGPT. Les mécanismes d'outils de Claude ne fonctionnaient que dans Claude. Les extensions de VS Code ne fonctionnaient que dans VS Code. Chaque plateforme fournissait son SDK — son kit de développement — et sa propre façon de décrire les outils.

Conséquence arithmétique, cruelle et simple. Suppose M assistants différents et N outils différents. Pour que chaque assistant sache utiliser chaque outil, il faut écrire un **connecteur** : un morceau de code fait sur mesure, qui traduit le langage de l'assistant en appels vers l'API de l'outil, puis retraduit les réponses. Avec 5 assistants et 20 outils, cela fait 5 × 20 = 100 connecteurs. Le problème généralisé porte un nom : le problème M×N. Et il est pire qu'il n'en a l'air, parce qu'il grandit **des deux côtés à la fois** : si le nombre d'assistants double et que le nombre d'outils double, le nombre d'intégrations quadruple. Dix assistants et cinquante outils, c'est cinq cents connecteurs ; vingt assistants et deux cents outils, c'est quatre mille.

Chaque connecteur, en plus, n'est jamais fini. Il faut gérer la description de l'outil dans le format de l'assistant, la conversion des requêtes, la conversion des résultats, les erreurs, l'authentification. Et quand l'API de l'outil change — et elle changera — tous les connecteurs de cet outil cassent en même temps. Quand un nouvel assistant apparaît, chaque éditeur d'outils doit écrire un connecteur de plus. Quand un outil disparaît, les assistants qui en dépendaient se retrouvent avec du code mort.

### Les dégâts collatéraux

Ce cauchemar d'intégrations avait des conséquences humaines et économiques, pas seulement techniques. D'abord, la **visibilité** : un éditeur d'outil consacre ses forces aux grandes plateformes ; les petits assistants sont servis en dernier, quand ils le sont. Ensuite, la **duplication** : la même logique réécrite cinq fois, dans cinq langages, avec cinq qualités différentes — et donc cinq sources de bugs. Ensuite, la **sécurité** : chaque plateforme doit auditer et revalider chaque outil séparément, ce qui ralentit tout. Enfin, l'**enfermement** : l'utilisateur reste sur la plateforme qui a le plus de plugins, et les nouveaux venus ont du mal à exister, même s'ils sont meilleurs. Un marché fragmenté profite aux gros et étouffe les petits — exactement l'inverse d'un écosystème sain.

### La sortie de secours : M+N au lieu de M×N

La réponse est une idée vieille comme l'électricité : normaliser. Si tous les assistants parlent le même langage pour utiliser les outils, et si tous les outils s'exposent de la même façon, alors chaque outil est écrit **une seule fois** et fonctionne avec tous les assistants, et chaque assistant sait utiliser tous les outils après avoir implémenté le standard une seule fois. Le nombre d'intégrations passe de M×N à M+N : chaque assistant implémente le standard une fois, chaque outil l'implémente une fois, et le marché entier se branche.

> Avant MCP, chaque nouvel assistant multipliait les connecteurs à écrire, et chaque nouvel outil multipliait les intégrations à maintenir. Après MCP, on n'écrit plus qu'une fois par côté.

C'est précisément ce standard qu'Anthropic a publié fin 2024 sous le nom de Model Context Protocol. Le chapitre suivant raconte sa naissance et la fondation technique sur laquelle il repose.

**À retenir :**
- Avant MCP, chaque assistant avait son système de plugins propriétaire : chaque outil devait développer un connecteur par assistant, soit M×N intégrations à écrire et à maintenir.
- Le problème grandit des deux côtés : si les assistants et les outils doublent, les intégrations quadruplent.
- Chaque changement d'API cassait les connecteurs existants ; les petits outils restaient invisibles et les utilisateurs s'enfermaient sur les grandes plateformes.
- La prise universelle et l'USB ont résolu le même chaos dans le monde physique : un format unique pour tout brancher.
- MCP applique cette leçon aux assistants IA : le nombre d'intégrations passe de M×N à M+N.

**Mini-lexique :**
- assistant IA : programme qui dialogue et agit grâce à un grand modèle de langage.
- grand modèle de langage : programme entraîné sur d'énormes quantités de texte, capable de comprendre et de produire du langage.
- outil : programme exposant une action précise qu'une IA peut déclencher.
- API : mode d'emploi technique permettant à un programme d'en interroger un autre.
- connecteur : code faisant le pont entre un assistant et un outil.
- SDK : kit fourni par une plateforme pour y développer des extensions.
- silo : plateforme fermée qui ne communique pas avec les autres.

---

## 2. La naissance de MCP : Anthropic, fin 2024, et l'adoption massive

**Objectifs :** situer l'apparition de MCP dans le temps ; comprendre qui l'a créé et pourquoi ; maîtriser JSON et JSON-RPC 2.0, la fondation technique du protocole.

### Qui a appuyé sur le bouton ?

MCP a été créé par **Anthropic**, l'entreprise américaine qui développe Claude, l'assistant concurrent de ChatGPT. Anthropic a été fondée en 2021 par d'anciens membres d'OpenAI, dont Dario Amodei. Fin 2024, Anthropic publie la première version du protocole, datée du 5 novembre 2024 : c'est la version 2024-11-05 dont nous reparlerons au chapitre 5. Le premier hôte MCP grand public a été Claude Desktop, l'application de bureau d'Anthropic — la preuve que le protocole fonctionnait, livrée avec le standard. Surtout, le protocole est publié en **standard ouvert** : les spécifications sont publiques, libres d'utilisation, et chacun peut proposer des améliorations.

Pourquoi eux, et pourquoi à ce moment-là ? Parce qu'Anthropic voulait que Claude puisse utiliser des outils sans dépendre d'un système de plugins privé. Plutôt que de construire un énième silo, ils ont fait le pari inverse : publier un standard que tout le monde — y compris leurs concurrents — pourrait adopter. Pari gagnant : au printemps 2025, OpenAI annonçait à son tour le support de MCP dans ses produits. Les éditeurs de code, les terminaux et des milliers de projets open source ont suivi. À vérifier pour les comptages précis, mais les registres communautaires de serveurs MCP se comptent en milliers de projets, et des kits de développement existent dans presque tous les langages, du TypeScript au Python, du Go au Java.

Ce succès tient à un phénomène bien connu : l'**effet de réseau**. La valeur d'un standard croît avec le nombre de ses utilisateurs : plus d'outils attirent plus d'assistants, qui attirent plus d'outils. Une fois la masse critique atteinte, personne n'a intérêt à créer un standard concurrent. En publiant tôt et ouvertement, Anthropic a déclenché cette boucle vertueuse.

### Ce que MCP n'est pas

Profitons-en pour dégonfler trois malentendus courants. MCP n'est pas un modèle d'intelligence artificielle : il ne pense pas, il transporte. Ce n'est pas non plus une application de chat : c'est une tuyauterie invisible entre une application et des outils. Ce n'est pas, enfin, une façon d'entraîner des modèles : il s'occupe de ce qu'un modèle voit et fait, pas de ce qu'il apprend. MCP est de la plomberie de luxe — et comme toute bonne plomberie, elle doit être standardisée, sinon chaque chantier invente ses raccords.

### JSON, le papier à lettres du web

Pour comprendre MCP, il faut d'abord comprendre JSON, car tout MCP est écrit en JSON. **JSON** (JavaScript Object Notation) est un format de texte pour représenter des données structurées : des paires clé-valeur, des listes, des nombres, du texte, des valeurs vraies ou fausses. Exemple :

```json
{
  "nom": "Jing-Embed",
  "port": 8848,
  "outils": ["embed", "similarity"],
  "local": true
}
```

C'est lisible par un humain, et surtout c'est compris par tous les langages de programmation : Java, Python, JavaScript, Go... Un programme qui reçoit ce texte peut le transformer en objets internes en une ligne de code. JSON est devenu le papier à lettres du web moderne : presque toutes les API échangent leurs messages dans ce format. Un format de texte a aussi un avantage décisif pour le débogage : tu peux toujours l'ouvrir et le lire, toi, sans outil spécial.

### JSON-RPC 2.0 : la fiche de commande du restaurant

JSON est un format. **JSON-RPC 2.0** est une convention d'utilisation de ce format pour demander à un programme distant d'exécuter une action. RPC signifie Remote Procedure Call : un appel de procédure à distance. L'idée : appeler une fonction qui tourne sur un autre programme comme si elle était locale.

La convention est simple, et elle tient en une fiche de commande de restaurant. Quand tu commandes, tu remplis trois cases : le numéro de ta table, le plat, et les précisions éventuelles. Le serveur revient avec le plat, ou avec une excuse si le plat manque. En JSON-RPC :

- Le numéro de table, c'est l'identifiant `id` : il permet d'associer chaque réponse à sa demande, même quand plusieurs demandes sont en vol en même temps.
- Le plat, c'est la **méthode** (`method`) : le nom de l'action demandée, par exemple `tools/call`.
- Les précisions, ce sont les **paramètres** (`params`) : un objet JSON avec les détails.

Une demande est donc un objet JSON avec ces champs, plus le champ `jsonrpc` qui annonce la version de la convention :

```json
{
  "jsonrpc": "2.0",
  "id": 1,
  "method": "additionner",
  "params": { "a": 2, "b": 3 }
}
```

La réponse reprend le même `id` et livre le résultat :

```json
{
  "jsonrpc": "2.0",
  "id": 1,
  "result": 5
}
```

En cas de problème, la réponse contient un objet `error` avec un code et un message, à la place de `result`. Et il existe un troisième type de message : la **notification**, une demande sans `id`, à laquelle personne ne répond. C'est le « je te signale ceci, pas besoin d'accuser réception ».

Pourquoi ce choix comme fondation de MCP ? Parce que JSON-RPC 2.0 est simple, éprouvé (sa spécification date de 2010), indépendant du langage, et surtout **indépendant du transport** : les mêmes messages peuvent circuler sur un tuyau local, sur HTTP, ou sur une connexion WebSocket (une connexion bidirectionnelle permanente entre deux programmes), sans rien changer au contenu. C'est exactement la propriété qu'il fallait pour un standard destiné à connecter toutes sortes d'assistants à toutes sortes d'outils.

> MCP n'est pas un nouveau langage de programmation : c'est une convention de dialogue, posée sur un format (JSON) et une grammaire d'échange (JSON-RPC 2.0).

**À retenir :**
- MCP a été créé par Anthropic (l'entreprise derrière Claude) et publié fin 2024, avec une première version datée du 5 novembre 2024.
- Publié en standard ouvert, il a été massivement adopté dès 2025, y compris par OpenAI, grâce à l'effet de réseau.
- MCP n'est pas un modèle, ni une application : c'est une tuyauterie standardisée entre une application et des outils.
- JSON est un format de données textuel, compris par tous les langages et lisible par les humains.
- JSON-RPC 2.0 est la convention qui permet de demander une action à distance : méthode, paramètres, identifiant, résultat ou erreur.
- Une notification est un message sans identifiant et sans réponse attendue.

**Mini-lexique :**
- JSON : format texte de données structurées, lisible par les humains et les machines.
- JSON-RPC 2.0 : convention d'appel de procédure à distance fondée sur JSON.
- méthode : nom de l'action demandée dans un message JSON-RPC.
- notification : message JSON-RPC sans identifiant, sans réponse attendue.
- standard ouvert : spécification publique, libre d'utilisation et de contribution.
- effet de réseau : phénomène par lequel la valeur d'un standard croît avec le nombre de ses utilisateurs.
- registre : annuaire communautaire répertoriant des projets (ici, des serveurs MCP).

---

## 3. Anatomie du protocole : hôte, client, serveur — et ce qu'ils s'échangent

**Objectifs :** identifier les trois acteurs d'une session MCP ; comprendre les trois primitives (outils, ressources, prompts) et qui les contrôle ; découvrir les capabilities et le sens de circulation des messages.

### Trois acteurs, des rôles précis

Une connexion MCP met en scène trois rôles, que les débutants confondent souvent :

- L'**hôte** : c'est l'application dans laquelle vit l'assistant IA. Claude Desktop, Cline (une extension de VS Code), ou plus tard peut-être notre routeur : ce sont des hôtes. L'hôte gère l'interface, la conversation, et surtout le modèle de langage.
- Le **client** : c'est le petit module logiciel, à l'intérieur de l'hôte, qui maintient une connexion avec un serveur MCP. Un hôte peut embarquer plusieurs clients — un par serveur connecté.
- Le **serveur** : c'est le programme qui expose des capacités à l'extérieur. Jing-Embed, quand il tourne avec son point d'entrée `/mcp`, est un serveur MCP.

Imagine un immeuble de bureaux. L'immeuble, c'est l'hôte : il héberge tout le monde. Dans chaque bureau, une ligne téléphonique dédiée : c'est le client — une ligne par correspondant. Au bout du fil, le service que tu appelles : c'est le serveur. L'immeuble peut avoir plusieurs lignes vers plusieurs services, mais chaque ligne n'appelle qu'un seul service. Et surtout, le dialogue ne circule jamais directement entre deux serveurs : tout passe par l'hôte, qui décide ce qui se dit, à qui, et dans quel ordre.

### Les trois primitives : outils, ressources, prompts

Tout ce qu'un serveur MCP expose appartient à trois familles, appelées **primitives** — les briques de base du dialogue :

- Les **outils** : des actions que le modèle peut déclencher. C'est le **modèle** qui décide, pendant la conversation, d'appeler un outil ou non. `embed` et `similarity` sont des outils.
- Les **ressources** : des données que le modèle peut lire — fichiers, documents, enregistrements de base de données. C'est l'**application** (l'hôte) qui décide de les attacher à la conversation.
- Les **prompts** : des modèles de texte paramétrables, comme des formulaires à trous (« résume ce document : {document} »). C'est l'**utilisateur** qui décide de les déclencher.

La distinction clé, c'est **qui décide**. L'outil est déclenché par le modèle, la ressource par l'application, le prompt par l'humain. Cette symétrie a l'air anodine ; elle est pourtant au cœur du design de MCP, parce qu'elle recouvre les trois façons dont un assistant se nourrit : agir, lire, demander.

| Primitive | Nature | Qui décide ? | Exemple |
|---|---|---|---|
| Outil | Action | Le modèle | `similarity`, `embed`, rechercher sur le web |
| Ressource | Donnée à lire | L'application (l'hôte) | Un fichier de configuration, un journal de logs |
| Prompt | Texte à trous | L'utilisateur | « Résume ce document : {fichier} » |

Tous les serveurs n'implémentent pas les trois familles. Beaucoup — dont Jing-Embed — n'exposent que des outils, parce qu'un serveur d'embeddings n'a ni documents à fournir ni modèles de texte à proposer : il a des calculs à exécuter. Le protocole n'exige rien : il laisse chaque serveur choisir ce qui a du sens pour lui.

### Les capabilities : ce que chacun sait faire

Tous les serveurs ne savent pas tout faire, et tous les clients non plus. Un serveur peut n'exposer que des outils ; un client peut refuser de gérer les ressources. Pour éviter les malentendus, chaque partie déclare ses **capabilities** (ses capacités) au moment de la connexion : une liste structurée de ce qu'elle supporte. On y trouve les trois primitives, mais aussi des fonctions transverses : la journalisation (logging), ou le **sampling**, une capacité par laquelle le serveur peut demander au client de faire générer du texte par le modèle — c'est-à-dire une complétion déclenchée du côté serveur, et non du côté utilisateur.

Si les deux parties déclarent une même capability, la fonction est utilisable ; sinon, elle est simplement ignorée. Ce système de négociation permet au protocole d'évoluer sans casser les anciens acteurs : un vieux serveur et un client récent se comprennent sur le terrain commun, et inversement.

### Qui parle à qui ?

Reste une question pratique : dans quel sens circulent les messages ? Les **demandes** (avec un identifiant, qui exigent une réponse) et les **notifications** (sans identifiant) peuvent circuler dans les deux sens, avec une nuance : seules les demandes du client vers le serveur existent dans tous les cas ; les demandes du serveur vers le client n'existent que si la capability correspondante (comme le sampling) a été négociée.

| Sens | Type de message | Exemple |
|---|---|---|
| Client vers serveur | Demande | `tools/call` |
| Client vers serveur | Notification | `notifications/initialized` |
| Serveur vers client | Réponse | Résultat de `tools/call` |
| Serveur vers client | Notification | `notifications/resources/updated` |
| Serveur vers client | Demande (si sampling) | `sampling/createMessage` |

Tu vois la mécanique, poto : des acteurs aux rôles précis, trois familles de contenu, une négociation à l'ouverture, et des messages qui circulent dans les deux sens. Il reste à voir comment une connexion se noue concrètement — c'est le chapitre suivant.

**À retenir :**
- Une session MCP met en jeu trois rôles : l'hôte (l'application), le client (la connexion) et le serveur (les capacités).
- Le dialogue ne circule jamais entre deux serveurs : tout transite par l'hôte.
- Les trois primitives sont les outils (actions, décidées par le modèle), les ressources (données, choisies par l'application) et les prompts (modèles, déclenchés par l'utilisateur).
- Les capabilities sont les déclarations de ce que chaque partie sait faire ; les fonctions non déclarées des deux côtés sont ignorées.
- Les demandes et les notifications circulent dans les deux sens, les demandes serveur vers client n'existant que si négociées.

**Mini-lexique :**
- hôte : application qui héberge l'assistant IA et ses connexions MCP.
- client : module logiciel qui maintient une connexion avec un serveur MCP.
- serveur : programme qui expose des capacités (outils, ressources, prompts).
- primitive : brique de base du protocole (outil, ressource, prompt).
- capability : capacité déclarée par une partie lors de la connexion.
- sampling : capacité permettant au serveur de demander une génération de texte au modèle.
- logging : journalisation des événements d'une session.

---

## 4. Le handshake : initialize, initialized, et le début d'une session

**Objectifs :** comprendre le rituel d'ouverture d'une connexion MCP ; savoir lire un échange initialize/initialized en JSON ; découvrir les sessions et les codes d'erreur JSON-RPC.

### L'arrivée à l'hôtel

Avant de travailler ensemble, deux programmes doivent se présenter, se mettre d'accord et échanger leurs cartes de visite. Ce rituel s'appelle le **handshake** — littéralement « poignée de main » — et tous les protocoles réseau en ont un, comme deux inconnus qui se serrent la main avant de négocier.

Imagine ton arrivée à l'hôtel, poto. À la réception, tu donnes ton nom, tu précises que tu veux une chambre non-fumeur (tes préférences, tes capabilities), et tu indiques la langue que tu parles (ta version du protocole). La réception te répond : voici ta clé de chambre (la session), voici les services de l'hôtel (les capabilities du serveur) et les consignes (les instructions). Tu réponds « très bien, c'est noté ». Ce n'est qu'ensuite que tu peux utiliser la piscine. Le handshake MCP se déroule exactement comme ça, en trois temps.

### Les trois temps du handshake

**Temps 1 : la demande `initialize`.** Le client envoie une demande JSON-RPC classique, avec un identifiant, dans laquelle il déclare la version du protocole qu'il parle, ses capabilities, et son identité :

```json
{
  "jsonrpc": "2.0",
  "id": 1,
  "method": "initialize",
  "params": {
    "protocolVersion": "2025-03-26",
    "capabilities": {},
    "clientInfo": {
      "name": "mon-assistant",
      "version": "1.0.0"
    }
  }
}
```

**Temps 2 : la réponse du serveur.** Le serveur répond avec le même identifiant. Il confirme la version qu'il parlera — c'est la **négociation de version** : le serveur doit répondre avec une version qu'il supporte ; s'il ne supporte pas celle proposée, il répond par une erreur et la connexion s'arrête là. Il déclare ses propres capabilities, se présente, et peut glisser des `instructions`, un texte libre destiné à l'utilisateur :

```json
{
  "jsonrpc": "2.0",
  "id": 1,
  "result": {
    "protocolVersion": "2025-03-26",
    "capabilities": {
      "tools": {}
    },
    "serverInfo": {
      "name": "jing-embed",
      "version": "0.2.0-SNAPSHOT"
    },
    "instructions": "Serveur d'embeddings local. Outils disponibles : embed, similarity."
  }
}
```

**Temps 3 : la notification `initialized`.** Le client accuse réception par une notification — un message sans identifiant, sans réponse attendue :

```json
{
  "jsonrpc": "2.0",
  "method": "notifications/initialized"
}
```

Ce temps 3 a un rôle bien précis : il évite une course de vitesse. Tant que le client n'a pas reçu la réponse du serveur, il ne sait pas si le serveur va l'accepter. La notification `initialized` dit : « j'ai bien reçu ta réponse, je suis prêt, tu peux commencer à me parler. » Certains serveurs refusent de répondre aux demandes qui arriveraient avant cette notification. Après elle, la session est ouverte : le client peut appeler `tools/list` pour découvrir les outils du serveur, puis `tools/call` pour les exécuter.

### Les sessions : un cadre avec un état

Une fois le handshake terminé, une **session** existe : un cadre dans lequel le serveur peut garder un état — la version négociée, des fichiers ouverts, des caches, des abonnements. La façon dont une session est matérialisée dépend du transport (chapitre suivant) : sur une connexion locale, c'est simplement le processus ; sur HTTP, c'est un identifiant de session transmis dans les en-têtes (ces métadonnées qui accompagnent chaque requête HTTP, détaillées au chapitre 5). Ce qui compte pour l'instant : le handshake crée un contexte, et tous les échanges suivants s'y réfèrent.

### Les erreurs standardisées et le ping

Comme tout protocole sérieux, JSON-RPC prévoit des codes d'erreur normalisés. Si le client appelle une méthode inconnue, par exemple `tools/cal` avec une faute de frappe, le serveur répond :

```json
{
  "jsonrpc": "2.0",
  "id": 2,
  "error": {
    "code": -32601,
    "message": "Method not found"
  }
}
```

| Code | Signification |
|---|---|
| -32700 | JSON illisible (erreur de syntaxe) |
| -32600 | Requête invalide (structure non conforme) |
| -32601 | Méthode inconnue du serveur |
| -32602 | Paramètres invalides |
| -32000 à -32099 | Erreurs applicatives propres au serveur |

Ces codes ne sont pas là pour te punir : ce sont des panneaux de signalisation standardisés, qui permettent aux clients de réagir automatiquement — réessayer, corriger, ou prévenir l'utilisateur. MCP ajoute d'ailleurs un dernier rituel de politesse : la méthode `ping`, qui ne fait rien d'autre que vérifier que la ligne est toujours vivante. Le client envoie `{"jsonrpc": "2.0", "id": 4, "method": "ping"}` et attend un résultat vide en retour. C'est le « tu es toujours là ? » des machines.

**À retenir :**
- Le handshake est le rituel d'ouverture : demande `initialize`, réponse du serveur, notification `initialized`.
- La version du protocole est négociée pendant ce rituel ; sans accord, la connexion s'arrête.
- La notification `initialized` évite la course de vitesse : elle signale que le client est prêt.
- Une session est créée par le handshake ; les échanges suivants s'y réfèrent.
- JSON-RPC définit des codes d'erreur standardisés, comme -32601 pour une méthode inconnue, et MCP ajoute un `ping` de courtoisie.

**Mini-lexique :**
- handshake : rituel d'échange initial entre deux programmes qui se connectent.
- initialize : demande JSON-RPC par laquelle le client se présente et propose une version.
- initialized : notification par laquelle le client signale qu'il est prêt.
- négociation de version : accord entre client et serveur sur la version du protocole à parler.
- session : cadre des échanges après le handshake, pouvant porter un état.
- erreur JSON-RPC : réponse avec un code et un message normalisés en cas d'échec.

---

## 5. Les transports : stdio, HTTP/SSE, Streamable HTTP et le mode stateless

**Objectifs :** comprendre que MCP voyage par des tuyaux différents ; distinguer les quatre transports historiques et leurs usages ; savoir lequel notre serveur utilise et pourquoi.

### Un même message, plusieurs tuyaux

Les messages MCP sont du JSON-RPC : ils ne disent rien sur la façon de les transporter. Un même message peut voyager par un tuyau local ou par le réseau — comme une même lettre peut être livrée à pied, à vélo ou par avion : le contenu ne change pas, le moyen de livraison si. En MCP, ces moyens de livraison s'appellent les **transports**, et ils ont une histoire en quatre épisodes. Les trois derniers portent chacun la date de la version du protocole qui les a introduits : 2024-11-05, 2025-03-26 et 2026-07-28.

### stdio : le tuyau local, simple et robuste

Le premier transport, et le plus simple, s'appelle **stdio** — contraction de standard input/output, l'entrée et la sortie standard d'un programme. C'est le canal par lequel un programme de terminal lit ce que tu tapes et affiche ce qu'il calcule.

En MCP sur stdio, le client **lance lui-même le serveur comme processus enfant**, sur la même machine. Les messages JSON-RPC circulent alors sur stdin (du client vers le serveur) et sur stdout (du serveur vers le client), un message JSON par ligne. Pas de réseau, pas de port, pas de mot de passe : la connexion est implicitement privée, et la session vit aussi longtemps que le processus. Si le serveur plante, la connexion meurt avec lui — c'est même un avantage : pas d'état fantôme qui traîne.

C'est le transport des outils locaux et des applications de bureau. La configuration typique d'un hôte ressemble à ceci :

```json
{
  "mcpServers": {
    "fichiers": {
      "command": "npx",
      "args": ["-y", "@modelcontextprotocol/server-filesystem", "C:\\chemin\\vers\\mes\\documents"],
      "env": {}
    }
  }
}
```

Ici, l'hôte lance la commande `npx` avec ces arguments, branche stdin et stdout, et le dialogue peut commencer. C'est simple et robuste, mais cela suppose que le serveur soit installable et lançable sur la machine de l'utilisateur. Pour nous, la leçon est directe : c'est exactement pour cela que Jing-Embed est distribué en un seul fichier exécutable (notre fat-jar, puis l'image jpackage) — un serveur qu'un hôte peut lancer en une commande est un serveur que les gens branchent. Notre extension actuelle, quarkus-mcp-server-http, se concentre sur HTTP ; un mode stdio est à vérifier pour l'avenir.

### HTTP/SSE : le premier pas vers le web (2024-11-05)

La première version de MCP (datée du 5 novembre 2024) a apporté un transport réseau : HTTP avec **SSE**. HTTP, tu connais : c'est le protocole des pages web, fondé sur des demandes (requests) et des réponses (responses). SSE signifie Server-Sent Events : une technique où le serveur, après une réponse HTTP qu'il ne clôt jamais, envoie au client un flux continu de messages texte. C'est un canal à sens unique : du serveur vers le client. Un flux SSE ressemble à ceci :

```text
event: message
data: {"jsonrpc":"2.0","method":"notifications/resources/updated"}

```

Le transport HTTP/SSE utilise donc **deux canaux** : le client ouvre une connexion SSE en lecture (il s'abonne aux messages du serveur), et il envoie ses propres messages JSON-RPC par des requêtes HTTP classiques vers une deuxième adresse, que le serveur lui annonce au début du flux. Pour l'époque, c'était une révolution : un serveur MCP pouvait vivre sur une autre machine, être partagé, et être joignable par simple URL.

Mais ce transport a vieilli vite. Deux adresses à gérer, un flux longue durée qui se heurte aux proxies (ces intermédiaires réseau qui relaient le trafic) et aux pare-feux d'entreprise, des limitations chez certains hébergeurs : l'expérience était fragile. D'où l'étape suivante.

### Streamable HTTP : le mode moderne (2025-03-26)

La version du 26 mars 2025 a remis les choses à plat avec le **Streamable HTTP**. Le principe : **une seule adresse pour tout**. Le client envoie ses messages JSON-RPC par de simples requêtes HTTP POST vers cette adresse, et le serveur répond :

- soit par une réponse JSON classique, comme une API normale ;
- soit, si le client a annoncé qu'il accepte un flux (avec l'en-tête `Accept: text/event-stream`), par un flux SSE dans lequel le serveur peut glisser plusieurs messages, y compris des notifications qu'il déclenche lui-même.

La session est identifiée par un en-tête HTTP (`Mcp-Session-Id`) que le serveur attribue lors du handshake et que le client répète ensuite à chaque requête. Pour l'infrastructure, ce transport est un bonheur : des requêtes POST ordinaires, qui passent partout, se mettent en cache, se répartissent entre machines — tout en gardant la possibilité du flux quand c'est utile.

C'est ce transport que Jing-Embed utilise sur `http://127.0.0.1:8848/mcp` : une adresse unique, des POST JSON-RPC, et le support du flux pour les notifications. Le chapitre 8 décortique un échange complet sur cette adresse.

### Le mode stateless : sans session du tout (2026-07-28)

Dernier épisode en date : la version du 28 juillet 2026 introduit un **mode stateless** — littéralement « sans état ». Dans les transports précédents, une session lie les requêtes successives : le serveur peut se souvenir de choses d'une requête à l'autre. En mode stateless, cette mémoire est interdite : chaque requête doit se suffire à elle-même, et le serveur ne doit rien supposer de ce qui s'est passé avant.

Pourquoi s'infliger ça ? Parce que les sessions sont des entraves quand on passe à l'échelle. Une session attachée à une machine interdit de répartir librement les requêtes entre plusieurs machines — ce qu'on appelle l'équilibrage de charge, le fait de répartir le trafic sur un parc de serveurs. Une session oubliée consomme de la mémoire. Une session interrompue laisse des états fantômes. Un serveur stateless peut être dupliqué, distribué, mis en veille, sans rien casser : n'importe quelle requête peut être traitée par n'importe quelle copie du serveur, ce qui est idéal pour le cloud et l'informatique sans serveur. Les détails exacts de la négociation de ce mode sont à vérifier dans la spécification de juillet 2026 — c'est tout récent — mais la philosophie est claire : plus le protocole s'industrialise, moins il tolère les souvenirs.

### Le tableau récapitulatif

| Transport | Version du protocole | Canal | Session | Usage typique |
|---|---|---|---|---|
| stdio | Depuis l'origine | Processus local (stdin/stdout) | Le processus lui-même | Outils locaux, applications de bureau |
| HTTP/SSE | 2024-11-05 | Deux adresses (flux SSE + POST) | En-tête HTTP | Anciens serveurs web ; à éviter pour du neuf |
| Streamable HTTP | 2025-03-26 | Une adresse (POST, flux en option) | En-tête `Mcp-Session-Id` | Serveurs web modernes, comme Jing-Embed |
| Mode stateless | 2026-07-28 | Même canal, sans session | Aucune | Grandes flottes, cloud, sans serveur |

**À retenir :**
- Le transport est le tuyau qui achemine les messages JSON-RPC ; le contenu ne change pas d'un transport à l'autre.
- stdio fait tourner le serveur comme processus local : simple et privé, mais limité à la machine.
- HTTP/SSE (2024-11-05) a ouvert le web, au prix d'un double canal fragile face aux proxies et pare-feux.
- Streamable HTTP (2025-03-26) unifie tout sur une seule adresse ; c'est le choix moderne, et celui de Jing-Embed.
- Le mode stateless (2026-07-28) supprime les sessions pour faciliter la mise à l'échelle et le cloud.

**Mini-lexique :**
- transport : moyen par lequel les messages JSON-RPC sont acheminés.
- stdio : entrée/sortie standard d'un programme, utilisée comme canal MCP local.
- processus enfant : programme lancé par un autre programme, qui le contrôle.
- SSE : flux HTTP à sens unique, du serveur vers le client.
- endpoint : adresse à laquelle un service écoute.
- en-tête HTTP : métadonnée accompagnant une requête ou une réponse HTTP.
- stateless : sans état ; chaque requête se suffit à elle-même.

---

## 6. Le problème du contexte qui explose : 66 000 tokens par requête

**Objectifs :** comprendre ce qu'est le contexte d'un modèle et pourquoi il est limité ; saisir pourquoi les définitions d'outils coûtent cher ; découvrir la mesure smartmcp-router (66 000 → 1 600 tokens) et le phénomène lost-in-the-middle ; voir pourquoi c'est LE problème qui a motivé notre projet.

### La mémoire de travail du modèle

Un grand modèle de langage ne lit pas ton message isolément : il lit tout un **contexte** — le fil complet de ce qui a été dit, plus les instructions système, plus tout ce qu'on lui injecte. Ce contexte a une limite de taille, la **fenêtre de contexte**, mesurée en **tokens**. Un token, c'est un morceau de mot : en gros, un mot courant vaut un à deux tokens (en anglais, environ trois quarts de mot par token ; en français, un peu moins — l'ordre de grandeur suffit pour la suite). Une fenêtre de 128 000 tokens contient donc l'équivalent d'un roman court.

Le piège, c'est que le modèle n'a **aucune mémoire entre deux requêtes**. À chaque nouveau message, tout le contexte doit être renvoyé intégralement. Tu n'envoies pas un ajout : tu renvoies le roman entier, à chaque fois. Tout ce qui vit dans le contexte coûte donc trois choses, à chaque requête : de l'argent (les fournisseurs facturent les tokens en entrée), du temps (plus il y a de texte à lire, plus la réponse est lente — c'est la **latence**), et de la qualité (nous y venons).

### Ce qui remplit le contexte : les définitions d'outils

Pour qu'un modèle puisse utiliser un outil, il faut lui en fournir le mode d'emploi : le nom de l'outil, sa description, et le **schéma de ses paramètres** (quels champs, quels types, lesquels sont obligatoires). Ce mode d'emploi s'appelle une **définition d'outil**. Une définition bien faite, c'est quelques centaines de tokens. Multiplie par le nombre d'outils, et par le fait que tout est réinjecté à chaque requête : la facture grimpe vite.

Et les résultats d'outils aggravent le problème. Quand le modèle appelle un outil, la réponse brute est recopiée dans le contexte pour qu'il puisse la lire. Un outil qui renvoie un gros document, ou pire un vecteur (une simple liste de nombres) de 1 024 valeurs, fait grossir le contexte d'un coup. Pire encore : un agent qui enchaîne dix appels d'outils, c'est dix allers-retours, et à chaque aller-retour le contexte complet repart — définitions comprises. Le coût se multiplie par le nombre de pas de l'agent.

Le résultat, c'est le scénario que notre projet a pris au sérieux : des hôtes connectés à de nombreux serveurs MCP, chacun exposant des dizaines d'outils, et des requêtes où les définitions occupent plus de place que la conversation elle-même. Le projet smartmcp-router — un routeur qui filtre les outils avant de les présenter au modèle — a mesuré un cas réel parlant : **8 serveurs MCP connectés, 224 outils au total, et environ 66 000 tokens de définitions d'outils injectés à chaque requête**. Après filtrage, il n'en reste qu'environ 1 600 : les outils réellement pertinents pour la demande en cours.

| Situation | Définitions injectées par requête |
|---|---|
| Sans filtrage (8 serveurs, 224 outils) | ≈ 66 000 tokens |
| Avec filtrage intelligent | ≈ 1 600 tokens |
| Économie | ≈ 97,5 % |

66 000 tokens, c'est un petit roman de 50 000 mots glissé dans chaque requête, pour que le modèle choisisse un outil parmi 224. Tu vois le tableau, poto : ce n'est pas un détail technique, c'est un gouffre à argent et à latence. Faisons le calcul en ordre de grandeur : à 1 dollar le million de tokens en entrée (un tarif courant, à vérifier selon le fournisseur), une requête chargée de 66 000 tokens de définitions coûte environ 0,066 dollar rien que pour elles. Mille requêtes par jour, c'est environ 66 dollars par jour dépensés uniquement pour décrire des outils — avant même que le modèle ait commencé à travailler sur ta vraie demande.

### La qualité en prend un coup : lost-in-the-middle

Le coût n'est pas que financier. Des chercheurs ont montré dès 2023 un phénomène surnommé **lost-in-the-middle** (« perdu au milieu ») : les modèles lisent bien le début et la fin de leur contexte, et beaucoup moins bien le milieu. Plus le contexte est long, plus la zone floue du milieu est vaste.

Imagine la carte d'un restaurant de 300 pages, en dix langues. Le serveur — le modèle — a sous les yeux ton plat à la page 1 (la demande récente) et le dessert à la page 300 (les derniers résultats). Le plat que tu cherches vraiment, la consigne importante, la réponse de l'outil clé : tout ça flotte quelque part entre la page 40 et la page 260, dans la brume. Résultat : des oublis, des confusions d'outils, des appels redondants — qui à leur tour remplissent le contexte, et ainsi de suite. C'est une boucle vicieuse : un contexte trop chargé rend le modèle moins précis, et un modèle moins précis charge davantage le contexte.

> La meilleure définition d'outil est celle qu'on n'a pas besoin d'injecter.

### Pourquoi c'est LE problème qui a motivé notre projet

Ce problème explique directement deux choix de Jing-Embed. D'abord, la **sobriété** : notre serveur expose deux outils, `embed` et `similarity`, avec des définitions courtes et des résultats légers. Un score de similarité tient en quelques caractères ; un vecteur de 1 024 nombres, non — d'où l'intérêt, pour un agent, de demander `similarity` plutôt que de récupérer des vecteurs bruts et de les recopier dans le contexte.

Ensuite, l'ambition du **filtrage** : le vrai remède aux 66 000 tokens, c'est de sélectionner les outils pertinents avant l'injection. Le filtrage par mots-clés (comme BM25, dont nous parlerons au chapitre 7) est une première étape ; le filtrage sémantique par embeddings — trouver les outils dont le **sens** correspond à la demande, pas seulement les mots — est l'étape suivante. Et ça, c'est précisément ce qu'un moteur d'embeddings local sait faire. Autrement dit : notre brique de vecteurs est aussi la brique qui permettra, demain, de désengorger le contexte des agents. Voilà pourquoi un serveur d'embeddings a sa place au cœur de l'écosystème MCP, et pas seulement dans les pipelines classiques de recherche.

**À retenir :**
- Le contexte d'un modèle est limité (fenêtre mesurée en tokens) et intégralement renvoyé à chaque requête : tout ce qu'on injecte coûte cher, à chaque fois.
- Chaque outil connecté ajoute sa définition (nom, description, schéma) dans chaque requête, et chaque résultat d'outil y est recopié.
- smartmcp-router a mesuré 8 serveurs / 224 outils ≈ 66 000 tokens de définitions par requête, ramenés à ≈ 1 600 par filtrage (≈ 97,5 % d'économie).
- Le phénomène lost-in-the-middle montre que la qualité baisse quand le contexte s'allonge : le milieu devient flou.
- Jing-Embed répond à ce problème par la sobriété (outils courts, résultats légers) et par sa vocation de filtrage sémantique futur.

**Mini-lexique :**
- token : morceau de mot, unité de mesure du texte pour les modèles.
- contexte : ensemble des textes soumis au modèle lors d'une requête.
- fenêtre de contexte : taille maximale du contexte accepté par un modèle.
- définition d'outil : mode d'emploi d'un outil (nom, description, schéma des paramètres).
- schéma de paramètres : description structurée des champs attendus par un outil.
- latence : délai de réponse d'un système.
- filtrage sémantique : sélection fondée sur le sens, pas seulement sur les mots.

---

## 7. L'écosystème en 2026 : clients, « Frère Baleine », passerelles et routeurs

**Objectifs :** cartographier les acteurs qui utilisent MCP en 2026 ; connaître l'histoire de Hunter Bound, dit « Frère Baleine », et la leçon qu'elle contient ; comprendre le rôle de New API et de mcpproxy-go ; situer Jing-Embed dans le paysage.

### L'orchestre

Pense à un orchestre symphonique. Les musiciens sont nombreux, les instruments variés, et pourtant ils jouent ensemble parce qu'ils partagent une partition et des règles communes. L'écosystème MCP ressemble à ça : la partition, c'est le protocole ; les musiciens, ce sont les hôtes et les clients ; les instruments, les serveurs. Et il y a des rôles de coulisses : la régie son, la billetterie, le chef d'orchestre. Ce chapitre présente les musiciens et la coulisse — avec, en vedette, un chef d'orchestre reconverti dont l'histoire en dit long sur la Chine.

### Les clients : Claude Code, Cline, Trae

Côté clients — au sens strict ce sont des hôtes qui embarquent un client MCP, mais tout le monde les appelle « clients MCP » — trois noms dominent les discussions en 2026.

**Claude Code** est l'agent d'Anthropic en ligne de commande : il vit dans ton terminal, lit ton projet, et peut appeler des serveurs MCP pour agir sur tes fichiers, tes bases de données ou tes outils métier. Lancé en 2025, il a popularisé l'idée de l'agent de code piloté par MCP, que l'on pilote au clavier comme un copilote bavard et travailleur.

**Cline** est une extension open source de VS Code (elle s'appelait auparavant Claude Dev), très appréciée des développeurs qui veulent garder l'œil sur ce que fait l'agent : chaque action est visible et approuvable dans l'éditeur. Elle gère aussi bien les serveurs locaux (stdio) que les serveurs distants (HTTP) — c'est l'exemple que nous utiliserons au chapitre 8 pour connecter Jing-Embed.

**Trae** est l'IDE d'IA de ByteDance, l'entreprise derrière TikTok. Il intègre lui aussi MCP, avec des spécificités selon les versions — à vérifier selon la version précise que tu utilises.

À ces trois-là s'ajoutent des dizaines d'autres clients : applications de bureau, assistants de terminal, IDE chinois. Le point commun : tous parlent MCP, donc tous peuvent parler à Jing-Embed sans que nous ayons à écrire une seule ligne par client. C'est le M+N du chapitre 1, en vrai.

### Hunter Bound, dit « Frère Baleine » : l'histoire de CodeWhale

Voici une histoire qui circule dans la communauté chinoise, que je te raconte avec ce que nous avons pu vérifier — les grandes lignes sont fiables, les détails biographiques précis sont à vérifier. **Hunter Bound** est un Américain au parcours inhabituel : il a étudié le droit, puis a été **chef d'orchestre**, avant de se jeter dans l'outillage pour l'intelligence artificielle. Il est le créateur de **CodeWhale**, un terminal qui permet de discuter avec les modèles de DeepSeek — l'entreprise chinoise dont les modèles, excellents et bon marché, ont conquis la planète début 2025. À une époque où l'accès aux modèles de DeepSeek se faisait surtout par le web et l'API (le détail de ses applications officielles à vérifier), CodeWhale a apporté une interface de terminal soignée pour parler au modèle. Son nom chinois, 鲸鱼哥 — « Jing Yu Ge », littéralement « Grand Frère Baleine » — lui a valu le surnom anglais de « Whale Bro ». Savoir si CodeWhale parle MCP aujourd'hui : à vérifier.

Ce qui a rendu Hunter Bound adoré des développeurs chinois tient en trois gestes, et ils ne sont pas anodins. D'abord, il a écrit sa documentation en **mandarin** : un développeur occidental qui documente en chinois, c'est rare, et c'est perçu comme une marque de respect envers son public. Ensuite, il a fourni des **miroirs** : en Chine, accéder à GitHub ou à certains hébergeurs étrangers est lent, parfois impossible ; un miroir, c'est une copie hébergée sur une plateforme chinoise, qui se télécharge vite et sans blocage. Enfin, il a été présent là où la communauté vit réellement : sur **WeChat**, l'application de messagerie qui sert aussi de réseau professionnel aux développeurs chinois. Résultat : un Américain ex-étudiant en droit et ex-chef d'orchestre est devenu une figure de la communauté dev chinoise.

La leçon pour nous est directe, et elle recoupe notre plan de lancement : pour que Jing-Embed trouve son public en Chine, il faut le même trio — documentation en chinois, miroirs sur Gitee et GitCode, poids de modèles sur ModelScope — et une présence dans les communautés (HelloGitHub, OSCHINA, V2EX). La technique ne suffit jamais ; la langue et l'accessibilité font l'adoption. Hunter Bound l'a prouvé avant nous.

### New API : la passerelle dominante en Chine

En coulisse, la Chine utilise massivement des **passerelles** (gateways) pour accéder aux modèles. New API — anciennement One API, écrit en Go — est la passerelle dominante : un point d'entrée unique qui présente une interface compatible OpenAI, et qui répartit les demandes vers de nombreux fournisseurs en amont (DeepSeek, Moonshot, OpenAI, et bien d'autres). Elle gère les clés d'API, les quotas et la facturation. Pourquoi les passerelles sont-elles si importantes en Chine ? Parce que payer directement des API étrangères y est compliqué (moyens de paiement, conformité, latence), et que les fournisseurs domestiques sont nombreux : une passerelle offre une porte unique vers tous. Pour MCP, c'est crucial : beaucoup de serveurs MCP, quand ils ont besoin d'appeler un modèle, passent par ce genre de passerelle. À vérifier pour les détails précis de son support MCP, mais son rôle de plaque tournante est incontesté. Retiens l'image de la régie son : la passerelle centralise ce que tous les instruments consomment.

### mcpproxy-go : le routeur qui filtre au mot près

Autre acteur clé : **mcpproxy-go**, un proxy-routeur MCP écrit en Go (un proxy, c'est un intermédiaire qui relaie le trafic en l'inspectant au passage). Son travail : se placer entre les clients et de nombreux serveurs MCP, et décider, pour chaque demande, quels outils présenter au modèle — exactement le remède au chapitre 6. Aujourd'hui, son routage repose sur **BM25**, un algorithme de classement textuel né dans les moteurs de recherche : il note la correspondance entre les mots de la demande et les mots des descriptions d'outils, en donnant plus de poids aux mots rares (le mot « embedding » compte plus que le mot « outil », parce qu'il est plus discriminant). C'est efficace, rapide et sans entraînement, mais c'est un classement **par mots exacts** : si ta demande parle de « félins » et qu'un outil se décrit par « chats », BM25 ne fait pas le lien. Il ne comprend pas le sens ; il compte les mots.

La **recherche vectorielle** — comprendre le sens, pas la lettre — figure officiellement dans la feuille de route de mcpproxy-go, mais n'y est pas encore. Et c'est là que Jing-Embed entre en scène : la recherche vectorielle, c'est notre cœur de métier. Le jour où mcpproxy-go — ou un routeur équivalent — branchera un vrai moteur sémantique, il lui faudra un service d'embeddings. Un service local, privé, sans quota, en un fichier à installer : c'est exactement le positionnement de notre projet. Nous ne remplaçons pas le routeur ; nous pouvons devenir son moteur.

### Le côté local : Ollama, TEI, Xinference

Enfin, le paysage local. **Ollama** est l'outil le plus connu pour faire tourner des modèles sur sa machine, avec une simplicité exemplaire : une commande, et le modèle tourne. **TEI** (Text Embeddings Inference), de Hugging Face, est le serveur d'embeddings de référence, écrit en Rust, rapide et spécialisé : c'est lui que beaucoup utilisent quand ils ont besoin de vecteurs en local. **Xinference** est une plateforme chinoise qui sait servir de nombreux types de modèles localement, des modèles de langage aux embeddings. Jing-Embed appartient à cette famille — serveur d'embeddings local — mais s'en distingue par son socle Java/Quarkus, son installation en un fichier, et sa distribution pensée pour la Chine. TEI est notre concurrent de référence ; c'est aussi la preuve que le créneau existe et qu'il a de la valeur.

> Un protocole ne vaut que par son orchestre : les clients, les serveurs, les passerelles et les routeurs. En 2026, l'orchestre MCP est complet — et il manque encore de bons instruments d'embeddings locaux.

**À retenir :**
- Claude Code, Cline et Trae sont trois clients majeurs : tous parlent MCP, donc tous peuvent utiliser Jing-Embed sans intégration spécifique.
- Hunter Bound, Américain ex-étudiant en droit et ex-chef d'orchestre, a créé le terminal CodeWhale pour DeepSeek et est devenu « Frère Baleine » en Chine grâce à ses docs en mandarin, ses miroirs et sa présence sur WeChat.
- New API (ex One API, Go) est la passerelle dominante en Chine : un point d'entrée unique vers de nombreux fournisseurs de modèles.
- mcpproxy-go route encore en BM25 pur (mots exacts) ; la recherche vectorielle est dans sa roadmap — une opportunité directe pour Jing-Embed.
- Côté local, Ollama, TEI et Xinference structurent le marché ; TEI est notre concurrent de référence.

**Mini-lexique :**
- client MCP : application ou extension qui se connecte à des serveurs MCP.
- CLI : interface en ligne de commande, dans le terminal.
- IDE : environnement de développement intégré, un éditeur enrichi.
- passerelle : point d'entrée unique qui répartit vers plusieurs fournisseurs.
- miroir : copie d'un dépôt ou d'un fichier hébergée sur une plateforme plus accessible.
- BM25 : algorithme de classement textuel par mots exacts, issu de la recherche d'information.
- recherche vectorielle : recherche fondée sur le sens, via des embeddings.

---

## 8. Jing-Embed parle MCP : embed, similarity et un tools/call décortiqué

**Objectifs :** comprendre comment notre serveur expose des outils MCP grâce à Quarkus ; savoir ce que font `embed` et `similarity` ; lire un échange tools/call complet ; savoir connecter un client comme Cline.

### Deux visages, deux publics

Revenons à notre serveur. Il écoute sur le port 8848 — le port, c'est le numéro de porte réseau d'une machine, le canal par lequel les programmes s'adressent à elle. Il présente deux visages : une API REST sur `/v1/embeddings`, et un serveur MCP sur `/mcp`. Pourquoi deux ? Parce que les publics sont différents. L'API REST, c'est le **quai de chargement** : des programmes (tes scripts, une passerelle, une bibliothèque) envoient des requêtes HTTP formatées et reçoivent des réponses formatées. Le MCP, c'est la **vitrine avec un vendeur** : un agent IA entre, demande « qu'est-ce que tu sais faire ? », lit le mode d'emploi, et appelle ce qui l'intéresse — sans qu'aucun humain n'ait écrit une ligne d'intégration. Le quai pour les camions, la vitrine pour les agents : les deux se nourrissent du même moteur, celui qui transforme du texte en vecteurs.

| Critère | API REST (`/v1/embeddings`) | Serveur MCP (`/mcp`) |
|---|---|---|
| Qui appelle ? | Un programme que tu écris | Un agent IA |
| Découverte | Tu lis la documentation | `tools/list` automatique |
| Intégration | Du code à écrire par client | Zéro code côté agent |
| Usage type | Scripts, passerelles, bibliothèques | Assistants, agents de code |

### Comment c'est construit : Quarkus et l'extension quarkus-mcp-server-http

Jing-Embed est écrit en Java avec **Quarkus**, un framework Java moderne pensé pour des applications rapides à démarrer et légères. Le serveur MCP n'a pas été codé à la main depuis zéro : il vient de l'extension **quarkus-mcp-server-http**, qui sait transformer certaines méthodes Java en outils MCP automatiquement. En pratique, dans le code, on décore une méthode avec une **annotation** — une étiquette posée sur du code, comme une étiquette sur un pot de confiture, qui renseigne l'outillage autour. L'annotation `@Tool`, par exemple, signale : « cette méthode est un outil MCP ». L'extension lit ces étiquettes au démarrage, génère les définitions d'outils (nom, description, schéma des paramètres), et publie le tout sur `/mcp` — en Streamable HTTP, le transport moderne du chapitre 5. Notre travail s'est donc résumé à écrire des méthodes utiles et à les étiqueter ; la tuyauterie MCP est fournie par l'extension. C'est le principe des frameworks : le répétitif est délégué, l'essentiel reste à nous.

### Les deux outils

**`embed`** prend un texte et renvoie son **embedding** : une liste de 1 024 nombres qui résume le sens du texte. Pour un humain, cette liste est illisible ; pour une machine, c'est une position dans un espace à 1 024 dimensions, où les textes qui se ressemblent se retrouvent voisins. Derrière, c'est notre moteur ONNX qui tourne — ONNX est un format standard pour les modèles de réseaux de neurones — avec le modèle **bge-m3**, un modèle d'embeddings multilingue développé par BAAI, l'Académie d'intelligence artificielle de Pékin. Nous l'utilisons en version **int8** : la version compressée, où les nombres du modèle sont stockés avec moins de précision, ce qui divise sa taille par quatre environ (quelques centaines de mégaoctets au lieu de plus de deux gigaoctets) pour une qualité presque identique. Nos premiers tests du moteur le confirment : le couple « français ~ anglais » obtient une similarité d'environ 0,81, contre 0,41 pour « français ~ pain ».

**`similarity`** prend deux textes et renvoie leur **similarité cosinus** : un nombre qui mesure si les deux vecteurs pointent dans la même direction. Imagine deux personnes qui indiquent une direction avec le bras : si elles pointent exactement le même endroit, leur accord vaut 1 ; si elles pointent à angle droit, 0 ; dans des directions opposées, -1. La similarité cosinus, c'est cet accord entre deux vecteurs. Comme nos embeddings sont normalisés (ramenés à la même longueur), le calcul se réduit à une simple multiplication — rapide et stable.

Pourquoi ces deux outils plutôt qu'un seul ? Parce qu'un agent a rarement besoin du vecteur brut : 1 024 nombres recopiés dans le contexte, c'est du gaspillage — relis le chapitre 6, poto. Le plus souvent, l'agent veut savoir « est-ce que ces deux textes se ressemblent ? », et `similarity` répond en quelques caractères. `embed` reste disponible pour les cas où l'agent veut confier le vecteur à un autre programme.

### Un échange complet, décortiqué pas à pas

Voici comment un client (par exemple Cline) découvre et utilise nos outils. Les noms exacts des paramètres dans les exemples ci-dessous sont donnés à titre d'illustration — à vérifier dans le code de Jing-Embed.

**Étape 1 : l'inventaire.** Après le handshake (chapitre 4), le client demande la liste des outils :

```json
{
  "jsonrpc": "2.0",
  "id": 2,
  "method": "tools/list"
}
```

Le serveur répond avec les définitions complètes — le mode d'emploi que le modèle va lire :

```json
{
  "jsonrpc": "2.0",
  "id": 2,
  "result": {
    "tools": [
      {
        "name": "embed",
        "description": "Calcule l'embedding (vecteur de 1024 dimensions) d'un texte.",
        "inputSchema": {
          "type": "object",
          "properties": {
            "text": { "type": "string", "description": "Texte à vectoriser" }
          },
          "required": ["text"]
        }
      },
      {
        "name": "similarity",
        "description": "Mesure la similarité cosinus entre deux textes.",
        "inputSchema": {
          "type": "object",
          "properties": {
            "text1": { "type": "string", "description": "Premier texte" },
            "text2": { "type": "string", "description": "Second texte" }
          },
          "required": ["text1", "text2"]
        }
      }
    ]
  }
}
```

Remarque comme ces définitions sont courtes : deux outils, quelques lignes chacun. C'est la sobriété du chapitre 6, appliquée à la lettre.

**Étape 2 : l'appel.** L'utilisateur demande à l'agent : « est-ce que ces deux phrases veulent dire la même chose ? » Le modèle lit les définitions, comprend que `similarity` est l'outil adapté, et le client envoie :

```json
{
  "jsonrpc": "2.0",
  "id": 3,
  "method": "tools/call",
  "params": {
    "name": "similarity",
    "arguments": {
      "text1": "J'adore les chats",
      "text2": "Les félins sont mes animaux préférés"
    }
  }
}
```

Décortiquons. `method` désigne l'action générique « appeler un outil ». `params.name` dit lequel. `params.arguments` fournit les valeurs des paramètres, conformément au schéma annoncé à l'étape 1 — le client a garanti que `text1` et `text2` sont bien là, parce qu'ils étaient marqués `required`. Tout ceci part en une requête HTTP POST dont le corps est ce JSON, vers l'adresse unique `http://127.0.0.1:8848/mcp`, avec l'en-tête de session négocié au handshake.

**Étape 3 : la réponse.** Le serveur exécute : il calcule les deux embeddings avec bge-m3, puis leur similarité cosinus. Il renvoie :

```json
{
  "jsonrpc": "2.0",
  "id": 3,
  "result": {
    "content": [
      {
        "type": "text",
        "text": "0.88"
      }
    ]
  }
}
```

Le résultat d'un outil MCP est toujours une liste de **blocs de contenu** (`content`) : du texte ici, mais ce pourrait être une image ou une ressource. Le score 0,88 arrive sous forme de texte, et pas comme nombre brut : c'est une contrainte de notre pile, où l'annotation `@Tool` refuse de renvoyer directement un nombre décimal — on renvoie donc une chaîne de caractères que le client interprète. Détail d'implémentation, mais il illustre bien que le protocole sépare l'enveloppe (JSON-RPC) du contenu (les blocs). Si l'outil échouait, la réponse porterait en plus un indicateur `isError` avec un message d'erreur en clair — à vérifier dans la documentation de l'extension pour la forme exacte. Et si l'agent appelait `embed` sur un texte, la réponse contiendrait, en texte, la liste JSON des 1 024 nombres — liste qu'un agent avisé évitera de recopier dans sa conversation, pour les raisons du chapitre 6.

**Étape 4 : la conclusion.** Le modèle lit « 0,88 », comprend que les deux phrases sont très proches, et te répond en langage naturel : « Oui, ces deux phrases veulent dire la même chose. » L'utilisateur n'a jamais vu le JSON : il n'a vu que la réponse.

### Brancher un client : l'exemple de Cline

Pour qu'un IDE comme Cline parle à Jing-Embed, il suffit de déclarer le serveur dans sa configuration `mcpServers`. Le principe est le même dans tous les clients, seuls les noms de champs varient — l'exemple ci-dessous suit la syntaxe de Cline pour un serveur Streamable HTTP, à vérifier selon ta version :

```json
{
  "mcpServers": {
    "jing-embed": {
      "transportType": "streamable-http",
      "url": "http://127.0.0.1:8848/mcp"
    }
  }
}
```

Trois champs utiles : un nom pour le serveur (`jing-embed`), le type de transport (`streamable-http`), et l'adresse (`url`). Selon la version de Cline, cette configuration se place dans les réglages de l'extension ou dans un fichier `mcp.json` du projet — à vérifier. Au démarrage, le client se connecte, fait le handshake, récupère `tools/list`, et les outils `embed` et `similarity` apparaissent dans ses capacités. Dès lors, tu peux demander à l'agent : « compare ces deux paragraphes », « ce commentaire ressemble-t-il à un doublon de celui-ci ? », et le modèle utilisera `similarity` tout seul, sans que tu lui expliques comment. D'autres clients procèdent de façon équivalente : Claude Code, par exemple, s'ajoute un serveur distant par une commande du type `claude mcp add jing-embed --transport http http://127.0.0.1:8848/mcp` (syntaxe exacte à vérifier selon la version).

Un mot de sécurité pour finir : notre serveur écoute sur `127.0.0.1`, l'adresse de la machine elle-même — il n'est donc accessible que localement, sans mot de passe. Si un jour nous l'exposions sur le réseau, il faudrait ajouter une authentification. Pour l'instant, la confidentialité vient de la localité, et c'est voulu.

> Un serveur d'embeddings sans MCP parle aux programmes ; avec MCP, il parle aux agents. Jing-Embed parle les deux langues.

Voilà, poto : la boucle est bouclée. Partis du problème M×N, nous avons vu naître un standard, son anatomie, son rituel de connexion, ses tuyaux, sa maladie de croissance — le contexte qui explose — son écosystème, et enfin la façon dont notre projet s'y insère. Jing-Embed n'est pas qu'un serveur de vecteurs : c'est une pièce d'infrastructure qui, grâce à MCP, peut demain alimenter des agents, des routeurs et des recherches sémantiques — sans jamais quitter la machine de son utilisateur.

**À retenir :**
- Jing-Embed a deux visages : une API REST pour les programmes et un serveur MCP pour les agents, sur `http://127.0.0.1:8848/mcp`.
- L'extension quarkus-mcp-server-http transforme nos méthodes annotées `@Tool` en outils MCP publiés en Streamable HTTP.
- `embed` renvoie le vecteur de 1 024 dimensions d'un texte ; `similarity` renvoie la similarité cosinus entre deux textes.
- Un appel `tools/call` transporte le nom de l'outil et ses arguments, et la réponse arrive dans une liste de blocs de contenu.
- Un client comme Cline se branche en trois champs : nom, type de transport, adresse.

**Mini-lexique :**
- annotation : étiquette posée sur du code pour renseigner l'outillage (exemple : `@Tool`).
- tools/list : méthode MCP qui demande l'inventaire des outils d'un serveur.
- tools/call : méthode MCP qui demande l'exécution d'un outil.
- arguments : valeurs des paramètres fournies lors d'un appel d'outil.
- bloc de contenu : élément de la réponse d'un outil (texte, image, ressource).
- similarité cosinus : mesure d'accord entre deux vecteurs, entre -1 et 1.
- schéma d'entrée : description structurée des paramètres attendus par un outil.
