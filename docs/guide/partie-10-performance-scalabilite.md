# Partie X — Performance et scalabilité

Poto, voici la partie qui transforme un bon artisan en ingénieur de classe mondiale. Tu sais déjà que Jing-Embed tient 64 requêtes concurrentes sans rejet — c'est mesuré. Ici, tu vas apprendre pourquoi : pourquoi le débit plafonne à ~9,3 textes/s pendant que la latence grimpe, pourquoi refuser est parfois un service, où se cache le mur de la machine unique — et comment le contourner avec des flottes de machines, jusqu'au dimensionnement pour des millions d'utilisateurs. Au passage, tu vas acquérir le réflexe qui sépare les experts des vendeurs de rêves : distinguer ce qui est mesuré de ce qui est promis. Les armes de cette partie — la loi d'Amdahl, la loi de Little, la backpressure, Kubernetes — seront toutes maniées sur notre serveur, avec nos chiffres, rien d'autre. On démonte. 🐋

---

## 1. La loi d'Amdahl, la boussole de toute optimisation

**Objectifs :** lire la formule d'Amdahl comme une carte — savoir où l'optimisation paie et où elle s'arrête ; comprendre pourquoi notre serveur a un mur appelé CPU ; retenir la discipline du projet : mesurer avant d'optimiser.

### 1.1 La formule, en mots

Tout le monde rêve de « plus de cœurs = plus de vitesse ». La loi d'Amdahl, formulée en 1967 par Gene Amdahl, calme ce rêve avec une arithmétique imparable :

S = 1 / ((1 - p) + p/N)

Trois symboles. S, l'accélération : le rapport entre le temps avant et après — S = 4 veut dire « quatre fois plus vite ». p, la portion du travail parallélisable, entre 0 et 1. N, le nombre d'unités de calcul — cœurs, machines. La portion (1 - p), elle, est le travail séquentiel : ce qui ne se découpe pas.

L'analogie de la pâtisserie : battre la pâte du gâteau de mariage est séquentiel — un deuxième pâtissier n'accélère rien ; décorer 800 cupcakes est parallélisable — huit pâtissiers le font huit fois plus vite. Le temps total dépend des deux : même avec cent décorateurs, la pâte fixe le plancher. Amdahl a écrit ce plancher en équation.

### 1.2 L'exemple numérique

Prenons p = 0,9 : 90 % du travail est parallélisable, 10 % reste séquentiel. Le calcul pour N = 8, pas à pas : (1 - p) = 0,1 ; p/N = 0,9/8 = 0,1125 ; la somme fait 0,2125 ; et 1 / 0,2125 ≈ 4,7.

| N (cœurs) | S (accélération) |
|---|---|
| 2 | 1,8 |
| 8 | 4,7 |
| 16 | 6,4 |
| 1 000 | 9,9 |
| infini | 10 |

Lis la colonne de droite : 8 cœurs donnent 4,7 (pas 8), et même un million de cœurs ne dépasserait jamais 10. Pourquoi ? Parce que la portion séquentielle de 10 % fixe un plafond : S ne peut pas dépasser 1 / (1 - p) = 1 / 0,1 = 10. Le parallélisme a un rendement décroissant — chaque cœur supplémentaire apporte de moins en moins.

La leçon n'est pas « le parallélisme ne sert à rien ». Elle est : optimise la portion dominante. Si 90 % du temps se passe dans un seul endroit, c'est cet endroit qu'il faut accélérer — chaque gain là-bas se répercute presque intégralement sur le total. La boussole pointe toujours vers la plus grosse portion.

### 1.3 Notre portion dominante, mesurée

Chez Jing-Embed, la portion dominante ne fait aucun doute, parce qu'on l'a mesurée : c'est l'inférence CPU. Une requête solo avec un texte court, c'est ~134 ms, et l'essentiel se passe dans session.run — la traversée des 24 couches du modèle (Partie VII). Tout le reste — tokenisation, tenseurs, réponse JSON — pèse des fractions de milliseconde.

Corollaire direct d'Amdahl : la machine unique a un mur, et ce mur est le CPU. On peut ajouter de la RAM (le modèle tient déjà en mémoire), un SSD plus rapide (le modèle est déjà chargé), plus de threads (le processeur est déjà saturé) : rien ne bouge le plafond mesuré de ~9,4 textes/s en batch explicite. Tant que l'inférence CPU domine, le seul vrai levier sur une machine est de la rendre plus efficace — lots, quantification, déjà en place — et le seul levier au-delà est de multiplier les machines (chapitres 6 à 8).

Gustafson, en une phrase, pour compléter le tableau : si le problème grandit avec la machine — on ajoute des machines parce qu'on ajoute des requêtes — l'accélération se mesure à temps fixe et le plafond d'Amdahl cesse d'être une fatalité ; c'est la loi des flottes, que le chapitre 6 mettra en pratique.

### 1.4 Mesurer avant d'optimiser

Pourquoi mesurer avant d'optimiser ? Parce que la loi d'Amdahl exige de connaître p — la portion dominante — et que p ne se devine pas : il se mesure. Notre audit de performance a donc commencé par node scripts/bench.js, et la mesure a fait le tri : elle a confirmé deux leviers réels (le sémaphore qui calme la sursouscription, le dynamic batching qui mutualise — chapitre 4) et tué une fausse piste (l'arène multi-sessions ORT, écartée faute de levier mesuré). L'ordre des opérations n'est jamais « optimisons, on mesurera après » : c'est « mesurons, l'optimisation dira où ». La boussole ne sert à rien si l'on ne sait pas où est le nord — seul le chronomètre le dit.

> **À retenir :** S = 1 / ((1 - p) + p/N) — la portion séquentielle fixe un plafond de 1 / (1 - p), et avec p = 0,9 aucun ajout de cœurs ne dépasse 10 ; optimise la portion dominante — la nôtre, mesurée, est l'inférence CPU ; corollaire : la machine unique a un mur, le CPU, plafonné à ~9,4 textes/s en batch explicite ; Gustafson complète : quand le problème grandit avec la machine, le plafond se déplace ; et l'on mesure avant d'optimiser, jamais l'inverse.

**Mini-lexique :**
- accélération : rapport entre le temps avant et le temps après optimisation
- portion séquentielle : la part du travail qui ne peut pas se paralléliser
- portion parallélisable : la part qui se découpe entre plusieurs unités de calcul
- plafond : la limite qu'aucune ressource supplémentaire ne fait franchir

---

## 2. Latence, débit et files d'attente

**Objectifs :** maîtriser les trois nombres qui résument un serveur — p50, débit, rejets ; lire la loi de Little et la confronter, avec prudence, à nos mesures ; comprendre pourquoi la latence explose près de la saturation ; assumer le choix mesuré du projet : équité > latence.

### 2.1 Les trois nombres qui résument un serveur

Un serveur se résume à trois nombres. La latence : combien de temps une requête attend sa réponse — on cite la médiane, le p50, parce que la moitié des requêtes répond plus vite que cette valeur, et que la moyenne se fait kidnapper par les cas extrêmes (Gil Tene, chapitre 10). Le débit : combien de textes transformés par seconde, en régime soutenu. Les rejets : combien de requêtes refusées sans traitement. Voici le tableau de mesures complet, celui du README — mesuré le 30 novembre 2026 sur notre poste Windows, CPU seule, bge-m3 int8, textes courts (~28 tokens) :

| Scénario | Latence p50 | Débit |
|---|---|---|
| Requête seule, 1 texte | ~134 ms | ~6,8 textes/s |
| Requête seule, lot de 16 | ~1,7 s | ~9,4 textes/s |
| 16 requêtes concurrentes × 1 texte | ~1,9 s | 8,7 textes/s, 0 rejet |
| 32 requêtes concurrentes × 1 texte | ~3,5 s | 8,9 textes/s, 0 rejet |
| 64 requêtes concurrentes × 1 texte | ~6,8 s | 9,3 textes/s, 0 rejet |

Lis-le comme un électrocardiogramme. Le débit monte de ~6,8 à ~9,4 textes/s, puis plafonne — 8,7, 8,9, 9,3. Signature d'une ressource saturée : le CPU (chapitre 4). La latence, elle, passe de ~134 ms en solo à ~6,8 s à 64 requêtes concurrentes — cinquante fois plus. Le serveur répond toujours, ne rejette personne, mais chaque réponse coûte plus cher à attendre. Ce couple « débit plafonné + latence qui grimpe » est la signature d'une file d'attente qui s'allonge : le sujet de ce chapitre.

Honnêteté d'abord : notre bench mesure le p50, pas la queue de la distribution. Le p99 et au-delà restent à mesurer chez nous — c'est le chantier de la Partie XII. Tout ce chapitre raisonne sur le p50, et le dit.

### 2.2 La loi de Little

En 1961, John Little a démontré une des plus belles égalités du métier : L = λ × W. L, le nombre moyen de clients dans le système — en service ou en file. λ, le débit d'arrivées (et, à l'équilibre, de départs). W, le temps moyen passé dans le système. L'analogie de la boulangerie : s'il entre 10 clients par minute et que chacun reste 3 minutes, il y a 30 clients dans la boutique — 10 × 3 = 30. La loi ne suppose rien sur l'ordre de service ni sur la distribution des arrivées : ce qui est dans le système, c'est ce qui y entre multiplié par le temps qu'on y passe.

