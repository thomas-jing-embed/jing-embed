# Partie VIII — MCP au niveau spécification

Salut, poto. En Partie III, tu as découvert MCP en douceur ; tu es au niveau « conducteur ». Cette partie t'emmène au niveau « mécanicien » : lire la spécification, comprendre JSON-RPC 2.0 comme un contrat, démonter les transports, peser le stateless — et comprendre pourquoi la protection DNS-rebinding de Jing-Embed existe. À la fin, tu sauras écrire un client MCP minimal à la main.

---

## 1. De l'usage à la maîtrise

**Objectifs :** comprendre ce que la lecture de la spécification apporte quand l'extension fonctionne déjà ; situer notre terrain de jeu : quarkus-mcp-server-http 2.1.0, l'endpoint /mcp, et nos deux outils embed et similarity.

### 1.1 La voiture et le manuel

Tu sais déjà utiliser MCP. En Partie III, tu as branché Cline sur Jing-Embed, tu as lu un tools/call de bout en bout, et l'extension **quarkus-mcp-server-http** a fait le sale boulot à ta place : l'annotation @Tool, la publication des outils, le transport. Alors pourquoi lire la spécification — ce document aride qui décrit le protocole champ par champ ?

Parce qu'il y a une différence entre conduire une voiture et la comprendre : tant que tout roule, le manuel dort dans la boîte à gants ; le jour où le moteur tousse, celui qui a lu le manuel repart, l'autre attend la dépanneuse. La spécification MCP est ce manuel : elle dit ce que chaque message doit contenir et ce que « conforme » veut dire exactement.

Et une raison propre à ton parcours : l'expert ne consomme pas les protocoles, il les lit, les juge, les applique. La Partie VI t'a fait lire un papier ; ici, tu lis une norme — le même muscle.

### 1.2 Ce qu'on y gagne, concrètement

Quatre gains concrets :

- **Déboguer un handshake raté.** Version refusée, capability mal déclarée, en-tête de session manquant : sans la spec, tu fixes un écran noir ; avec, tu lis le JSON et tu vois la panne (chapitres 2 et 3).
- **Écrire un client.** Le jour où tu branches Jing-Embed à ton propre script ou à un agent maison, c'est toi qui écris le client — une centaine de lignes suffit (chapitre 8).
- **Évaluer la sécurité.** Les transports MCP ont des failles connues, dont le DNS-rebinding, qui ne se comprennent qu'au niveau spécification (chapitre 7).
- **Choisir un transport.** stdio, HTTP+SSE, Streamable HTTP, stateless : le bon choix dépend du déploiement (chapitre 5), ses conséquences sur la scalabilité sont au chapitre 6.

### 1.3 Notre terrain de jeu

Tu ne vas pas lire la spec dans le vide : tu vas la lire à travers un serveur réel, le nôtre. Jing-Embed expose MCP grâce à l'extension **quarkus-mcp-server-http 2.1.0**, construite contre Quarkus 3.40.1.2, sur l'endpoint **/mcp** du port 8848, en Streamable HTTP. L'extension transforme nos méthodes annotées en deux outils : **embed** (un texte → un vecteur de 1 024 nombres) et **similarity** (deux textes → un score). Toute cette partie fera des allers-retours entre la règle générale et notre serveur : la spec dit « un outil déclare un schéma d'entrée », tu vérifieras le nôtre ; la spec dit « le serveur se présente », tu liras jing-embed, 0.2.0-SNAPSHOT.

Règle d'honnêteté : l'intérieur de l'extension, nous ne l'avons pas disséqué — tout ce qui touche à son implémentation sera dit « à vérifier ». Ce qui nous intéresse, c'est le contrat, pas les tuyaux.

> La spec est la langue ; l'extension est l'accent. Quand tu parles la langue, tous les accents deviennent compréhensibles.

**À retenir :**
- Utiliser MCP par une extension, c'est conduire ; lire la spécification, c'est apprendre la mécanique — la marque de l'expert.
- Quatre gains concrets : déboguer un handshake, écrire un client, évaluer la sécurité, choisir un transport.
- Notre terrain : quarkus-mcp-server-http 2.1.0 sur Quarkus 3.40.1.2, endpoint /mcp en Streamable HTTP, outils embed et similarity.
- Les détails internes de l'extension restent « à vérifier » : nous nous intéressons au contrat, pas aux tuyaux.

**Mini-lexique :**
- spécification : document de référence décrivant un protocole champ par champ.
- extension : bibliothèque qui implémente la spécification à notre place.
- « à vérifier » : marqueur d'honnêteté pour ce que nous n'avons pas encore confirmé.

---

## 2. JSON-RPC 2.0, le socle

**Objectifs :** maîtriser les trois types de messages JSON-RPC (requête, réponse, erreur), les codes normalisés, la corrélation par id, le batch et les notifications ; lire n'importe quel échange MCP.

### 2.1 La fiche de commande, version officielle

En Partie III, tu as découvert JSON-RPC 2.0 par l'analogie du restaurant : le numéro de table (id), le plat (method), les précisions (params). Reprenons cette fiche à hauteur de spécification — car c'est là que se jouent les détails qui font qu'un message passe ou casse.

JSON-RPC 2.0 est une norme courte, publiée en 2010 (jsonrpc.org) : une poignée de types de messages, quelques codes d'erreur — un socle stable, indépendant du langage et du transport. MCP l'a choisie pour cette raison : une bonne partie de la spec MCP te renvoie vers cette norme. La connaître, c'est déjà comprendre une part du protocole.

### 2.2 La requête

Une requête est un objet JSON avec quatre champs possibles :

- `jsonrpc` : exactement la chaîne "2.0". Toute autre valeur rend la requête invalide.
- `method` : le nom de la méthode (initialize, tools/list...). Les noms commençant par "rpc." sont réservés aux extensions internes du protocole.
- `params` : les arguments — objet ou tableau, jamais une simple valeur. MCP utilise toujours l'objet, ses méthodes ayant des arguments nommés.
- `id` : l'identifiant de corrélation, nombre ou chaîne, choisi par le client (la norme déconseille les nombres à virgule).

Exemple complet, réécrit à la main :

```json
{
  "jsonrpc": "2.0",
  "id": 1,
  "method": "tools/list",
  "params": {}
}
```

### 2.3 La réponse et l'erreur

Une réponse contient soit `result`, soit `error` — jamais les deux, jamais aucun des deux — et reprend le même `id` que la requête, pour associer chaque réponse à sa demande. L'objet `error` a trois champs : `code` (un entier normalisé), `message` (une chaîne lisible) et, en option, `data`. Voici un succès et un échec :

```json
{
  "jsonrpc": "2.0",
  "id": 1,
  "result": {
    "tools": []
  }
}
```

```json
{
  "jsonrpc": "2.0",
  "id": 2,
  "error": {
    "code": -32602,
    "message": "Invalid params",
    "data": "argument 'text' manquant pour l'outil embed"
  }
}
```

### 2.4 Le tableau des codes d'erreur

