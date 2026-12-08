# Partie II — L'IA, DeepSeek et les embeddings

Bienvenue dans la deuxième partie du guide, poto. Dans la partie précédente, tu as posé les fondations : la machine, les programmes, les fichiers, les ports — tout ce qui fait tourner Jing-Embed, ton serveur d'embeddings local. Ici, on change d'étage : on entre dans le monde de l'intelligence artificielle, celui qui donne un sens à ton projet. Des mots comme LLM, token, vecteur, quantification ou RAG ne seront bientôt plus des bruits de couloir, mais des outils que tu sauras manipuler et expliquer.

Chaque chapitre s'ouvre sur ses objectifs et se referme sur un résumé (« À retenir ») puis un mini-lexique des mots nouveaux. Chaque terme technique est expliqué la première fois qu'on le croise, et chaque idée un peu abstraite est accompagnée d'une image de la vie courante. À la fin de cette partie, tu sauras ce qu'est réellement un grand modèle de langage, pourquoi DeepSeek porte une baleine sur son logo, comment un texte devient une liste de 1 024 nombres, et pourquoi ton serveur comble un vrai besoin dans l'écosystème chinois. C'est parti.

---

## 1. Qu'est-ce qu'un LLM (grand modèle de langage) ?

**Objectifs :** comprendre ce que fait réellement un « modèle de langage » quand il te répond ; découvrir trois notions clés — token, contexte et paramètres ; distinguer clairement entraînement et inférence ; et dédramatiser : il n'y a pas de magie là-dedans, juste des maths, beaucoup de maths.

### Le tour de magie le plus simple du monde : deviner le mot suivant

Commençons par la vérité qui dégonfle tous les mystères : un grand modèle de langage, ou LLM (Large Language Model en anglais), ne fait qu'une seule chose, et il la fait extrêmement bien : il devine le mot suivant. Rien de plus. Prends la phrase « Le chat dort sur le... ». Qu'est-ce qui vient après ? « canapé » ? « lit » ? « paillasson » ? Toi, tu hésites entre quelques possibilités plausibles. Un LLM, lui, attribue une probabilité à des dizaines de milliers de mots candidats, puis en choisit un — pas toujours le plus probable d'ailleurs, il se laisse un peu de hasard, et c'est ce qui rend ses textes variés.

« Modèle », ici, c'est un mot de mathématicien : une fonction qui transforme une entrée en une sortie, avec des réglages internes. Une intelligence artificielle, ou IA, c'est un programme qui apprend ces réglages à partir d'exemples, au lieu de suivre des instructions écrites à la main. Dans les années 2000, on programmait un correcteur orthographique en lui donnant des règles (« après un q, il y a toujours un u »). Aujourd'hui, on montre des milliards de textes à un réseau de neurones — une structure de calcul inspirée de très loin du cerveau, faite de couches de petits calculateurs — et il découvre les régularités tout seul. Le résultat s'appelle un modèle.

Ce qui est fascinant, c'est que « deviner le mot suivant » suffit à produire des poèmes, du code, des résumés, des traductions. Pourquoi ? Parce que pour bien deviner la suite d'un texte scientifique, il faut en avoir saisi la logique ; pour continuer une recette de cuisine, il faut savoir ce qui vient après « faire revenir les oignons ». La prédiction est une école d'exigence.

Au passage, un sigle que tu croiseras partout : GPT signifie Generative Pre-trained Transformer — « transformeur génératif pré-entraîné ». Pré-entraîné : le modèle a d'abord appris la langue en général, sur des textes immenses. Génératif : il génère du texte. Transformer : l'architecture de calcul dont on reparlera au chapitre 4. Tous les grands modèles de langage modernes suivent cette recette, sous des noms différents.

### Les tokens : les pièces de Lego du langage

Un modèle de langage ne lit pas des mots : il lit des tokens. Un token, c'est un morceau de texte standardisé — souvent un mot entier, parfois un bout de mot, parfois un signe de ponctuation. Le découpage dépend du modèle, et il est fait par un outil qu'on appelle le tokenizer (le « découpeur ») ; on le retrouvera au chapitre 6, car ton serveur Jing-Embed en contient un.

Pourquoi découper ? Parce qu'un modèle ne sait manipuler que des nombres. Chaque token du vocabulaire reçoit un numéro, et la phrase devient une liste de numéros. Si l'on mettait chaque mot entier du dictionnaire dans le vocabulaire, on se retrouverait avec des millions d'entrées, et les mots inconnus resteraient ingérables. En découpant en morceaux, on garde un vocabulaire de taille raisonnable et l'on peut reconstituer n'importe quel texte, même avec des mots jamais vus : un mot rare se décompose en morceaux connus.

Voici un ordre de grandeur utile : en moyenne, un token vaut environ trois quarts de mot en anglais, un peu plus en français — des moyennes qui varient selon le modèle et la langue. Le tableau ci-dessous donne des exemples illustratifs, pas des valeurs gravées dans le marbre :

| Texte | Nombre de tokens (exemple illustratif) |
|---|---|
| « bonjour » | 1 |
| « baleine » | 1 |
| « redimensionnement » | 2 ou 3 selon le modèle |
| « DeepSeek » | 1 à 2 selon le modèle |

Retiens surtout que le token est l'unité de compte du monde des LLM : la taille d'un texte, la facturation d'un service, la mémoire d'un modèle — tout se mesure en tokens.

### Le contexte : la mémoire de travail

Un LLM ne se souvient de rien entre deux conversations. À chaque question, on lui renvoie l'historique complet de la conversation, reformaté en tokens. La quantité maximale de tokens qu'il peut lire d'un coup s'appelle le contexte, ou fenêtre de contexte. Chez les modèles récents, elle se compte en dizaines de milliers de tokens, parfois plus.

Imagine une feuille de brouillon posée à côté de toi pendant un exercice : tu peux y relire ce qui vient d'être dit, mais la feuille a une taille finie. Si la conversation déborde, les tokens les plus anciens sortent de la fenêtre, et le modèle les oublie. Un assistant qui « perd le fil » au bout d'un très long échange n'est donc pas bugué : c'est la feuille de brouillon qui est pleine. Une bonne partie du travail des ingénieurs consiste à choisir quoi garder dans cette fenêtre — le chapitre 7 montrera comment on s'en sert pour répondre juste.

### Les paramètres : la mémoire de fond

Si le contexte est la mémoire de travail, les paramètres sont la mémoire de fond. Un paramètre, c'est un nombre que le modèle peut régler. Pendant l'entraînement, ces nombres sont ajustés des milliards de fois, jusqu'à ce que le modèle devienne fort pour deviner le mot suivant. On les appelle aussi les poids, parce qu'ils pèsent plus ou moins lourd dans les calculs.

Les grands modèles actuels comptent des milliards de paramètres, parfois des centaines de milliards. C'est le « grand » de « grand modèle de langage » : non pas la taille des textes qu'il écrit, mais le nombre de réglages internes. Pense à une table de mixage de studio : un modèle, c'est une console avec des milliards de curseurs, chacun placé à une hauteur précise apprise par l'entraînement. Le fichier qu'on télécharge, c'est la liste de toutes ces hauteurs. Ton bge-m3, lui, contient quelques centaines de millions de curseurs — bien moins qu'un LLM géant, et c'est pour cela qu'il tient sur un ordinateur portable. On y reviendra.

### Entraînement et inférence : apprendre, puis répondre

Il faut absolument distinguer deux moments de la vie d'un modèle, car tout le reste du guide s'appuie dessus.

L'entraînement, c'est la phase d'apprentissage. On montre au modèle des quantités astronomiques de textes — livres, articles, pages web, code ; l'ensemble s'appelle un corpus — on lui demande de deviner le mot suivant, on mesure son erreur, et l'on ajuste ses paramètres pour réduire cette erreur. Puis on recommence, des milliards de fois. Cette phase exige des machines énormes : des milliers de processeurs spécialisés, hébergés dans des data centers (des entrepôts de serveurs), et des semaines de calcul. Elle coûte très cher et ne se fait qu'une fois.

L'inférence, c'est la phase de réponse. Les paramètres sont figés, plus rien ne change. Tu envoies ta question, le modèle effectue un unique passage de calcul — une « passe avant », une seule traversée du réseau de neurones — et produit sa réponse token par token. Cette phase est légère : elle peut tourner sur un serveur classique, et pour les petits modèles, sur ton ordinateur personnel, même sans carte graphique. Ton serveur Jing-Embed ne fait que de l'inférence : le modèle qu'il exécute a déjà été entraîné par d'autres, il y a longtemps.

| Aspect | Entraînement | Inférence |
|---|---|---|
| Quand cela se passe | Une fois, avant la mise en service | À chaque question posée |
| Ce qui change | Les paramètres (les curseurs) | Rien, tout est figé |
| Machines nécessaires | Énormes (data centers, des semaines) | Modestes (un serveur, parfois un simple PC) |
| Ce qui en sort | Un modèle prêt à l'emploi | Du texte, un token à la fois |

### L'immense bibliothèque statistique (et le perroquet qui a tout lu)

Deux images t'aideront à ne jamais te laisser impressionner par un LLM.

Première image : l'immense bibliothèque statistique. Le modèle n'a rien « compris » au sens humain. Il a ingéré une bibliothèque entière et en a extrait des statistiques : tel mot est souvent suivi de tel autre, tel sujet est souvent traité avec tels mots, tel ton de réponse convient à tel ton de question. Quand il te répond, il ne fouille pas la bibliothèque : il rejoue ces statistiques. Le résultat est bluffant, parce que la langue est plus prévisible qu'on ne le croit.

Deuxième image : le perroquet qui a tout lu. Des chercheuses en IA ont popularisé l'expression « perroquet stochastique » — stochastique signifie « gouverné par le hasard et les probabilités ». Un perroquet répète des phrases sans en comprendre un mot ; un LLM produit des phrases nouvelles en combinant des probabilités apprises, sans intention ni conscience. Ce n'est pas une insulte, c'est une mise en garde utile : savoir que le modèle calcule des probabilités plutôt qu'il ne « pense » aide à comprendre ses défauts — notamment le fait d'affirmer avec aplomb des choses fausses, tout simplement parce que c'était la suite la plus probable. Tu peux d'ailleurs régler cette part de hasard : le réglage s'appelle la température. Plus elle est basse, plus le modèle est prévisible ; plus elle est haute, plus il improvise.