Confrontons-la à nos mesures, avec prudence. À 64 requêtes concurrentes : L = 64, λ = 9,3 textes/s, W = 6,8 s de p50. Le produit λ × W donne 9,3 × 6,8 ≈ 63 — quasiment nos 64. À 32 : 8,9 × 3,5 ≈ 31, encore à une unité près. Pourquoi la prudence ? Nos lots mutualisés complexifient la formule — les textes sont servis par passages groupés (chapitre 4) — et le p50 n'est pas exactement le temps moyen W que la loi demande. L'idée centrale, elle, ne bouge pas : une file qui se remplit, c'est de la latence qui grimpe.

### 2.3 Pourquoi la latence explose près de la saturation

La théorie des files d'attente donne, pour une file simple, la courbe d'utilisation : W ≈ S / (1 - ρ), où S est le temps de service et ρ l'utilisation — la charge rapportée à la capacité, entre 0 et 1. Avec S = 100 ms, exemple pédagogique : à ρ = 0,5, W = 200 ms ; à ρ = 0,9, W = 1 s ; à ρ = 0,99, W = 10 s. Chaque pas vers 1 coûte de plus en plus cher, et la courbe devient verticale tout près du plafond.

L'analogie de l'autoroute : à 50 % d'occupation, on roule ; à 90 %, le moindre freinage se propage en bouchon. Près de la saturation, la file n'a plus de mou pour absorber le hasard — une arrivée groupée, un texte plus long, tout se paie en file, et la file, c'est la latence. Nos mesures montrent le flanc droit de cette courbe : entre 16 et 64 requêtes concurrentes, le débit ne bouge presque plus (8,7 → 9,3), mais le p50 grimpe de 1,9 s à 6,8 s.

### 2.4 Notre choix assumé : équité > latence

Voici la décision la plus importante de cette partie, et elle est mesurée : face à une file qui s'allonge, nous avons choisi l'équité plutôt que la latence brute. Le serveur accepte tout le monde, fait attendre, et sert — 0 rejet aux trois niveaux mesurés. Le prix est écrit dans le tableau : le p50 monte de 1,9 s à 6,8 s quand la concurrence passe de 16 à 64. Nous l'assumons, et nous l'affichons.

Le choix inverse existe : refuser vite (chapitre 3) garde la latence basse pour les rares élus, les autres repartent avec un 503. Pourquoi l'attente ? Parce qu'un refus déclenche une tempête de nouvelles tentatives chez le client — et une tempête de tentatives sur un serveur saturé, c'est de l'essence sur le feu. Une attente prévisible, elle, s'intègre : le client voit une réponse arriver plutôt qu'une porte fermée. Équité > latence, 0 rejet : un choix d'ingénieur, documenté, mesuré — c'est lui qui fait que « le serveur tient 64 requêtes concurrentes sans rejet » est un fait, pas un slogan.

> **À retenir :** p50, débit, rejets — trois nombres suffisent pour lire la santé d'un serveur ; L = λ × W : notre 64 ≈ 9,3 × 6,8 et notre 32 ≈ 8,9 × 3,5, avec la prudence qu'imposent lots mutualisés et p50 à la place de la moyenne ; près de la saturation, W ≈ S / (1 - ρ) devient vertical ; notre choix mesuré : équité > latence, 0 rejet, attente assumée et documentée.

**Mini-lexique :**
- p50 : la médiane des latences — la moitié des requêtes répond plus vite
- débit : textes servis par seconde, en régime soutenu
- rejet : requête refusée sans traitement (HTTP 503)
- loi de Little : L = λ × W — clients présents = débit × temps de séjour
- utilisation : le rapport entre la charge et la capacité, entre 0 et 1
- saturation : l'état où l'utilisation approche 1 et où la file ne se vide plus

---

## 3. La backpressure, l'art de dire non

**Objectifs :** comprendre pourquoi refuser est parfois un service rendu ; revivre les deux refus du projet — le sémaphore d'avant et le rate limiter du proxy ; dérouler l'histoire vraie du bug wait-ms ; réhabiliter le 503 comme signal sain.

### 3.1 Refuser vite ou faire attendre

La backpressure, c'est la pression qu'un étage plein exerce sur l'étage d'avant. Dans une chaîne de montage, quand un poste déborde, il ralentit l'amont ou refuse — sinon les pièces s'accumulent et finissent par terre. Un serveur a les deux options du restaurant complet : faire la queue dehors (la file, chapitre 2) ou refuser à la porte (le 503). La seule option interdite est la troisième : ne rien dire, laisser entrer, et s'effondrer en emportant les clients attablés compris.

Avant le dynamic batching, notre serveur pratiquait le refus rapide : un sémaphore à un seul jeton et une attente bornée à 200 ms — une seule inférence à la fois, les excédentaires recevaient un 503 immédiat. Mesuré : 89 % de 503 à 16 requêtes concurrentes, 95 % à 32. Le serveur survivait, mais fermait la porte à presque tout le monde sous charge : un pansement, pas un remède. Le remède, c'est le regroupement en lots (chapitre 4), qui a ramené les rejets à 0. Le pansement nous a tout de même appris l'essentiel : refuser vite est un geste de backpressure sain, quand il est calibré.

### 3.2 La boîte à outils de la backpressure

Trois outils, trois usages. Le sémaphore : un jeton par exécution simultanée — pas de jeton, pas d'entrée ; chez nous, slots=1, le bon réglage mesuré (chapitre 4). La file bornée : à capacité finie — pleine, elle refuse ; une file sans borne est une bombe à retardement : latence infinie, mémoire qui suit. Le timeout : chaque requête porte un budget de temps — dépassé, 503 ; c'est lui qui garantit qu'un client n'attend jamais l'éternité. Les trois se complètent : le sémaphore protège la machine, la file protège la latence, le timeout protège le client.

### 3.3 L'histoire vraie du bug wait-ms

Le bug le plus instructif du projet. Le dynamic batching fait attendre chaque requête jusqu'à jingembed.batching.wait-ms avant de constituer un lot. Ce délai était réglé à 10 s. Or les lots se remplissent jusqu'à max-batch 64 textes — si plusieurs lots pleins occupent le worker unique, la requête suivante attend qu'ils passent tous. Avec quatre lots de 64 textes devant elle, son attente dépasse les 10 s de budget : son timeout expire, et elle reçoit un 503 — alors que le serveur est en parfaite santé. Symptôme vicieux : des rejets intermittents, uniquement sous forte charge, sans aucune panne. Reproduit en envoyant 4×64 textes, puis corrigé : wait-ms est passé de 10 s à 60 s, et la vérification a montré 0 rejet.