Les codes d'erreur sont des panneaux de signalisation standardisés, que les clients lisent pour réagir — réessayer, corriger, prévenir l'utilisateur.

| Code | Nom | Signification |
|---|---|---|
| -32700 | Parse error | Le JSON reçu est illisible (syntaxe cassée) |
| -32600 | Invalid Request | Le message n'est pas une requête JSON-RPC valide |
| -32601 | Method not found | La méthode demandée n'existe pas |
| -32602 | Invalid params | Les paramètres sont absents ou invalides |
| -32603 | Internal error | Erreur interne du serveur, sans détail public |
| -32000 à -32099 | Server error | Erreurs applicatives définies par le serveur |

Le -32602 est le plus fréquent en MCP (arguments hors schéma) ; le -32700 arrive quand un client envoie un JSON tronqué. Exemple, coupé en plein milieu :

```text
{"jsonrpc": "2.0", "id": 3, "method": "tools/list",
```

Et le serveur répond, sans même savoir à qui il parle :

```json
{
  "jsonrpc": "2.0",
  "id": null,
  "error": {
    "code": -32700,
    "message": "Parse error"
  }
}
```

Note le `id` à null : le serveur n'a pas pu lire l'identifiant, il le dit honnêtement.

### 2.5 L'id, le batch et les notifications
Pourquoi l'id ? Parce que JSON-RPC n'impose aucun ordre : les réponses peuvent revenir dans un ordre différent des requêtes, et l'id est le ticket qui raccroche chaque réponse à sa commande. Deux règles : le serveur recopie l'id tel quel ; une réponse sans requête en attente signale un bug.

Une requête sans id est une **notification** : un message à sens unique, sans réponse jamais. MCP s'en sert pour initialized, les changements de ressources, la journalisation. Piège classique : attendre une réponse à une notification, et voir son client geler.

Reste le **batch** : un tableau de requêtes envoyé d'un coup, traitées dans n'importe quel ordre, avec un tableau de réponses en retour. Deux cas particuliers : un batch de pures notifications ne reçoit aucune réponse ; une entrée invalide reçoit une erreur individuelle sans faire tomber les autres.

```json
[
  { "jsonrpc": "2.0", "id": 10, "method": "tools/list" },
  { "jsonrpc": "2.0", "method": "notifications/initialized" }
]
```

```json
[
  { "jsonrpc": "2.0", "id": 10, "result": { "tools": [] } }
]
```

La notification du lot ne produit rien : le tableau de réponses ne contient que la réponse à la requête numéro 10.

### 2.6 Ce que MCP en fait

Tout MCP est donc une conversation JSON-RPC. Quand un client MCP plante, la première question est toujours la même : « le message était-il une requête valide, et que dit la réponse ? » Les chapitres suivants montrent les méthodes que MCP définit par-dessus — le socle, tu le tiens déjà.

**À retenir :**
- Une requête contient jsonrpc, method, params et id ; une réponse contient result ou error, jamais les deux.
- Les codes -32700, -32600, -32601, -32602, -32603 et la plage -32000 à -32099 couvrent toutes les pannes ; le -32602 est le plus fréquent en MCP.
- L'id corrèle chaque réponse à sa requête ; une notification (sans id) n'attend jamais de réponse.
- Le batch regroupe des requêtes ; un batch de notifications se tait, une entrée invalide n'empoisonne pas les autres.
- MCP n'invente pas de format : il définit des méthodes JSON-RPC par-dessus ce socle.

**Mini-lexique :**
- requête : message qui demande une action et attend une réponse.
- corrélation : association d'une réponse à sa requête grâce à l'id.
- notification : requête sans id, à sens unique, sans réponse.
- batch : lot de requêtes traitées ensemble.
- code d'erreur : entier normalisé qui décrit la nature d'une panne.

---

## 3. Le cycle de vie MCP

**Objectifs :** lire un initialize complet champ par champ ; comprendre la notification initialized et le ping ; saisir la négociation de capacités et de version ; situer les grandes versions de la spécification.

### 3.1 initialize : la carte de visite complète

Le handshake vu en Partie III mérite une lecture ligne à ligne, car chaque champ y a une signification précise. La requête initialize transporte trois informations :

- `protocolVersion` : la version proposée par le client — la plus récente qu'il **supporte**, pas forcément la plus récente qui existe : ainsi un vieux client et un serveur récent se parlent toujours. Le serveur répond avec la version qu'il parlera ; s'il ne la supporte pas, il répond par une erreur et la session s'arrête.
- `capabilities` : ce que le client sait faire. Chaque famille du protocole y a sa place, et un client minimal a le droit d'envoyer un objet vide — « je ne promets rien de spécial ». La négociation, c'est le 3.3.
- `clientInfo` : la carte de visite du client — un `name` et une `version`, utiles aux journaux et au diagnostic.

Le serveur répond en miroir : la version retenue, ses `capabilities`, son `serverInfo`, et un champ optionnel `instructions`, un texte libre destiné à l'utilisateur. Le nôtre se présente ainsi : name `jing-embed`, version `0.2.0-SNAPSHOT` — la version du projet, celle du pom.

