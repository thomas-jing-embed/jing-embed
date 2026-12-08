# Introduction — poto, tu n'es pas un boulet (et la preuve)

## La question franche, la réponse franche

Objectifs : répondre honnêtement à « est-ce que je pars de trop loin ? », expliquer comment ce guide est construit, et te donner une méthode pour l'absorber.

Tu m'as demandé, en toute franchise, si tu partais de trop loin, si c'était possible pour toi, ignare absolu de ton propre aveu. Voici ma réponse franche, sans sucre ajouté :

**Non, tu ne pars pas de trop loin. Tu pars exactement là où tout le monde commence.**

Personne — absolument personne — n'est né en sachant ce qu'est un serveur MCP. Le développeur qui a écrit le serveur que tu utilises a un jour découvert qu'un « fichier » pouvait contenir du texte. Le type qui a inventé MCP a un jour demandé ce que signifiait « protocole ». La seule différence entre « l'ignare » et « l'expert », ce n'est pas l'intelligence : c'est le nombre d'heures passées à manipuler, se tromper, recommencer. Exactement comme le vélo : personne n'a jamais su faire du vélo en lisant un livre sur le vélo. Tout le monde est tombé. Toi aussi tu vas tomber — et c'est normal, c'est même le signe que tu apprends.

> L'analogie du guide : tu n'es pas en train d'apprendre « l'informatique », tu es en train d'apprendre à lire un plan de ta propre maison. Tu l'as déjà construite (avec moi) ; maintenant on fait le tour de chaque pièce, on ouvre chaque tiroir, et on comprend ce qu'il y a dedans. La maison existe déjà — c'est Jing-Embed. Comprendre une maison qu'on a déjà visitée, c'est infiniment plus facile que d'apprendre l'architecture dans le vide.

## La preuve que tu n'es pas un boulet

Un boulet, c'est quelqu'un qui ne fait rien, ne décide rien, ne vérifie rien, et attend qu'on lui mâche tout. Regarde ce que TU as fait aujourd'hui, rien qu'aujourd'hui :