> « Un perroquet stochastique » : c'est ainsi que des chercheuses en intelligence artificielle décrivent les grands modèles de langage — d'excellents imitateurs, sans compréhension réelle.

Et note bien ceci : ton modèle bge-m3 — le modèle d'embeddings de ton serveur — est un cousin de ces perroquets. Il est bâti sur la même famille de technologies, mais on ne lui demande pas de produire des mots : on lui demande de produire des nombres qui représentent le sens. C'est le sujet du chapitre 3, et c'est la clé de tout ton projet.

**À retenir :**

- Un LLM ne fait qu'une chose : deviner le mot suivant, avec des probabilités.
- Les tokens sont les morceaux de texte qu'il manipule ; tout se mesure en tokens.
- Le contexte est sa mémoire de travail, limitée ; les paramètres sont sa mémoire de fond, apprise.
- L'entraînement ajuste les paramètres une seule fois ; l'inférence, légère, produit les réponses.
- Le LLM est un perroquet statistique de génie : sans comprendre, il imite à la perfection.

**Mini-lexique :**

- IA : programme qui apprend des règles à partir d'exemples plutôt que de les recevoir écrites
- modèle : fonction mathématique dont les réglages (paramètres) ont été appris sur des données
- token : morceau de texte standardisé (mot, bout de mot, ponctuation) manipulé par le modèle
- contexte : quantité maximale de tokens que le modèle peut lire en une fois
- paramètre : nombre réglable du modèle, ajusté pendant l'entraînement ; synonyme courant : poids
- entraînement : phase d'apprentissage où l'on ajuste les paramètres sur un immense corpus
- inférence : phase de réponse où le modèle, figé, calcule la suite la plus probable
- stochastique : qui fait intervenir le hasard et les probabilités

---

## 2. DeepSeek : l'histoire, la baleine et le Kun

**Objectifs :** découvrir qui est DeepSeek et d'où vient cette start-up ; comprendre le logo baleine et le mythe du Kun, ce poisson géant qui devient oiseau ; et faire la différence entre modèles open weights, chat gratuit et API payante à l'usage.

### Une start-up chinoise qui a secoué la planète IA

DeepSeek est une entreprise chinoise fondée en 2023 par Liang Wenfeng, un entrepreneur issu du monde de la finance quantitative — il dirigeait le fonds d'investissement High-Flyer, qui utilisait déjà massivement l'intelligence artificielle pour ses décisions de marché. L'entreprise est née dans le sillage de cette culture : des ingénieurs brillants, une habitude des gros calculs, et une volonté de recherche ouverte. Son nom chinois, 深度求索, signifie « chercher en profondeur » — d'où le nom anglais DeepSeek : deep, « profond », et seek, « chercher ».

La particularité de DeepSeek, c'est d'avoir surpris le monde entier. Fin 2024, la sortie de son modèle V3 a montré qu'on pouvait produire un très grand modèle de langage de haut niveau hors des géants américains, avec des choix d'ingénierie audacieux qui ont fait couler beaucoup d'encre. Début 2025, son modèle R1 a fait encore plus de bruit : un modèle dit « de raisonnement », capable d'écrire sa réflexion étape par étape avant de répondre, et publié avec ses poids ouverts. Du jour au lendemain, des développeurs du monde entier — et surtout de Chine — se sont mis à construire sur ces modèles.

### Le logo baleine : plonger profond

Le logo de DeepSeek est une baleine, généralement bleue. Le choix n'a rien d'anodin. La baleine est l'animal qui plonge le plus profond de tous les océans : elle disparaît dans les abysses, puis remonte respirer à la surface. C'est une belle métaphore de la recherche — aller chercher loin sous la surface, là où les autres ne vont pas, et ramener ce qu'on a trouvé. « DeepSeek », chercher en profondeur : la baleine illustre le nom.

Il y a aussi, dans cette image, une forme d'humilité tranquille. Contrairement aux aigles et aux faucons dont raffolent d'autres entreprises, la baleine est massive, calme, patiente. Elle ne cherche pas à impressionner : elle fait le travail, dans les profondeurs, sans bruit. Beaucoup de développeurs aiment cette image, et tu vas la croiser souvent dans l'écosystème chinois.

### Le mythe du Kun : le poisson qui devient oiseau

La baleine des profondeurs résonne avec un très vieux récit chinois : le mythe du Kun. On le trouve au tout début du Zhuangzi, un texte philosophique vieux de plus de deux mille ans, attribué au penseur Zhuang Zhou. Dans l'océan du Nord, raconte le texte, vit un poisson immense nommé Kun, si grand que personne ne sait combien de milliers de lieues il mesure. Un jour, ce poisson se transforme en un oiseau géant, le Peng : ses ailes sont comme des nuages accrochés au ciel, et quand il s'élève, la mer bouillonne sur des milliers de lieues. Il part alors vers l'océan du Sud.

> Dans l'océan du Nord vit un poisson nommé Kun, si vaste qu'on ignore sa taille. Il se transforme en oiseau, le Peng, dont les ailes sont comme des nuages suspendus au ciel. (adaptation libre du Zhuangzi)

Ce mythe parle de transformation et d'ambition : ce qui était confiné dans les profondeurs devient capable de traverser le ciel. Beaucoup y voient un écho au logo de DeepSeek — la créature des abysses qui s'élève. Et c'est une image que tu peux adopter pour ton propre projet, poto : Jing (鲸), la baleine, et Wei (维), la dimension — on peut lire le nom de Jing-Embed comme « la baleine des dimensions », un clin d'œil aux vecteurs du chapitre 3. Ta baleine travaille dans les profondeurs de ta machine ; si un jour elle s'envole vers d'autres usages, tu sauras quel mythe raconter.

### Les modèles open weights : V3, R1, et la suite

Quand on dit que DeepSeek publie ses modèles en « open weights » (poids ouverts), de quoi parle-t-on ? Un modèle entraîné, c'est un fichier qui contient tous ses paramètres — tous les curseurs de la table de mixage du chapitre 1. Publier les poids ouverts, c'est mettre ce fichier à la disposition de tous : n'importe qui peut le télécharger, l'exécuter sur ses propres machines, l'étudier, le modifier, et même l'adapter à ses besoins — une opération qu'on appelle le fine-tuning, le « réglage fin ».

Une analogie de la vie courante : un restaurant peut garder sa recette secrète, ou la publier. Avec la recette publiée, tout le monde peut cuisiner le plat chez soi, le modifier, l'améliorer, et même le revendre. Les poids ouverts, c'est la recette publiée. Précisons une nuance honnête : la recette ne contient pas toujours la liste complète des ingrédients — les données d'entraînement de DeepSeek ne sont pas entièrement publiées. On parle donc d'open weights plutôt que d'open source complet — l'open source étant la publication libre du code et des ressources — même si la licence des modèles est très permissive (MIT pour V3 et R1).

Chronologie prudente, sans chiffres inventés : V3 est sorti fin 2024, R1 début 2025, tous deux en poids ouverts. R1 est un modèle de raisonnement : avant de répondre, il produit une chaîne de pensée — il écrit sa réflexion, la relit, se corrige — puis donne sa réponse finale. Au printemps 2026, DeepSeek a annoncé une nouvelle génération, V4, déclinée en deux versions : Pro et Flash. Les détails de cette génération évoluent vite ; l'essentiel pour toi, c'est de retenir que la famille grandit et que les développeurs chinois continuent de construire dessus.

### Une place à part dans l'écosystème chinois

DeepSeek n'est pas seul sur la scène chinoise : Alibaba développe la famille Qwen, Zhipu AI la famille GLM, Moonshot le modèle Kimi, et la liste continue. Chacun a son style, sa stratégie et sa communauté. Ce qui a distingué DeepSeek, c'est la combinaison d'un niveau reconnu et d'une ouverture sans précédent : publier les poids de modèles de cette envergure, sous licence permissive, a changé la manière dont des milliers de développeurs chinois construisent leurs produits. Ton projet s'inscrit dans ce mouvement : il prolonge un modèle libre — bge-m3 — pour servir une pile construite autour de DeepSeek.

### Le chat gratuit : la vitrine

DeepSeek propose un chat gratuit, accessible sur le web et en application mobile. Tu peux converser avec ses modèles sans payer, comme avec n'importe quel assistant grand public. C'est la vitrine : elle montre ce que la technologie sait faire, attire des millions d'utilisateurs — les chiffres exacts bougent en permanence, inutile de les retenir — et crée l'habitude.

Mais la vitrine n'est pas le magasin. Pour un développeur qui construit une application, le chat web ne sert à rien : impossible de brancher son programme sur une page web. C'est exactement pour cela que l'API existe.

### L'API payante à l'usage : le magasin

Une API (Application Programming Interface, interface de programmation) est une porte d'accès pensée pour les logiciels. Au lieu de cliquer sur une page, ton programme envoie une requête — un texte formaté — à une adresse précise, et reçoit une réponse formatée qu'il peut exploiter. L'API de DeepSeek permet à n'importe quelle application d'envoyer du texte et de recevoir la réponse du modèle, moyennant paiement.

Le modèle économique est simple : tu paies à l'usage, au nombre de tokens consommés — les tokens de ta question, plus les tokens de la réponse. Pas d'abonnement obligatoire : tu charges un petit montant sur ton compte, et chaque requête en prélève une fraction. C'est le principe de l'électricité ou du taximètre : tu paies ce que tu consommes, rien de plus. Les tarifs évoluent régulièrement, donc ce guide ne t'en donne aucun : vérifie-les sur la page officielle le jour où tu en auras besoin.

Retiens la répartition des rôles : le chat gratuit fait connaître, l'API payante fait vivre, et les modèles en poids ouverts font circuler — de nombreuses entreprises hébergent elles-mêmes les modèles DeepSeek sur leurs propres serveurs, sans rien devoir à personne.