```json
{
  "jsonrpc": "2.0",
  "id": 1,
  "method": "initialize",
  "params": {
    "protocolVersion": "2025-03-26",
    "capabilities": {},
    "clientInfo": {
      "name": "mon-client",
      "version": "0.1.0"
    }
  }
}
```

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
    "instructions": "Serveur d'embeddings local. Outils : embed, similarity."
  }
}
```

Deux détails. La symétrie : le serveur déclare `tools` dans ses capabilities, ce qui autorise tools/list ensuite — sans cette déclaration, la méthode serait hors contrat. La version : ici, les deux parties s'accordent sur 2025-03-26 ; celle que notre serveur annonce réellement se lit dans sa réponse (exercice du chapitre 8) — à vérifier sur pièce.

### 3.2 initialized et ping : l'ordre des choses

La notification `notifications/initialized` — sans id, donc sans réponse — joue le rôle d'arbitre de course : la norme demande au client de ne rien envoyer d'autre que des ping avant la réponse à initialize, et au serveur de ne rien envoyer d'autre que des ping et des messages de log avant initialized. Résultat : les deux côtés savent quand l'autre est prêt, et personne ne reçoit une demande à laquelle il ne peut pas encore répondre.

```json
{
  "jsonrpc": "2.0",
  "method": "notifications/initialized"
}
```

Reste le `ping` : une requête avec id, une réponse avec un result vide. Son intérêt est la surveillance — un ping qui ne revient pas, c'est un transport mort. C'est aussi la seule requête autorisée avant la fin du handshake : l'outil de diagnostic d'une connexion figée.

```json
{ "jsonrpc": "2.0", "id": 2, "method": "ping" }
```

```json
{ "jsonrpc": "2.0", "id": 2, "result": {} }
```

### 3.3 La négociation de capacités

Le principe le plus important du cycle de vie tient en une phrase : **rien n'existe si les deux parties ne l'ont pas déclaré.** Une capability est un contrat croisé. Si le serveur déclare `tools`, le client sait qu'il peut envoyer tools/list ; sinon, il s'abstient. Si le client déclare `sampling`, le serveur sait qu'il peut lui demander une génération de texte ; sinon, non.

Deux conséquences. La prudence paie : déclarer une capability qu'on ne sait pas servir, c'est trahir son contrat — mieux vaut déclarer moins et tout honorer. Et la compatibilité devient structurelle : un vieux client et un serveur récent se comprennent sur leur terrain commun. Le handshake n'est pas une formalité : c'est un contrat.

### 3.4 Les versions de la spécification

Comme tout standard vivant, MCP évolue par versions datées — une habitude qui force l'honnêteté : dire « je parle 2025-03-26 » est une affirmation précise et vérifiable. Trois versions structurent ce que nous lisons, en gros traits :

| Version | Grands traits | Ce qu'elle change pour toi |
|---|---|---|
| 2024-11-05 | Les fondations : primitives, cycle de vie, transports stdio et HTTP+SSE | Le socle qui a lancé l'écosystème |
| 2025-03-26 | Le Streamable HTTP, un endpoint unique, cycle de vie consolidé | Le transport moderne que nous utilisons |
| 2025-06-18 | Autorisation, élicitation, contenu structuré | Le virage « production » : sécurité et interactivité |

**2024-11-05** pose les primitives, le cycle de vie et les deux premiers transports. **2025-03-26** remet les transports à plat avec le Streamable HTTP — un endpoint unique — et précise le cycle de vie ; c'est la génération sur laquelle notre extension a été bâtie. **2025-06-18** ajoute un framework d'autorisation fondé sur OAuth, l'élicitation et le contenu structuré dans les réponses d'outils. Gros traits seulement : le détail exact de chaque révision est à vérifier dans la spec.

Et la spec continue d'évoluer : la Partie III mentionnait une révision plus récente (datée 2026-07-28) qui introduit le mode stateless — nous y revenons aux chapitres 5 et 6, mécaniques précises à vérifier. La leçon : une version de protocole est un contrat daté, chaque obligation de la version annoncée devient la tienne. Les bons serveurs annoncent exactement ce qu'ils implémentent.

**À retenir :**
- initialize échange trois choses : la version du protocole, les capabilities de chaque partie, les cartes de visite — la nôtre : jing-embed, 0.2.0-SNAPSHOT.
- initialized lève l'ambiguïté de l'ordre : avant elle, seuls les ping circulent ; après elle, la session est ouverte.
- La négociation est croisée : une fonction n'existe que si les deux côtés l'ont déclarée.
- Les versions datées rythment l'évolution ; les détails de chaque révision sont à vérifier dans la spec.
- Annoncer une version, c'est signer un contrat : on n'annonce que ce qu'on implémente.

**Mini-lexique :**
- cycle de vie : succession des phases d'une connexion (initialisation, fonctionnement, fin).
- protocolVersion : chaîne datée identifiant la version du protocole parlée.
- clientInfo / serverInfo : cartes de visite (nom, version) des deux parties.
- capability : capacité déclarée lors de la négociation d'ouverture.

---

## 4. Les primitives, de tools à la pagination

**Objectifs :** lire une définition d'outil comme un contrat ; comprendre tools/list et tools/call dans le détail, avec nos deux outils ; survoler resources et prompts ; comprendre pagination, progress, et l'évolution récente de la spec.

### 4.1 tools/list : l'inventaire comme contrat

Après le handshake, la première chose qu'un client fait est l'inventaire : `tools/list`. La réponse est une liste de définitions d'outils, chacune avec `name` (unique sur le serveur), `description` (le mode d'emploi que le modèle lit) et `inputSchema` (le schéma des arguments, en JSON Schema). Voici ce que notre serveur déclare, avec les vrais noms de paramètres du code — la Partie III utilisait des noms illustratifs, ici ce sont ceux d'EmbeddingMcpTools :

```json
{
  "jsonrpc": "2.0",
  "id": 3,
  "result": {
    "tools": [
      {
        "name": "embed",
        "description": "Calcule le vecteur d'embedding d'un texte avec le moteur local. Aucune donnée ne quitte la machine.",
        "inputSchema": {
          "type": "object",
          "properties": {
            "text": { "type": "string" }
          },
          "required": ["text"]
        }
      },
      {
        "name": "similarity",
        "description": "Similarité cosinus entre deux textes (0..1), calculée en local.",
        "inputSchema": {
          "type": "object",
          "properties": {
            "a": { "type": "string" },
            "b": { "type": "string" }
          },
          "required": ["a", "b"]
        }
      }
    ]
  }
}
```

Le `inputSchema` est un contrat à deux sens. Côté modèle : description et schéma sont tout ce qu'il lit pour décider d'appeler. Côté machine : le client valide avant d'envoyer, le serveur valide à nouveau à la réception — jamais de confiance aveugle, car le client peut être bogué ou malveillant. La forme exacte générée par l'extension depuis nos signatures Java est à vérifier sur pièce (exercice du chapitre 8).

### 4.2 Nos deux outils, au niveau spec

**embed** prend un texte et renvoie son vecteur : 1 024 nombres, calculés par bge-m3 en local. L'outil vérifie que le texte n'est ni absent ni vide, puis qu'il ne dépasse pas `jingembed.max-chars` — 16 384 caractères par défaut, la même limite que l'API REST. Au-delà ou en cas d'échec du moteur, la réponse est un JSON d'erreur lisible : pas de stacktrace — la règle du chapitre 7, appliquée dès maintenant.

**similarity** prend deux textes (`a` et `b`) et renvoie leur similarité cosinus, un score entre 0 et 1. Deux détails qui comptent. Le **single batch** : les deux embeddings sont calculés en un seul passage d'inférence (engine.embedBatch) — la même mécanique que le dynamic batching de l'API REST. Et le **piège @Tool** : l'extension refuse qu'une méthode @Tool renvoie un double ; nos outils renvoient donc une chaîne JSON sérialisée avec Jackson, d'où la forme « texte qui contient du JSON » ci-dessous.

### 4.3 tools/call et les blocs de contenu

L'appel lui-même transporte le nom de l'outil et ses arguments :

```json
{
  "jsonrpc": "2.0",
  "id": 4,
  "method": "tools/call",
  "params": {
    "name": "similarity",
    "arguments": {
      "a": "J'adore les chats",
      "b": "Les félins sont mes animaux préférés"
    }
  }
}
```

La réponse d'un outil MCP est une liste de **blocs de contenu** : du texte le plus souvent, mais aussi des images, de l'audio, des ressources embarquées. La nôtre est un bloc texte contenant un JSON sérialisé :

```json
{
  "jsonrpc": "2.0",
  "id": 4,
  "result": {
    "content": [
      {
        "type": "text",
        "text": "{\"similarity\":0.88,\"model\":\"bge-m3-onnx-int8\"}"
      }
    ]
  }
}
```

Le modèle lit « 0,88 » et répond en langage naturel. Si l'outil échoue — texte vide, texte trop long — la réponse porte un drapeau `isError` et un message en clair (la forme exacte de l'extension est à vérifier) : une erreur d'outil n'est pas une panne de protocole, c'est un résultat qui dit « je n'ai pas pu ». Et si l'agent appelle embed, le bloc texte contient les 1 024 nombres — qu'un agent avisé évite de recopier dans son contexte.

### 4.4 Les resources, la lecture

Les **ressources** sont des données que le serveur met à disposition : fichiers, documents, enregistrements. Chacune a un identifiant unique — une URI — par lequel on la lit avec `resources/read` ; l'inventaire se fait avec `resources/list`. C'est la primitive du « lire » : l'application décide d'attacher une ressource à la conversation, le modèle la consulte sans exécuter d'action.

Deux raffinements : les **templates de ressources** décrivent des familles d'URI paramétrables, et les **abonnements** préviennent le client par notification quand une ressource change. Jing-Embed n'expose aucune ressource : un serveur d'embeddings a des calculs à exécuter, pas des documents à offrir.

### 4.5 Les prompts, le texte à trous

Les **prompts** sont des modèles de texte paramétrables, définis côté serveur : « résume ce document : {document} ». `prompts/list` fait l'inventaire, `prompts/get` renvoie le modèle complété — des messages prêts à être envoyés au modèle. C'est la primitive du « demander » : l'utilisateur déclenche, le serveur fournit le canevas.

Piège classique : l'outil est une **action** décidée par le modèle, le prompt un **texte** demandé par l'humain — il ne fait rien, il donne des mots. Beaucoup de serveurs n'en exposent aucun, Jing-Embed compris : la sobriété est une vertu, pas une lacune.

### 4.6 Pagination, progress et notifications

Trois mécaniques transverses complètent les primitives. La **pagination** : face à des centaines d'outils, tools/list et consorts acceptent un `cursor`, et la réponse renvoie un `nextCursor` tant qu'il reste des pages (champs exacts à vérifier dans la spec). Le principe est un marque-page : on ne charge jamais tout d'un coup.

Le **progress** : pour les opérations longues, le client joint un `progressToken` à sa requête, et le serveur émet des `notifications/progress` avec l'avancement — ou le client annule en route (`notifications/cancelled`). Notre serveur n'expose pas de progress : ses appels sont bornés (deux textes au plus), c'est un choix assumé, à revoir si un outil long apparaissait.

### 4.7 Ce qui bouge encore : sampling et elicitation

Terminons par l'évolution récente, prudemment — la zone où la spec bouge le plus. Le **sampling** : le serveur demande au client de faire générer du texte par le modèle (sampling/createMessage) — le serveur devient demandeur. L'**élicitation**, ajoutée en 2025-06-18, est l'inverse : le client demande au serveur d'interagir avec l'utilisateur.

Ce qui est **stable** : le cycle de vie, tools/list, tools/call, les blocs de contenu, le ping — le cœur, qui n'a guère bougé depuis 2024. Ce qui **bouge encore** : l'autorisation, l'élicitation, le contenu structuré, le stateless. La règle d'expert : construire sur le stable, vérifier dans la spec avant d'utiliser le mouvant.

**À retenir :**
- tools/list renvoie des définitions : name, description, inputSchema — le contrat lu par le modèle et vérifié par le serveur.
- Nos outils : embed (text → 1 024 nombres) et similarity (a, b → score), avec max-chars 16 384 appliqué aussi aux outils MCP.
- Deux pièges vécus : @Tool refuse le retour double (JSON en chaîne, via Jackson) et similarity profite d'un seul passage d'inférence (single batch).
- resources = lire, prompts = textes à trous ; Jing-Embed n'expose que des outils, et c'est voulu.
- Pagination, progress et annulation encadrent les gros volumes et les opérations longues ; sampling et élicitation bougent encore — à vérifier.

**Mini-lexique :**
- définition d'outil : mode d'emploi d'un outil (nom, description, schéma).
- JSON Schema : langage standard de description de structures JSON.
- bloc de contenu : élément typé de la réponse d'un outil (texte, image...).
- isError : drapeau signalant que l'outil a échoué, sans casser le protocole.
- progressToken : jeton liant une opération longue à ses notifications d'avancement.

---

## 5. Les transports, de stdio au Streamable HTTP

**Objectifs :** choisir le bon transport selon le contexte ; comprendre stdio, l'ancien HTTP+SSE et le Streamable HTTP ; comprendre comment notre /mcp est servi, sans inventer sur l'intérieur de l'extension.

### 5.1 stdio : le tuyau local

Le transport le plus simple s'appelle **stdio** — l'entrée et la sortie standard d'un processus. Le client **lance le serveur comme processus enfant** : commande, arguments, variables d'environnement, tout est dans sa configuration. Les messages JSON-RPC circulent sur stdin (vers le serveur) et stdout (vers le client), **un message par ligne** — d'où une règle stricte : le JSON tient sur une seule ligne, jamais « joliment » indenté. Autre règle de survie : les journaux vont sur stderr, jamais sur stdout, sinon ils polluent le flux protocolaire.

La session, c'est le processus lui-même : il meurt, la connexion meurt. Pas de port, pas de mot de passe : la connexion est privée par construction — le bon choix pour les outils locaux. La limite est symétrique : un client par processus, pas de partage entre machines, et le client doit savoir lancer le serveur. C'est pour cela que Jing-Embed est distribué en un fichier lançable : un serveur qu'un hôte peut démarrer en une commande est un serveur qu'on branche. Notre extension se concentre sur HTTP ; un mode stdio est à vérifier.

### 5.2 HTTP+SSE : le premier pas vers le web

La génération 2024-11-05 a ouvert le réseau avec HTTP + SSE : deux canaux, deux adresses. Le client s'abonne à un flux SSE (un flux HTTP à sens unique que le serveur ne clôt jamais) pour recevoir les messages du serveur, et envoie les siens par POST vers une seconde adresse annoncée au début du flux.

Le défaut est vite apparu : un flux longue durée est fragile — les proxies coupent les connexions inactives, les équilibreurs perdent le fil, et le client gère la reconnexion à la main. Deux adresses, deux fois plus de configuration. D'où l'étape suivante, celle que nous utilisons.

### 5.3 Streamable HTTP : un endpoint pour tout

La génération 2025-03-26 a remis les choses à plat : **un seul endpoint**, et des requêtes POST ordinaires. Le client envoie ses messages JSON-RPC dans le corps, en déclarant ce qu'il accepte en retour via l'en-tête `Accept: application/json, text/event-stream`. Le serveur choisit alors :

- une **réponse JSON directe** — un message, une réponse, comme une API classique ;
- ou un **flux SSE** — la réponse devient un canal sur lequel le serveur peut pousser plusieurs messages, y compris ses propres notifications.

En GET, le même endpoint peut ouvrir un flux SSE initié par le serveur : la voie des notifications poussées. Tout le trafic passe par des requêtes HTTP ordinaires, que proxies, pare-feux et équilibreurs connaissent par cœur — la grande force du transport.

La session y est matérialisée par un en-tête : **Mcp-Session-Id**. Le serveur l'attribue dans la réponse au initialize, le client le répète à chaque requête ; un identifiant inconnu, et le serveur répond « session inconnue » (un 404, dans la forme normée). Si la connexion tombe, le client peut **reprendre** la session pendant un délai de grâce — la spec demande aux serveurs de le supporter. Terminaison, expiration, reprise : détails à vérifier dans la spec et la documentation de l'extension.

### 5.4 Le tableau comparatif

| Transport | Canal | Session | Forces | Limites |
|---|---|---|---|---|
| stdio | Processus local (stdin/stdout) | Le processus | Simple, privé, zéro réseau | Une machine, un client |
| HTTP+SSE (2024-11-05) | Deux endpoints (flux + POST) | En-tête HTTP | Accessible sur le réseau | Flux fragile, double adresse |
| Streamable HTTP (2025-03-26) | Un endpoint (POST, SSE en option) | En-tête Mcp-Session-Id | Passe partout, simple à opérer | Sessions à gérer |
| Stateless (2026-07-28, d'après la Partie III) | Même canal, sans session | Aucune | Réplicable à volonté | Renégociation, fonctions à ancrer |

La ligne « stateless » est datée d'après ce que la Partie III t'a raconté : cette révision est la plus récente, et ses mécaniques précises restent à vérifier — le chapitre 6 en tire les conséquences architecturales.

### 5.5 Comment Jing-Embed sert /mcp

Côté maison, voici ce que nous savons — et rien de plus. L'extension **quarkus-mcp-server-http 2.1.0**, construite contre Quarkus 3.40.1.2, publie le serveur MCP sur **/mcp** (son chemin par défaut, visible dans notre configuration). Elle lit nos méthodes @Tool, génère les définitions et parle Streamable HTTP : endpoint unique, POST JSON-RPC, flux pour les notifications. Comment elle route, gère ses sessions, choisit entre réponse directe et flux : implémentation privée, non mesurée — à vérifier dans sa documentation. Le chapitre 8 te fait parler au serveur : c'est là que tu verras son comportement réel.

**À retenir :**
- stdio lance le serveur comme processus enfant : un JSON par ligne sur stdin/stdout, les logs sur stderr, la session = le processus.
- HTTP+SSE (2024-11-05) a ouvert le web au prix d'un double canal fragile ; Streamable HTTP (2025-03-26) unifie tout sur un endpoint unique.
- En Streamable HTTP, le POST reçoit une réponse JSON directe ou un flux SSE ; le GET ouvre un flux initié par le serveur.
- La session voyage dans l'en-tête Mcp-Session-Id, attribué au initialize et répété ensuite ; la reprise après coupure est prévue par la spec.
- quarkus-mcp-server-http 2.1.0 sert /mcp en Streamable HTTP ; son implémentation interne n'est pas décrite ici — à vérifier.

**Mini-lexique :**
- stdio : entrée/sortie standard d'un processus, utilisée comme canal MCP.
- framing : règle de découpage d'un flux en messages (une ligne, un corps HTTP...).
- SSE : flux HTTP à sens unique, du serveur vers le client.
- endpoint : adresse unique à laquelle un service écoute.
- Mcp-Session-Id : en-tête HTTP qui identifie la session dans chaque requête.
- reprise de session : reconnexion d'un client à une session interrompue.

---

## 6. Stateless et scalabilité

**Objectifs :** comprendre ce que « sans état » change pour l'architecture ; voir le lien avec l'équilibrage de charge et les flottes de serveurs ; connaître les limites et précautions, et le pont avec la Partie X.

### 6.1 La mémoire qui encombre

Dans les transports classiques, une session est une petite mémoire : version négociée, abonnements, parfois un contexte. Cette mémoire a un prix caché : elle **attache** chaque client à une instance précise — l'équilibreur doit renvoyer chaque client vers la même machine, toujours. On appelle ça une **session collante**.

Imagine un restaurant où chaque serveur note ta commande dans sa tête. Tant que c'est lui qui te sert, tout va bien. Mais s'il part en pause, son remplaçant ne sait rien : il faut tout recommander. Un restaurant bien tenu, lui, écrit chaque commande sur un ticket que n'importe quel cuisinier peut exécuter. Les sessions MCP ressemblent au serveur qui mémorise ; le mode stateless, au ticket.

### 6.2 Ce que le stateless débloque

Le **mode stateless** — introduit par la révision la plus récente (2026-07-28 d'après la Partie III, détails à vérifier) — interdit cette mémoire : chaque requête se suffit à elle-même. Ce que ça change :

- **N'importe quelle instance peut servir n'importe quelle requête.** L'équilibreur répartit librement ; une machine tombe, une autre prend le relais sans que personne ne s'en aperçoive.
- **Le dimensionnement devient simple.** Ajouter des machines ne demande aucune réorganisation : une flotte de copies identiques suffit.
- **La négociation se rejoue.** La session ne transportant plus la version négociée, un client arrivant sur une instance inconnue doit rejouer le handshake. C'est le prix du ticket : un peu de cérémonie à chaque porte, en échange d'une liberté totale de circulation.

C'est l'architecture des grandes flottes : duplicable, distribuable, répartissable. La Partie X — performance et scalabilité — démontera ces mécanismes ; retiens la leçon : **un état partagé est un aimant qui empêche la répartition.**

### 6.3 Les limites et précautions

Le stateless n'est pas gratuit. La **renégociation coûte** : un handshake par instance touchée — négligeable pour des sessions longues, coûteux pour des clients qui zappent. Certaines fonctions **ne se prêtent pas** à l'amnésie : les abonnements, les flux de notifications poussées (il faut un canal ouvert quelque part), le logging de session — autant de fonctions à déplacer ailleurs, ou à abandonner. Enfin, la **sécurité** doit voyager avec chaque requête : sans session pour porter l'identité, chaque message doit prouver qui il est — ce qui ramène au chapitre 7.

Côté Jing-Embed, soyons précis. Notre API REST est stateless par nature : chaque POST /v1/embeddings se suffit à lui-même. Le serveur MCP, lui, est servi par l'extension avec des sessions (Mcp-Session-Id) ; son passage au stateless dépend du support de l'extension — à vérifier. La bonne nouvelle : nos deux outils sont déjà des fonctions pures — le jour où le stateless arrivera, le métier n'aura rien à changer.

### 6.4 Le pont vers la Partie X

Ce chapitre n'est qu'un avant-goût : la Partie X traitera à fond équilibrage de charge, flottes multi-instances, montée en charge de la machine unique aux millions d'utilisateurs — avec nos mesures (0 rejet à 64 requêtes concurrentes, plafond CPU). Retiens la direction : **plus un serveur oublie, plus il est facile à multiplier.**

> La session est une dette de mémoire ; le stateless est un choix d'architecture. Le premier attache, le second libère.

**À retenir :**
- Une session attache un client à une instance (session collante) ; le stateless interdit cette mémoire et rend chaque requête autonome.
- Un serveur stateless se réplique librement derrière un équilibreur : n'importe quelle instance sert n'importe quelle requête, après renégociation éventuelle.
- Le prix à payer : renégociation, abonnements et notifications à repenser, sécurité transportée par chaque requête.
- Notre API REST est stateless par nature ; nos outils MCP sont des fonctions pures ; le support du stateless par l'extension reste à vérifier.
- La Partie X reprendra ces questions à l'échelle : équilibrage, flottes, multi-instances.

**Mini-lexique :**
- état : information qu'un serveur garde entre deux requêtes.
- stateless : sans état — chaque requête se suffit à elle-même.
- session collante : mécanisme renvoyant toujours un client vers la même instance.
- équilibreur de charge : intermédiaire qui répartit les requêtes entre plusieurs serveurs.
- renégociation : rejeu du handshake auprès d'une instance inconnue.
- fonction pure : fonction dont le résultat ne dépend que de ses arguments.

---

## 7. La sécurité au niveau transport

**Objectifs :** comprendre l'attaque DNS-rebinding et pourquoi la validation de l'en-tête Host est LA défense ; connaître ce que fait réellement Jing-Embed ; distinguer CORS et validation Host ; découvrir l'authentification prudemment ; adopter les dix commandements du serveur MCP sûr.

### 7.1 Le modèle de menace, en une phrase

Notre serveur écoute sur 127.0.0.1, sans authentification : sa sécurité repose sur la localité. Pas un inconnu sur Internet ne l'atteint. Mais il y a un chemin détourné, par le programme le plus connecté de ta machine : **le navigateur**. Une page web malveillante peut émettre des requêtes vers ta machine. C'est le vecteur que ce chapitre démonte — le modèle de menace complet (supply chain, exposition réseau, attaques assistées par IA) attend la Partie XI.

### 7.2 DNS-rebinding : l'attaque du colis réadressé

Une image d'abord : le DNS est l'annuaire téléphonique d'Internet — il traduit un nom de domaine (jing-embed.example) en adresse IP (127.0.0.1). Chaque réponse a une durée de vie (un TTL) : passé ce délai, on redemande, et rien n'oblige la réponse à être toujours la même.

Voici le scénario, étape par étape :

1. Tu visites une page malveillante servie par un domaine que l'attaquant contrôle — disons evil.example, qui résout vers l'IP de l'attaquant ; la page charge avec son JavaScript.
2. L'attaquant bascule la résolution : son DNS annonce désormais que evil.example pointe vers 127.0.0.1 — ton adresse — avec un TTL quasi nul, pour un effet immédiat.
3. Le JavaScript de la page lance des requêtes vers http://evil.example:8848/mcp. Le navigateur résout à nouveau le nom : 127.0.0.1. La requête atterrit sur **ton** serveur local, port 8848.
4. Côté navigateur, rien d'anormal : la page vient de evil.example, la requête part vers evil.example — même origine, la politique de même origine (same-origin policy) laisse passer. Le navigateur vérifie le **nom**, pas l'adresse.
5. Côté serveur local, arrive une requête dont l'en-tête Host vaut evil.example:8848. Un serveur naïf répond : l'attaquant peut appeler tes outils MCP depuis une page que tu as ouverte.

L'analogie du colis : le livreur (le navigateur) dépose le colis à l'adresse écrite sur l'étiquette, pas à celle de l'expéditeur réel. L'attaquant écrit ton adresse sur l'étiquette alors qu'il expédie d'ailleurs ; le livreur livre chez toi. Ta défense : n'accepter que les colis dont l'étiquette porte **ton** adresse correcte — si elle dit evil.example, tu refuses, même si le colis est arrivé chez toi.

### 7.3 Pourquoi la validation Host est LA défense

La parade tient en une vérification : **le serveur ne répond qu'aux requêtes dont l'en-tête Host correspond à ses adresses légitimes** — 127.0.0.1:8848, localhost:8848. Pourquoi est-ce la défense décisive ?

D'abord, parce que l'attaquant ne peut pas falsifier cet en-tête depuis le navigateur : Host fait partie des en-têtes que les scripts n'ont pas le droit de forger — c'est le navigateur qui l'écrit, à partir du domaine de l'URL. Une requête de rebinding porte donc **toujours** le domaine de l'attaquant dans Host : la signature de l'attaque est dans l'enveloppe. Même logique pour l'en-tête Origin : le vérifier vide ou local, c'est la seconde serrure de la même porte. Enfin, la vérification est triviale — une comparaison de chaînes à l'entrée de chaque requête — contrairement aux défenses compliquées qu'on finit par mal configurer.

Une précision capitale : **CORS ne protège pas contre le DNS-rebinding.** CORS est une règle appliquée par le navigateur pour protéger une page de la lecture de réponses d'autres origines. Mais dans le rebinding, la page de l'attaquant et le serveur local ont, aux yeux du navigateur, la même origine (le nom de domaine) : aucune vérification CORS n'est déclenchée. Et surtout, CORS n'est pas une défense du serveur — curl ou un script l'ignore superbement. La validation Host, elle, est appliquée par le serveur lui-même, à chaque requête, quel que soit l'émetteur.

### 7.4 Ce que fait réellement Jing-Embed

Venons-en au concret. Le cahier des charges du projet le dit noir sur blanc : Jing-Embed applique une **validation de l'en-tête Host et une protection DNS-rebinding MCP**, et restreint CORS à une **liste blanche locale** — localhost et 127.0.0.1 sur les ports 5173 et 3000, rien d'autre, jamais d'étoile : une origine inconnue est refusée.

Sur le mécanisme exact — filtre de notre code, réglage du framework, fonction de l'extension ? — nous restons humbles : à vérifier dans les sources. Ce qui est établi, c'est le principe : un serveur local sans authentification ne survit aux pages malveillantes que s'il refuse les enveloppes mal adressées. La protection existe et son principe est exactement celui de ce chapitre.

### 7.5 L'authentification : OAuth, prudemment

Et si un jour Jing-Embed doit parler au réseau ? La génération 2025-06-18 a apporté un **framework d'autorisation** fondé sur OAuth 2 — des jetons d'accès plutôt que des mots de passe. Prudence : c'est une nouveauté récente, ses détails (découverte des métadonnées, flux exacts, version précise du standard cité) sont à vérifier dans la spec, et une autorisation mal faite est pire qu'une absence — elle donne l'illusion de la sécurité.

Notre position est plus simple : un serveur local n'a pas besoin d'OAuth, il a besoin de **localité**. L'exposition au-delà de 127.0.0.1 refuse de démarrer, sauf jingembed.allow-remote=true — une porte prévue uniquement derrière un reverse proxy authentifié. Le jour où Jing-Embed sortira de la machine, l'authentification sera le premier chantier.

### 7.6 Les dix commandements du serveur MCP sûr

Dix règles, chacune déjà en vigueur dans notre projet — mesurées ou codées, pas rêvées :

1. **Tu lieras localhost par défaut.** Le serveur écoute 127.0.0.1 ; toute exposition réseau refuse de démarrer sans jingembed.allow-remote=true.
2. **Tu valideras l'en-tête Host.** C'est la parade au DNS-rebinding, appliquée à chaque requête MCP.
3. **Tu borneras chaque entrée.** max-chars 16 384 s'applique aussi aux outils MCP ; un texte vide est refusé d'entrée.
4. **Tu répondras toujours en JSON structuré.** Jamais de HTML, jamais de stacktrace : les erreurs partent en {"error": "..."} et les détails techniques restent côté serveur.
5. **Tu ne logueras jamais les textes.** Aucune télémétrie, aucun journal des données utilisateur : ce qui entre ne ressort que sous forme de vecteurs.
6. **Tu restreindras CORS à une liste blanche locale.** Les ports 5173 et 3000 en localhost, rien d'autre, jamais d'étoile.
7. **Tu épingleras tes modèles.** Les fichiers téléchargés sont vérifiés contre des empreintes SHA-256 : un modèle trafiqué refuse de charger.
8. **Tu poseras des en-têtes défensifs.** nosniff contre l'inférence de type, no-store contre la mise en cache des vecteurs.
9. **Tu borneras les volumes.** Corps HTTP limité à 4 Mo, lots limités à 64 entrées : un attaquant ne peut pas te faire avaler l'infini.
10. **Tu exigeras une authentification dès que ça sort de la machine.** allow-remote n'est pas une autorisation, c'est une porte — et le proxy authentifié est son gardien.

Ces dix règles ne viennent pas d'un livre : elles viennent des audits et mesures du projet, racontés en Partie XI. En une phrase : **un serveur local sans mémoire et sans confiance est un serveur qui survit.**

> La meilleure défense d'un serveur local, ce n'est pas un pare-feu : c'est de refuser poliment tout ce qui n'est pas adressé correctement.

**À retenir :**
- Le DNS-rebinding détourne le navigateur : un nom de domaine qui bascule vers 127.0.0.1, et une page malveillante qui parle à ton serveur local.
- La validation Host est LA défense : l'attaquant ne peut pas forger Host depuis le navigateur, la requête de rebinding se dénonce elle-même.
- CORS protège l'utilisateur du navigateur, pas le serveur — et ne joue aucun rôle contre le rebinding ; la validation Host, elle, est côté serveur.
- Jing-Embed applique réellement la validation Host, la protection DNS-rebinding MCP et un CORS en liste blanche locale (5173, 3000) ; le mécanisme interne exact est à vérifier.
- L'authentification OAuth de la spec récente se lit avec prudence ; notre modèle reste la localité, avec authentification obligatoire dès que le serveur sort de la machine.

**Mini-lexique :**
- DNS : annuaire qui traduit les noms de domaine en adresses IP.
- TTL : durée de validité d'une réponse DNS avant redemande.
- rebinding : re-pointage d'un nom de domaine vers une autre IP, ici 127.0.0.1.
- same-origin policy : règle du navigateur limitant les accès entre origines différentes.
- en-tête Host : champ HTTP indiquant le domaine visé, écrit par le navigateur.
- CORS : mécanisme par lequel un serveur autorise des origines croisées précises.

---

## 8. Exercices progressifs

**Objectifs :** vérifier la lecture des messages JSON-RPC ; refaire le handshake complet à la main sur le vrai serveur ; écrire un client MCP minimal sans bibliothèque.

### 8.1 Niveau 1 : décoder des messages

Voici six messages. Pour chacun, dis ce qu'il est (requête, réponse, erreur, notification, batch) et ce qu'il fait ; pour les erreurs, donne la signification exacte du code. Deux de ces messages contiennent une faute de norme : trouve-les et explique laquelle.

```json
{ "jsonrpc": "2.0", "id": 1, "method": "tools/list", "params": {} }
```

```json
{ "jsonrpc": "2.0", "id": 1, "result": { "tools": [] } }
```

```json
{ "jsonrpc": "2.0", "id": 2, "error": { "code": -32601, "message": "Method not found" } }
```

```json
{ "jsonrpc": "2.0", "method": "notifications/initialized" }
```

```json
{ "jsonrpc": "2.0", "id": 3, "result": {}, "error": { "code": -32603, "message": "Internal error" } }
```

```json
{ "jsonrpc": "1.0", "id": 4, "method": "ping" }
```

**Critère de réussite :** six messages classés sans erreur, les deux fautes identifiées (result et error ensemble ; jsonrpc qui n'est pas exactement "2.0"), chaque code expliqué avec le tableau du chapitre 2.

### 8.2 Niveau 2 : le handshake à la main sur le vrai serveur

Lance Jing-Embed (mvn quarkus:dev, ou le lanceur emballé), puis rejoue tout le cycle avec curl, sur http://127.0.0.1:8848/mcp — et lis **chaque** réponse, c'est tout l'exercice.

**Étape 1 — initialize.** Note l'en-tête Accept : c'est lui qui déclare ce que ton client sait recevoir, et sans lui le serveur peut refuser.

```bash
curl.exe -s -i -X POST http://127.0.0.1:8848/mcp -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-03-26","capabilities":{},"clientInfo":{"name":"mon-client","version":"0.1.0"}}}'
```

Lis la réponse : version retenue, capabilities, serverInfo — tu dois y trouver name jing-embed et version 0.2.0-SNAPSHOT. Relève l'en-tête **Mcp-Session-Id** : ton ticket pour la suite, et note la version de protocole réellement annoncée.

**Étape 2 — initialized.** La notification d'accusé de réception, avec le ticket :

```bash
curl.exe -s -i -X POST http://127.0.0.1:8848/mcp -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" -H "Mcp-Session-Id: TON-SESSION-ID" -d '{"jsonrpc":"2.0","method":"notifications/initialized"}'
```

Pas de corps de réponse attendu : c'est une notification. Observe le code HTTP renvoyé (un 202 est la forme normée, mais note ce que ton serveur fait réellement — à vérifier).

**Étape 3 — tools/list.** L'inventaire, toujours avec le ticket :

```bash
curl.exe -s -X POST http://127.0.0.1:8848/mcp -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" -H "Mcp-Session-Id: TON-SESSION-ID" -d '{"jsonrpc":"2.0","id":2,"method":"tools/list"}'
```

Vérifie que les deux outils sont là, avec leurs descriptions et leurs schémas — les vrais noms de paramètres : text pour embed, a et b pour similarity.

**Étape 4 — tools/call embed.** Un texte, un vecteur :

```bash
curl.exe -s -X POST http://127.0.0.1:8848/mcp -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" -H "Mcp-Session-Id: TON-SESSION-ID" -d '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"embed","arguments":{"text":"la baleine explore les profondeurs"}}}'
```

La réponse est un bloc de contenu texte contenant un JSON emboîté. Compte les nombres du vecteur : il doit y en avoir 1 024.

**Étape 5 — tools/call similarity.** Deux textes, un score :

```bash
curl.exe -s -X POST http://127.0.0.1:8848/mcp -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" -H "Mcp-Session-Id: TON-SESSION-ID" -d '{"jsonrpc":"2.0","id":4,"method":"tools/call","params":{"name":"similarity","arguments":{"a":"la baleine explore les profondeurs","b":"the whale explores the deep ocean"}}}'
```

Recommence avec b = "j'achète du pain". Tu dois retrouver notre smoke de référence : environ 0,81 puis environ 0,41 — le même sens en deux langues, contre un sens sans rapport.

**Étape 6 — les cas qui cassent.** Trois variations : un outil inconnu (quelle erreur JSON-RPC ?), un texte vide pour embed (que répond l'outil ?), une requête sans en-tête de session (comment le serveur réagit-il ?). Note ce que tu observes — l'objectif n'est pas que le serveur colle à la spec, mais que tu saches **lire** ce qu'il fait.

**Critère de réussite :** les cinq étapes exécutées, le serverInfo relevé (jing-embed, 0.2.0-SNAPSHOT), les 1 024 nombres comptés, les deux scores proches des valeurs de référence, et une phrase d'interprétation écrite pour chaque réponse — y compris pour les cas qui cassent.

### 8.3 Niveau 3 : écrire un client MCP minimal

Écris un client en Python ou Node (~100 lignes, aucune bibliothèque MCP) qui fait initialize, envoie initialized, appelle tools/call similarity sur deux textes passés en arguments, et affiche le score. Squelette Python — les TODO sont à toi :

```python
import json
import urllib.request
URL = "http://127.0.0.1:8848/mcp"
HEADERS = {"Content-Type": "application/json",
           "Accept": "application/json, text/event-stream"}