La leçon : un timeout trop court transforme un serveur sain en serveur qui refuse. Les budgets de temps s'alignent sur le pire cas mesuré, pas sur le cas moyen. C'est pourquoi le proxy aligne les siens : proxy_read_timeout 65 s côté nginx, contre 60 s côté serveur — la chaîne se coupe du bon côté.

### 3.4 Le rate limiting par reverse proxy

Le deuxième « non » du projet vit dans docs/deploy/nginx.conf : limit_req 10 r/s + burst 30 nodelay — dix requêtes par seconde et par adresse, avec un burst de 30 acceptées d'un coup, sans délai. Pourquoi un burst ? Parce que les rafales sont normales — une page qui s'ouvre déclenche plusieurs embeddings — et notre dynamic batching les fusionne en un seul passage : la rafale est faite pour lui. Au-delà, le 503 revient comme signal volontaire : « tu dépasses la limite, ralentis ». Les endpoints de santé sont exemptés — un health check ne doit jamais être refusé, sinon l'équilibreur retirerait une instance saine (chapitre 6). Et la preuve n'est pas une promesse : un proxy de test a reçu 60 requêtes instantanées et a répondu ~32 × 200 et 28 × 503. Le vrai nginx est validé en syntaxe et en bout en bout par le job CI nginx-e2e à chaque push.

### 3.5 Le 503, un signal sain

Il faut réhabiliter le 503. Le réflexe est de le lire comme un échec. Mais il y a deux 503, et les distinguer est un geste d'expert. Le 503 de surcharge : le serveur va bien, il est plein — il refuse vite, explicitement, et le client sait quoi faire : réessayer plus tard, ralentir. Signal sain : rapide, clair, actionnable. Le 503 de panne : quelque chose est cassé. Comment les distinguer ? Par corrélation : le premier apparaît avec la charge et disparaît avec elle, et /v1/healthz reste vert ; le second n'a aucun rapport avec la charge, et la santé tombe avec lui. Un 503 rapide protège tout le monde ; une acceptation sans limite ne protège personne. Le 503 n'est pas l'échec : c'est le fusible.

> **À retenir :** la backpressure, c'est dire non proprement — sémaphore, file bornée, timeout ; avant le batching, notre sémaphore refusait vite : 89 % de 503 à 16 requêtes concurrentes, 95 % à 32 ; le bug wait-ms 10 s → 60 s, reproduit avec 4×64 textes, a montré qu'un timeout trop court fabrique des 503 sur un serveur sain ; le rate limiting nginx (10 r/s + burst 30 nodelay, santé exemptée, timeouts alignés) est prouvé : 60 requêtes instantanées → ~32 × 200 + 28 × 503 ; le 503 de surcharge est un signal sain, pas un échec.

**Mini-lexique :**
- backpressure : pression exercée en amont quand un étage est plein
- sémaphore : compteur de jetons qui borne les exécutions simultanées
- file bornée : file à capacité finie, qui refuse quand elle est pleine
- timeout : budget de temps maximal d'une requête
- burst : rafale de requêtes tolérée un court instant
- rate limiting : plafond de débit par client, appliqué par le proxy

---

## 4. Le CPU, notre goulot mesuré

**Objectifs :** lire le plafond ~9,4 textes/s comme un diagnostic ; retenir la leçon du piège des threads ; comprendre pourquoi le dynamic batching atteint le plafond ; voir pourquoi l'arène multi-sessions a été écartée par la mesure.

### 4.1 Le plafond mesuré

Le fait central de cette partie tient en une mesure : une requête avec un lot de 16 textes prend ~1,7 s, soit ~9,4 textes/s — et c'est le plafond. Sous charge soutenue, le débit sature exactement à ce niveau : 8,7, 8,9, 9,3 textes/s, jamais au-dessus. Le processeur travaille sans relâche : la définition d'un goulot CPU. Contexte, pour ne jamais l'oublier : poste Windows, CPU seule, bge-m3 int8, textes courts (~28 tokens). Change la machine, le modèle ou la longueur des textes, le chiffre bouge — mais le diagnostic tient : le temps se passe dans le calcul. La Partie VII l'a établi : l'essentiel des ~134 ms d'une requête solo est dans session.run.

Ce plafond n'est pas un défaut à corriger, c'est une donnée à lire : où est le mur (le CPU), combien il vaut (~9,4 textes/s par instance), et comment le contourner (multiplier les instances, chapitres 6 à 8). Qui ne connaît pas son plafond dimensionne à l'aveugle ; qui le connaît a fait la moitié du travail.

### 4.2 Le piège des threads, leçon performance

La Partie VII a raconté le piège en détail ; ici, la leçon de performance. Quarkus traite les requêtes sur un pool d'une vingtaine de threads workers. Avant le sémaphore, chaque worker pouvait lancer sa propre inférence, et chaque inférence, réglée sur tous les cœurs, mobilisait l'ensemble du processeur. Résultat : 20 workers × tous les threads ORT = vingt matmuls avides qui se disputent les mêmes cœurs — le processeur bascule au lieu de calculer. C'est la sursouscription, invisible dans les logs : elle se voit dans un débit qui s'effondre sous charge.

Le remède tient en une ligne : un sémaphore à un seul jeton, slots=1. Une seule inférence à la fois, tous les cœurs pour elle. La leçon générale : sur CPU-bound, la parallélisation ne crée pas de cœurs, elle les divise. Quand la ressource rare est le processeur, la seule parallélisation qui marche est celle qui épouse la ressource — un passage à la fois, tous les cœurs dessus. Tout thread supplémentaire est un voleur de cœurs.

### 4.3 Le dynamic batching : mutualiser les requêtes

Le sémaphore a calmé la machine, mais il refusait le monde (chapitre 3). Le dynamic batching a changé la nature du jeu : un worker unique, une file, une fenêtre de regroupement de 2 ms. Le worker attend 2 ms, rassemble les requêtes arrivées pendant ce temps, et les transforme en un seul lot — un seul passage réseau, un seul session.run pour N textes, jusqu'à max-batch 64. Mesuré : 0 rejet, débit à ~9,3 textes/s à 64 requêtes concurrentes — le plafond CPU — et latence individuelle qui grandit avec la file (chapitre 2).

L'analogie du bus : avant, chaque requête prenait son taxi, payait ses coûts fixes ; maintenant, un bus emmène jusqu'à 64 passagers en un voyage. Le prix est honnête : le bus attend 2 ms le dernier passager, et les passagers attendent leur bus. La leçon : quand le goulot est le CPU, l'unité d'optimisation n'est pas la requête, c'est le passage. Le batching n'accélère pas les mathématiques — chaque token paie son matmul — mais il supprime le gaspillage autour, celui qui séparait ~6,8 textes/s en solo de ~9,4 en lot.

### 4.4 L'arène multi-sessions, écartée PAR LA MESURE

Une piste séduisante traînait sur la table : l'arène multi-sessions d'ONNX Runtime — plusieurs sessions partageant une arène mémoire, pour exécuter plusieurs inférences en parallèle. La théorie était propre ; la mesure a été plus propre encore : aucun levier. Sur notre machine, une seule session sature déjà le processeur ; en ajouter n'ajoute que de la mémoire — chaque session porte son arène — pas du débit. La théorie proposait, la mesure a disposé : une session unique, un sémaphore, un worker, des lots.

C'est le chapitre 1 au pied de la lettre : l'arène optimisait une portion qui n'était pas dominante — pire, déjà saturée. La mesure a économisé des semaines de travail sur une fausse piste. Avant de croire qu'un levier existe, on le mesure.