### Pourquoi DeepSeek te concerne directement

Ton projet Jing-Embed est né dans cet écosystème. Les développeurs chinois qui construisent des assistants sur l'API DeepSeek ont besoin, à côté du modèle de langage, d'un service d'embeddings pour la recherche de documents — on verra au chapitre 7 pourquoi c'est indispensable. Et c'est là que l'histoire devient intéressante : DeepSeek fournit le cerveau, mais pas les yeux. Autrement dit : pas d'API d'embeddings chez DeepSeek. Garde ça dans un coin de ta tête, poto, c'est le sujet du dernier chapitre de cette partie.

**À retenir :**

- DeepSeek, start-up chinoise fondée en 2023, publie des modèles de haut niveau en poids ouverts.
- La baleine du logo illustre le « chercher en profondeur » ; le mythe du Kun, poisson devenu oiseau, en est le pendant culturel.
- V3 (fin 2024) et R1 (début 2025, raisonnement) sont ouverts ; V4 (Pro et Flash) a été annoncé au printemps 2026.
- Poids ouverts = recette publiée : tu peux télécharger, exécuter et adapter les modèles.
- Le chat est gratuit ; l'API est payante à l'usage, facturée en tokens.

**Mini-lexique :**

- start-up : jeune entreprise qui vise une croissance rapide
- poids ouverts : paramètres d'un modèle publiés librement, téléchargeables et adaptables
- poids : synonyme de paramètres — les réglages appris du modèle
- fine-tuning : réglage fin, adaptation d'un modèle existant à un usage précis
- licence MIT : licence très permissive, qui autorise l'usage, la modification et la revente
- raisonnement : mode où le modèle écrit sa réflexion étape par étape avant de répondre
- API : interface de programmation, porte d'accès standardisée pour les logiciels
- open source : dont le code ou les ressources sont publiés librement

---

## 3. Les embeddings : donner un sens numérique aux mots

**Objectifs :** comprendre pourquoi on transforme du texte en listes de nombres ; calculer toi-même une similarité cosinus sur un exemple simple ; interpréter le résultat mesuré sur notre serveur — 0,81 contre 0,41 —, et saisir pourquoi « baleine » et « whale » finissent voisins.

### Le problème : les ordinateurs adorent les nombres, pas les mots

Un ordinateur est une machine à calculer. Tout ce qui entre dans un programme doit finir en nombres : les images deviennent des tableaux de pixels, le son des suites de mesures, et le texte... le texte pose un vrai problème. Comment représenter « baleine » par un nombre sans perdre le sens ?

Première idée naïve : numéroter les mots. « baleine » devient le numéro 45 231, « pain » le numéro 8 902. Ça marche pour ranger un dictionnaire, mais c'est catastrophique pour comparer : 45 231 et 8 902 sont simplement différents, exactement comme 45 231 et 45 232. Or tu sens bien que « baleine » et « whale » sont très proches, alors que « baleine » et « pain » n'ont rien à voir. Un simple numéro ne capte aucune de ces nuances.

C'est là qu'interviennent les embeddings. Un embedding — on pourrait traduire par « plongement », mais tout le monde garde le mot anglais — est une représentation d'un texte sous forme de vecteur : une liste de nombres, calculée pour que des textes proches par le sens produisent des listes proches. Avec bge-m3, le modèle de ton serveur, chaque texte devient une liste de 1 024 nombres. C'est le cœur de Jing-Embed : transformer du texte en listes de 1 024 nombres, à la demande.

### Les vecteurs : des flèches dans l'espace

Un vecteur, c'est une flèche : elle a une direction et une longueur. Sur une carte, on repère un point avec deux nombres (la latitude et la longitude). Dans l'espace, avec trois. Un embedding, c'est pareil, mais dans un espace à 1 024 dimensions — une dimension, c'est une coordonnée ; 1 024 dimensions, c'est donc 1 024 coordonnées. Impossible à dessiner, mais les maths fonctionnent exactement de la même façon qu'en deux ou trois dimensions. Les 1 024 nombres sont l'adresse d'un point dans cet espace, qu'on appelle l'espace sémantique : l'espace des sens.

L'analogie de la vie courante qui te servira tout au long du guide : imagine une ville où chaque texte a sa maison. Deux textes qui parlent de la même chose habitent la même rue ; deux textes qui n'ont rien à voir habitent des quartiers opposés. « baleine » et « whale » sont voisins de palier ; « pain » habite l'autre bout de la ville. Les embeddings, c'est le cadastre de cette ville : ils donnent à chaque texte une adresse, avec 1 024 coordonnées.

### L'espace sémantique : la carte du sens

D'où viennent ces adresses ? De l'entraînement, encore lui. Pendant des semaines, on montre au modèle des quantités énormes de textes, et l'on ajuste ses paramètres pour qu'il place au même endroit les textes qui apparaissent dans les mêmes contextes. « baleine » et « whale » apparaissent dans les mêmes phrases — souvent traduites l'une de l'autre — des millions de fois : le modèle apprend à leur donner des vecteurs quasi identiques. « baleine » et « pain » n'apparaissent presque jamais ensemble : leurs vecteurs s'éloignent.

Et ce n'est pas tout : l'espace sémantique encode aussi des relations. Les chercheurs observent, depuis les premiers modèles d'embeddings, que les vecteurs de « roi » et « reine » sont séparés à peu près comme ceux de « homme » et « femme ». On peut même calculer dessus : vecteur de « roi » moins vecteur de « homme » plus vecteur de « femme » donne un vecteur proche de « reine ». L'espace n'est pas un simple annuaire : c'est une carte où les directions ont du sens.

### Et une phrase, alors ?

Une question se pose : si chaque mot a un vecteur, comment une phrase entière tient-elle dans un seul vecteur de 1 024 nombres ? Le modèle calcule d'abord un vecteur par token — chaque mot, chaque morceau de mot reçoit le sien — puis il condense le tout : par exemple en gardant le vecteur d'un marqueur spécial placé en tête de phrase, dont le rôle est de résumer tout le texte. Ce condensé, c'est l'embedding de la phrase. Ton serveur fait exactement cette opération, et on la détaillera au chapitre 6. Pour l'instant, retiens que « phrase vers un vecteur » est le cœur du métier.

### La similarité cosinus : le calcul à la main

Pour mesurer la proximité de deux vecteurs, on n'utilise pas la distance à vol d'oiseau — trop sensible à la longueur des vecteurs — mais l'angle entre les deux flèches. Plus l'angle est petit, plus les textes se ressemblent. Et pour mesurer cet angle, on calcule son cosinus : un nombre qui vaut 1 quand les flèches pointent exactement dans la même direction, 0 quand elles sont perpendiculaires, et -1 quand elles sont opposées.

Le calcul tient en une formule, et tu vas la faire à la main, promis. Pour deux vecteurs u et v :

```text
cosinus(u, v) = (u · v) / (||u|| × ||v||)

u · v  = u1×v1 + u2×v2 + ... + u1024×v1024        le produit scalaire
||u||  = racine carrée de (u1² + u2² + ... + u1024²)   la norme (la longueur)
```

En deux dimensions, avec u = (3, 4) et v = (4, 3) :

```text
u · v  = 3×4 + 4×3 = 12 + 12 = 24
||u||  = racine(3² + 4²) = racine(9 + 16) = racine(25) = 5
||v||  = racine(4² + 3²) = racine(25) = 5

cosinus = 24 / (5 × 5) = 24/25 = 0.96
```

0.96 : les deux flèches pointent presque dans la même direction, l'angle ne dépasse pas 16 degrés. Compare avec u = (3, 4) et w = (0, 5) : le produit scalaire vaut 3×0 + 4×5 = 20, donc le cosinus vaut 20/25 = 0.8 — un angle d'environ 37 degrés, plus écarté. Et avec le vecteur opposé (-3, -4), le cosinus tombe à -1 : directions contraires.

En 1 024 dimensions, c'est exactement le même calcul, avec 1 024 multiplications à additionner au lieu de deux. L'ordinateur le fait en quelques microsecondes. La similarité cosinus est donc un nombre entre -1 et 1 — en pratique, avec des embeddings de texte, presque toujours entre 0 et 1 — qui résume la question : « ces deux textes parlent-ils de la même chose ? ».

### La preuve par l'exemple : 0,81 contre 0,41

Le jour du premier test de Jing-Embed, on a fait l'expérience suivante sur notre serveur, avec bge-m3 en version int8 (on expliquera ce que « int8 » veut dire au chapitre 5). On a pris une phrase en français, sa traduction anglaise, et un mot sans rapport. Voici les cosinus mesurés :

| Comparaison | Cosinus mesuré | Angle approximatif |
|---|---|---|
| Phrase française et sa traduction anglaise | 0,81 | 36 degrés |
| Même phrase française et le mot « pain » | 0,41 | 66 degrés |

Lis ce tableau comme une carte : la phrase et sa traduction habitent la même rue, à 36 degrés d'écart seulement. Le mot « pain » habite plus loin, à 66 degrés. Le modèle a « saisi » que la traduction parle de la même chose, alors que les mots employés sont tous différents — c'est exactement ce qu'un simple dictionnaire de mots-clés ne saura jamais faire.

Deux précisions d'honnêteté. D'abord, 0,41 n'est pas zéro : « pain » reste du texte français, il garde donc un air de famille avec une phrase française — même langue, un peu même registre. Ensuite, le cosinus n'est pas un pourcentage : 0,81 ne veut pas dire « 81 % identiques ». Ces nombres n'ont de sens qu'en comparaison : 0,81 est plus grand que 0,41, et c'est cet ordre qui compte quand on cherche.

### Pourquoi « baleine » et « whale » finissent proches

Le mécanisme mérite une explication, parce que c'est la magie la moins magique du monde. bge-m3 a été entraîné sur plus d'une centaine de langues, avec une énorme quantité de textes parallèles : des documents qui existent en plusieurs langues, des traductions alignées phrase par phrase. L'entraînement poursuit un objectif simple : « place au même endroit les textes qui ont le même sens, éloigne les autres ». Chaque fois que le modèle voit « la baleine plonge » à côté de « the whale dives », il rapproche un peu les deux vecteurs. Après des millions de répétitions, « baleine » et « whale » sont devenus des synonymes géométriques : même direction, même quartier.

