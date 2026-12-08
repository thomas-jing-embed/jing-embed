# Partie XI — La sécurité défensive

Bienvenue dans la partie qui change tout, poto. Jusqu'ici, tu as appris à construire : un serveur qui parle OpenAI, un moteur ONNX, du dynamic batching, une JVM réglée. Mais un serveur d'embeddings manipule la matière la plus précieuse qui soit — les textes de tes utilisateurs, souvent confidentiels — et il exécute un modèle téléchargé, c'est-à-dire du code venu d'ailleurs. Cette partie t'emmène du réflexe « mon serveur est local donc il est en sécurité » jusqu'à la posture de l'ingénieur : je modélise une menace, j'applique OWASP, je sécurise ma supply chain, je comprends la crypto que j'utilise, et je dimensionne ma défense sur des menaces vérifiées. Tout ce que tu vas lire est réel : les défenses décrites existent dans le code de Jing-Embed, et chaque chiffre vient du projet ou de son audit du 30 novembre 2026.

---

## 1. Pourquoi la sécurité n'est pas une option

**Objectifs :** comprendre ce que protège réellement un serveur d'embeddings ; démonter le mythe « local donc sécurisé » ; adopter la règle du projet — rien ne s'affirme sans démonstration — ; et découvrir ce que l'audit réel du 30 novembre 2026 a trouvé.

### 1.1 Ce que protège un serveur d'embeddings

Un serveur d'embeddings, c'est un secrétaire privé qui lit tes lettres, les résume en nombres, et te les rend. Ce secrétaire, tu veux le protéger sur trois fronts. D'abord, la **confidentialité des textes** : une lettre juridique, un dossier médical, un bout de code secret, une conversation privée — tout ce qui passe par Jing-Embed ne doit exister nulle part ailleurs que dans la requête et sa réponse. Ensuite, **l'intégrité du modèle** : si le cerveau du secrétaire a été remplacé par un faux, ses résumés valent zéro, et pire — un faux cerveau peut faire bien plus que mal résumer, on le verra au chapitre 4. Enfin, la **disponibilité du service** : le secrétaire travaille avec un processeur et de la mémoire, des ressources finies que quelqu'un peut chercher à saturer.

Remarque ce qui n'est pas dans la liste : il n'y a ni mot de passe d'utilisateur, ni compte bancaire, ni base de données de clients. C'est la première leçon de cette partie — **on ne protège pas « tout », on protège ce qu'on a**. Un serveur d'embeddings n'est pas une banque, et une défense proportionnée part de cet inventaire honnête.

### 1.2 « Local donc sécurisé » est un mythe confortable

Notre choix de départ est réel et il est bon : Jing-Embed écoute sur 127.0.0.1 par défaut — `quarkus.http.host=127.0.0.1` dans la configuration. La boucle locale, c'est la porte de la maison fermée à clé : personne sur Internet ne peut frapper. Mais fermer la porte ne protège pas de tout. Un colis piégé peut être livré à l'intérieur (le modèle téléchargé), une lettre peut être glissée sous la porte par ton propre navigateur (le DNS-rebinding, que tu connais depuis la Partie VIII), et un invité peut être plus curieux que prévu (un client MCP, un script, un collègue).

Le mythe est d'autant plus dangereux qu'il est à moitié vrai : local réduit une classe de risques — l'exposition réseau — mais il n'en élimine aucune autre. La Partie VIII t'a déjà montré une partie du tableau : une page web malveillante peut parler à un serveur local si celui-ci ne valide pas l'en-tête Host. Jing-Embed le valide. Mais ce n'est qu'une brique.

### 1.3 La règle du projet : la sécurité se mesure

Tu portes une exigence — et ce guide la fait sienne : une sécurité capable de parer toute attaque, y compris les attaques assistées par IA. La voie pour y arriver n'est pas la paranoïa, c'est la discipline du projet : **rien ne s'affirme sans démonstration — la sécurité se mesure, elle ne se décrète pas**. Le rate limiting du proxy nginx n'est pas « une bonne pratique » : il est prouvé — 60 requêtes instantanées produisent environ 32 réponses 200 et 28 réponses 503. L'intégrité du modèle n'est pas « vérifiée soigneusement » : chaque fichier téléchargé est comparé à une empreinte SHA-256 épinglée dans la configuration, et un fichier qui ne colle pas empêche le démarrage. L'exposition réseau n'est pas « déconseillée » : elle fait échouer le démarrage, sauf consentement explicite.

Cette règle a un corollaire d'honnêteté qui court dans tout le volume 2 : quand un fait n'est pas vérifié, on l'écrit noir sur blanc. Tu le verras au chapitre 7 avec la menace « Fable 5.2 », et partout ailleurs : pas de pourcentage inventé, pas de chiffre d'épouvante, pas de folklore.

### 1.4 L'audit du 30 novembre 2026 : la preuve que ça sert

Le 30 novembre 2026, Jing-Embed a été audité sur quatre axes — performance, design, sécurité, scalabilité — et l'audit de sécurité a trouvé trois trous réels. Le téléchargeur de modèles ne vérifiait pas l'intégrité des fichiers téléchargés : un modèle falsifié aurait été chargé et exécuté. L'exposition réseau hors de la boucle locale ne produisait qu'un simple avertissement : le serveur démarrait quand même, nu. Et l'outil MCP acceptait un texte d'environ 400 000 caractères d'un coup : une porte ouverte à l'épuisement des ressources. Les trois ont été colmatés, et le chapitre 6 te racontera l'histoire complète, correction par correction.

La leçon de cette partie tient déjà en une phrase : **même un projet soigné a des trous, et l'audit les trouve**. La sécurité n'est pas un état qu'on atteint, c'est une habitude qu'on entretient — et c'est exactement ce que tu vas apprendre à faire.

> À retenir :

- Un serveur d'embeddings protège trois choses : la confidentialité des textes, l'intégrité du modèle, la disponibilité du service.
- « Local » réduit le risque d'exposition réseau, il n'élimine ni les modèles falsifiés ni les attaques via le navigateur.
- La règle du projet : rien ne s'affirme sans démonstration — la sécurité se mesure, elle ne se décrète pas.
- L'audit réel du 30 novembre 2026 a trouvé trois trous, tous colmatés depuis : téléchargement sans vérification, exposition tolérée, texte MCP démesuré.
- La sécurité est une habitude entretenue par l'audit, pas un état atteint une fois.

**Mini-lexique :**

- confidentialité : propriété que seuls les destinataires légitimes lisent une information
- intégrité : propriété qu'une donnée n'a pas été modifiée depuis sa création légitime
- disponibilité : propriété qu'un service répond quand on en a besoin
- boucle locale : l'adresse 127.0.0.1, qui ne sort jamais de la machine
- audit de sécurité : examen méthodique d'un système à la recherche de failles réelles

---

## 2. Modéliser la menace avant de coder

**Objectifs :** poser les quatre questions du modèle de menace ; dresser l'inventaire des actifs, des entrées et des adversaires de Jing-Embed ; survoler STRIDE ; comprendre la leçon de Shostack — un modèle de menace est un document vivant — ; et connaître notre modèle en trois lignes.

### 2.1 Les quatre questions

Avant de construire des murs, on fait l'inventaire de ce qu'on protège et de qui on craint. Quatre questions, dans l'ordre :