### 4.5 La leçon générale du CPU-bound

Trois règles pour tout serveur limité par le processeur. Un : paralléliser au-delà des cœurs dégrade — les threads ne créent pas de silicium. Deux : le débit plafonne, seule la latence se négocie — l'arbitrage attendre/refuser des chapitres 2 et 3. Trois : pour dépasser le plafond, il faut changer de machine ou de matériel — une machine plus puissante (à vérifier sur pièce), un execution provider GPU (Partie VII), ou, plus simple, plus de machines (chapitre 6). Le CPU ne se duplique pas par configuration.

> **À retenir :** le plafond mesuré est ~9,4 textes/s en batch explicite — le CPU, rien d'autre ; 20 workers × tous les threads ORT = sursouscription → sémaphore slots=1 ; la fenêtre de 2 ms mutualise les requêtes en un passage réseau : 0 rejet et débit ≈ plafond, latence qui grandit avec la file ; l'arène multi-sessions a été écartée par la mesure : pas de levier sur machine unique ; sur CPU-bound, la parallélisation ne crée pas de cœurs — elle les divise.

**Mini-lexique :**
- goulot : la ressource qui limite tout le reste — ici, le CPU
- CPU-bound : limité par le processeur, pas par la mémoire, le disque ou le réseau
- sursouscription : plus de threads avides que de cœurs disponibles
- fenêtre de regroupement : le court délai pendant lequel le worker collecte les requêtes
- passage : une exécution complète du graphe sur un lot

---

## 5. Les caches, à chaque étage

**Objectifs :** lire la pyramide mémoire et ses ordres de grandeur ; comprendre le cache du modèle, notre vrai cache ; tracer la frontière entre ce qu'un serveur d'embeddings peut cacher et ce qu'il ne doit jamais cacher ; connaître les deux problèmes durs de tout cache.

### 5.1 La pyramide mémoire

L'informatique est une pyramide de mémoires, du plus rapide au plus lent, et chaque étage est un cache de l'étage du dessous. Les ordres de grandeur usuels du domaine — des constantes à lire comme des rapports, pas comme des mesures de notre machine :

| Étage | Ordre de grandeur usuel |
|---|---|
| Registres du CPU | ~1 ns |
| Cache L1 | ~1 ns |
| Cache L2 | quelques ns |
| RAM | ~100 ns |
| SSD | ~100 µs |
| Réseau (aller-retour, datacenter) | ~0,5 ms |
| Disque mécanique | ~10 ms |

Entre la RAM et le SSD, un facteur mille. Pourquoi cette pyramide ? Parce que la vitesse coûte cher : la mémoire rapide est minuscule, la mémoire vaste est lente. Elle ne fonctionne que grâce à un pari — la localité : on relit bientôt ce qu'on vient de lire. L'analogie du bureau : les papiers sur lesquels tu travailles (registres), la corbeille (cache L1), le tiroir (L2), la bibliothèque (RAM), la cave (SSD), les archives municipales (réseau). À chaque étage : garder près de soi ce qui va resservir.

### 5.2 Le cache du modèle : notre vrai cache

Jing-Embed a exactement un cache, et il est précieux : ~/.jing-embed/models (ou le dossier jingembed.model.dir). Le modèle — ~570 Mo en int8 — y est téléchargé une fois, vérifié (empreinte SHA-256, Partie XI), et réutilisé à chaque démarrage, indéfiniment. Sans lui, chaque démarrage re-téléchargerait un demi-gigaoctet : des minutes de latence avant la première requête, et une dépendance au réseau que nous refusons. Note sa nature : ce cache ne sert jamais les requêtes, il sert les démarrages. Un cache de déploiement, pas un cache de service — la distinction compte pour la suite.

### 5.3 Ce qu'on pourrait cacher, ce qu'on ne doit jamais cacher

Que pourrait-on cacher dans un serveur d'embeddings ? Trois candidats : le modèle (fait), le tokenizer chargé en mémoire (fait aussi), et — la tentation — les vecteurs des textes déjà calculés. Et qu'est-ce qu'on ne doit jamais cacher ? Les textes des utilisateurs. Pourquoi c'est une ligne rouge : un cache de textes, même hachés, est un stockage de textes — or notre règle de confidentialité est absolue (jamais de télémétrie, textes jamais logués, Cache-Control: no-store — Partie XI). Un texte mis en cache est un texte lisible par celui qui fouille le cache ; pour un serveur dont la promesse est « aucune donnée ne quitte la machine », le pire contre-sens serait d'en stocker une copie au nom de la vitesse. La performance ne s'achète jamais avec les données des utilisateurs.

### 5.4 Le cache d'embeddings : prudence

Reste la tentation la plus sérieuse : un cache d'embeddings. Si les mêmes textes reviennent souvent — une FAQ, un catalogue — recalculer leur vecteur est du gaspillage. La prudence s'impose, pour trois raisons. La confidentialité : la clé serait le texte lui-même (ou son empreinte — et les empreintes de textes courts se cassent par dictionnaire) — on retombe sur la ligne rouge, à moins de ne cacher que des textes explicitement publics. L'invalidation : change de modèle, et tous les vecteurs cachés deviennent obsolètes d'un coup. Le gain non mesuré : chez nous, ce cache n'existe pas, et son bénéfice réel est « à vérifier ». Si un jour on s'y lance, la recette prudente est connue : une clé qui inclut la version du modèle, et un TTL.

Le dicton du métier, pour finir : les deux problèmes difficiles en informatique sont l'invalidation d'un cache et le dénommage des choses — quand effacer, et comment retrouver. Toute l'ingénierie du cache tient dans ces deux questions.

### 5.5 Le TTL

Le TTL — time to live, durée de vie — est la réponse paresseuse mais robuste à l'invalidation : chaque entrée naît avec une date de péremption, et expire toute seule. On n'a plus à savoir quand une donnée change ; on sait qu'au bout de tant de temps, on préfère recalculer. L'analogie du passeport : personne ne vérifie ta nationalité en continu — le document porte une date de validité, le contrôleur la lit. Le prix est connu : entre le changement réel et l'expiration, le cache sert des valeurs périmées un petit moment. Pour des embeddings, ce prix est faible — un vecteur de l'ancien modèle, c'est un peu moins de qualité pendant quelques minutes — mais il n'est pas nul : un arbitrage conscient, pas un réglage par défaut.

> **À retenir :** la pyramide mémoire va de ~1 ns (registres) à ~100 µs (SSD) et ~0,5 ms (réseau datacenter) — ordres de grandeur usuels, des rapports à lire comme tels ; notre vrai cache est celui du modèle : ~/.jing-embed/models, téléchargé une fois, réutilisé à chaque démarrage ; ne jamais cacher les textes des utilisateurs — confidentialité avant performance ; les deux problèmes durs d'un cache : l'invalidation et le dénommage ; un cache d'embeddings reste « à vérifier » chez nous — avec TTL et clé incluant la version du modèle, si l'on s'y lance un jour.

**Mini-lexique :**
- pyramide mémoire : la hiérarchie des stockages, du plus rapide au plus lent
- localité : la tendance à relire bientôt ce qu'on vient de lire
- cache : copie proche et rapide d'une donnée, à durée de vie limitée
- invalidation : la décision de supprimer une entrée devenue fausse
- dénommage : le choix de la clé qui identifie une entrée
- TTL : la durée de vie d'une entrée, après laquelle elle expire

---

## 6. Multi-instances : quand la machine unique ne suffit plus

**Objectifs :** choisir entre une machine plus grosse et plus de machines ; comprendre la réplication de Jing-Embed derrière un équilibreur ; relier sessions MCP et API REST stateless (Partie VIII) ; découvrir l'arrêt propre, le blue-green et la règle d'or du sans-état.

### 6.1 Vertical ou horizontal