L'analogie de la vie courante : deux jumeaux élevés dans deux familles différentes, mais qui ont vécu exactement les mêmes expériences — mêmes films, mêmes livres, mêmes conversations — finissent par se ressembler étonnamment. Les mots multilingues, c'est pareil : mêmes contextes, donc mêmes vecteurs.

### Ce que ça change pour ton serveur

Tu sais maintenant exactement ce que fait Jing-Embed : il reçoit du texte, le transforme en liste de 1 024 nombres, et renvoie cette liste. Point. Pas de conversation, pas de texte généré — juste des coordonnées dans l'espace sémantique. C'est un métier modeste, mais c'est lui qui rend possibles toutes les applications du chapitre 7. Un modèle de langage sait parler ; un modèle d'embeddings sait situer. Et ta baleine, poto, elle sait situer.

**À retenir :**

- Un embedding est un texte représenté par un vecteur — avec bge-m3, une liste de 1 024 nombres.
- L'espace sémantique est la carte où les textes proches par le sens ont des adresses proches.
- La similarité cosinus mesure l'angle entre deux vecteurs : de -1 (opposés) à 1 (identiques).
- Mesuré sur Jing-Embed : 0,81 entre une phrase et sa traduction, 0,41 avec un mot sans rapport.
- Ces adresses s'apprennent pendant l'entraînement, sur plus d'une centaine de langues.

**Mini-lexique :**

- embedding : représentation d'un texte sous forme de vecteur de nombres
- vecteur : liste de nombres ; géométriquement, une flèche avec direction et longueur
- dimension : coordonnée d'un vecteur ; bge-m3 en a 1 024
- espace sémantique : espace mathématique où la proximité des vecteurs reflète la proximité des sens
- produit scalaire : somme des produits des coordonnées de deux vecteurs
- norme : longueur d'un vecteur, racine carrée de la somme des carrés de ses coordonnées
- similarité cosinus : cosinus de l'angle entre deux vecteurs, mesure de leur proximité
- textes parallèles : documents alignés en plusieurs langues, utilisés pour l'entraînement multilingue

---

## 4. La famille BGE et bge-m3

**Objectifs :** savoir qui est BAAI et ce que signifie « BGE » ; comprendre les trois super-pouvoirs de bge-m3 — dense, sparse, ColBERT — expliqués simplement ; et connaître la licence MIT ainsi que l'origine de la version ONNX officielle.

### BAAI : l'académie de l'IA de Pékin

BAAI signifie Beijing Academy of Artificial Intelligence — l'Académie de Pékin pour l'intelligence artificielle. C'est un institut de recherche public, créé en 2018, financé par les autorités et les grandes entreprises technologiques chinoises, avec une mission claire : faire avancer la recherche en IA en Chine et la partager avec le monde. Pas une entreprise, donc : une académie de chercheurs.

Ce statut change tout pour toi. Une entreprise publie un modèle quand cela sert sa stratégie ; un institut de recherche publie pour que la science avance. BAAI a pris l'habitude de mettre en ligne ses modèles, ses données et ses articles. Résultat : les modèles de la famille BGE figurent parmi les plus utilisés de la planète pour la recherche de documents, et ils sont libres d'utilisation. Quand tu télécharges bge-m3 pour Jing-Embed, tu utilises le travail de chercheurs académiciens, pas le produit commercial d'une entreprise.

### BGE : la famille des « General Embeddings »

BGE signifie BAAI General Embedding — les « embeddings généralistes de BAAI ». C'est une famille : plusieurs modèles d'embeddings, de tailles différentes, spécialisés dans des langues ou des usages différents. Il existe des versions pour l'anglais, des versions pour le chinois, des versions multilingues, des petits modèles rapides, des grands modèles précis, et même des modèles de reclassement — les rerankers, qui remettent dans le bon ordre des résultats déjà trouvés.

Dans cette famille, bge-m3 est la star multilingue. Le « m3 » renvoie à trois « multi- » : multi-lingualité (plus de cent langues couvertes), multi-fonctionnalité (trois façons de représenter un texte, on y vient) et multi-granularité (des textes très courts jusqu'à des documents de plusieurs milliers de tokens). C'est ce modèle que ton serveur exécute, et c'est un choix que beaucoup de développeurs chinois partagent : bge-m3 est devenu un standard de fait dans l'écosystème chinois.

### Le cœur technique : un Transformer multilingue

Sous le capot, bge-m3 repose sur une architecture célèbre : XLM-RoBERTa (son nom technique complet est XLMRobertaModel). Décortiquons sans douleur. XLM-RoBERTa est un modèle de type Transformer — l'architecture inventée en 2017 par des chercheurs de Google, devenue la brique de base de toute l'IA moderne, des LLM géants aux modèles d'embeddings. Un Transformer lit un texte token par token et, pour chaque token, calcule une représentation qui tient compte de tous les autres tokens de la phrase. Ce mécanisme, appelé « attention », permet de distinguer « la baleine a mangé le pêcheur » de « le pêcheur a mangé la baleine » : les mots sont les mêmes, le sens est opposé.

« XLM » signifie cross-lingual model, modèle multilingue : la version d'origine a été entraînée par les chercheurs de Facebook AI Research sur une centaine de langues, il y a quelques années, et publiée librement. « RoBERTa » est une recette d'entraînement améliorée, elle aussi publique. BAAI a pris cette base multilingue, l'a pré-entraînée plus longuement — le pré-entraînement est la phase où le modèle apprend la langue en général, avant tout usage précis — puis l'a spécialisée pour les embeddings. Et dans bge-m3, la couche cachée du modèle produit des vecteurs de 1 024 nombres : voilà d'où viennent tes 1 024 dimensions.

### Les trois super-pouvoirs : dense, sparse, ColBERT

bge-m3 sait représenter un texte de trois façons différentes. Pense à trois façons de décrire une personne à un ami : une photo d'identité, une liste de mots-clés, ou une longue conversation. Voici les trois modes :

| Mode | En une phrase | Idéal pour |
|---|---|---|
| Dense | Tout le sens du texte est condensé dans un seul vecteur de 1 024 nombres. | La recherche rapide dans de grandes bases |
| Sparse | Chaque terme important reçoit un poids, comme un sac de mots pondéré. | Les correspondances exactes et les mots-clés |
| ColBERT | Chaque token garde son propre petit vecteur, et on compare token à token. | La précision maximale, le reclassement fin |

Le mode dense est le mode classique, celui que Jing-Embed expose par défaut : un texte devient un seul vecteur de 1 024 nombres, et l'on compare avec la similarité cosinus du chapitre 3. Rapide, compact, universel — c'est le standard des bases vectorielles.

Le mode sparse ressemble à l'ancienne école : au lieu d'un vecteur global, le modèle produit des poids pour les termes importants du texte — « baleine » pèse lourd, « le » ne pèse rien. Cela permet de retrouver un document par un terme exact qu'il contient, là où le vecteur dense peut passer à côté d'un mot-clé précis. En pratique, on combine souvent les deux : dense pour le sens global, sparse pour la précision lexicale.

ColBERT, enfin, est le mode le plus raffiné. Le nom vient de la technique — les interactions tardives, ou late interaction, au niveau de chaque token — et cache un clin d'œil de chercheurs : dans cette famille de modèles, BERT porte le nom d'un personnage de l'émission pour enfants Sesame Street, et ColBERT celui d'un célèbre présentateur de télévision américain. Ici, chaque token du texte garde son propre vecteur, et la comparaison se fait token par token : le « baleine » de ta question rencontre le « whale » du document. C'est le plus précis des trois modes, mais aussi le plus gourmand en mémoire, puisqu'il stocke un vecteur par token au lieu d'un par texte. Pour la première version de Jing-Embed, on garde le dense ; les autres modes sont des pistes d'évolution.

### Licence MIT : tu peux tout faire

bge-m3 est publié sous licence MIT, la plus permissive des licences de logiciel libre. Concrètement, tu peux utiliser le modèle, le modifier, le redistribuer et l'intégrer dans un produit commercial, à la seule condition de conserver la mention de copyright et de licence. Pour un projet comme Jing-Embed, c'est décisif : tu peux distribuer le modèle avec ton serveur, sur Gitee ou ailleurs, sans rien négocier avec personne. Compare avec des modèles sous licence restrictive, où chaque usage commercial exige une autorisation : le MIT supprime toute cette friction.

Autre cadeau de BAAI : la version ONNX officielle du modèle est fournie directement par l'académie, sur Hugging Face — la grande plateforme mondiale de partage de modèles. ONNX, c'est le format de fichier du chapitre 6, celui qui permet d'exécuter un modèle depuis Java, sans Python. Pas besoin de convertir quoi que ce soit toi-même : tu télécharges le fichier, tu l'exécutes. Il existe aussi une version int8, quantifiée — le sujet du chapitre 5 — préparée par la communauté : elle fait passer le modèle de 2,3 Go à environ 570 Mo. C'est celle que Jing-Embed embarque par défaut.

### Pourquoi pas un modèle plus gros ?

Certains modèles d'embeddings dépassent largement les 1 024 dimensions, et des modèles géants produisent des vecteurs de plusieurs milliers de nombres : plus précis, mais plus lourds. Pour un serveur local destiné à des machines ordinaires, 1 024 est un excellent compromis : la précision mesurée au chapitre 3 suffit largement pour la recherche de documents, et la légèreté facilite tout le reste — téléchargement, mémoire, vitesse. Si un jour tu veux passer à un modèle plus gros, ton serveur est prévu pour cela : le moteur est interchangeable, on ne change qu'un fichier.

### Pourquoi ce modèle est parfait pour Jing-Embed

Fais le bilan, poto. Un modèle multilingue qui couvre plus de cent langues : le français, l'anglais et le chinois cohabitent dans le même fichier. Une dimension de sortie raisonnable — 1 024 —, donc un bon équilibre entre qualité et légèreté. Une licence MIT : redistribution sans souci. Un export ONNX officiel : exécution en Java, sans Python ni Docker (l'outil qui emballe les applications dans des conteneurs, et que beaucoup d'outils d'IA exigent). Et une version int8 : un téléchargement quatre fois plus léger. Chaque contrainte de ton projet trouve sa réponse dans ce modèle. Ce n'est pas un hasard si la communauté chinoise en a fait un standard : c'est le couteau suisse des embeddings.