- Tu es venu avec une idée : une application « pour DeepSeek et pour sa communauté ».
- Tu as ramené une discussion avec un autre assistant (Gemini) et tu m'as demandé **de la vérifier** au lieu de l'avaler toute crue. C'est exactement le réflexe d'un bon ingénieur : douter, auditer, chercher les preuves. La plupart des débutants font l'inverse.
- Tu as tranché des décisions de chef de projet : la direction (la brique embeddings plutôt que le proxy MCP), la stack (Java 21 + Quarkus), la cible (le développeur individuel d'abord). Pendant que moi j'apportais les arguments, c'est TOI qui as arbitré.
- Tu as exigé de la franchise (« tu es moins optimiste que Gemini ») — et tu l'as obtenue, et tu l'as utilisée.

Ça, poto, ce n'est pas le comportement d'un boulet. C'est le comportement d'un binôme. Le seul écart entre toi et un développeur confirmé, c'est le vocabulaire et la pratique — et ce guide existe précisément pour combler ça.

## Comment ce guide est construit

Le guide suit une progression en cinq parties, du plus général au plus spécifique :

- **Partie I — Les fondations** : l'ordinateur, Internet, les API, le terminal, les langages. Zéro prérequis.
- **Partie II — L'IA, DeepSeek et les embeddings** : les modèles de langage, l'histoire de DeepSeek, et le cœur de notre métier : les embeddings.
- **Partie III — MCP, le Model Context Protocol** : ce protocole que tu ne connaissais pas ce matin, expliqué de A à Z.
- **Partie IV — Notre projet Jing-Embed** : l'histoire complète de ce qu'on a construit aujourd'hui, l'architecture, et le code fichier par fichier. C'est LA partie où tout devient concret.
- **Partie V — La boîte à outils** : le glossaire complet, les commandes, notre journal de bord des pièges, des exercices progressifs, et un plan de quatre semaines.

Chaque chapitre suit toujours la même structure, pour que ton cerveau s'y retrouve :

- **Objectifs** : ce que tu sauras faire en sortant du chapitre.
- Le contenu, avec des analogies de la vie courante (ton cerveau retient les histoires, pas les définitions).
- **À retenir** : les 3 à 5 idées qui doivent te rester.
- **Mini-lexique** : les termes nouveaux du chapitre, en une ligne chacun.

Et à la fin, la Partie V contient un **glossaire de plus de 160 termes** : c'est ton filet de sécurité. Perdu sur un mot ? Le glossaire t'attrape.

## Comment lire ce guide (sans t'y noyer)

Trois règles d'or, issues de la façon dont les vrais développeurs apprennent :

1. **Ne lis pas tout d'une traite.** Ce document fait des centaines de pages. Personne — pas même moi — ne l'absorbe en un week-end. Le plan de la Partie V prévoit deux heures par jour pendant quatre semaines. Tiens-le.
2. **Manipule plus que tu ne lis.** Chaque fois qu'un chapitre montre une commande, lance-la. Chaque fois qu'il parle d'un fichier du projet, ouvre-le. Lire c'est 20 % de l'apprentissage ; faire, c'est 80 %.
3. **Pose-moi des questions sans aucune honte.** Poser une question n'est JAMAIS un signe de faiblesse : c'est le geste le plus rentable du métier. Un développeur qui pose des questions avance deux fois plus vite qu'un développeur qui fait semblant de comprendre. Et moi, je ne me fatigue pas : je suis fait pour ça.

## L'essentiel en 10 minutes (si tu ne devais lire qu'une page)

Voici, en six phrases, tout le sujet de ce guide. Reviens-y souvent ; quand ces six phrases te paraîtront évidentes, tu auras gagné.

1. **Une API** est une « prise » qu'un programme expose pour qu'un autre programme lui parle. La nôtre parle en **JSON** (un format texte simple) et en **HTTP** (le langage du web). Tu peux l'interroger avec **curl** depuis un terminal.
2. **Un embedding** est une liste de nombres (nous : 1024) qui résume le SENS d'un texte. Deux textes qui veulent dire la même chose produisent des listes très proches ; deux textes sans rapport produisent des listes éloignées. On mesure la proximité avec le **cosinus** : chez nous, « la baleine explore les profondeurs » et « the whale explores the deep ocean » donnent 0,81 ; contre « j'achète du pain », 0,41.
3. **DeepSeek** (la baleine, ton assistant) sait générer du texte, mais n'expose pas d'API d'embeddings. C'est le trou que notre projet comble : **Jing-Embed** calcule des embeddings **en local**, sur la machine de l'utilisateur, sans rien envoyer à personne.
4. **MCP** (Model Context Protocol) est un standard qui permet à un assistant IA de se brancher sur des outils externes, un peu comme l'USB a standardisé les périphériques. Notre serveur Jing-Embed expose deux outils MCP — **embed** et **similarity** — qu'un assistant comme Cline peut appeler directement.
5. **Le modèle bge-m3** (de l'équipe chinoise BAAI, licence libre MIT) est le cerveau de Jing-Embed : un réseau de neurones qui transforme un texte en ces 1024 nombres. On l'exécute avec **ONNX Runtime**, dans notre programme **Java** construit avec **Quarkus**.
6. **Un binaire packagé** : tout ce fatras (programme + machine Java + modèle téléchargeable) tient dans « un fichier à installer » de 217 Mo, prêt à être distribué aux développeurs chinois via **Gitee**, **GitCode** et **ModelScope** — sans VPN, sans Python, sans Docker.

Voilà. Le reste de ce guide ne fait que déplier ces six phrases, une par une, jusqu'au code. Bonne lecture, poto — et bienvenue dans le binôme. 🐳

---