Quand la machine unique plafonne, deux chemins. Le scaling vertical : une machine plus grosse — plus de cœurs, plus de RAM. Simple à opérer, mais coûteux, borné (il existe une plus grosse machine, et c'est la fin de la route), et fragile (la machine tombe, tout tombe). Le scaling horizontal : multiplier des machines ordinaires derrière un équilibreur. Moins simple à opérer, mais sans plafond théorique, et la panne d'une machine est absorbée par les autres. L'analogie : un gros camion contre une flotte de camionnettes — le camion a la plus grosse charge utile, la flotte n'a jamais de panne totale et grandit par ajout.

Pour nous, la réponse vient du chapitre 4 : notre mur est le CPU, et un mur CPU se contourne en ajoutant des machines plutôt qu'en espérant qu'une machine plus chère déplace le plafond. Une machine plus puissante déplacerait probablement le plafond mesuré — mais c'est « à vérifier » sur pièce. Ce qui est certain, mesuré : ~9,3 textes/s par instance. Le horizontal part de ce fait : N machines = N × ~9,3 textes/s. Attention, la nuance est mesurée : le 2026-12-07, deux instances sur la MÊME machine n'ont pas donné 2× — environ 1,0×, parce que le processeur sature dès la première instance (8 cœurs, quatre physiques). Le duo même machine sert l'isolation et la haute disponibilité, pas le débit ; la multiplication, elle, se joue sur des machines distinctes.

### 6.2 Répliquer Jing-Embed derrière un équilibreur

La réplication est étonnamment simple, et c'est un choix d'architecture, pas un hasard. Notre API REST est stateless : chaque POST /v1/embeddings se suffit à lui-même, le seul état est le modèle — identique partout. Répliquer, c'est donc : N instances identiques, un équilibreur devant (docs/deploy/nginx.conf, qui porte déjà le rate limiting du chapitre 3, est le point de départ naturel), et c'est tout. La flotte tient N fois ~9,3 textes/s sur N MACHINES DISTINCTES — linéarité à confirmer par la mesure multi-machines (chapitre 8) ; sur une même machine, elle est déjà réfutée (duo ≈ 1,0×, mesuré 2026-12-07).

Deux détails d'exploitation. La santé : GET /v1/healthz répond « ok » sans calculer — le health check idéal pour l'équilibreur, qui retire toute instance qui ne répond plus (et notre rate limiting exempte précisément ces endpoints). L'exposition : le serveur refuse de sortir de 127.0.0.1 sans jingembed.allow-remote=true — la porte est prévue pour être derrière un reverse proxy authentifié, exactement l'architecture de ce chapitre.

### 6.3 Sessions MCP ou API REST stateless

La Partie VIII, chapitre 6, a posé la distinction, décisive ici. L'API REST est sans mémoire : n'importe quelle instance peut servir n'importe quelle requête. Le serveur MCP, lui, porte des sessions (l'en-tête Mcp-Session-Id) : une session attache un client à une instance — l'équilibreur doit alors renvoyer chaque client vers la même machine (session collante), sinon le handshake se rejoue à chaque bascule. C'est la différence entre un ticket exécutable par n'importe quel cuisinier et un serveur qui mémorise ta commande dans sa tête. Le mode stateless de MCP — révision la plus récente, détails à vérifier — rendrait MCP aussi réplicable que REST ; en attendant, nos deux outils sont déjà des fonctions pures : le jour où le stateless arrivera, le métier n'aura rien à changer. La règle : plus un serveur oublie, plus il est facile à multiplier.

### 6.4 L'arrêt propre et le blue-green

Multiplier les instances, c'est aussi les mettre à jour sans coupure. L'arrêt propre — graceful shutdown : quand une instance doit s'éteindre, l'équilibreur la retire d'abord du trafic (le drain), elle finit les requêtes en cours, ferme proprement sa session ONNX, puis s'éteint — aucune requête en vol n'est perdue. Chez nous, la fermeture de la session passe par le cycle de vie Quarkus — vérifie le détail dans le code. Le blue-green : deux flottes complètes — la bleue sert, la verte est déployée à côté, vérifiée, puis l'équilibreur bascule d'un coup ; un problème, et l'on re-bascule. L'analogie : changer les pneus d'une voiture en marche — elle ne s'arrête jamais.

### 6.5 La règle d'or du sans-état

La règle qui gouverne tout le reste : répliquer un service sans état est simple, répliquer un état est le métier. Tant qu'une instance ne garde rien — pas de session, pas de fichier, pas de base — la multiplier est un problème d'équilibrage, presque une formalité. Dès qu'elle garde quelque chose, la multiplication devient un problème de cohérence : qui détient quoi, que se passe-t-il quand une détentrice tombe, comment les copies se réconcilient. C'est le cœur du livre de Kleppmann (chapitre 10). Jing-Embed tient sa simplicité de son amnésie : la décision d'architecture la plus rentable du projet.