**À retenir :**

- BAAI est un institut de recherche public de Pékin qui publie librement ses modèles.
- BGE signifie BAAI General Embedding ; bge-m3 en est la star multilingue.
- bge-m3 repose sur XLM-RoBERTa, un Transformer multilingue, et produit des vecteurs de 1 024 nombres.
- Ses trois modes : dense (un vecteur global), sparse (poids par terme), ColBERT (vecteurs par token).
- Licence MIT et ONNX officiel fourni par BAAI : tout est réuni pour ton serveur.

**Mini-lexique :**

- institut de recherche : organisme financé pour produire de la science, sans but commercial direct
- famille de modèles : ensemble de modèles apparentés, de tailles et de spécialités différentes
- Transformer : architecture de réseau de neurones fondée sur l'attention, base de l'IA moderne
- pré-entraînement : phase d'apprentissage général de la langue, avant toute spécialisation
- reranker : modèle qui reclasse des résultats déjà trouvés, du plus au moins pertinent
- dense : mode où un texte entier tient dans un seul vecteur
- sparse : mode où des poids sont attribués aux termes importants du texte
- multilingue : qui traite plusieurs langues avec un seul modèle

---

## 5. La quantification : fp32, fp16, int8

**Objectifs :** comprendre pourquoi un même modèle pèse 2,3 Go en fp32 et 570 Mo en int8 ; savoir ce qu'on perd — et ce qu'on garde — quand on quantifie ; et retenir l'analogie du JPEG pour la suite du projet.

### Les nombres, ces gourmands

Tout commence par une question que personne ne pose jamais : comment un ordinateur range-t-il un nombre décimal dans sa mémoire ? Réponse : avec des cases, et chaque case a une taille fixe. La plus petite case s'appelle le bit — un simple interrupteur qui vaut 0 ou 1. Huit bits forment un octet. Et un octet, c'est peu : il ne peut contenir que 256 valeurs différentes. Pour ranger des nombres décimaux avec assez de précision, on utilise donc des formats plus larges.

Le format de référence s'appelle fp32 — floating point 32 bits, « virgule flottante sur 32 bits ». C'est le standard mondial depuis des décennies, défini par la norme IEEE 754, la règle internationale du rangement des nombres décimaux. Le principe de la virgule flottante ressemble à la notation scientifique : au lieu d'écrire 0,000000123, on écrit 1,23 × 10⁻⁷. Le format stocke trois choses : le signe, les chiffres significatifs (la mantisse) et la puissance de dix (l'exposant). Avec 32 bits, on obtient environ sept chiffres significatifs — largement assez pour la plupart des calculs. Chaque nombre occupe alors 4 octets.

### Trois formats : fp32, fp16, int8

Quand tu télécharges un modèle d'IA, tu télécharges avant tout des paramètres — les curseurs du chapitre 1. Leur taille totale dépend du format dans lequel ils sont stockés. Trois formats dominent :

- fp32 : 32 bits par nombre, soit 4 octets. La précision maximale, le format d'origine des modèles. C'est la référence.
- fp16 : 16 bits par nombre, soit 2 octets. La moitié de la place, une précision encore très bonne. Très utilisé sur les cartes graphiques.
- int8 : 8 bits par nombre, soit 1 octet. Des entiers entre -128 et 127, accompagnés d'un facteur d'échelle. Le plus léger des trois.

« int », ici, signifie integer, nombre entier. Un entier ne connaît pas la virgule : on range donc, pour chaque groupe de valeurs, un petit coefficient multiplicateur — le facteur d'échelle — et les valeurs deviennent des entiers approximatifs. C'est exactement comme arrondir une addition de restaurant à l'euro près au lieu du centime : on perd un peu de finesse, on gagne énormément en simplicité.

### Le calcul derrière 570 Mo contre 2,3 Go

Maintenant, le calcul est d'une simplicité désarmante. Le modèle bge-m3 contient des centaines de millions de paramètres — peu importe le chiffre exact pour le raisonnement. En fp32, chaque paramètre occupe 4 octets. En int8, chaque paramètre occupe 1 octet. Le rapport est de 4 pour 1 : le fichier int8 est quatre fois plus petit que le fichier fp32. Vérifie sur les tailles réelles : 2,3 Go divisé par 4, cela fait environ 570 Mo. Le compte est bon.

| Format | Bits par nombre | Octets par nombre | Taille de bge-m3 | Usage typique |
|---|---|---|---|---|
| fp32 | 32 | 4 | ≈ 2,3 Go | Référence, entraînement |
| fp16 | 16 | 2 | ≈ 1,15 Go | Cartes graphiques |
| int8 | 8 | 1 | ≈ 570 Mo | CPU, déploiement, machines modestes |

La taille fp16 — environ 1,15 Go — est la moitié du fp32 : elle se déduit du même raisonnement. Retiens que ce n'est pas le modèle qui change : ce sont les mêmes paramètres, les mêmes connaissances, stockés dans des cases plus ou moins grandes. Un même livre existe en édition de luxe (fp32), en édition de poche (fp16) et en édition condensée (int8) : l'histoire est identique, le papier est différent.

### La quantification, c'est quoi exactement ?

La quantification, c'est l'opération qui transforme un modèle fp32 en modèle int8 — le verbe est quantifier, le résultat est un modèle quantifié. Concrètement, on regarde toutes les valeurs des paramètres, on calcule un facteur d'échelle adapté, et l'on remplace chaque valeur par l'entier le plus proche. À l'exécution, le moteur multiplie l'entier par le facteur d'échelle pour retrouver une valeur approchée.

Forcément, on perd quelque chose : 256 valeurs d'entiers ne peuvent pas représenter fidèlement des milliards de valeurs décimales. Chaque paramètre est légèrement décalé, arrondi. La question n'est donc pas « est-ce qu'on perd ? » — oui, toujours — mais « est-ce que la perte se voit dans le résultat ? ». Et la réponse, pour les modèles d'embeddings, est le plus souvent : non, ou à peine.

### L'analogie du JPEG : compresser sans casser l'image

Tu connais le JPEG, le format des photos de ton téléphone. Une photo brute peut peser des dizaines de mégaoctets ; en JPEG, quelques mégaoctets, voire moins. Le JPEG jette une partie de l'information — les détails les plus fins que ton œil ne distingue pas — et garde la structure : les visages restent des visages, les paysages restent des paysages. Tu vois la différence en zoomant fort ; en regardant normalement, rien.

La quantification int8, c'est le JPEG des modèles d'IA. On jette les décimales les plus fines des paramètres, et l'on garde la structure : les textes proches restent proches, l'ordre des similarités est presque toujours préservé. La preuve, tu l'as déjà vue : les mesures du chapitre 3 — 0,81 entre une phrase et sa traduction, 0,41 avec « pain » — ont été faites sur la version int8, la version « compressée ». Le modèle allégé distingue parfaitement le sens du hors-sujet.

Précisons l'analogie, pour rester honnête : le JPEG a des niveaux de qualité, et au réglage le plus agressif, l'image devient laide. Pareil pour la quantification : int8 est un réglage bien équilibré pour les embeddings ; descendre plus bas (int4, par exemple) dégrade la qualité plus nettement, et ce n'est pas le choix de Jing-Embed. Le fp32 reste disponible en option dans ton serveur pour qui veut la qualité maximale : c'est la photo brute, 2,3 Go de précision absolue.

### Comment on quantifie, concrètement

Quantifier un modèle se fait une fois, avec des outils spécialisés — ceux d'ONNX Runtime, justement, fournissent une commande de quantification toute prête (on verra ONNX Runtime au chapitre 6). On donne au modèle quelques textes d'exemple pour calibrer les facteurs d'échelle, l'outil convertit les paramètres, et l'on obtient un nouveau fichier, quatre fois plus léger. Pour bge-m3, une version int8 préparée par la communauté circule sur Hugging Face : c'est celle que Jing-Embed télécharge par défaut.

### Ce qu'on gagne, concrètement

Le gain est quadruple, et il pèse lourd dans la vraie vie. Le téléchargement : 570 Mo au lieu de 2,3 Go, c'est la différence entre quelques minutes et une longue attente sur une connexion moyenne — et en Chine, où les modèles se téléchargent depuis des miroirs — des serveurs qui hébergent une copie des modèles — comme ModelScope (la plateforme de modèles d'Alibaba) ou Gitee (le grand hébergeur de code chinois), chaque octet compte. La mémoire : le modèle doit tenir en mémoire vive (la RAM) pendant que le serveur tourne, et 570 Mo passent sans problème sur une petite machine, une machine virtuelle d'entrée de gamme (un petit serveur loué dans le cloud) ou un vieux portable. La vitesse : les opérations sur entiers sont simples et rapides sur les processeurs classiques. Et le confort d'installation : tout est plus vif quand les fichiers sont légers.

Pour un serveur local destiné à tourner partout, chez des gens qui n'ont pas forcément du matériel récent, le choix int8 par défaut est une évidence, poto. La qualité mesurée suffit pour la recherche de documents, et la légèreté change tout pour l'installation. Quantification : retiens ce mot, il t'a fait gagner un facteur quatre.

**À retenir :**

- Un paramètre occupe 4 octets en fp32, 2 en fp16, 1 en int8 : d'où le rapport de taille de 4 pour 1.
- Quantifier, c'est remplacer les valeurs décimales par des entiers et un facteur d'échelle.
- L'analogie du JPEG : on perd des détails fins, on garde la structure — la qualité baisse à peine.
- Les mesures du chapitre 3 (0,81 contre 0,41) proviennent de la version int8 : la preuve est faite.
- Jing-Embed embarque l'int8 par défaut (environ 570 Mo) et propose le fp32 (environ 2,3 Go) en option.