1. **Qu'est-ce qu'on protège ?** Les actifs : les textes, le modèle, la capacité de calcul.
2. **Contre qui ?** Les adversaires : qui aurait intérêt ou plaisir à s'attaquer à nous ?
3. **Avec quelles capacités ?** Leur outillage : un navigateur ? un script ? une équipe patiente ?
4. **Quels impacts ?** Ce qu'une réussite de l'adversaire nous coûte : fuite de textes, exécution de code, service mort.

L'analogie de la maison : avant d'acheter une alarme, tu listes ce qu'il y a dedans (question 1), tu penses au rôdeur du quartier ou au cambrioleur organisé (question 2), tu te demandes s'il vient avec un tournevis ou un chalumeau (question 3), et tu évalues ce que tu perds si la cave est vidée (question 4). L'alarme à 800 euros se justifie si la cave contient un atelier complet, pas trois pots de peinture. La sécurité se proportionne à la menace réelle — c'est le fil rouge de toute la partie.

### 2.2 Actifs, entrées, adversaires : l'inventaire de Jing-Embed

Les **actifs**, on les connaît : l'intégrité du modèle (le téléchargement est le moment critique), la confidentialité des textes (de la requête à la réponse), la disponibilité (le processeur et la mémoire, qui saturent à environ 9,4 textes par seconde sur notre machine de test). Les **entrées**, ce sont toutes les portes par lesquelles le monde parle au serveur : les endpoints REST — POST /v1/embeddings, GET /v1/models, GET /v1/health, GET /v1/healthz — l'endpoint MCP sur /mcp, les fichiers de configuration, et le téléchargeur de modèles, qui est lui-même un client HTTP vers le hub. Les **adversaires**, enfin, se répartissent en trois étages honnêtes : le curieux (un collègue, un navigateur ouvert sur une page tierce), le script (un scanner qui essaie des portes ouvertes par milliers dès qu'une IP est exposée), et l'attaquant organisé (qui vise précisément, étudie le code — le nôtre est public — et persévère).

Notre modèle de départ tient en trois lignes : le téléchargement du modèle menace son intégrité ; chaque requête menace la confidentialité de son texte ; chaque rafale menace la disponibilité du processeur. Chaque ligne a déjà sa contre-mesure de première ligne — empreinte SHA-256 épinglée, textes jamais logués et réponses sans cache, limites d'entrée et rate limiting — et le tableau récapitule.

| Actif | Menace principale | Défense de première ligne |
|---|---|---|
| Intégrité du modèle | Falsification au téléchargement | SHA-256 épinglé, refus de charger si le hash ne colle pas |
| Confidentialité des textes | Fuite, log, mise en cache | Textes jamais logués, Cache-Control no-store, aucune télémétrie |
| Disponibilité | Saturation CPU et mémoire | max-chars 16 384, max-batch 64, file bornée, proxy 10 r/s |

### 2.3 STRIDE en survol

STRIDE est la grille classique popularisée par Microsoft, reprise par Shostack dans son livre « Threat Modeling » : six familles de menaces, un moyen mnémotechnique de ratisser large quand on cherche « qu'est-ce qui pourrait mal tourner ». **S**poofing — se faire passer pour quelqu'un d'autre : un hub qui n'est pas le vrai hub, une origine qui n'est pas la bonne (CORS, Host). **T**ampering — altérer une donnée : le fichier modèle modifié entre le hub et le disque. **R**epudiation — nier une action : sans journal d'audit, personne ne peut prouver ce qui s'est passé (chapitre 8). **I**nformation disclosure — la fuite d'information : un texte dans un log, un détail technique dans une erreur. **D**enial of service — empêcher le service de répondre : rafales de requêtes, textes géants. **E**levation of privilege — gagner des droits qu'on n'a pas : exploiter une faille du code natif pour sortir du processus. Chaque lettre trouve son écho dans notre inventaire : c'est la preuve que la grille ratisse bien, et qu'aucune des six familles n'est étrangère à un serveur d'embeddings.

### 2.4 La leçon de Shostack : un document vivant

Shostack insiste sur un point que les débutants ratent presque tous : un modèle de menace n'est pas un exercice qu'on fait une fois avant de coder pour cocher une case. C'est un document **vivant**, qu'on révise à chaque changement du système. Tu exposes le serveur derrière un proxy ? Le modèle change : l'adversaire « script » entre en scène. Tu ajoutes un endpoint ? Nouvelle entrée à examiner. Tu montes la version d'une dépendance ? Nouvelle capacité à vérifier. La pratique du projet suit exactement cette règle : chaque correction de l'audit du 30 novembre 2026 est née d'une révision du modèle — pas l'inverse. Les quatre questions et STRIDE, c'est ton rituel avant chaque modification de Jing-Embed.

> À retenir :

- Les quatre questions — quoi, contre qui, quelles capacités, quels impacts — précèdent toute défense.
- Jing-Embed protège trois actifs, expose cinq entrées REST et MCP, et fait face à trois étages d'adversaires.
- STRIDE ratisse six familles de menaces ; chacune a un écho concret dans notre inventaire.
- Un modèle de menace est un document vivant, révisé à chaque changement du système — la leçon centrale de Shostack.
- La sécurité se proportionne à la menace réelle : l'alarme se justifie par l'inventaire, pas par la peur.

**Mini-lexique :**

- actif : tout ce qui a de la valeur et qu'on doit protéger
- entrée (ou surface d'attaque) : tout canal par lequel le monde parle au système
- adversaire : entité qui cherche à nuire, avec un but, des moyens et de la patience
- STRIDE : grille de six familles de menaces (usurpation, altération, répudiation, fuite, déni de service, élévation de privilèges)
- impact : coût subi si l'adversaire réussit

---

## 3. OWASP appliqué à un serveur d'embeddings

**Objectifs :** comprendre ce que sont l'OWASP Top 10 (2021) et l'API Security Top 10 (2023) ; passer en revue chaque catégorie pertinente pour un serveur d'embeddings ; et lire le tableau récapitulatif catégorie par défense réelle.

### 3.1 OWASP : le menu des risques du web

OWASP, c'est une fondation communautaire qui publie, entre autres, la liste des dix familles de risques les plus fréquentes des applications web — le Top 10, édition 2021 — et sa déclinaison pour les API, l'API Security Top 10, édition 2023. Ces listes ne sont pas une loi ni un examen : ce sont des **menus de risques**, construits à partir de données du terrain, faits pour t'aider à prioriser. L'erreur du débutant, c'est d'en faire une checklist à cocher de haut en bas ; l'attitude de l'expert, c'est de demander pour chaque catégorie : est-ce qu'elle s'applique à mon système, et si oui, qu'est-ce que je fais réellement ? C'est exactement ce qu'on va faire ensemble, et chaque défense citée existe réellement dans le code ou la configuration.

### 3.2 Les catégories, une par une

**Injection (A03).** L'injection consiste à faire exécuter par le système une entrée qui n'aurait jamais dû être exécutée. Nous n'avons pas de base SQL, pas de shell, pas de gabarit : nos entrées sont des textes et du JSON. Le texte envoyé à bge-m3 est traité comme des **données**, jamais comme des instructions — le modèle calcule des nombres, il n'exécute rien. La validation est stricte : pas de texte vide, pas de tableau de tokens en guise d'entrée, corps borné à 4 Mo. Un mot d'honnêteté : l'injection par prompt existe bien dans les systèmes qui collent du texte non fiable dans un prompt de LLM — mais ce risque vit chez le consommateur de nos vecteurs, pas dans notre serveur.

**Accès cassé et identification (A01, A07).** Notre serveur n'a **aucune** authentification : ni login, ni jeton. C'est un choix assumé et documenté, et la défense qui va avec est radicale : sans authentification, pas d'exposition — bind 127.0.0.1 par défaut, échec au démarrage si l'on écoute ailleurs sans jingembed.allow-remote=true, CORS en liste blanche locale (ports 5173 et 3000, jamais d'étoile), validation de l'en-tête Host. L'API Top 10 ajoute BOLA et BFLA — l'accès cassé aux objets d'autrui (Broken Object Level Authorization) et aux fonctions d'autrui (Broken Function Level Authorization) : inapplicables chez nous, le serveur est sans état, sans identifiant ni rôle par objet.

**Défaillances cryptographiques (A02).** Ici, notre défense est l'épinglage SHA-256 des fichiers de modèle (chapitre 4) et la règle des secrets : rien en clair, placeholders A-REMPLACER, et le TLS qui vit devant le serveur, chez le reverse proxy (chapitre 5).

**SSRF (A10, API7).** C'est la catégorie préférée de cette partie, parce qu'elle surprend : notre téléchargeur de modèles est un **client HTTP** — il émet des requêtes vers une URL issue de la configuration. Un attaquant qui contrôlerait cette URL pourrait faire télécharger n'importe quoi, y compris une adresse interne du réseau. Notre défense réelle : base-url limité à https et aux deux hôtes connus — huggingface.co et modelscope.cn — avec la boucle locale libre en développement, et une protection anti path traversal sur les champs repo et file : impossible d'injecter des segments comme .. dans le chemin.

**Déni de service et consommation de ressources (API4).** L'adversaire envoie un texte d'un million de caractères, un batch de mille textes, ou dix mille requêtes. Réponse réelle : body limit 4 Mo, max-chars 16 384, max-batch 64 (au-delà : HTTP 400, jamais de découpage), dynamic batching avec file bornée (queue-size 256) et attente plafonnée (wait-ms 60 000) — au-delà, HTTP 503, le signal de backpressure. Devant le serveur, nginx limite à 10 requêtes par seconde par IP avec une rafale de 30 sans délai.

**Fuite de données.** Pas de télémétrie, textes jamais logués, Cache-Control: no-store, X-Content-Type-Options: nosniff, erreurs au format OpenAI — un corps d'erreur structuré, les détails techniques restent côté serveur, jamais de stacktrace vers le client.

**Composants vulnérables (A06).** Jackson 2.21.8, Netty 4.1.139, ONNX Runtime 1.32.0 : aucune CVE exploitable au 30 novembre 2026, vérifié lors de l'audit. La méthode complète — vérifier, mettre à jour, épingler — est l'objet du chapitre 4.

**Mauvaise configuration (A05) et journalisation (A09).** Nos valeurs par défaut sont durcies dans application.properties — ce n'est pas le serveur qui exige de l'utilisateur qu'il pense à se protéger. Côté supervision : on surveille ce qu'on peut sans toucher aux textes — rafales de 503, échecs de démarrage, consommation CPU et mémoire — et c'est tout l'objet du chapitre 8.

### 3.3 Le tableau récapitulatif

| Catégorie OWASP | Risque concret | Défense réelle de Jing-Embed |
|---|---|---|
| A01 Accès cassé | Un script ou une page web parle au serveur | Bind 127.0.0.1, Host validé, CORS en liste blanche, exposition refusée par défaut |
| A02 Défaillances crypto | Modèle falsifié, secrets en clair | SHA-256 épinglé ; TLS au proxy ; secrets hors du code |
| A03 Injection | Entrées malveillantes | Validation stricte : pas de texte vide, pas de tableau de tokens, body 4 Mo |
| A04 Conception non sûre | Détails dangereux par défaut | Fail-closed : pas d'exposition sans allow-remote, modèle invalide refusé |
| A05 Mauvaise configuration | CORS en étoile, limites absentes | Valeurs durcies par défaut, jamais d'étoile, limites actives |
| A06 Composants vulnérables | Dépendance avec CVE | Jackson 2.21.8, Netty 4.1.139, ORT 1.32.0 — aucune CVE exploitable au 2026-11-30 |
| A07 Identification | Pas d'authentification du tout | Assumé : sans authentification, pas d'exposition ; proxy authentifié sinon |
| A08 Intégrité logicielle | Modèle ou dépendance falsifiés | Hash épinglé par fichier ; actions CI épinglées par SHA ; permissions CI minimales |
| A09 Journalisation | Incident invisible | Signaux sans contenu : 503, échec au démarrage, CPU et RSS |
| A10 / API7 SSRF | URL de téléchargement détournée | base-url limité à https + huggingface.co et modelscope.cn ; anti path traversal |
| API4 Consommation sans limite | Textes géants, rafales | max-chars 16 384, max-batch 64, file bornée, 503 ; proxy 10 r/s + rafale 30 |
| API1 / API5 BOLA, BFLA | Accès cassé aux objets ou fonctions d'autrui | Inapplicable : serveur sans état, sans identifiant ni rôle |

> À retenir :

- OWASP Top 10 (2021) et API Security Top 10 (2023) sont des menus de risques pour prioriser, pas des checklists à cocher.
- Chaque catégorie pertinente a une défense réelle et vérifiée dans Jing-Embed — aucune ligne du tableau n'est décorative.
- Le SSRF est la catégorie qu'on n'attend pas : un téléchargeur de modèles est un client HTTP qu'il faut brider.
- Sans authentification, la défense est l'absence d'exposition — assumée, documentée, et appliquée par échec au démarrage.
- Les erreurs partent au format OpenAI sans détail technique, et les textes ne sont jamais logués.

**Mini-lexique :**

- OWASP : fondation communautaire qui publie des références de risques applicatifs
- SSRF : amener le serveur à émettre lui-même une requête vers une cible choisie par l'attaquant
- CVE : identifiant public d'une vulnérabilité connue dans un logiciel
- backpressure : signal qui refuse une requête (HTTP 503) plutôt que de laisser le système s'effondrer
- fail-closed : comportement qui refuse par défaut, et n'ouvre que sur consentement explicite

---

## 4. La supply chain, le danger qui vient d'ailleurs

**Objectifs :** comprendre pourquoi un fichier de modèle est du code exécutable ; connaître notre défense — les SHA-256 épinglés et le refus de charger ; peser la confiance déléguée aux miroirs ; adopter la méthode vérifier, mettre à jour, épingler ; et lire les leçons publiques de SolarWinds et de xz.

### 4.1 Un fichier de modèle est du code

La supply chain, c'est la chaîne de tous les gens et de tous les logiciels qui contribuent à ce que ton serveur exécute — et qu'il **exécute sans le lire**. Or voici la vérité qui dérange : un fichier .onnx n'est pas une donnée, c'est un programme. Il décrit un graphe de calcul que ONNX Runtime — du code natif écrit en C++, c'est-à-dire compilé directement pour ta machine, comme un .exe, par opposition au bytecode Java — charge en mémoire, alloue, et exécute. Charger un modèle, c'est lancer son code. Un .onnx compromis, soigneusement forgé, peut exploiter une faille de l'exécution native : ce n'est pas un vecteur « théorique », c'est le risque d'**exécution de code arbitraire** sur ta machine, avec tes droits, dans ton processus. L'analogie du colis : une photo n'agit pas, un programme si — et un modèle ressemble à une photo, mais agit comme un programme. Pour savoir si le colis a été ouvert en route, il faut un sceau — le nôtre s'appelle SHA-256.

### 4.2 Notre défense : l'épinglage SHA-256

Jing-Embed épingle l'empreinte de chaque fichier téléchargé, dans la configuration réelle :

```text
jingembed.model.expected-sha256=model_quantized.onnx=16de7ea1146ca427e14938ec3e9abfdcaff0e6ac76434cd693ac35d761250bcb,tokenizer.json=249df0778f236f6ece390de0de746838ef25b9d6954b68c2ee71249e0a9d8fd4,sentencepiece.bpe.model=cfc8146abe2a0488e9e2a0c56de7952f7c11ab059eca145a0a727afce0db2865
```

Trois fichiers, trois empreintes : le modèle int8 lui-même, le tokenizer, et son vocabulaire SentencePiece. Le serveur calcule le SHA-256 de ce qui arrive et compare ; si le hash ne colle pas, **il refuse de charger**. Refuser de charger, chez nous, veut dire refuser de démarrer — le contraire du « on démarre et on verra bien ». C'est la philosophie de la Partie IV : les pannes bruyantes sont des cadeaux, les dégradations silencieuses sont des pièges. Le coût de cette rigueur est honnête : quand tu changes de modèle, tu dois mettre à jour les empreintes — la configuration le rappelle, et le chapitre 9 te fait faire la manipulation.

### 4.3 Les miroirs : la confiance déléguée, et ses limites

Pour servir la Chine sans VPN, nous téléchargeons aussi depuis ModelScope — le miroir dont une sonde a confirmé qu'il héberge bien BAAI/bge-m3 (le 23 novembre 2026) — et la stratégie de distribution prévoit des miroirs Gitee et GitCode. Qu'est-ce qu'on délègue exactement ? La **disponibilité** du fichier et la **correction du service** : on suppose que le miroir nous sert le fichier demandé. Mais pas sa **pureté** : c'est le hash épinglé qui la garantit, et il fonctionne justement parce qu'on ne fait pas confiance au transport. Un miroir compromis peut nous servir un faux modèle : le hash le dénonce, le démarrage échoue, et l'alarme sonne — le chapitre 8 t'apprend à la lire. C'est la beauté du hachage : il transforme la confiance en une simple comparaison d'empreintes — le chapitre 5 démonte le mécanisme (256 bits écrits en 64 caractères hexadécimaux).

### 4.4 Les dépendances : vérifier, mettre à jour, épingler

Nos dépendances directes qui font tourner le service — Jackson 2.21.8 (le JSON), Netty 4.1.139 (le réseau), ONNX Runtime 1.32.0 (l'exécution du modèle) — ont été passées au crible lors de l'audit : **aucune CVE exploitable au 30 novembre 2026**. Ce résultat n'est pas de la chance, c'est une méthode en trois verbes. **Vérifier** : un audit de dépendances régulier, qui cherche les CVE connues sur les versions utilisées. **Mettre à jour** : ne pas laisser traîner une version qui a une CVE corrigée plus loin. **Épingler** : verrouiller les versions exactes pour que les builds soient reproductibles — un build reproductible est un build qu'on peut auditer, un build flottant est un build qu'on subit. La chaîne complète s'étend au-delà du code : le chapitre suivant de la chaîne, ce sont les outils qui construisent.

### 4.5 La CI : la chaîne de ceux qui construisent

Notre CI tourne avec des **permissions minimales** — le job ne peut faire que ce dont le build a besoin, pas plus — et des **actions épinglées par le SHA du commit**, pas par un tag ni par un nom de branche. Pourquoi ce détail compte : un tag peut être déplacé pour pointer sur un commit différent, un SHA ne ment pas. C'est, appliquée au code de la CI, la même règle qu'au modèle : on exécute ce qu'on a vérifié, rien d'autre.

### 4.6 Les leçons publiques : SolarWinds et xz

Deux événements publics, bien datés, résument toute la matière du chapitre. En décembre 2020, l'éditeur SolarWinds a vu sa chaîne de compilation compromise : la mise à jour de son logiciel Orion distribuait une porte dérobée, et des milliers d'organisations l'ont installée en toute confiance — parce que la mise à jour venait de la bonne source. En mars 2024, l'utilitaire de compression xz-utils, présent dans presque toutes les distributions Linux, a failli embarquer une porte dérobée introduite par un contributeur patient qui avait gagné la confiance des mainteneurs ; la faille a été repérée avant la diffusion massive, par hasard et par la curiosité d'un développeur. Deux leçons identiques : **la confiance est un privilège accordé, jamais acquis** — elle se vérifie à chaque livraison, elle se révoque, et aucune source n'est au-dessus de la vérification. C'est exactement ce que nos hashes épinglés mettent en œuvre, fichier par fichier.

> À retenir :

- Un fichier .onnx est un programme : le charger, c'est l'exécuter — un modèle compromis vaut une exécution de code arbitraire.
- Notre sceau : SHA-256 épinglé par fichier, refus de charger si le hash ne colle pas, démarrage refusé.
- Les miroirs (ModelScope, Gitee) fournissent la disponibilité ; le hash fournit la pureté — on ne délègue jamais la seconde.
- La méthode des dépendances tient en trois verbes : vérifier (CVE), mettre à jour, épingler (builds reproductibles).
- SolarWinds (décembre 2020) et xz (mars 2024) le prouvent : la confiance est un privilège accordé, jamais acquis.

**Mini-lexique :**

- supply chain : chaîne de tous les contributeurs et logiciels qui aboutissent à ce qu'on exécute
- épingler (pinning) : fixer une version ou une empreinte exacte et vérifiée
- hash : empreinte de taille fixe calculée sur un contenu, qui le dénonce s'il change
- porte dérobée : accès secret laissé dans un logiciel à l'insu de ses utilisateurs
- CI : intégration continue, la chaîne automatisée qui construit et teste à chaque envoi de code

---

## 5. La cryptographie appliquée, sans folklore

**Objectifs :** distinguer ce que le hachage prouve (l'intégrité) de ce qu'il ne prouve pas (la confidentialité) ; comprendre où vit le TLS chez nous — devant le serveur, pas dedans ; adopter les règles de l'aléa et des secrets ; et retenir les trois commandements de la crypto appliquée.

### 5.1 Le hachage prouve l'intégrité, pas la confidentialité

SHA-256 est une fonction de hachage : un texte de n'importe quelle taille devient une empreinte de 256 bits, écrite en 64 caractères hexadécimaux. Trois propriétés font tout son intérêt. Elle est **déterministe** : le même contenu donne toujours la même empreinte. Elle est **sensible** : changer un seul bit du modèle change complètement l'empreinte — l'effet d'avalanche. Elle est **à sens unique en pratique** : retrouver le contenu à partir de l'empreinte est infaisable avec les moyens connus, et fabriquer un contenu différent qui produit la même empreinte aussi. Le hachage est donc un sceau de cire : il prouve que le colis n'a pas été ouvert depuis qu'on a posé le sceau — c'est ce qu'on exploite au chapitre 4. Mais un sceau ne cache rien : **le hash prouve l'intégrité, jamais la confidentialité**. Confondre hachage et chiffrement est la première erreur du folklore : le hash circule librement, il ne protège pas le texte lui-même.

### 5.2 Le TLS chiffre le transport — et il vit devant chez nous

Le TLS est le protocole qui chiffre le trajet : celui qui écoute le fil ne lit rien. Mais un chiffrement, ça s'installe, ça se configure, ça se renouvelle (certificats) — et c'est un métier. Notre choix réel : le TLS **ne vit pas dans Jing-Embed**, il vit devant — chez le reverse proxy, qui termine la connexion chiffrée et parle au serveur en local. C'est la séparation des rôles : le serveur calcule des embeddings, le proxy fait la porte blindée. Notre configuration de référence (docs/deploy/nginx.conf) prévoit même l'authentification par mot de passe haché (auth_basic + htpasswd) pour le jour où le proxy écoute ailleurs que sur la boucle locale. Et une précision d'honnêteté : le TLS chiffre le transport, il n'authentifie pas les utilisateurs de ton API — ce sont deux garanties distinctes, et la seconde passe par l'authentification du proxy, pas par le chiffrement.

### 5.3 L'aléa et les secrets : ne jamais réinventer, ne jamais exposer

Toute la cryptographie repose sur l'aléa — clés, nonces, sels — et l'aléa ne s'improvise pas : on utilise le générateur aléatoire du système, conçu pour être cryptographiquement sûr, jamais un bricolage maison ni un générateur de jeu vidéo. Quant aux secrets, la règle du projet est simple et vécue : **jamais de secret en clair** — ni dans le code, ni dans la configuration versionnée, ni dans un chat. Les fichiers du projet portent des placeholders A-REMPLACER, et la pratique quotidienne consiste à ne jamais coller un vrai secret dans une conversation. Un secret s'expose une fois, il est mort ; il se stocke chiffré ou dans un gestionnaire dédié, il se limite en portée, et il se renouvelle.

### 5.4 Les trois commandements

1. **N'invente pas ta crypto.** Un algorithme maison est cassé avant même d'être publié ; on utilise les primitives éprouvées, dans leurs usages prévus.
2. **Épingle les versions.** Comme pour le modèle : une bibliothèque crypto se vérifie et se verrouille — c'est le chapitre 4 appliqué à la crypto.
3. **Fais auditer.** Aucun projet ne voit ses propres fautes de crypto ; un regard extérieur est le seul test qui vaille.

### 5.5 La gestion des clés, en deux paragraphes

Premier paragraphe — où vivent les clés. Une clé ne vit jamais dans le code ni dans git ; elle vit dans l'environnement du processus (variable d'écran ou fichier protégé hors du dépôt) ou, à l'échelle, dans un coffre à secrets dédié que seul le service autorisé lit. Sa portée est minimale — une clé par usage — et sa durée de vie est bornée : une clé qui tourne depuis, disons, trois ans est une clé qui a probablement fui sans qu'on le sache. Deuxième paragraphe — ce que ça veut dire pour nous, honnêtement. Aujourd'hui, Jing-Embed n'a presque **pas** de clés : pas d'authentification, pas d'accès cloud dans l'artefact — et c'est un choix de conception, pas un oubli. Notre sécurité repose sur l'épinglage de hashes et sur l'absence d'exposition, deux mécanismes qui n'ont pas besoin de secrets pour tenir. Le jour où nous ajouterons l'authentification du proxy, nous gérerons exactement une clé de plus — le fichier htpasswd, qui ne contient que des mots de passe hachés. La bonne crypto commence par n'en déployer que ce qu'on sait gérer.

> À retenir :

- SHA-256 prouve l'intégrité, jamais la confidentialité : c'est un sceau, pas un coffre.
- Le TLS chiffre le transport et vit chez nous devant le serveur — chez le reverse proxy — pas dedans.
- L'aléa ne s'improvise pas ; un secret ne se stocke jamais en clair ; les fichiers du projet portent des placeholders A-REMPLACER.
- Les trois commandements : n'invente pas ta crypto, épingle les versions, fais auditer.
- Aujourd'hui, Jing-Embed n'a presque pas de clés — et c'est un choix de conception, pas un oubli.

**Mini-lexique :**

- hachage : transformation à sens unique d'un contenu en empreinte de taille fixe
- effet d'avalanche : un changement minuscule du contenu bouleverse l'empreinte
- TLS : protocole qui chiffre la connexion entre deux machines
- nonce et sel : valeurs aléatoires à usage unique, pour que rien ne se répète
- rotation : renouvellement périodique d'un secret, qui borne sa durée de vie

---

## 6. La défense en profondeur, couche par couche

**Objectifs :** comprendre le principe des couches qui se couvrent mutuellement ; descendre les cinq couches réelles de Jing-Embed, du réseau jusqu'aux données ; et lire l'histoire vraie de l'audit du 30 novembre 2026 — trois trous réels, trois leçons durables.

### 6.1 Le principe : aucune couche n'est parfaite

La défense en profondeur part d'une humilité : toute couche de défense finit par être contournée, alors on en empile plusieurs, chacune supposant que les précédentes ont échoué. Le château fort : les douves ne suffisent pas (on peut les traverser), ni la muraille (on peut l'escalader), ni la porte (on peut la forcer) — mais les quatre ensemble rendent l'attaque longue, bruyante et coûteuse. Traduit en serveur : si le bind local est contourné par une page de ton navigateur, la validation Host prend le relais ; si une entrée invalide passe la validation, les limites de taille encaissent ; si une erreur se produit, elle ne fuit rien ; si tout le reste échoue, la supervision détecte. Personne ne parie sur une couche parfaite.

### 6.2 Les cinq couches de Jing-Embed

**Réseau.** Bind 127.0.0.1 par défaut ; écouter ailleurs fait **échouer le démarrage** tant que jingembed.allow-remote=true n'est pas posé explicitement — et cette clé n'est prévue que derrière un proxy authentifié. C'est le fail-closed du chapitre 1, appliqué dès la première seconde de vie du processus.

**HTTP.** Le corps est borné à 4 Mo ; l'en-tête Host est validé (la parade au DNS-rebinding de la Partie VIII) ; CORS est une liste fermée d'origines locales — les ports 5173 et 3000, en localhost et en 127.0.0.1, jamais d'étoile ; les réponses portent X-Content-Type-Options: nosniff et Cache-Control: no-store ; et la compression gzip est active — elle réduit le trafic sans rien stocker.

**Application.** La validation des entrées : pas de texte vide, pas de tableau de tokens, max-chars 16 384 — appliqué aussi aux outils MCP —, max-batch 64 au-delà duquel c'est HTTP 400, jamais un découpage silencieux. Et les erreurs partent au format OpenAI, structurées, sans détail technique : l'attaquant apprend « échec », jamais pourquoi.

**Données.** Les textes ne sont jamais logués, aucune télémétrie, pas de cache des vecteurs : la donnée sensible ne se dépose nulle part — c'est la couche la plus profonde, celle qui rend les autres pardonnables.

**Moindre privilège.** Chaque acteur du système n'a que les droits dont il a besoin : la CI tourne avec des permissions minimales, les actions sont épinglées par SHA, et le principe s'applique à toute la chaîne — un processus qui tourne en super-utilisateur par confort est une couche de moins pour l'attaquant.

| Couche | Défense réelle |
|---|---|
| Réseau | Bind 127.0.0.1, échec au démarrage sans jingembed.allow-remote=true |
| HTTP | Body 4 Mo, Host validé, CORS local, nosniff et no-store, gzip |
| Application | Validation, max-chars 16 384, max-batch 64, erreurs OpenAI sans détail |
| Données | Textes jamais logués, zéro télémétrie, zéro cache |
| Privilèges | CI à permissions minimales, actions épinglées par SHA |

### 6.3 L'histoire vraie de l'audit du 30 novembre 2026

Le jour de l'audit, le modèle de menace du chapitre 2 a été repris à zéro, et trois trous réels sont tombés. **Premier trou : le téléchargement sans vérification d'intégrité.** Le téléchargeur récupérait les fichiers et les chargeait, sans comparaison à une empreinte — un modèle falsifié en route aurait été exécuté : le risque d'exécution de code du chapitre 4, grand ouvert. Correction : les SHA-256 épinglés, refus de charger, démarrage refusé. **Deuxième trou : l'exposition réseau tolérée.** Écouter sur 0.0.0.0 ne produisait qu'un avertissement dans les logs, et le serveur démarrait — nu, sans authentification. Correction : l'échec au démarrage, sauf consentement explicite par jingembed.allow-remote=true. **Troisième trou : le MCP démesuré.** L'outil embed acceptait un texte d'environ 400 000 caractères d'un coup — mesuré pendant l'audit, pas estimé — soit un long calcul monopolisé par une seule requête (le temps exact n'a pas été chronométré — à vérifier). Correction : max-chars appliqué aussi aux outils MCP, la même limite de 16 384 que l'API REST.

Ce que ces trois trous ont en commun mérite d'être dit : ils n'étaient pas des bugs d'inattention, c'étaient des **défauts de posture**. L'audit les a tous trois convertis en la même leçon : ce qui doit être garanti se garantit par refus, pas par politesse. Et la leçon pour toi, Thomas : même un projet soigné, audité, testé, a des trous — **l'audit est l'outil qui les trouve, pas la preuve qu'il n'y en a pas**.

> À retenir :

- La défense en profondeur empile des couches, chacune supposant que les précédentes ont échoué.
- Nos cinq couches : réseau (bind local, fail-closed), HTTP (bornes, Host, CORS, en-têtes), application (validation, limites, erreurs sans fuite), données (jamais de log), moindre privilège.
- L'audit du 30 novembre 2026 a trouvé trois trous réels : téléchargement sans hash, exposition tolérée, MCP à 400 000 caractères.
- Chaque trou était un défaut de posture, corrigé par refus : hash épinglé, échec au démarrage, max-chars MCP.
- L'audit trouve des trous — il ne prouve jamais qu'il n'y en a pas.

**Mini-lexique :**

- défense en profondeur : empilement de couches de défense indépendantes
- moindre privilège : n'accorder à chaque acteur que les droits strictement nécessaires
- posture : ensemble des choix par défaut d'un système face au risque
- 0.0.0.0 : adresse d'écoute qui signifie « toutes les interfaces », donc exposition réseau
- stacktrace : trace technique d'une erreur, précieuse pour l'attaquant, jamais envoyée au client

---

## 7. Les attaques assistées par IA — et la défense qui tient

**Objectifs :** dresser le paysage honnête de l'attaque assistée par IA en 2026 ; comprendre pourquoi elle accélère sans créer de nouvelles classes de failles ; lire le statut exact de « Fable 5.2 » ; et appliquer la règle du projet — dimensionner la défense sur des menaces vérifiées.

### 7.1 Le paysage 2026, sans sensationnalisme

Ce qui est établi et public : les modèles de langage accélèrent toutes les phases de l'attaque. La **génération de payloads** — produire en masse des entrées tordues, des variantes de contournement, des messages d'hameçonnage crédibles et personnalisés. Le **fuzzing automatisé** — bombarder une cible de milliers d'entrées invalides et trier celles qui font planter, à une vitesse qu'un humain ne tient pas. La **découverte assistée de vulnérabilités** — relire du code, proposer des exploitations, enchaîner les hypothèses : il existe des démonstrations publiques documentées, comme le projet Big Sleep de Google Project Zero, qui a trouvé et signalé fin 2024 une vraie faille exploitable dans SQLite à l'aide d'un agent IA. Et l'**ingénierie sociale accélérée** — des messages plus convaincants, à plus grande échelle, ciblant les humains qui ont les clés.

Ajoutons un fait que tu connais déjà : ce guide lui-même est écrit avec une IA. Le même outil qui accélère l'attaque accélère la défense : documentation, tests, audits, cas limites — il industrialise les deux côtés.

### 7.2 L'honnêteté : l'accélération, pas de nouvelles classes

Le point qui sépare la paranoïa de la défense sérieuse : **l'IA ne crée pas de nouvelles classes de failles**. Elle n'invente pas de catégorie au-delà des douze lignes du tableau du chapitre 3. Ce qu'elle change, c'est le **rythme** : ce qu'un attaquant patient mettait des semaines à produire se produit en minutes, et ce qu'une équipe organisée faisait devient accessible à un individu outillé. La conséquence n'est pas de nouvelles défenses magiques, c'est une exigence de **cadence** : les mêmes défenses fondamentales — bornes d'entrée, fail-closed, hashes épinglés, mises à jour — doivent être appliquées systématiquement et **vérifiées automatiquement en continu**, comme notre job de CI qui rejoue le vrai nginx contre le vrai serveur sous un vrai déluge à chaque envoi de code. Face à une attaque industrialisée, la défense qui tient est celle qui se teste toute seule, tout le temps.

### 7.3 « Fable 5.2 » : le statut officiel, mot pour mot

Tu cites, dans nos discussions, le nom « Fable 5.2 » comme référence d'une menace offensive avancée assistée par IA. Voici le statut officiel, et ce guide s'y tient : **« Fable 5.2 » est citée par l'utilisateur du projet ; son existence et ses capacités sont À VÉRIFIER par recherche web, et cette vérification est prévue pour une discussion ultérieure.** Dans cette partie, ce nom n'est donc jamais présenté comme un fait établi, aucune capacité ne lui est inventée, et aucune défense n'est dimensionnée sur lui. Un risque non vérifié n'est ni un mythe ni une certitude : c'est une **question en attente**, et tant qu'elle est en attente, elle ne déplace pas une ligne de notre défense.

### 7.4 La règle du projet : des menaces vérifiées, des murs mesurés

Et c'est précisément ce qui rend la défense solide. Toutes les défenses de cette partie existent parce qu'une menace a été **démontrée** : le hash épinglé parce qu'un téléchargement non vérifié a été pointé par l'audit ; l'échec au démarrage parce que l'exposition tolérée a été mesurée ; le rate limiting parce qu'un déluge réel de 60 requêtes a été rejoué ; le max-chars MCP parce qu'un texte de 400 000 caractères a été réellement envoyé. Aucune de ces défenses ne dépend de savoir **qui** génère l'attaque : une machine qui produit dix mille textes géants frappe exactement les mêmes murs qu'un humain qui en produit un. Un attaquant assisté par IA ne contourne pas max-chars 16 384, il le rencontre — comme tout le monde. La règle tient en une phrase : **on dimensionne la défense sur des menaces vérifiées et mesurées, pas sur des légendes** — et quand une menace nouvelle sera vérifiée, le modèle de menace du chapitre 2 sera révisé, et la défense suivra. C'est ça, une posture d'expert : pas de mépris pour l'inconnu, pas de soumission au folklore — de la mesure, de la révision, de la rigueur.

> À retenir :

- L'IA industrialise l'attaque — fuzzing, payloads, découverte de failles, ingénierie sociale — et industrialise la défense du même mouvement.
- Elle n'invente pas de nouvelles classes de failles : le tableau OWASP du chapitre 3 reste complet ; ce qui change, c'est la cadence exigée.
- « Fable 5.2 » : citée par l'utilisateur, existence et capacités à vérifier — jamais un fait établi, aucune capacité inventée.
- Nos murs tiennent quel que soit l'émetteur : dix mille entrées géantes frappent le même max-chars qu'une seule.
- On dimensionne la défense sur des menaces vérifiées et mesurées, pas sur des légendes.

**Mini-lexique :**

- fuzzing : bombardement d'entrées invalides pour faire planter un système
- payload : entrée conçue pour exploiter une faille précise
- ingénierie sociale : attaque qui vise l'humain plutôt que le code
- classe de faille : famille de vulnérabilités partageant le même mécanisme
- cadence : rythme auquel on applique et vérifie les défenses

---

## 8. Réagir quand ça arrive

**Objectifs :** connaître les signaux à surveiller sans jamais loguer les textes ; adopter la démarche isoler, comprendre, corriger, publier ; passer la checklist de durcissement avant toute exposition réseau ; et disposer d'un plan de réponse minimal en cinq étapes.

### 8.1 Les signaux, sans jamais loguer les textes

Un serveur qui ne logue jamais les textes doit surveiller autre chose — et il le peut. **Les rafales de 503.** Chaque 503 est un refus propre : file pleine, délai dépassé, proxy saturé. Une rafale n'est pas une panne, c'est un signal — quelqu'un pousse trop fort, ou un client légitime s'est emballé ; compter les 503, c'est mesurer la pression sans lire un seul mot. **Le démarrage refusé.** Un hash invalide empêche le serveur de démarrer : c'est l'alarme du chapitre 4 qui sonne — quelqu'un a touché aux fichiers du modèle, ou le miroir a servi autre chose. Ce refus n'est pas un bug, c'est la défense qui parle. **La consommation anormale.** Notre serveur a des repères mesurés : environ 1,1 Go de RSS à froid, 1,3 Go sous charge, un tas mémoire d'environ 200 Mo, et un plafond de débit autour de 9,4 textes par seconde — la limite du processeur. Un RSS qui grimpe sans raison ou un processeur qui brûle sans trafic, c'est un signal. Tout se surveille avec les outils du système, jamais avec le contenu des requêtes.

### 8.2 La démarche : isoler, comprendre, corriger, publier

**Isoler** : couper l'exposition — retirer jingembed.allow-remote, fermer le port, débrancher le proxy — parce qu'un incident qui dure grossit. **Comprendre** : reproduire ce qui s'est passé, lire les journaux qui existent (ils ne contiennent jamais de textes, mais des codes, des durées, des échecs), formuler une hypothèse précise. **Corriger** : appliquer la correction, puis écrire le test de régression qui aurait attrapé le problème — c'est la règle du projet, et c'est elle qui distingue un rustineur d'un ingénieur. **Publier** : documenter ce qui s'est passé, ce qu'on a fait, ce que les utilisateurs doivent savoir — les incidents taisibles sont les seuls qui se reproduisent.

### 8.3 La checklist avant TOUTE exposition réseau

Le jour où tu poses jingembed.allow-remote=true, ces quatre éléments sont non négociables — chacun existe déjà dans nos fichiers. **Un reverse proxy authentifié** : nginx avec auth_basic et un fichier htpasswd, les lignes sont prévues, commentées, dans docs/deploy/nginx.conf. **Le rate limiting** : 10 requêtes par seconde par IP avec rafale de 30 sans délai — la politique prouvée du chapitre 1 — et la santé reste hors limite pour que la supervision ne soit jamais étranglée.

```text
limit_req_zone $binary_remote_addr zone=jingembed:10m rate=10r/s;
location / {
    limit_req zone=jingembed burst=30 nodelay;
    limit_req_status 503;
    proxy_pass http://jingembed;
}
```

**Le TLS** : la connexion chiffrée se termine au proxy — jamais de trafic de textes en clair sur un réseau qu'on ne contrôle pas. **La supervision** : les signaux du chapitre — 503, démarrages, RSS, CPU — branchés sur une alerte. Et une dernière chose, la plus importante : cette configuration est **validée en continu** — le job de CI nginx-e2e rejoue un vrai nginx, un vrai serveur et un vrai déluge à chaque envoi de code. Une checklist qui n'est pas testée automatiquement est une intention, pas une défense.

### 8.4 Le plan de réponse minimal, en cinq étapes

1. **Contenir.** Couper l'exposition dans la minute : proxy arrêté, allow-remote retiré, machine isolée si besoin. On contient d'abord, on comprend ensuite.
2. **Qualifier.** Établir les faits datés : quoi, depuis quand, par quelle entrée, avec quel impact probable — sans spéculer au-delà des signaux observés.
3. **Corriger.** Réparer la cause, pas le symptôme, et ajouter le test de régression qui l'aurait attrapée.
4. **Communiquer.** Prévenir les utilisateurs concernés, avec des faits et des dates, sans délai inutile et sans dramatisation.
5. **Apprendre.** Mettre à jour le modèle de menace du chapitre 2 et relire les couches du chapitre 6 : un incident qui ne change rien au système est un incident perdu.

> À retenir :

- On surveille des signaux sans contenu : rafales de 503, démarrages refusés, RSS et CPU — jamais les textes.
- La démarche tient en quatre verbes : isoler, comprendre, corriger (avec test de régression), publier.
- Avant toute exposition : proxy authentifié, 10 r/s avec rafale de 30, TLS, supervision — et validation continue par le job nginx-e2e.
- Le rate limiting est prouvé : la politique du chapitre 1 (rafale absorbée, excédent refusé).
- Un incident qui ne modifie ni le modèle de menace ni les tests est un incident perdu.

**Mini-lexique :**

- RSS : mémoire réellement occupée par le processus, mesurée par le système
- 503 : code HTTP « service indisponible », utilisé ici comme signal de backpressure
- régression : réapparition d'un défaut déjà corrigé — d'où les tests de régression
- htpasswd : fichier de mots de passe hachés utilisé par l'authentification nginx
- contenir : limiter immédiatement la portée d'un incident avant de le comprendre

---

## 9. Exercices progressifs

**Objectifs :** vérifier sur papier que le vocabulaire est acquis ; manipuler les vraies défenses du projet — hash, fail-closed, limites, en-têtes — ; puis créer, au choix, un mini threat model ou un fuzzer contre le vrai serveur.

### 9.1 Niveau 1 — Sur papier : modéliser et classer

Choisis un petit service de ton invention — par exemple une API locale qui range tes notes. Sur une page : réponds aux quatre questions du chapitre 2 (quoi, contre qui, quelles capacités, quels impacts), liste trois actifs, trois entrées, trois adversaires. Puis classe ces cinq scénarios dans les catégories OWASP du chapitre 3, avec une justification d'une phrase : un texte de dix millions de caractères envoyé à l'API ; le fichier du modèle remplacé par un autre ; une page web de ton navigateur qui appelle http://127.0.0.1:8848 ; une erreur serveur qui renvoie la stacktrace complète ; une URL de téléchargement qui pointe vers une adresse du réseau interne.

**Critère de réussite :** les quatre questions traitées en une page maximum, et les cinq scénarios classés et justifiés — le tableau du chapitre 3 est ta grille de correction, cinq sur cinq.

### 9.2 Niveau 2 — Sur le vrai projet : les défenses à la main

**Étape 1 — vérifier le hash du modèle téléchargé.** Trouve les trois fichiers dans ton dossier de cache (par défaut ~/.jing-embed/models, ou le dossier donné par jingembed.model.dir). Calcule leur empreinte et compare à la configuration :

```text
Get-FileHash "model_quantized.onnx" -Algorithm SHA256
```

**Critère :** les trois empreintes calculées correspondent, à la casse près, aux valeurs de jingembed.model.expected-sha256 dans application.properties — les 64 caractères, pas un de moins.

**Étape 2 — tenter l'exposition sans consentement.** Lance le serveur en lui demandant d'écouter sur toutes les interfaces, sans jingembed.allow-remote :

```text
java --% -Dquarkus.http.host=0.0.0.0 -Djingembed.model.dir=<ton-dossier> -jar target\quarkus-app\quarkus-run.jar
```

Le --% n'est pas décoratif : PowerShell mange les arguments -D sans lui — un piège réel du projet, documenté en Partie IX. **Critère :** le démarrage échoue avec un message qui explique pourquoi et quoi faire. Vérifie ensuite qu'avec -Djingembed.allow-remote=true le serveur démarre — puis arrête-le immédiatement : il écoute sans authentification, ce n'est pas un état où on le laisse.

**Étape 3 — dépasser max-chars.** Prépare un texte de 17 000 caractères et envoie-le :

```text
$t = 'a' * 17000
'{"input": "' + $t + '"}' | Set-Content -NoNewline long.json
curl -s -i -X POST http://127.0.0.1:8848/v1/embeddings -H "Content-Type: application/json" --data-binary "@long.json"
```

**Critère :** réponse HTTP 400 au format OpenAI — un corps d'erreur structuré, aucune stacktrace, aucun chemin de fichier.

**Étape 4 — les entrées invalides.** Envoie un texte vide, puis un tableau de nombres en guise d'entrée :

```text
curl -s -i -X POST http://127.0.0.1:8848/v1/embeddings -H "Content-Type: application/json" -d '{"input": ""}'
curl -s -i -X POST http://127.0.0.1:8848/v1/embeddings -H "Content-Type: application/json" -d '{"input": [12345, 67890]}'
```

**Critère :** deux réponses 400 avec des erreurs lisibles — le serveur refuse, il ne plante pas.

**Étape 5 — les en-têtes.** Interroge la santé et lis les en-têtes de réponse :

```text
curl -s -i http://127.0.0.1:8848/v1/health
```

**Critère :** tu vois X-Content-Type-Options: nosniff et Cache-Control: no-store dans la réponse — les deux en-têtes réels de la configuration, observés de tes yeux.

### 9.3 Niveau 3 — Créer : un mini threat model, ou un fuzzer

Deux pistes, choisis celle qui t'apprend le plus. **Piste A — le mini threat model de Jing-Embed.** Une page : les trois actifs du chapitre 2, au moins deux menaces par actif, et pour chacune la défense réelle qui existe déjà — puis, en toute honnêteté, une chose qui n'est **pas** encore défendue. **Critère :** trois actifs, six menaces au minimum, chaque menace reliée à une défense réelle de cette partie, et une lacune identifiée — un threat model sans lacune est un brouillon.

**Piste B — le fuzzer simple.** Écris un petit script (Node, Python, ce que tu veux) qui envoie au moins vingt entrées tordues à /v1/embeddings : mauvais types, tableaux imbriqués, chaînes géantes, caractères exotiques, JSON cassé. Collecte chaque réponse. **Critère :** vingt entrées distinctes envoyées ; aucune réponse ne contient de stacktrace ni de chemin de fichier ; à la fin du tir, GET /v1/health répond 200 — le serveur est toujours debout, et tu peux dire pourquoi.

> À retenir :

- Le niveau 1 ancre le vocabulaire : quatre questions, cinq scénarios, cinq classements justifiés.
- Le niveau 2 te fait toucher chaque défense réelle : hash, fail-closed, max-chars, validation, en-têtes.
- Le niveau 3 te fait produire : un modèle de menace honnête, ou un fuzzer qui prouve que les murs tiennent.
- Chaque niveau se juge sur un critère explicite — jamais sur une impression.

**Mini-lexique :**

- modèle de menace : document qui relie actifs, menaces et défenses
- fuzzer : programme qui bombarde une cible d'entrées invalides
- lacune : risque identifié sans défense encore en place
- cas limite : entrée à la frontière exacte d'une règle de validation

---

## 10. Pistes bibliographiques

**Objectifs :** disposer de la bibliothèque minimale de la sécurité défensive — huit références réelles et vérifiables, sans URL — et savoir par laquelle commencer.

Voici les huit références qui comptent pour cette partie, chacune avec ce qu'elle t'apporte ; toutes se trouvent par leur titre, aucune URL à retenir.

1. « Threat Modeling: Designing for Security », Adam Shostack, Wiley, 2014 — le livre du chapitre 2 : les quatre questions, STRIDE, et l'art de faire du modèle de menace un document vivant.
2. « Security Engineering », Ross Anderson, 3e édition, Wiley, 2020 — le grand traité qui enseigne à raisonner en échecs, en incitations et en systèmes réels plutôt qu'en checklists.
3. « OWASP Top 10 », fondation OWASP, édition 2021 — le menu des risques web du chapitre 3, avec pour chaque catégorie ses vecteurs et ses parades.
4. « OWASP API Security Top 10 », fondation OWASP, édition 2023 — la déclinaison API du même menu : BOLA, SSRF, consommation sans limite — notre tableau du chapitre 3.
5. « Serious Cryptography », Jean-Philippe Aumasson, No Starch Press, 2e édition, 2024 — la crypto du chapitre 5 expliquée sans folklore : hachage, TLS, aléa, et ce que chacun garantit vraiment.
6. « Applied Cryptography », Bruce Schneier, Wiley — le classique qui a formé des générations d'ingénieurs : les protocoles, leurs pièges, et pourquoi on n'invente jamais sa crypto.
7. « Building Secure and Reliable Systems », Heather Adkins et al., O'Reilly, 2020 — le livre Google qui couvre la supply chain, la réponse aux incidents et la défense en profondeur à l'échelle industrielle.
8. « The Web Application Hacker's Handbook », Dafydd Stuttard et Marcus Pinto, 2e édition, Wiley, 2011 — le manuel de l'attaquant web, pour penser comme l'adversaire des chapitres 2 et 3.

Un conseil de lecture, le même qu'en Partie VIII : commence par Shostack si tu veux la méthode, par Aumasson si tu veux la crypto, par le livre de Google si tu veux la pratique — et chaque chapitre de cette partie en est un extrait appliqué à Jing-Embed.

> À retenir :

- Huit références réelles couvrent toute la partie : modélisation, OWASP, crypto, supply chain, réponse aux incidents.
- Chaque référence se trouve par son titre et ses auteurs — aucune URL à retenir.
- Trois portes d'entrée : Shostack pour la méthode, Aumasson pour la crypto, le livre Google pour la pratique.
- Ces huit ouvrages sont la bibliothèque de travail des parties qui suivront.

**Mini-lexique :**

- pentesteur : spécialiste qui attaque un système à la demande pour en mesurer les défenses
- édition : version datée d'un ouvrage — toujours lire la plus récente en sécurité
- manuel de l'attaquant : ouvrage qui décrit les techniques offensives pour apprendre à s'en défendre

---