> **À retenir :** notre mur est le CPU → scaling horizontal ; N machines = N × ~9,3 textes/s (linéarité MÊME machine RÉFUTÉE par la mesure 2026-12-07 : duo ≈ 1,0×, le CPU sature dès une instance — le duo sert l'isolation/HA), linéarité multi-machines à confirmer par la mesure D2 ; /v1/healthz est notre health check — pas de calcul, et exempté du rate limiting ; l'API REST est stateless, MCP porte des sessions (Partie VIII) — le stateless MCP reste à vérifier ; l'arrêt propre (drain + fermeture de la session ONNX) et le blue-green rendent les mises à jour sans coupure ; répliquer un service sans état est simple, répliquer un état est le métier.

**Mini-lexique :**
- scaling vertical / horizontal : une machine plus grosse / plus de machines
- équilibreur de charge : intermédiaire qui répartit le trafic entre instances
- health check : sonde périodique qui décide si une instance reste en rotation
- session collante : renvoi systématique d'un client vers la même instance
- drain : retrait d'une instance du trafic avant son arrêt
- blue-green : deux flottes, une bascule, retour arrière immédiat

---

## 7. Kubernetes, l'usine à instances

**Objectifs :** maîtriser le vocabulaire — pods, Deployments, Services, HPA ; lier requests/limits à nos flags JVM mesurés ; brancher les probes sur /v1/healthz ; dire honnêtement ce que Kubernetes fait — et ne fait pas.

### 7.1 Le vocabulaire en une image

Kubernetes est l'usine à instances. Quatre mots, une image : l'usine, ses postes, son standard téléphonique, son chef d'équipe. Le pod est le poste — la plus petite unité déployable : chez nous, un conteneur Jing-Embed. Le Deployment est la consigne permanente : « garde trois réplicas ; si un pod meurt, remplace-le ». Le Service est le standard : une adresse stable devant les pods — l'équilibreur du chapitre 6, industrialisé. Le HPA — Horizontal Pod Autoscaler — est le chef d'équipe : « si la charge CPU dépasse le seuil fixé, ajoute des pods ; si elle retombe, retire-les ». À eux quatre, ils font ce qu'une équipe d'exploitation faisait à la main, nuit et jour.

### 7.2 Requests et limits : la facture mémoire prévisible

Kubernetes planifie les pods selon ce que chacun déclare : requests — mémoire et CPU réservés, garantis — et limits — le plafond, au-delà duquel le pod se fait tuer. C'est ici que nos flags JVM mesurés prennent tout leur sens : -Xmx1g, -XX:MaxDirectMemorySize=512m et -XX:MaxMetaspaceSize=256m bornent le monde Java — le heap ne dépassera jamais 1 Go, et n'en utilise que ~200 Mo. Mais la Partie VII l'a établi : la vraie facture, c'est le RSS — ~1,1 Go à froid, ~1,3 Go sous charge — dominé par la mémoire native d'ONNX Runtime, que les flags ne bornent pas. Leçon pour Kubernetes : déclare la limite sur le RSS mesuré (~1,3 Go, plus une marge), jamais sur le heap. Un pod calibré sur le heap se ferait tuer pour « dépassement » alors que son Java est sage. Et sans flags, la JVM réserve d'office 25 % de la RAM — 3,8 Go de réservés sur notre poste de 16 Go : un pod k8s sans flags paierait la même facture de gaspillage. Nos flags rendent le monde Java prévisible ; la mémoire native se provisionne honnêtement, sur mesure.

### 7.3 Les probes sur /v1/healthz

Comment l'usine sait-elle qu'un poste est en état ? Par deux sondes, les probes, branchées sur GET /v1/healthz — pas de calcul, réponse immédiate, exemptée du rate limiting : l'endpoint a été conçu pour ça. La readiness probe : « ce pod est-il prêt à recevoir du trafic ? » — non, et le Service le retire de la rotation sans le tuer. La liveness probe : « ce pod est-il vivant ? » — non, et Kubernetes le redémarre, tandis que le Deployment en prépare un autre. La philosophie du chapitre 6 poussée au bout : Kubernetes ne répare pas, il remplace — le chef d'usine n'ouvre pas le capot, il appelle l'intérimaire.

### 7.4 Pourquoi Kubernetes pour des millions d'utilisateurs

Trois raisons, et elles répondent à la même question : comment encaisser des millions d'utilisateurs sans humain de garde à chaque pic. Le dimensionnement dynamique : le HPA suit la charge réelle — le pic du matin s'absorbe en pods, le creux de la nuit les rend ; et puisque notre goulot mesuré est le CPU, un HPA branché sur la charge CPU ajuste précisément la ressource qui limite. L'auto-guérison : un pod mort est remplacé, une machine tombée voit ses pods relancés ailleurs. Les mises à jour roulantes : la nouvelle version se déploie pod par pod — le blue-green du chapitre 6 industrialisé. Pour absorber les pics sans intervention humaine, c'est la différence entre un artisanat et une usine.

### 7.5 L'honnêteté : Kubernetes n'accélère rien

Le moment d'honnêteté, non négociable : Kubernetes n'accélère rien. Chaque pod plafonne à son ~9,3 textes/s — le CPU du chapitre 4 ne sait même pas que Kubernetes existe. Kubernetes répartit, remplace, redémarre, ajuste — il orchestre, il ne calcule pas. Sa vraie valeur est opérationnelle, pas magique : moins d'humains réveillés à 3 h du matin, des pannes absorbées sans coupure, des mises à jour sans fenêtre de maintenance. Et il a un prix : un réseau plus complexe, des fichiers de configuration à maîtriser, une couche de plus à surveiller. La règle : Kubernetes répond à « comment opérer une flotte », pas à « comment aller plus vite ». Pour une seule instance, notre serveur tel quel suffit. Déploie k8s pour la flotte du chapitre 8, pas pour la machine unique du chapitre 1.

> **À retenir :** pod = unité, Deployment = réplicas + remplacement, Service = adresse stable, HPA = effectif ajusté à la charge ; requests/limits se calent sur le RSS mesuré (~1,3 Go + marge), pas sur le heap (~200 Mo) — les flags bornent le Java, pas le natif ; readiness et liveness se branchent sur /v1/healthz, exemptée du rate limiting ; k8s n'accélère rien — il orchestre ; sa vraie valeur est opérationnelle : auto-guérison, pics absorbés, mises à jour roulantes.

**Mini-lexique :**
- pod : la plus petite unité déployable — ici, un Jing-Embed
- Deployment : la consigne de réplication et de remplacement automatiques
- Service : l'adresse stable qui répartit le trafic entre les pods
- HPA : l'autoscaler qui ajuste le nombre de pods à la charge
- requests / limits : ressources réservées et plafonnées, déclarées par pod
- readiness / liveness : les sondes « prêt à servir ? » et « vivant ? »

---

## 8. Dimensionner pour des millions d'utilisateurs

**Objectifs :** apprendre la méthode honnête — mesures d'abord, hypothèses écrites, calcul, marge ; dérouler un exemple complet et transparent ; éviter les trois pièges ; appliquer la règle du projet : jamais de « ça tient des millions » sans mesure.

### 8.1 La méthode honnête, en cinq pas

Le dimensionnement n'est pas de la voyance, c'est de l'arithmétique sur des faits — à condition de respecter l'ordre. Un : partir des mesures — deux chiffres par instance, sur notre poste (Ryzen 5 7520U, 4 cœurs physiques, 16 Go de RAM, bge-m3 int8, textes courts ~28 tokens) : le plafond, 9,3 textes/s en boucle fermée (mesuré 2026-12-07), et la capacité au SLO, C_SLO(p99 ≤ 1 s) = 2 req/s (mesuré 2026-12-08, courbe open-loop, trois passes). Deux : poser les hypothèses à voix haute — utilisateurs, requêtes par personne, pic — et les écrire, pour qu'on puisse les contester. Trois : calculer le nombre d'instances. Quatre : ajouter la marge — l'ingrédient le plus important, celui qui achète le droit de se tromper. Cinq : écrire ce qui n'a pas été mesuré, en toutes lettres.

### 8.2 L'exemple complet et transparent

Objectif : un million d'utilisateurs. Hypothèses — les miennes pour l'exercice, remplace-les par les tiennes : chaque utilisateur fait en moyenne 5 requêtes d'embedding par jour ; le pic vaut 3 fois la moyenne ; chaque requête porte un texte. Et une précision nouvelle, mesurée : une instance n'a pas UNE capacité, elle en a DEUX. Le plafond — 9,3 textes/s en boucle fermée, file pleine, mesuré le 2026-12-07 — répond à la question « combien d'instances pour que tout passe ». La capacité au SLO — C_SLO(p99 ≤ 1 s) = 2 req/s, mesurée le 2026-12-08 (courbe open-loop, trois passes, pire passe) — répond à « combien pour que 99 % des requêtes répondent en moins d'une seconde ». Ne jamais les confondre : c'est le piège n°1 du chapitre 8.

| Étape | Calcul | Au plafond (9,3 textes/s) | Au SLO (2 req/s, p99 ≤ 1 s) |
|---|---|---|---|
| Volume quotidien | 1 000 000 × 5 | 5 000 000 requêtes/jour | 5 000 000 requêtes/jour |
| Débit moyen | 5 000 000 ÷ 86 400 | ~58 textes/s | ~58 textes/s |
| Débit au pic | 3 × 58 | ~174 textes/s | ~174 textes/s |
| Instances au pic | 174 ÷ capacité | 174 ÷ 9,3 ≈ 19 instances | 174 ÷ 2 ≈ 87 instances |
| Avec 50 % de marge | × 1,5 | ~29, arrondi à 30 | ~130 instances |
| RAM de la flotte (int8) | instances × ~1,2-1,3 Go | ~39 Go | ~156-169 Go |

Déroulons au SLO, la lecture honnête pour un service interactif : un million d'utilisateurs à cinq requêtes par jour, c'est cinq millions de requêtes ; réparties sur les 86 400 secondes d'une journée, ~58 textes/s en moyenne ; au pic, trois fois plus — ~174 textes/s ; à 2 req/s par instance au SLO (p99 ≤ 1 s), ~87 instances ; avec 50 % de marge pour pannes et mises à jour, ~130. Soit 4,3 fois les 30 du calcul au plafond : la différence, c'est la latence que le plafond abandonnait en silence — 9,3 textes/s en boucle fermée, c'est une file pleine et un p99 de 7 à 12 secondes. La facture mémoire s'en déduit : ~130 instances × ~1,2-1,3 Go de RSS sous charge, de l'ordre de 156 à 169 Go de RAM pour la flotte au SLO (39 Go au plafond) — un ordre de grandeur tiré de nos mesures, pas un chiffre précis.

Deux lectures restent honnêtes, et c'est une décision produit, pas technique : (a) le SLO interactif tient TOUJOURS, pic compris → ~130 instances ; (b) le SLO ne tient qu'à la moyenne (~58 textes/s → 58 ÷ 2 ≈ 29, marge 50 % → ~44 instances), et le pic est absorbé par la file à latence dégradée → alors le « 30 » du plafond reste l'ordre de grandeur, à condition de l'ÉCRIRE ainsi : SLO dégradé au pic. Publier le tableau des deux SLO est la seule façon de ne rien laisser implicite.

Attention, chiffre portable : « 2 req/s » n'existe pas dans l'absolu — il vaut pour NOTRE poste (Ryzen 5 7520U, 4 cœurs physiques, 16 Go de RAM). Le chiffre qui voyage d'une machine à l'autre est le débit par cœur au SLO : ~0,33-0,38 req/s par cœur utilisé (~5,25-6 cœurs sur 8 saturés par instance sous charge). Une machine de production plus puissante déplace C_SLO — c'est exactement ce que la mesure multi-machines (feuille de route D2) doit établir.

Tout est contestable, et c'est le but : chaque hypothèse est écrite, chaque calcul vérifiable, chaque chiffre issu d'une mesure datée ou d'une multiplication. La marge de 50 % n'est pas du gaspillage : c'est ce qui sépare le dimensionnement du vœu pieux.

### 8.3 Les trois pièges

Premier piège : confondre pic et moyenne. Dimensionner sur ~58 textes/s de moyenne, c'est garantir la saturation à chaque pic — et la saturation, c'est la latence qui explose. On dimensionne sur le pic, toujours. Deuxième : oublier la queue de latence. Même au bon nombre d'instances, une flotte qui tourne près de sa capacité fait attendre — la courbe W ≈ S / (1 - ρ) est verticale près du plafond. La marge n'est pas un luxe, c'est de la latence achetée d'avance. Troisième : sous-estimer le coût de la coordination. N machines ne sont pas N fois une machine : équilibreur, réseau, supervision, mises à jour, distribution des modèles — tout cela a un coût, et la linéarité parfaite (N × ~9,3 textes/s au plafond, N × 2 req/s au SLO) ne vaut que pour des machines distinctes : sur une même machine, la mesure 2026-12-07 a réfuté le ×2 (duo ≈ 1,0×, CPU saturé dès une instance). C'est la mesure multi-machines qui reste à confirmer.

### 8.4 Ce que nous n'avons PAS encore mesuré

L'honnêteté totale : un premier test multi-instances a été réalisé le 2026-12-07 — sur la MÊME machine, et il a RÉFUTÉ la linéarité locale : 2 instances ≈ 1,0× du solo (le CPU sature dès une instance ; le duo sert l'isolation et la haute disponibilité, pas le débit). Ce qui n'a pas encore été mesuré : N machines distinctes — c'est la feuille de route D2, avec le coût de coordination. En revanche, la courbe latence/charge complète d'une instance a été mesurée le 2026-12-08 (open-loop 1-6 req/s, trois passes) : C_SLO(p99 ≤ 1 s) = 2 req/s — c'est elle qui fonde le §8.2. D'ici là, la règle du projet est sans appel : jamais de « ça tient des millions » sans mesure. Ce chapitre t'a appris la méthode — la mesure viendra la valider, la corriger, ou l'enterrer. Les deux issues sont des victoires : elles produisent toutes les deux la vérité.