**Mini-lexique :**

- bit : plus petite unité d'information, un 0 ou un 1
- octet : groupe de 8 bits, capable de coder 256 valeurs
- virgule flottante : façon de ranger un nombre décimal en mémoire, comme la notation scientifique
- fp32 : flottant sur 32 bits (4 octets), format de référence
- fp16 : flottant sur 16 bits (2 octets), demi-précision
- int8 : entier sur 8 bits (1 octet) avec facteur d'échelle, format le plus léger
- quantification : conversion des paramètres d'un modèle vers un format plus compact
- facteur d'échelle : coefficient qui permet de retrouver la valeur approchée d'un entier quantifié

---

## 6. ONNX et ONNX Runtime : le « PDF des modèles IA »

**Objectifs :** comprendre le problème des formats incompatibles entre frameworks ; découvrir ONNX (le format pivot) et ONNX Runtime (le lecteur) ; et suivre la chaîne Java complète de Jing-Embed, du texte au vecteur, tokenizer compris.

### La tour de Babel des frameworks

Il existe plusieurs grandes bibliothèques pour entraîner des modèles d'IA : PyTorch, TensorFlow, JAX et quelques autres. On appelle ces bibliothèques des frameworks — des cadres de travail qui fournissent tous les outils pour construire, entraîner et tester un modèle. Le problème, c'est que chaque framework a son propre format de fichier pour sauvegarder un modèle, et ses propres habitudes. Un modèle sauvegardé par PyTorch ne se charge pas naturellement dans TensorFlow, et inversement.

Pendant longtemps, la conséquence a été pénible : un chercheur publiait un superbe modèle, et chaque développeur devait le convertir à la main, avec des scripts fragiles et des heures perdues. Pire : la plupart de ces frameworks vivent dans l'univers Python. Or ton serveur Jing-Embed est écrit en Java. Il te fallait un moyen d'exécuter un modèle entraîné par d'autres, sans Python, sans conversion maison, sans souffrance. Ce moyen existe : il s'appelle ONNX.

### ONNX : le format pivot

ONNX signifie Open Neural Network Exchange — « format d'échange ouvert pour réseaux de neurones ». C'est un format de fichier ouvert, né en 2017 d'une collaboration entre Microsoft et Facebook, conçu pour décrire un modèle d'IA une bonne fois pour toutes, indépendamment du framework qui l'a créé. Un fichier .onnx contient tout : l'architecture du modèle — la liste de ses opérations de calcul, ce qu'on appelle le graphe de calcul — et ses paramètres entraînés, les poids. Rien d'autre.

L'analogie est simple, et elle donne son titre au chapitre : ONNX est le PDF des modèles d'IA. Tu écris ton document dans Word ou LibreOffice — peu importe. Tu l'exportes en PDF, et tout le monde peut le lire, sur n'importe quel appareil, avec n'importe quel lecteur, dans un rendu identique. Le PDF a perdu au passage la possibilité d'être édité facilement, et c'est très bien comme ça : il est fait pour être lu. ONNX, pareil : on n'entraîne pas un modèle en ONNX, on l'exécute. Le format est fait pour cela, et il le fait partout : sur un serveur Linux, un PC Windows, un Mac, un téléphone, un navigateur web, en Python, en C#, en JavaScript... et en Java.

### Exporter une fois, exécuter partout

La chaîne de production typique est la suivante. Des chercheurs entraînent bge-m3 avec PyTorch, dans un data center, pendant des jours. Ensuite, ils exportent le modèle en ONNX : une opération automatisée qui décrit le calcul dans le format pivot. À partir de ce fichier unique, tout le monde exécute le modèle avec le moteur de son choix. C'est exactement ce qu'a fait BAAI : la version ONNX officielle de bge-m3 est fournie par l'académie elle-même. Ton projet n'a jamais eu besoin de toucher à PyTorch, ni d'installer Python. Tu télécharges le PDF, tu l'ouvres avec ton lecteur.

« Lecteur » est le mot juste, et le lecteur de référence s'appelle ONNX Runtime.

### ONNX Runtime : le lecteur de PDF

ONNX Runtime est le moteur d'exécution — on dit runtime — développé par Microsoft, open source et gratuit, dédié à l'exécution des fichiers ONNX. C'est lui qui lit le graphe de calcul, charge les poids en mémoire et déroule les calculs pour produire le résultat : l'inférence du chapitre 1. Il est optimisé pour cela : il simplifie le graphe, réorganise les calculs, exploite au mieux le processeur — et il sait exécuter des modèles quantifiés, comme ton bge-m3 int8, sur un simple CPU. Le CPU, c'est le processeur central de la machine, celui qui fait tourner tous les programmes ; le GPU, c'est le processeur graphique, celui des jeux vidéo et des gros entraînements d'IA.

Résumé en une phrase : ONNX Runtime est au modèle ONNX ce que le lecteur de PDF est au document PDF — et dans ton cas, ce lecteur existe en version Java, sous la forme d'une bibliothèque que ton code appelle directement. Pas de programme externe, pas de serveur Python caché dans un coin : tout tourne dans le même processus Java que ton serveur Quarkus (le framework Java de ton serveur).

### Ce que contient le dossier du modèle

Puisque tu vas distribuer ce modèle avec ton serveur, regardons ce qu'il y a réellement dans son dossier. Le fichier principal s'appelle model.onnx : c'est le graphe de calcul. À côté, un fichier model.onnx_data contient les poids — les paramètres entraînés, la partie la plus lourde. Et pour découper le texte, il faut aussi le tokenizer : deux petits fichiers, tokenizer.json et sentencepiece.bpe.model, qui décrivent le vocabulaire et les règles de découpage. Quatre fichiers au total, quelques centaines de mégaoctets : c'est tout ce dont ta baleine a besoin pour travailler.

### Pourquoi l'inférence CPU suffit pour un modèle d'embeddings

Une question légitime : les gros LLM exigent des cartes graphiques hors de prix, alors comment ton petit serveur fait-il tourner un modèle d'IA sur un simple processeur ? La réponse tient à la taille. Un LLM géant compte des centaines de milliards de paramètres ; bge-m3 en compte quelques centaines de millions — environ mille fois moins. Transformer une phrase en vecteur est un calcul bien plus court que générer un long texte token par token. Résultat : sur un ordinateur portable récent, bge-m3 int8 traite une phrase en quelques dizaines à quelques centaines de millisecondes. Assez rapide pour un usage interactif, sans aucune carte graphique. C'est précisément ce qui rend le « serveur d'embeddings local » réaliste : le matériel le plus banal suffit.

### Notre chaîne Java, de A à Z

Voici le trajet complet d'un texte dans Jing-Embed, de la requête au vecteur. Suis-le étape par étape :