def rpc(payload, session_id=None):
    # TODO 1 : POST du JSON sur URL avec HEADERS, plus Mcp-Session-Id
    # si session_id est fourni ; renvoie (corps_dict, session_id_retenu)
    # en lisant l'en-tête Mcp-Session-Id de la réponse.
    ...
def main(a, b):
    init = {"jsonrpc": "2.0", "id": 1, "method": "initialize",
            "params": {"protocolVersion": "2025-03-26",
                       "capabilities": {},
                       "clientInfo": {"name": "mon-client", "version": "0.1"}}}
    # TODO 2 : envoie init, récupère la session ;
    # si "error" dans la réponse, affiche-la et sors proprement.
    ...
    # TODO 3 : envoie la notification initialized (sans id).
    ...
    call = {"jsonrpc": "2.0", "id": 2, "method": "tools/call",
            "params": {"name": "similarity",
                       "arguments": {"a": a, "b": b}}}
    # TODO 4 : envoie call avec la session ; le score est un JSON
    # emboîté dans result.content[0].text — affiche-le proprement.
    ...
main("la baleine explore les profondeurs", "the whale explores the deep ocean")
```

**Critères de réussite :** le programme tient en 100 lignes ou moins ; il tourne contre le vrai serveur et affiche un score proche de 0,81 pour la paire baleine ; il affiche proprement les erreurs JSON-RPC (-32xxx) au lieu de planter ; il envoie l'en-tête Accept et répète Mcp-Session-Id sur chaque requête après initialize. Bonus expert : ajoute le ping et la détection d'une session refusée.

**À retenir :**
- Le niveau 1 ancre la lecture : six messages, deux fautes, zéro hésitation.
- Le niveau 2 rejoue tout le cycle à la main sur http://127.0.0.1:8848/mcp : initialize, initialized, tools/list, deux tools/call, et les cas qui cassent.
- Le niveau 3 transforme la lecture en écriture : un client complet en une centaine de lignes, sans bibliothèque.
- Dans les trois niveaux, le critère est le même : savoir interpréter ce qu'on observe, pas réciter la spec.

**Mini-lexique :**
- handshake à la main : rejeu manuel du rituel d'ouverture avec curl.
- ticket de session : la valeur Mcp-Session-Id à répéter à chaque requête.
- JSON emboîté : un document JSON contenu dans une chaîne d'un autre JSON.
- squelette : programme de départ avec des trous à compléter.
- critère de réussite : condition observable qui valide un exercice.

---

## 9. Pistes bibliographiques

**Objectifs :** disposer des textes fondateurs de cette partie, tous réels et vérifiables — et savoir où chercher le reste.

- **Spécification Model Context Protocol, Anthropic, version 2024-11-05.** La fondation : primitives, cycle de vie, transports stdio et HTTP+SSE — le texte à lire en premier pour comprendre d'où tout vient.
- **Spécification Model Context Protocol, Anthropic, version 2025-03-26.** La révision qui introduit le Streamable HTTP : le transport que Jing-Embed utilise.
- **Spécification Model Context Protocol, Anthropic, version 2025-06-18.** La génération « production » : autorisation, élicitation, contenu structuré — en gardant en tête que la spec a continué d'évoluer ensuite (les révisions plus récentes, dont le mode stateless, sont à vérifier).
- **Spécification JSON-RPC 2.0, jsonrpc.org, 2010.** Le socle : une dizaine de règles qui fondent tout MCP — courte, définitive, à lire une fois en entier.
- **OWASP API Security Top 10, fondation OWASP, édition 2023.** Les dix familles de risques des API modernes : le cadre pour évaluer un serveur exposé, le nôtre compris.
- **Threat Modeling: Designing for Security, Adam Shostack, Wiley, 2014.** La méthode pour penser comme l'attaquant avant d'écrire le code — la discipline derrière le chapitre 7, approfondie en Partie XI.
- **Security Engineering, Ross Anderson, 3e édition, Wiley, 2020.** La sécurité comme ingénierie de systèmes entiers, pas comme collection de rustines — l'angle philosophique du métier.
- **Site Reliability Engineering, Beyer et al., O'Reilly, 2016.** Les flottes, l'équilibrage de charge et la gestion des pannes : le pont direct vers la Partie X.
- **The Web Application Hacker's Handbook, Stuttard et Pinto, 2e édition, 2011.** Le manuel classique des attaques web, pour comprendre la same-origin policy et ses contournements sur pièces.

Deux consignes de lecture. Ces références se donnent sans URL : les chercher toi-même fait partie du travail de l'expert — et te garantit la bonne édition. Et tout ce qui n'est pas dans cette liste — un article de blog sur le rebinding, un benchmark tiers, un détail de spec non vérifié — part du principe qu'il faut le vérifier. Les sections sécurité et transports de la spécification MCP restent la référence pour le rebinding.

**À retenir :**
- Trois versions de la spec MCP (2024-11-05, 2025-03-26, 2025-06-18) rythment la partie ; les révisions ultérieures sont à vérifier.
- JSON-RPC 2.0 est le socle de tout le reste, et il tient en quelques pages.
- OWASP, Shostack et Anderson donnent le cadre de sécurité ; le manuel de Stuttard et Pinto, la mécanique des attaques.
- Le SRE de Google ouvre la Partie X : des flottes, pas des machines.
- Aucune URL inventée : chercher soi-même est une partie de l'exercice.

**Mini-lexique :**
- référence bibliographique : ouvrage ou spécification réel, cité sans lien.
- à vérifier : statut d'une affirmation non encore confirmée — à traiter avant de s'en servir.

---