> **À retenir :** la méthode : mesures d'abord — le plafond, 9,3 textes/s en boucle fermée (mesuré 2026-12-07), ET la capacité au SLO, 2 req/s à p99 ≤ 1 s (mesuré 2026-12-08) — puis hypothèses écrites, calcul, marge, et l'inventaire de ce qui n'est pas mesuré ; notre exemple, hypothèses comprises, aboutit à ~30 instances au plafond, ~130 au SLO — et il est à refaire avec tes hypothèses ; on dimensionne sur le pic, la marge achète la latence, et la coordination a un coût ; la linéarité multi-instances sur une MÊME machine est RÉFUTÉE (mesuré 2026-12-07 : duo ≈ 1,0×) — seule la mesure sur machines distinctes (feuille de route D2) peut la confirmer ; jamais de « ça tient des millions » sans mesure.

**Mini-lexique :**
- dimensionnement : calcul du nombre d'instances pour une charge donnée
- pic / moyenne : charge maximale à absorber / charge habituelle
- marge : surcapacité volontaire contre les imprévus
- coordination : le coût de faire collaborer plusieurs instances
- feuille de route : la liste ordonnée des travaux à venir du projet

---

## 9. Exercices progressifs

**Objectifs :** vérifier Amdahl et Little sur papier ; reproduire la saturation et tester le rate limiter sur le vrai serveur ; construire ta propre simulation de file d'attente et proposer un dimensionnement de flotte argumenté. Chaque exercice a son critère de réussite.

### 9.1 Niveau 1 — sur papier

1. Amdahl, à la main : avec p = 0,9, calcule S = 1 / ((1 - p) + p/N) pour N = 2, N = 8 et N = 16, puis la limite quand N tend vers l'infini. Critère de réussite : tu retrouves 1,8, 4,7, 6,4 et 10, et tu expliques en une phrase pourquoi aucun ajout de cœurs ne dépassera jamais 10.
2. Little, sur nos chiffres : vérifie que 9,3 × 6,8 ≈ 63, c'est-à-dire nos 64 requêtes concurrentes (débit × p50 ≈ file) ; fais le même produit pour 32 requêtes (8,9 × 3,5). Critère de réussite : deux produits calculés, et une phrase sur la prudence à garder — lots mutualisés, et p50 qui n'est pas exactement le temps moyen W.
3. La courbe d'utilisation : avec S = 100 ms, calcule W ≈ S / (1 - ρ) pour ρ = 0,5, ρ = 0,9 et ρ = 0,99. Critère de réussite : 200 ms, 1 s et 10 s — et tu expliques en une phrase pourquoi la marge du chapitre 8 achète de la latence.

### 9.2 Niveau 2 — sur le vrai projet

1. Reproduis la saturation : lance le serveur avec les flags mesurés — `java -Xms256m -Xmx1g -XX:MaxDirectMemorySize=512m -XX:MaxMetaspaceSize=256m -XX:+ExitOnOutOfMemoryError -Djava.awt.headless=true -jar target\quarkus-app\quarkus-run.jar` — puis, dans une autre fenêtre, `node scripts/bench.js`. Lis la sortie aux trois niveaux de concurrence. Critère de réussite : tu retrouves le plateau de débit (~9,3-9,4 textes/s), le p50 qui grimpe (1,9 s → 3,5 s → 6,8 s) et 0 rejet.
2. Observe la file et la mémoire : pendant que bench.js tourne à 64 requêtes concurrentes, mesure le RSS — `(Get-Process java).WorkingSet64 / 1GB` — à froid puis sous charge. Critère de réussite : de l'ordre de ~1,1 Go à froid, qui monte vers ~1,3 Go sous charge, et tu sais dire pourquoi (mémoire native, tampons du lot — Partie VII).
3. Teste la limite du rate limiter : configure un proxy de test local selon la politique de docs/deploy/nginx.conf — limit_req 10 r/s + burst 30 nodelay, santé exemptée, timeouts alignés — puis envoie 60 requêtes d'un coup (un petit script suffit). Le vrai nginx, lui, est validé par le job CI nginx-e2e à chaque push. Critère de réussite : tu observes ~32 réponses 200 et 28 réponses 503, et GET /v1/healthz répond toujours.

### 9.3 Niveau 3 — simuler une file et dimensionner une flotte

Écris ta propre simulation de file d'attente — Python et bibliothèque standard, une soixantaine de lignes commentées suffisent — avec un worker unique, des arrivées aléatoires, des temps de service aléatoires et la latence mesurée pour chaque texte. Fais varier la charge de 0,5 à 0,99 et observe la forme de la courbe latence/charge : tu dois retrouver l'explosion du chapitre 2, pas une montée en ligne droite.