1. Le texte arrive : un client envoie une requête — un message au protocole HTTP, celui du web — au format OpenAI, c'est-à-dire le même format de requête que le service d'OpenAI, devenu un standard de fait, en JSON (un texte structuré), au chemin /v1/embeddings, sur le port 8848 de ta machine.
2. Le tokenizer découpe : la bibliothèque DJL tokenizers (DJL étant une boîte à outils Java pour l'IA, qui embarque ici le tokenizer Hugging Face) transforme la phrase en une liste de numéros de tokens, comme au chapitre 1.
3. ONNX Runtime calcule : la liste de numéros entre dans le modèle bge-m3 chargé en mémoire. Le modèle produit, pour chaque token, un vecteur de 1 024 nombres.
4. On condense : on garde le vecteur du premier token, le token spécial CLS — un marqueur placé en tête de chaque texte, dont la sortie condense l'information de toute la phrase. Cette opération s'appelle le pooling.
5. On normalise : on divise le vecteur par sa norme (sa longueur, vue au chapitre 3) pour qu'il mesure exactement 1. C'est la normalisation L2 — elle rend les comparaisons par cosinus simples et rapides.
6. Le vecteur repart : les 1 024 nombres sont renvoyés au client dans une réponse JSON, au même format que les autres services d'embeddings du marché.

Et voilà, poto : tu sais maintenant ce qui se passe entre le moment où quelqu'un envoie « la baleine plonge » et le moment où il reçoit 1 024 nombres. Voici l'essentiel du code, simplifié pour la pédagogie :

```java
// Code simplifié : le vrai moteur gère en plus pooling, normalisation et erreurs.

// 1. Charger le modèle une seule fois, au démarrage
OrtSession session = OrtEnvironment.getEnvironment()
        .createSession("modeles/bge-m3-int8.onnx");

// 2. Découper le texte en numéros de tokens
long[] tokenIds = tokenizer.encode("La baleine plonge en eaux profondes.");

// 3. Préparer les entrées du modèle
OnnxTensor input = OnnxTensor.createTensor(env,
        LongBuffer.wrap(tokenIds), new long[] {1, tokenIds.length});

// 4. Lancer l'inférence et récupérer la sortie
OrtSession.Result result = session.run(Map.of("input_ids", input));
```

Les noms de classes viennent de la bibliothèque ONNX Runtime Java ; les détails exacts varient selon la version, mais la structure est fidèle : charger une fois, découper, exécuter, récupérer. Et comme le fichier .onnx est unique et autonome, ton serveur peut l'embarquer dans son installation — un seul fichier à côté du programme, rien d'autre.

### Pourquoi ce choix est le bon pour Jing-Embed

Fais le bilan : l'ONNX officiel est fourni par BAAI (zéro conversion à faire), ONNX Runtime Java s'intègre dans ton serveur Quarkus (zéro Python, zéro Docker), le format marche partout (ton utilisateur, sous Windows, Linux ou Mac, exécute le même fichier), et la quantification int8 du chapitre 5 a même été réalisée avec les outils d'ONNX Runtime. Chaque maillon de la chaîne est ouvert, documenté et éprouvé. C'est exactement le genre de fondation sobre qu'on souhaite à un projet qu'on veut voir durer.

**À retenir :**

- Chaque framework d'IA a son format : ONNX est le format pivot qui les réconcilie.
- ONNX est le « PDF des modèles » : fait pour être exécuté partout, pas pour être modifié.
- ONNX Runtime est le lecteur : un moteur d'inférence open source, disponible en Java, optimisé CPU.
- Un modèle d'embeddings est assez léger pour tourner sur un simple processeur, sans GPU.
- La chaîne de Jing-Embed : tokenizer (texte en numéros) → ONNX Runtime (calcul) → pooling CLS → normalisation L2 → 1 024 nombres.

**Mini-lexique :**

- framework : bibliothèque complète pour construire et entraîner des modèles (PyTorch, TensorFlow...)
- graphe de calcul : description des opérations mathématiques qui composent un modèle
- ONNX : format de fichier ouvert et universel pour les modèles d'IA
- runtime : moteur qui exécute un modèle au moment de l'usage, ici pour l'inférence
- tokenizer : outil qui découpe un texte en tokens numérotés
- CLS : token spécial placé en tête, dont la sortie condense toute la phrase
- pooling : opération qui condense plusieurs vecteurs en un seul
- normalisation L2 : division d'un vecteur par sa norme, pour qu'il mesure 1

---

## 7. RAG : récupérer pour répondre juste

**Objectifs :** comprendre pourquoi un LLM seul ne connaît pas tes documents ; dérouler le pipeline complet — découpage, embeddings, recherche, prompt —, et découvrir l'écosystème chinois : Dify, FastGPT, Xinference, Ollama.

### Le problème : l'IA connaît tout, sauf tes affaires

Un LLM est entraîné une fois, sur un corpus figé : tout ce qu'il sait date de son entraînement. Tes documents à toi — ton guide d'installation, tes notes, la documentation de Jing-Embed — il ne les a jamais vus. Questionne-le dessus, et il fera ce qu'il fait de mieux : produire la réponse la plus probable, c'est-à-dire inventer quelque chose de plausible. Ce phénomène a un nom : l'hallucination. Le modèle ne ment pas par malice ; il complète, comme il a appris à compléter, et parfois cela donne du faux avec un aplomb superbe.

Deux grandes familles de solutions existent. La première : le fine-tuning — réentraîner le modèle sur tes documents. C'est lourd, coûteux, et à refaire à chaque mise à jour de tes données. La deuxième : la RAG. On ne touche pas au modèle ; on lui apporte les documents au moment de la question. C'est la différence entre apprendre un livre par cœur et passer un examen à livre ouvert. La RAG, c'est l'examen à livre ouvert.

### RAG : trois lettres qui changent tout

RAG signifie Retrieval-Augmented Generation : génération augmentée par récupération. Décortiquons. Génération : le LLM produit du texte, comme d'habitude. Récupération : juste avant, on va chercher — récupérer — les passages de tes documents qui parlent du sujet de la question. Augmentée : ces passages sont ajoutés au prompt. Résultat : le modèle répond avec tes documents sous les yeux, et sa réponse est ancrée — grounded, dit-on en anglais — dans de vraies sources, avec les citations qui vont avec.

La beauté du système, c'est qu'il ne modifie rien au modèle : n'importe quel LLM, y compris l'API DeepSeek, devient instantanément expert de tes documents. Et la qualité de la réponse dépend d'abord de la qualité de la récupération : si l'on met les mauvais passages dans le prompt, le modèle répond à côté, aussi brillant soit-il. C'est pour cela que les embeddings sont le cœur du réacteur — mais déroulons d'abord le pipeline complet.

### Le pipeline complet, étape par étape

1. Le découpage. On prend tes documents — un guide, un site, des notes — et on les découpe en morceaux : les chunks, « blocs » en anglais. Un chunk fait typiquement quelques centaines à un millier de tokens : assez long pour porter du sens, assez court pour être retrouvé avec précision. On les numérote, on garde leur provenance.

2. Les embeddings. Chaque chunk passe dans un modèle d'embeddings — bge-m3, exécuté par Jing-Embed — et devient un vecteur de 1 024 nombres. Ces vecteurs sont rangés dans une base vectorielle : une base de données spécialisée qui sait retrouver rapidement les vecteurs les plus proches d'un vecteur donné, même parmi des millions.

3. La recherche. L'utilisateur pose sa question. La question passe dans le même modèle d'embeddings et devient un vecteur. La base vectorielle compare ce vecteur à tous les chunks avec la similarité cosinus du chapitre 3, et renvoie les plus proches : le top-k, c'est-à-dire les k meilleurs, avec k souvent réglé entre 3 et 10.

4. Le prompt. On assemble la question, les passages récupérés et une instruction claire, puis l'on envoie le tout au LLM. Voici à quoi ressemble un prompt RAG typique, avec des morceaux de la vraie documentation de Jing-Embed :

```text
Tu es un assistant précis. Réponds à la question en t'appuyant UNIQUEMENT sur les passages ci-dessous. Si la réponse n'y figure pas, dis-le franchement.

Passages :
[1] « Le serveur se lance avec : java -Djingembed.model.dir=MON_DOSSIER -jar target/quarkus-app/quarkus-run.jar »
[2] « Le serveur écoute sur le port 8848 et expose l'API /v1/embeddings. »

Question : comment démarrer Jing-Embed sur mon PC ?
Réponse :
```

Le LLM lit les passages, répond à partir d'eux, et peut même citer « [1] » et « [2] ». S'il n'y a pas de passage pertinent, on lui demande de le dire plutôt que d'inventer — c'est ainsi qu'on réduit les hallucinations.

### Pourquoi les embeddings sont le cœur du réacteur

Sans embeddings, la récupération retombe sur la recherche par mots-clés — la méthode classique, dont l'algorithme de référence s'appelle BM25. Elle compte les occurrences des mots de la question dans les documents, et c'est tout. Ses limites sont connues : « voiture » ne trouve pas « automobile », une question en français ne trouve pas un document en anglais, une paraphrase ne trouve rien. Or les utilisateurs posent des questions en langage naturel : ils ne tapent pas les mots exacts du document, ils parlent.

Les embeddings changent la donne, et tu l'as déjà mesuré de tes propres mains au chapitre 3 : une phrase française et sa traduction anglaise donnent un cosinus de 0,81. Autrement dit, une question posée en français retrouve un document écrit en anglais. C'est exactement le genre de tour de force dont la recherche par mots-clés est incapable, et c'est la raison pour laquelle tout le pipeline RAG repose sur cette brique. Découpage, base vectorielle, prompt : tout le reste est de la plomberie. Les embeddings sont le moteur sémantique.

Les meilleurs systèmes ne choisissent d'ailleurs pas entre les deux écoles : ils combinent. On appelle cela la recherche hybride : BM25 trouve les documents qui contiennent les mots exacts, les embeddings trouvent ceux qui portent le même sens, et un petit calcul fusionne les deux listes. Les mots-clés excellent quand on cherche un terme précis — un nom de classe Java, un code d'erreur — et le vecteur excelle quand on cherche une idée. Certains outils, aujourd'hui encore, se contentent du premier étage ; les bases vectorielles modernes proposent les deux. Ton serveur fournit la moitié sémantique, et il s'intègre dans des plateformes qui savent faire la fusion.

### L'écosystème chinois : Dify, FastGPT, Xinference, Ollama

Plutôt que de tout construire à la main, la plupart des développeurs assemblent des briques existantes. En Chine, l'écosystème RAG s'est organisé autour de quatre noms que tu vas rencontrer partout :

- Dify : une plateforme open source pour construire des applications à base de LLM — chatbots, flux de travail, bases de connaissances. D'origine chinoise, très populaire, elle sait utiliser n'importe quel service d'embeddings compatible avec le format OpenAI. Et devine quoi : l'API de Jing-Embed est justement compatible OpenAI, sur ta propre machine. Une ligne de configuration, et Dify utilise ta baleine locale.
- FastGPT : une plateforme chinoise open source, elle aussi très répandue, spécialisée dans les bases de connaissances et les questions-réponses sur documents. Même principe : on lui indique un service d'embeddings, et elle fait le reste.
- Xinference : un serveur de modèles open source, créé par l'équipe de Xorbits. Son rôle est différent : il exécute localement des modèles — des LLM comme des modèles d'embeddings, bge-m3 compris — et les expose derrière une API. On l'installe sur son propre serveur pour ne dépendre d'aucun cloud.
- Ollama : le plus célèbre des exécuteurs de modèles locaux. Il n'est pas chinois (il est né aux États-Unis), mais il est extrêmement utilisé en Chine aussi : une commande suffit pour télécharger et lancer un modèle, y compris des modèles d'embeddings.

| Outil | Origine | Rôle principal | Utilise bge-m3 ? |
|---|---|---|---|
| Dify | Chine | Plateforme d'applications LLM et bases de connaissances | Oui, via une API compatible OpenAI |
| FastGPT | Chine | Base de connaissances et questions-réponses | Oui |
| Xinference | Chine | Serveur de modèles local | Oui |
| Ollama | États-Unis, adopté partout | Exécuter des modèles en local | Oui |

### Où se place Jing-Embed dans ce paysage

Tu vois maintenant où ta baleine nage, poto. Un développeur chinois typique branche Dify ou FastGPT sur l'API DeepSeek pour le LLM, sur bge-m3 hébergé quelque part pour les embeddings, et il obtient un assistant documentaire complet. Jing-Embed lui permet de remplacer la brique embeddings hébergée par un serveur qui tourne sur sa propre machine, avec la même interface — et, bonus, avec un serveur MCP. MCP, Model Context Protocol, est un protocole ouvert qui permet à des assistants IA de se connecter à des outils externes ; ton serveur en expose un sur /mcp, avec des outils « embed » et « similarity » directement utilisables par les assistants. On en reparlera dans une prochaine partie : pour l'instant, retiens que la brique embeddings locale, c'est toi.

**À retenir :**

- Un LLM seul ne connaît pas tes documents et hallucine ; la RAG lui apporte les bons passages au moment de la question.
- Le pipeline : découpage en chunks → embeddings → recherche par similarité cosinus → prompt augmenté.
- Les embeddings sont le cœur du système : ils trouvent le sens, là où les mots-clés échouent.
- Dify et FastGPT construisent les applications ; Xinference et Ollama exécutent les modèles.
- Jing-Embed fournit la brique embeddings en local, avec une API compatible OpenAI.

**Mini-lexique :**

- RAG : génération augmentée par récupération — répondre avec des documents retrouvés dans le prompt
- hallucination : réponse fausse mais plausible, inventée par le modèle
- chunk : morceau de document découpé pour être indexé et retrouvé
- base vectorielle : base de données spécialisée dans la recherche des vecteurs les plus proches
- top-k : les k résultats les plus proches d'une recherche
- BM25 : algorithme classique de recherche par mots-clés, sans compréhension du sens
- ancré : qualifie une réponse appuyée sur des passages fournis au modèle
- MCP : protocole ouvert qui permet aux assistants IA d'utiliser des outils externes

---

## 8. Le trou dans la raquette : DeepSeek n'a pas d'API embeddings

**Objectifs :** comprendre ce qu'est une API embeddings et vérifier que DeepSeek n'en propose pas ; mesurer ce que cette absence casse concrètement ; voir comment la Chine s'en sort aujourd'hui — SiliconFlow, Gitee AI, new-api —, et comprendre le positionnement de Jing-Embed : offline, privé, sans quota.

### Le constat : une évidence qu'on découvre en trébuchant

Une API embeddings, c'est un service en ligne auquel on envoie du texte et qui renvoie des vecteurs — exactement ce que fait ton serveur Jing-Embed, mais hébergé dans le cloud d'une entreprise. La plupart des grands fournisseurs d'IA en proposent une : c'est la brique naturelle pour construire un RAG, on l'a vu au chapitre 7. Chez DeepSeek, rien. Pas d'endpoint — un endpoint est une adresse précise d'une API — pour les embeddings, ni dans la documentation officielle, ni dans les annonces. Nous l'avons vérifié sur plusieurs sources indépendantes — documentation officielle, forums de développeurs, articles techniques chinois — avant d'en faire le fondement du projet Jing-Embed.

Pourquoi cette absence ? On ne peut que supposer : une entreprise concentre ses forces sur ce qui la différencie, et DeepSeek a visiblement choisi de tout miser sur les modèles de langage et de raisonnement. Les embeddings sont un métier annexe, très concurrentiel, et en Chine il est déjà occupé par des acteurs gratuits — on y vient. Quelle que soit la raison, le fait est là, et il a des conséquences très concrètes pour quiconque construit une application.

L'analogie de la vie courante : c'est le téléphone vendu sans chargeur. Le téléphone est excellent, mais pour t'en servir il te faut un chargeur, acheté ailleurs. Certaines boutiques t'en offrent un, d'autres te le font payer, et si tu changes de boutique, il te faut un autre chargeur. Le téléphone n'est pas moins bon pour autant — mais le parcours d'achat devient plus compliqué que prévu.

### Ce que ça casse concrètement

Listons sans détour ce que cette absence impose à un développeur qui veut construire un RAG sur l'API DeepSeek.

1. Deux fournisseurs au lieu d'un. Le LLM vient de DeepSeek, mais les embeddings viennent d'ailleurs : deux comptes à créer, deux clés API à gérer — une clé API est un mot de passe technique qui identifie ton application — et deux factures à surveiller.

2. Tes documents voyagent chez un tiers. Pour indexer tes documents, tu envoies leur texte au fournisseur d'embeddings. Pour chaque question, ta question part chez DeepSeek. La confidentialité de tes données dépend maintenant de deux entreprises, avec deux politiques différentes.

3. Deux dépendances réseau. Le pipeline complet exige que les deux services répondent en même temps. Si l'un des deux ralentit, tombe en panne ou change ses règles, toute l'application est bloquée — et tu n'y peux rien.

4. Les quotas. Un service gratuit aujourd'hui peut limiter le nombre de requêtes — le quota — ou devenir payant demain. Ton application, elle, est construite dessus : la gratuité d'un tiers n'est jamais un contrat.

5. La complexité d'intégration. Deux clients HTTP (deux programmes qui dialoguent avec les services), deux formats de réponse à harmoniser, deux jeux d'erreurs à gérer. Chaque brique supplémentaire est une source de bugs et de maintenance.

### Comment la Chine s'en sort aujourd'hui

Le marché chinois n'a pas attendu que DeepSeek se décide : il a construit ses propres réponses, et elles fonctionnent.

SiliconFlow est une plateforme chinoise très populaire chez les développeurs : elle héberge des modèles — dont bge-m3 — et les expose derrière une API, avec une offre gratuite qui suffit à la plupart des usages. C'est devenu la solution de confort : le LLM chez DeepSeek, les embeddings chez SiliconFlow, et le RAG tourne sans rien installer.

Gitee AI est la plateforme d'intelligence artificielle de Gitee, le grand hébergeur de code chinois — l'équivalent local de GitHub. Elle propose elle aussi des modèles d'embeddings, dont bge-m3, dans le prolongement naturel de l'écosystème des développeurs qui y hébergent déjà leur code.

new-api, enfin, est une passerelle — une gateway en anglais — open source, souvent auto-hébergée : elle se place devant plusieurs fournisseurs et les expose derrière une seule API unifiée, compatible OpenAI. Les équipes l'utilisent pour distribuer les requêtes, basculer d'un fournisseur à l'autre, et relayer les embeddings au même titre que les modèles de langage.

| Besoin | Solution typique en Chine aujourd'hui |
|---|---|
| Modèle de langage | API DeepSeek (payante à l'usage) |
| Embeddings | bge-m3 chez SiliconFlow (gratuit) ou Gitee AI |
| Accès unifié | new-api (passerelle auto-hébergée) |
| Base vectorielle | Locale ou cloud, au choix |

La recette standard de l'assistant documentaire chinois est donc : DeepSeek pour répondre, bge-m3 hébergé pour retrouver, une base vectorielle pour ranger. Tout fonctionne, des milliers d'applications tournent ainsi. Et c'est précisément pour cela que ton projet ne doit pas se présenter comme « la brique manquante ».

### Pourquoi Jing-Embed vise offline, privé, sans quota

La brique manquante n'existe pas : elle est déjà posée, gratuitement, dans le cloud. Si Jing-Embed se contentait d'être « un service d'embeddings de plus », il serait en concurrence frontale avec des acteurs établis qui offrent la même chose pour zéro euro — et il perdrait. Le bon angle d'attaque est ailleurs : le cloud gratuit résout le problème du développeur pressé, mais pas celui du développeur exigeant. Trois mots résument ce que le cloud ne donne pas.

Offline : un service hébergé exige Internet. Un serveur local tourne même dans un bureau sans connexion, dans une usine, dans un environnement isolé — et en Chine, les environnements d'entreprise déconnectés sont légion. Jing-Embed s'installe d'un fichier, tourne sur la machine, et c'est tout.

Privé : tes documents ne quittent jamais ta machine. Les textes indexés, les questions posées, les vecteurs produits : tout reste chez toi. Pour des données d'entreprise, des dossiers médicaux, des documents juridiques, c'est la différence entre autoriser et interdire. Aucun contrat de confidentialité à signer avec personne.

Sans quota : pas de limite de requêtes, pas de facture qui grimpe avec l'usage, pas de panique quand le service gratuit change de règles. Ton coût marginal, c'est le courant électrique de ta machine. Tu peux envoyer un million de textes par jour si ton matériel suit.

Ajoute à cela l'installation simple — un fichier à télécharger depuis Gitee, pas de Docker, pas de Python, pas de procédure en dix étapes — et tu tiens le positionnement complet : la brique embeddings privée de la pile DeepSeek, le complément local du cloud chinois. Un développeur peut très bien garder SiliconFlow pour ses tests et installer Jing-Embed pour la production. Ce n'est pas « la brique manquante » : c'est la brique qu'on garde chez soi.

| Critère | bge-m3 hébergé (SiliconFlow, Gitee AI) | Jing-Embed (local) |
|---|---|---|
| Confidentialité | Les textes partent chez le fournisseur | Tout reste sur ta machine |
| Quota | Limites et conditions du fournisseur | Aucun, limité par ton matériel |
| Connexion | Internet requis | Fonctionne hors ligne |
| Installation | Aucune, tout est en ligne | Un fichier à télécharger |
| Contrôle | Tu dépends d'un tiers | Tu maîtrises tout |

### Et maintenant ?

Tu sais désormais ce que fait ta baleine, poto : elle nage dans les profondeurs de ta machine, transforme le texte en coordonnées sémantiques, et rend possibles les assistants documentaires du chapitre 7 — sans rien envoyer dehors. Le mythe du Kun nous avait prévenus : les créatures des abysses finissent par s'élever. Mais chaque chose en son temps. Dans la partie suivante du guide, on ouvre le capot : l'architecture de Jing-Embed, le code Java, les choix techniques, le tout expliqué avec la même patience. À très vite.

**À retenir :**

- DeepSeek n'a pas d'API embeddings : vérifié sur plusieurs sources indépendantes.
- Conséquence : un RAG sur DeepSeek exige un second fournisseur, avec ses coûts, quotas et risques.
- La Chine s'en sort via SiliconFlow (bge-m3 gratuit), Gitee AI et les passerelles comme new-api.
- La « brique manquante » est déjà comblée gratuitement dans le cloud : ce n'est pas le bon combat.
- Jing-Embed vise le créneau réel : offline, privé, sans quota, un fichier à installer depuis Gitee.

**Mini-lexique :**

- API embeddings : service en ligne qui transforme du texte en vecteurs
- endpoint : adresse précise d'une API, comme /v1/embeddings
- clé API : mot de passe technique qui identifie une application auprès d'un service
- quota : limite du nombre de requêtes autorisées par un service
- passerelle : intermédiaire qui unifie plusieurs services derrière une seule API
- cloud : services exécutés sur les serveurs d'une entreprise, accessibles par Internet
- local : exécuté sur ta propre machine, sans réseau
- hébergé : exécuté par un tiers, sur ses serveurs