```python
# sim_queue.py — la file d'attente du chapitre 2, en bibliothèque standard.
# Un worker unique sert des textes en un temps aléatoire ; des requêtes arrivent
# de façon aléatoire ; on mesure la latence de chacune (attente + service).
import random
import heapq
from collections import deque
# Paramètres : tout est relatif à un temps de service moyen de 1.
MU = 1.0                 # le worker sert en moyenne 1 texte par unité de temps
NB_REQUETES = 200_000    # nombre de textes servis par simulation
def simuler(charge):
    """Simulation événementielle d'une file à un seul worker (file M/M/1)."""
    random.seed(1234)                      # même tirage à chaque appel : reproductible
    lam = charge * MU                      # débit d'arrivées = charge x capacité
    tas = []                               # les événements futurs, triés par date
    t = 0.0                                # l'horloge de la simulation
    heapq.heappush(tas, (t + random.expovariate(lam), "arrivee"))
    file = deque()                         # les instants d'arrivée en attente
    latences = []                          # la latence mesurée de chaque texte
    for _ in range(NB_REQUETES):
        while True:
            t, genre = heapq.heappop(tas)  # l'événement le plus proche
            if genre == "arrivee":
                # Une requête entre en file ; on programme l'arrivée suivante.
                # Si la file était vide, on programme aussi le premier départ.
                file.append(t)
                heapq.heappush(tas, (t + random.expovariate(lam), "arrivee"))
                if len(file) == 1:
                    heapq.heappush(tas, (t + random.expovariate(MU), "depart"))
            else:
                # Le worker finit un texte : latence = départ - arrivée.
                # S'il reste du monde, on programme le départ suivant.
                arrivee = file.popleft()
                latences.append(t - arrivee)
                if file:
                    heapq.heappush(tas, (t + random.expovariate(MU), "depart"))
                break                        # un texte servi : au suivant
    return sorted(latences)
def percentile(lat, q):
    """Le q-ième centile : 0.5 donne le p50, 0.99 donne le p99."""
    if not lat:
        return 0.0
    return lat[min(len(lat) - 1, int(len(lat) * q))]
def moyenne_theorique(charge):
    """La théorie des files d'attente : W = S / (1 - charge), avec S = 1/MU."""
    return (1.0 / MU) / (1.0 - charge)
print("charge | p50 sim | p99 sim | moyenne sim | moyenne théorique")
print("-------|---------|---------|-------------|------------------")
for charge in [0.5, 0.8, 0.9, 0.95, 0.99]:
    lat = simuler(charge)
    p50 = percentile(lat, 0.5)
    p99 = percentile(lat, 0.99)
    moy = sum(lat) / len(lat)
    theo = moyenne_theorique(charge)
    print(f"  {charge:.2f} | {p50:7.3f} | {p99:7.3f} | {moy:11.3f} | {theo:16.3f}")
# Lis la dernière colonne : à charge 0,99, la latence moyenne vaut 100 fois le
# temps de service — la courbe verticale du chapitre 2. Compare avec nos
# mesures : à 64 requêtes concurrentes, p50 ~6,8 s pour un service solo de
# ~134 ms. Extension (la backpressure du chapitre 3) : ajoute une file BORNÉE
# — capacité maximale, refus quand elle est pleine — et un timeout par requête ;
# compte les rejets et observe comment ils remplacent la latence quand la
# charge monte : c'est l'arbitrage équité/latence des chapitres 2 et 3.
```

Puis le second volet : propose un dimensionnement de flotte argumenté. Choisis tes hypothèses — utilisateurs, requêtes par jour, facteur de pic — calcule les instances comme au chapitre 8 (débit au pic ÷ la capacité par instance — au plafond OU au SLO, précise lequel — puis la marge), et écris trois phrases sur ce qui reste à mesurer. Critères de réussite : le script tourne sans bibliothèque tierce ; la table latence/charge montre une latence qui explose quand la charge approche 1 ; ton dimensionnement contient les hypothèses écrites, le SLO choisi (plafond ou p99 ≤ 1 s), le calcul, la marge, et la liste de ce qui n'est pas mesuré.

> **À retenir :** le niveau 1 vérifie les trois lois sur papier, avec des résultats attendus exacts ; le niveau 2 reproduit la saturation, la mémoire et le rate limiter sur le vrai serveur ; le niveau 3 te fait construire une simulation de file et un dimensionnement de flotte argumenté ; un exercice sans critère de réussite n'est pas un exercice, c'est une promenade.

**Mini-lexique :**
- saturation : charge au plafond, file qui ne se vide plus
- charge : rapport entre le débit demandé et la capacité du worker
- simulation : modèle informatique qui rejoue un système dans le temps
- reproductible : qui donne les mêmes résultats à chaque exécution (graine fixée)

---

## 10. Pistes bibliographiques

**Objectifs :** repartir avec neuf références réelles et vérifiables, sans URL, chacune avec son apport.

1. Validity of the Single Processor Approach to Achieving Large Scale Computing Capabilities, Gene Amdahl, 1967, AFIPS. Apport : la loi du chapitre 1 — le plafond que la portion séquentielle impose à toute parallélisation.
2. A Proof for the Queuing Formula: L = λW, John Little, 1961, Operations Research. Apport : la démonstration de la loi du chapitre 2 — la plus belle égalité du métier.
3. The Tail at Scale, Jeffrey Dean et Luiz André Barroso, 2013, Communications of the ACM. Apport : pourquoi, à l'échelle d'une flotte, ce sont les latences extrêmes — la queue, pas la moyenne — qui gouvernent l'expérience des utilisateurs.
4. Designing Data-Intensive Applications, Martin Kleppmann, O'Reilly, 2017. Apport : réplication, partage et cohérence — la différence entre répliquer du calcul et répliquer de l'état, l'esprit du chapitre 6.
5. Site Reliability Engineering, Betsy Beyer, Chris Jones, Jennifer Petoff et Niall Richard Murphy (dir.), O'Reilly, 2016. Apport : SLO, marges et astreinte — la culture opérationnelle qui se cache derrière le dimensionnement du chapitre 8.
6. Systems Performance: Enterprise and the Cloud, Brendan Gregg, 2e édition, 2020, Addison-Wesley. Apport : la méthode d'observation des systèmes — mesurer avant d'optimiser, exactement la discipline du chapitre 1.
7. How NOT to Measure Latency, Gil Tene, conférence, 2015. Apport : les pièges de la mesure des latences et l'art de l'histogramme (HdrHistogram) — pourquoi l'on surveille le p50 et sa queue plutôt qu'une moyenne naïve.
8. Kubernetes: Up and Running, Brendan Burns, Joe Beda et Kelsey Hightower, 3e édition, 2022, O'Reilly. Apport : pods, Deployments, Services et HPA — le mode d'emploi du chapitre 7.
9. BPF Performance Tools, Brendan Gregg, 2019, Addison-Wesley. Apport : l'observation en profondeur d'un système vivant, pour vérifier sur pièce tout ce que ce volume raisonne.

Toute référence hors de cette liste est à vérifier avant d'être citée — la règle d'or de la bibliographie de ce guide.

> **À retenir :** Amdahl et Little donnent les lois, Dean & Barroso la perspective flotte, Gil Tene la discipline de mesure ; Kleppmann couvre l'état et la réplication, le livre SRE la culture opérationnelle, Gregg la méthode d'observation ; Burns, Beda et Hightower couvrent Kubernetes ; hors liste blanche, tout se marque « à vérifier ».

**Mini-lexique :**
- p99 : la latence sous laquelle passent 99 % des requêtes
- SLO : l'objectif de niveau de service — la promesse chiffrée faite aux utilisateurs
- histogramme : la répartition des latences en intervalles, qui révèle la queue

---
