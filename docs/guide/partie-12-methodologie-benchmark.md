# Partie XII — La méthodologie de benchmark

Voici l'avant-dernière partie du volume 2 — la Partie XIII le refermera sur le fonctionnel — et ce n'est pas un hasard : elle donne la méthode qui a gouverné toutes les décisions du projet. Tu vas passer de « je lance une requête et je regarde le temps affiché » à « je conçois un protocole reproductible, je lis des percentiles, je détecte les pièges de mesure et je décide sur des mesures solides ». Le fil rouge de toute la partie : le tableau de performance du README, mesuré le 30 novembre 2026. Garde-le sous les yeux, on va le démonter, le reconstruire et t'apprendre à en produire d'autres.

---

## 1. Pourquoi mesurer est un métier

**Objectifs :** comprendre la règle fondatrice du projet — rien ne s'affirme sans mesure ni démonstration — ; savoir ce qu'un bon benchmark dit, ce qu'il ne dit pas, et pourquoi le tableau du README sera le fil rouge de toute la partie.

Quand tu as posé tes exigences pour ce projet — des performances de niveau mondial, une sécurité sérieuse, un design soigné — tu as ajouté une phrase qui est devenue notre constitution : rien ne s'affirme sans mesure ni démonstration. Ce n'est pas une phrase de prudence, c'est une règle de travail. Elle signifie qu'aucune affirmation sur Jing-Embed ne vaut si l'on ne peut pas dire comment elle a été vérifiée : quelle machine, quel modèle, quelle charge, quelle date, quel script. Tout le reste est une opinion déguisée en fait.

Un bon benchmark dit une seule chose, et il la dit avec une condition au milieu : **ce système, dans ces conditions, a ces performances.** La condition n'est pas un détail juridique, c'est l'âme de la phrase. « Jing-Embed est rapide » ne veut rien dire. « Jing-Embed, sur une machine Windows à processeur seul, avec bge-m3 int8, sur des textes courts d'environ 28 tokens, le 30 novembre 2026, traite une requête seule en environ 134 millisecondes » veut tout dire — parce qu'on peut vérifier chaque mot, et parce qu'on sait exactement où la phrase cesse d'être vraie.

Et c'est là qu'il faut être lucide sur ce qu'un benchmark ne dit pas : la vérité universelle. Notre tableau ne dit rien de Jing-Embed sur un serveur Linux multicœur, sur une carte graphique, sur des textes de plusieurs milliers de tokens, ni sur le modèle fp32. Un benchmark honnête se tait hors de ses conditions ; un benchmark malhonnête, lui, laisse son lecteur extrapoler.

Voici le tableau complet, celui qui servira de fil rouge — mesuré le 30 novembre 2026, machine Windows, processeur seul, bge-m3 int8, textes courts d'environ 28 tokens :

| Scénario | Latence médiane (p50, définie au chapitre 3) | Débit |
|---|---|---|
| Requête seule, 1 texte | ~134 ms | ~6,8 textes/s |
| Requête seule, lot de 16 | ~1,7 s | ~9,4 textes/s |
| 16 requêtes concurrentes × 1 texte | ~1,9 s | 8,7 textes/s, 0 rejet |
| 32 requêtes concurrentes × 1 texte | ~3,5 s | 8,9 textes/s, 0 rejet |
| 64 requêtes concurrentes × 1 texte | ~6,8 s | 9,3 textes/s, 0 rejet |

Regarde-le bien : cinq lignes, et chaque ligne est une mini-expérience complète — un scénario, une latence médiane, un débit. Pas de moyenne globale qui mélange tout, pas de « score » : cinq phrases conditionnelles, vérifiables une par une. Ce tableau a produit des décisions d'ingénierie bien réelles — sémaphore, dynamic batching, flags JVM, rate limiting — tu les verras au chapitre 6. D'abord, il faut apprendre à le construire.

Pourquoi « un métier », alors ? Parce que mesurer est contre-intuitif : ton cerveau adore les histoires simples, et une mesure honnête est une histoire compliquée. Mesurer, c'est comme tenir un journal de laboratoire en cuisine : même plat, même four, même pesée — sinon tu ne sauras jamais pourquoi la pâte a raté. C'est un métier parce que c'est une discipline, et parce que sans discipline la mesure devient un instrument d'auto-persuasion.

Dans cette partie, on fera le tour du métier : le protocole (chapitre 2), la lecture des percentiles (chapitre 3), les pièges (chapitre 4), la construction d'un benchmark (chapitre 5), les décisions qu'il fonde (chapitre 6), puis tes exercices et tes lectures.

> À retenir :

- La règle fondatrice du projet : rien ne s'affirme sans mesure ni démonstration.
- Un bon benchmark dit « ce système, dans ces conditions, a ces performances » — la condition fait partie du résultat.
- Un benchmark ne dit jamais la vérité universelle : hors de ses conditions, il se tait.
- Le tableau du README du 30 novembre 2026 — cinq scénarios, cinq mini-expériences — est le fil rouge de la partie.

**Mini-lexique :**

- benchmark : protocole de mesure des performances d'un système
- métrique : grandeur mesurée (latence, débit, rejets, mémoire…)
- conditions d'essai : environnement et charge décrits avec la mesure
- fil rouge : l'exemple unique qui traverse toute la partie
- charge (workload) : ce qu'on envoie au système pendant la mesure
- percentile : seuil sous lequel se trouve un pourcentage donné des valeurs — p50, la moitié — détaillé au chapitre 3

---

## 2. Le protocole avant tout

**Objectifs :** connaître les six ingrédients d'une mesure défendable ; voir comment scripts/bench.js les incarne ; revivre l'histoire réelle du projet — avant le dynamic batching, 89 à 95 % de réponses 503 ; après, 0 rejet — et comprendre pourquoi c'était une vraie expérience, pas une impression.

La première tentation du débutant, c'est de lancer une requête, de regarder le temps affiché et d'en tirer une conclusion. C'est exactement ce que cette partie va désapprendre. Une mesure défendable ne commence pas par un chronomètre : elle commence par une hypothèse et un protocole écrit.

Le protocole, c'est la recette de la mesure. Comme en pâtisserie : si la recette ne fixe pas la température du four, la farine et le temps de repos, deux pâtissiers obtiennent deux gâteaux différents sans savoir pourquoi. En benchmark, les ingrédients s'appellent hypothèse, environnement, scénarios, warmup, répétitions et reproductibilité :

| Ingrédient | La question à laquelle il répond | Notre choix dans le projet |
|---|---|---|
| Hypothèse | Qu'est-ce qu'on cherche à savoir ? | Exemple : le serveur peut-il encaisser 64 requêtes concurrentes sans en rejeter ? |
| Environnement décrit | Où et avec quoi mesure-t-on ? | Machine Windows, processeur seul, bge-m3 int8 |
| Scénarios | Quelle charge exacte envoie-t-on ? | Textes courts ~28 tokens ; solo, lot de 16, concurrence 16 / 32 / 64 |
| Warmup | Le système était-il déjà chaud ? | Le moteur chauffe au démarrage ; on jette les premiers essais |
| Répétitions | Le résultat se reproduit-il ? | Plusieurs dizaines de requêtes par run, plusieurs runs |
| Reproductibilité | Un autre peut-il refaire la mesure ? | node scripts/bench.js suffit : la charge est dans le script |

Chaque ingrédient existe pour une raison précise. L'hypothèse d'abord, parce qu'une mesure sans question ne prouve rien : elle produit des nombres que personne ne saura interpréter. L'environnement ensuite, parce que la performance est une propriété du couple système plus machine, jamais du système seul : notre plafond de débit vient de ce que tout tourne sur le processeur, sans carte graphique, avec le modèle int8. Les scénarios, parce qu'un serveur d'embeddings vit plusieurs vies à la fois : la requête isolée, le gros lot d'un seul client, la foule de clients simultanés. Le warmup, parce que les premiers instants d'un programme sont truffés de travaux uniques — chargement, compilation à la volée, allocations — qui n'existent plus ensuite. Les répétitions, parce qu'un essai unique est une anecdote ; plusieurs essais qui se ressemblent commencent à être une mesure. Et la reproductibilité, parce qu'un résultat que personne d'autre ne peut reproduire est indiscernable d'une coïncidence.

scripts/bench.js est l'incarnation de ce protocole. Regarde ce qu'il fige : une phrase d'environ 28 tokens, envoyée en un ou plusieurs exemplaires par requête, par un nombre fixe de workers qui enchaînent sans pause — et en sortie, la latence, le débit, les rejets. Tout ce qui pourrait varier d'un run à l'autre est verrouillé par le script ; la seule chose qui change entre deux runs, c'est le système qu'on mesure. C'est exactement ce qu'on veut : quand deux mesures diffèrent, on sait que ce n'est pas la charge qui a bougé.

C'est ce qui a rendu possible la plus belle expérience du projet. Un jour, sous la même charge, le serveur répondait 503 à 89 % des requêtes à 16 concurrentes et à 95 % à 32 — le sémaphore, qui n'autorisait qu'une inférence à la fois et abandonnait après 200 ms d'attente, rejetait tout le reste. Puis on a ajouté le dynamic batching, qui regroupe les requêtes en attente en une seule passe d'inférence, avec une fenêtre de regroupement de 2 ms. On a relancé exactement la même commande, sur la même machine, avec la même charge : 0 rejet, à 16, 32 et 64 concurrentes. La même mesure, deux états du système, une conclusion nette : le batching était le bon levier. Sans protocole, ce résultat n'aurait été qu'un « ça a l'air mieux » — un sentiment, pas une démonstration.

Note la discipline cachée dans cette histoire : on a changé une seule variable à la fois. Le système a changé, la charge n'a pas bougé. C'est la définition d'une expérience contrôlée, et c'est elle qui autorise la conclusion causale. Change deux choses en même temps, et tu ne sauras jamais laquelle a fait le travail.

> À retenir :

- Une mesure défendable commence par une hypothèse écrite, pas par un chronomètre.
- Les six ingrédients : hypothèse, environnement, scénarios, warmup, répétitions, reproductibilité.
- bench.js verrouille la charge pour que seule la variable « système » change entre deux runs.
- Notre histoire canonique : avant le dynamic batching, 89 à 95 % de 503 ; après, 0 rejet — même mesure, deux états, une conclusion.
- On ne change qu'une variable à la fois : c'est ce qui transforme une observation en expérience.

**Mini-lexique :**

- protocole : la recette écrite d'une mesure, reproductible par un autre
- hypothèse : la question précise qu'on teste
- scénario : une configuration de charge précise (lot, concurrence…)
- warmup : phase de chauffe du système, exclue des résultats
- expérience contrôlée : comparaison où une seule variable change

---

## 3. Percentiles et distributions

**Objectifs :** comprendre pourquoi la moyenne ment quand la queue est longue ; découvrir la médiane, les percentiles et l'histogramme ; et lire enfin notre tableau ligne par ligne, colonne par colonne, comme un expert.

### 3.1 La moyenne, la médiane et la facture du restaurant

Dix amis dînent au restaurant. Neuf paient en deux minutes : carte, code, reçu. Le dixième a une carte étrangère qui ne passe pas, puis plus de liquide, puis une application bancaire qui rame : disons douze minutes. Durée moyenne du passage en caisse : trois minutes. Pourtant, neuf personnes sur dix ont payé en deux minutes : la moyenne ment à tout le monde. La médiane, elle, dit la vérité — deux minutes, la valeur qui partage le groupe en deux moitiés égales. Et le p99 dit la vérité des malchanceux : douze minutes.

Les latences d'un serveur ressemblent exactement à cette facture. La plupart des requêtes sont rapides, quelques-unes sont lentes — et ce sont elles qui gâchent l'expérience, car elles tombent sur de vrais utilisateurs, pas sur une abstraction statistique. La moyenne mélange tout en un seul nombre que la queue tire vers le haut, sans te dire qui a souffert. Voilà pourquoi les ingénieurs sérieux lisent des percentiles : le p50, la médiane, décrit l'expérience typique ; le p90 décrit les mauvais jours ; le p99 décrit la mauvaise surprise, celle qui revient plus souvent qu'on ne le croit quand un service enchaîne des milliers d'appels.

Un percentile, c'est un seuil : p50, la valeur sous laquelle tombent 50 % des mesures ; p99, celle sous laquelle tombent 99 %. Pour le calculer, il faut la liste complète des mesures, triée. La moyenne, elle, se calcule avec un simple total courant — c'est pour ça qu'elle est si tentante, et si pauvre. Quand la queue est longue, la moyenne et la médiane divergent, et cette divergence est précisément le signal de la queue.

### 3.2 HdrHistogram : garder la distribution entière

Si les percentiles valent mieux que la moyenne, pourquoi ne pas garder carrément toutes les mesures ? C'est la question que résout l'histogramme : au lieu de retenir un ou deux agrégats, on compte combien de mesures tombent dans chaque tranche de latence — de 1 à 2 ms, de 2 à 5, de 5 à 10, et ainsi de suite. Une fois les tranches remplies, tu peux recalculer n'importe quel percentile après coup, quand la question change. La moyenne, elle, est définitive : elle a jeté la distribution à la poubelle.

HdrHistogram, la bibliothèque de Gil Tene, pousse l'idée au niveau industriel : des tranches dont la largeur grandit avec la valeur — une règle aux graduations qui s'espacent : les millisecondes comptent, les secondes aussi, sans qu'il faille mille graduations —, un coût d'enregistrement dérisoire et une mémoire fixe, quelle que soit la quantité de mesures. C'est l'outil standard du domaine. Notre bench.js fait plus simple, et c'est assumé : il garde les latences dans un tableau, le trie à la fin, et calcule min / p50 / p95 / p99 / max. Pour quelques centaines de requêtes, c'est parfaitement honnête ; pour un service en production qui mesure des millions de requêtes, l'histogramme est la seule voie. Au niveau 3 des exercices, tu construiras le tien à la main — après ça, le principe ne te quittera plus.

### 3.3 Lire nos p50 et nos débits réels

Reprenons le tableau, colonne par colonne. La colonne Scénario fixe les conditions ; la colonne Latence p50 donne la médiane — l'expérience typique, pas la moyenne ; la colonne Débit donne le travail accompli par seconde, rejets compris. Chaque ligne raconte quelque chose de précis.

Première ligne : une requête seule, un texte, environ 134 ms. C'est le chemin complet — validation, tokenization, inférence, réponse — sans aucun voisin. Le débit d'environ 6,8 textes/s paraît faible à côté des autres lignes : seul face à un texte unique, le processeur travaille à moitié vide. Un texte, ça ne remplit pas la machine.

Deuxième ligne : un lot de 16 textes dans une seule requête, environ 1,7 s. La latence explose, mais regarde le débit : environ 9,4 textes/s. En regroupant, une même passe d'inférence traite 16 textes à la fois et le processeur se remplit : c'est le plafond du batch explicite, la vitesse de croisière du moteur quand on lui donne du grain à moudre.

Trois, quatre, cinq : 16, 32, 64 requêtes concurrentes d'un texte chacune. Le p50 grimpe — environ 1,9 s, puis 3,5 s, puis 6,8 s — pendant que le débit sature entre 8,7 et 9,3 textes/s, juste sous le plafond d'environ 9,4. C'est la signature d'une file d'attente : le serveur travaille à fond, chaque requête attend son tour, et l'attente grandit avec le nombre de clients. Fais le calcul de cohérence : 64 textes servis à environ 9,3 textes/s, le dernier sort vers 6,9 s — et le p50 mesuré est 6,8 s. Ce nombre n'est pas un caprice : c'est la file, rendue visible. La Partie X t'a donné la théorie des files ; ici, tu la vois écrite dans nos mesures.

Deux derniers détails qui font l'honnêteté du tableau. D'abord, « 0 rejet » est écrit noir sur blanc : un débit obtenu en rejetant la moitié des requêtes n'a pas la même valeur qu'un débit sans rejet, et le tableau refuse de les confondre. Ensuite, le choix du p50 plutôt que du p99 : avec 64 requêtes par run, un p99 porterait sur une poignée de mesures — presque le maximum — et serait bruité ; le p50, lui, est stable à cette échelle. Choisir la métrique que la taille de l'échantillon rend fiable, c'est encore de la méthode.

> À retenir :

- La moyenne est un seul nombre que la queue tire vers le haut ; la médiane (p50) décrit l'expérience typique, le p90 et le p99 décrivent les malchanceux.
- L'histogramme garde la distribution entière et permet de recalculer n'importe quel percentile après coup ; la moyenne, elle, a jeté la distribution.
- Nos chiffres réels : ~134 ms seul ; ~1,9 / 3,5 / 6,8 s à 16 / 32 / 64 concurrentes ; débit saturé entre 8,7 et 9,3 textes/s, sous le plafond du batch explicite d'environ 9,4.
- La croissance du p50 avec la concurrence, à débit constant, est la signature de la file d'attente — assumée : équité plutôt que latence brute.
- « 0 rejet » fait partie du débit, et le p50 est choisi parce qu'il est fiable à la taille de nos échantillons.

**Mini-lexique :**

- médiane : valeur qui partage les mesures en deux moitiés égales (p50)
- percentile : seuil sous lequel tombe un pourcentage donné des mesures
- queue longue : minorité de mesures très lentes qui tire la moyenne
- distribution : l'ensemble des mesures, avec leur répartition
- histogramme : comptage des mesures par tranches de valeurs
- saturer : atteindre le plafond d'une ressource (ici, le processeur)

---

## 4. Les pièges de mesure, et comment on tombe dedans

**Objectifs :** connaître les sept pièges classiques du benchmark — le coordinated omission en tête — ; comprendre comment chacun fausse un nombre ; et garder la checklist qui t'en protégera, y compris contre les outils de mesure eux-mêmes.

### 4.1 Le coordinated omission : le temps que ton client oublie

C'est le piège le plus sournois du domaine, celui que Gil Tene a baptisé coordinated omission. Imagine un client de benchmark naïf : il envoie une requête, attend la réponse, mesure, puis envoie la suivante. Pendant qu'il attend, le serveur travaille pour lui — mais aucune nouvelle requête ne le presse. Le temps pendant lequel ton client « ne demandait rien » est exactement le temps pendant lequel le système, sous une vraie charge, aurait accumulé de l'attente pour tout le monde. Ton client a coordonné ses pauses avec le travail du serveur : il a omis de mesurer la file.

Reprenons avec l'image du cabinet médical. L'assistante chronomètre uniquement la consultation — dix minutes — et publie fièrement « dix minutes par patient ». Elle a oublié la salle d'attente : trois quarts d'heure. Sa mesure n'est pas fausse, elle est coordonnée avec le problème : elle ne mesure jamais le moment où ça fait mal. Un client de benchmark qui dort entre deux requêtes fait la même chose : son sommeil est du temps d'attente non mesuré.

La variante la plus insidieuse touche la boucle fermée : quand le serveur ralentit, ton client — qui attend la réponse avant d'envoyer la suivante — ralentit aussi. Il envoie moins de requêtes, la charge baisse, et le système paraît plus rapide qu'il ne le serait face à un flux constant de vrais utilisateurs. La parade, c'est la boucle ouverte : envoyer les requêtes à une cadence fixe, quoi qu'il arrive, et mesurer l'attente complète. Notre bench.js a depuis gagné un vrai mode boucle ouverte : --open-loop --rate N fait tirer un émetteur unique à cadence fixe, INDÉPENDANT des réponses (c'est le piège de la famine d'émetteur : un worker qui attend sa réponse ne peut plus respecter la cadence), et la latence compte depuis l'instant d'envoi PRÉVU ; --warmup N jette la chauffe JIT, --warmup-sec S exclut la rampe de remplissage de la file. Les deux modes coexistent — boucle fermée pour le plafond, boucle ouverte pour la saturation — et ton exercice de niveau 3 te fera voir le phénomène en vrai, dans une simulation.

### 4.2 Le warmup insuffisant

Les premiers instants d'un serveur sont un monde à part : le modèle se charge, le code se compile à la volée, les caches se remplissent, les tampons s'allouent. Mesurer pendant cette phase, c'est mesurer le démarrage, pas le service. Notre serveur fait d'ailleurs chauffer le moteur au démarrage avant d'accepter la charge. La règle reste la tienne : chauffe, jette les premiers essais, et ne compare que des systèmes également chauds.

### 4.3 Le throttling CPU et l'interférence

Nos mesures sont celles d'une machine où le processeur est le plafond : environ 9,4 textes/s au mieux. Or, sur un poste de travail, le processeur n'est jamais seul : mises à jour, antivirus, navigateur aux quarante onglets, un autre build qui tourne. Chacun vole un morceau du plafond, et ton benchmark mesure l'ambiance du moment autant que ton serveur. Deux runs très différents ne prouvent pas que ton code a changé : ils prouvent souvent que la machine avait des invités. Ferme ce qui pèse, répète tes runs, et méfie-toi des comparaisons entre jours différents.

### 4.4 Mesurer le client au lieu du serveur

Un chronomètre côté client mesure tout le trajet : réseau, attente, traitement, lecture de la réponse. Un chronomètre côté serveur mesure le travail du serveur seul. Les deux sont légitimes, et répondent à des questions différentes. Nos chiffres sont des latences observées par le client, car c'est l'expérience de l'utilisateur qui nous intéresse ; ils ne disent pas, seuls, combien de temps l'inférence a duré à l'intérieur. Tant que tu dis lequel des deux tu mesures, tu es honnête ; le piège, c'est de vendre l'un pour l'autre.

### 4.5 Charge synthétique contre charge réelle

Notre charge est une phrase d'environ 28 tokens, envoyée en boucle. Elle représente fidèlement une requête de recherche sémantique — mais pas le vrai trafic d'un service en production : textes de toutes longueurs, rafales, heures creuses. Un benchmark synthétique dit la vérité sur son scénario, rien de plus. Les extensions — textes longs, comparaison int8 contre fp32 — sont listées au chapitre 5 comme travaux à faire, pas comme résultats déjà obtenus.

### 4.6 Cherry-picking et effet observateur

Lancer dix runs et ne publier que le plus beau, c'est du cherry-picking : la tentation est humaine, le résultat est un mensonge par omission. Le protocole du chapitre 2 est l'antidote : on décide des critères avant de voir les chiffres, et on consigne tous les runs. Et puis il y a l'effet observateur : mesurer modifie ce qu'on mesure — ton benchmark consomme du processeur, un profileur ajoute de la charge, un log trop bavard ralentit le chemin. Le système mesuré n'est jamais tout à fait le système au repos ; garde l'instrumentation légère, et dis-le quand elle ne l'est pas.

### 4.7 Quand l'outil de mesure lui-même ment

Voici l'anecdote qui a vacciné le projet. Sous la sandbox de notre environnement de travail, l'appel Java Files.isWritable affirmait que le dossier de destination n'était pas inscriptible — « not writable » — et l'outil de packaging refusait de continuer. La vérité, vérifiée en écrivant réellement dans ce dossier, était l'inverse : l'écriture fonctionnait, c'était la vue de la sandbox qui mentait. Un outil de mesure, un contrôle d'écriture, une sonde — tout cela est fabriqué par du code, et le code se trompe. La leçon vaut pour tes benchmarks : vérifie l'outil contre une vérité connue — un chrono contre une montre, un compteur contre un décompte manuel — avant de croire ce qu'il raconte du système. Mesurer, c'est aussi auditer l'instrument.

> À retenir :

- Le coordinated omission, c'est le client qui omet de mesurer le temps où le système travaillait sans être pressé ; la parade est la boucle ouverte, à cadence fixe.
- Le warmup insuffisant fausse les premières mesures ; le throttling et l'interférence faussent les comparaisons entre jours.
- Latence client et latence serveur sont deux mesures différentes : dis toujours laquelle tu publies.
- Un benchmark synthétique dit la vérité sur son scénario, rien de plus ; le cherry-picking et l'effet observateur faussent ce qui reste.
- Même un outil de mesure peut mentir — Files.isWritable l'a fait sous notre sandbox : vérifie l'instrument avant de croire le nombre.

**Mini-lexique :**

- coordinated omission : biais où le client de test omet le temps d'attente réel du système
- boucle ouverte / boucle fermée : cadence d'envoi fixe / envoi suivant conditionné à la réponse
- throttling : bridage de la fréquence du processeur (thermique ou énergétique)
- interférence : charge parasite d'autres processus pendant la mesure
- cherry-picking : ne publier que les résultats qui arrangent
- effet observateur : modification du système par l'acte même de mesurer

---

## 5. Construire un benchmark reproductible, pas à pas

**Objectifs :** connaître notre outillage et ses alternatives ; savoir quelles métriques capturer ensemble ; appliquer le protocole en huit étapes ; et reproduire toi-même le tableau du README, extensions honnêtes en tête.

### 5.1 L'outillage : bench.js et les alternatives

Notre outil s'appelle scripts/bench.js, un script Node sans aucune dépendance. Il envoie une phrase fixe d'environ 28 tokens — « Le modèle bge-m3 calcule des embeddings multilingues de haute qualité pour la recherche sémantique. » — en un ou plusieurs exemplaires par requête, via plusieurs workers simultanés, et il rapporte : latences min / p50 / p95 / p99 / max, débit en requêtes et en textes par seconde, erreurs et leur répartition par code HTTP. Ses réglages se font par options :

| Option | Rôle | Défaut |
|---|---|---|
| --url | l'endpoint visé | http://127.0.0.1:8848/v1/embeddings |
| --concurrency | requêtes simultanées (boucle fermée) | 16 |
| --requests | nombre total de requêtes | 64 |
| --batch | textes par requête | 1 |
| --timeout | timeout client en ms, aligné sur wait-ms 60 s | 70000 |
| --open-loop | boucle ouverte : un émetteur unique tire à cadence fixe, indépendant des réponses | désactivé |
| --rate | requêtes/s visées en --open-loop | 12 |
| --warmup | requêtes de chauffe jetées (JIT C2) | 0 |
| --warmup-sec | secondes de rampe de remplissage exclues | 0 |
| --json | sortie brute pour les scripts | désactivé |

Chaque requête est abandonnée au bout de 70 s (aligné sur jingembed.batching.wait-ms 60 s : sous charge, la file du batching est le pire cas mesuré, pas une panne), et --json te permet d'enchaîner nos runs dans tes propres scripts d'analyse. Les alternatives, en deux phrases : des outils de charge HTTP génériques existent, mais ils ne connaissent rien des embeddings — ils sauraient bombarder l'endpoint sans vérifier les vecteurs ; un script maison en Python ou en Node, comme le nôtre, comprend la réponse et la vérifie. L'outil compte moins que le protocole : un script naïf avec un bon protocole vaut mieux qu'un outil puissant sans protocole.

### 5.2 Les métriques à capturer ensemble

Un benchmark qui ne mesure que la latence ne peut pas t'expliquer la latence. Les cinq familles de métriques se capturent en même temps :

- **La latence**, en percentiles : p50, p90, p99 — notre bench.js calcule min / p50 / p95 / p99 / max, le même esprit.
- **Le débit**, en requêtes par seconde et en textes par seconde.
- **Les rejets**, c'est-à-dire les réponses non-200 et leur répartition : un débit sans rejets ne vaut pas un débit avec.
- **Le processeur**, pour savoir si tu touches le plafond : une latence qui monte avec un processeur à fond est une file ; avec un processeur à moitié vide, c'est autre chose.
- **La mémoire (RSS)**, la mémoire réellement occupée par le processus : nos mesures donnent environ 1,1 Go à froid et 1,3 Go sous charge — le natif d'ONNX Runtime domine, pas le tas Java.

Les trois premières sortent de bench.js ; les deux dernières, du moniteur du système pendant que le run tourne. La règle : jamais une latence sans son processeur, jamais un débit sans ses rejets.

### 5.3 Le protocole en huit étapes

Voici le protocole complet, à recopier dans ton journal de mesure avant chaque campagne :

1. Écris l'hypothèse et le critère de réussite — avant de lancer quoi que ce soit.
2. Décris l'environnement : machine, système, processeur, modèle, version du code, date.
3. Fixe le scénario : le texte, la taille du lot, la concurrence — et garde-les identiques.
4. Chauffe le système et jette les premiers essais.
5. Lance plusieurs répétitions et consigne chaque run tel quel, sans tri a posteriori.
6. Capture ensemble latence, débit, rejets, processeur et mémoire.
7. Note tout : commandes exactes, sorties, anomalies, heure.
8. Compare à l'hypothèse ; si un chiffre est bizarre, enquête avant de conclure — et vérifie l'outil si le doute porte sur lui.

Les étapes 1 et 8 encadrent tout le reste : ce sont elles qui empêchent la mesure de devenir une rationalisation. Une hypothèse écrite avant, une conclusion disciplinée après.

### 5.4 Reproduire le tableau du README

Le moment de vérité. Lance le serveur comme en Partie IV, fais une requête que tu jettes (warmup), puis exécute ces cinq lignes :

```bash
node scripts/bench.js --concurrency 1 --requests 1
node scripts/bench.js --concurrency 1 --requests 1 --batch 16
node scripts/bench.js --concurrency 16 --requests 64
node scripts/bench.js --concurrency 32 --requests 64
node scripts/bench.js --concurrency 64 --requests 64
```

Chaque ligne correspond à une ligne du tableau. Tes nombres ne seront pas exactement ceux du 30 novembre 2026 — le processeur chauffe, le système a changé, la charge de fond diffère — mais la forme doit tenir : 0 rejet partout, un débit qui plafonne vers 9 textes/s, un p50 qui grimpe avec la concurrence. Si la forme ne tient pas, c'est une découverte : enquête. Si elle tient, tu viens de reproduire le tableau — et de vérifier, comme le veut la règle de l'expert, que nos chiffres ne sont pas des souvenirs.

Ajoute --json à la dernière commande : la sortie brute se prête à tes propres graphiques et comparaisons.

### 5.5 Les extensions honnêtes

Un bon protocole finit par dire ce qu'il ne couvre pas encore. Trois extensions, notées « à faire », pas « à prétendre » :

- **Textes longs** : notre charge est courte ; la courbe des textes de plusieurs centaines ou milliers de tokens n'a pas encore été mesurée — à faire.
- **fp32 contre int8** : la comparaison entre le modèle int8 et le fp32 officiel — qualité, vitesse, mémoire — n'a PAS encore été faite dans le projet : c'est un chantier, pas un résultat.
- **Multi-instances** : la montée à plusieurs instances, prévue dans la feuille de route D2, n'a pas encore été mesurée — ce sera une campagne à part entière, avec son propre protocole.

Dire « pas encore mesuré » est une compétence d'expert : c'est ce qui sépare une affirmation d'une promesse de travail.

> À retenir :

- bench.js fige la charge et rapporte latences, débit et rejets ; les alternatives génériques ne vérifient pas les embeddings.
- Capture ensemble : latence (p50 / p90 / p99), débit, rejets, processeur, mémoire — RSS ~1,1-1,3 Go chez nous.
- Le protocole en huit étapes commence par l'hypothèse et finit par l'enquête sur les chiffres bizarres.
- Les cinq commandes du chapitre reproduisent le tableau ; c'est la forme qui doit tenir, pas les valeurs exactes.
- Textes longs, fp32 contre int8 et multi-instances : trois chantiers de mesure encore ouverts — dits tels quels.

**Mini-lexique :**

- RSS : mémoire réellement occupée par un processus
- endpoint : l'adresse exacte d'une fonction HTTP
- campagne : série de runs organisée autour d'une hypothèse
- forme (d'un résultat) : l'allure générale — ordres de grandeur et relations — plutôt que les valeurs exactes
- à faire / à vérifier : le marqueur des travaux non encore réalisés, assumé sans honte

---

## 6. De la mesure à la décision

**Objectifs :** relier chaque décision d'ingénierie du projet à la mesure qui l'a fondée ; comprendre pourquoi la mesure, même coûteuse, remplace les paris par des faits ; et intérioriser ce que signifie vraiment le niveau expert.

### 6.1 Le registre des décisions mesurées

Reprenons les six grandes décisions du projet, avec la mesure qui a tranché à chaque fois.

**Le sémaphore et les 503 assumés.** La mesure a d'abord montré le problème : sous concurrence, 89 % de 503 à 16 requêtes, 95 % à 32 — le sémaphore n'autorisait qu'une inférence à la fois et lâchait après 200 ms d'attente. La décision n'a pas été de supprimer la protection, mais de la rendre intelligente : rejeter vite et clairement vaut mieux que noyer la machine. L'équité avant la latence brute : c'est une décision que seule une mesure pouvait motiver.

**Le dynamic batching, fenêtre de 2 ms.** La même charge, après : 0 rejet. Le regroupement des requêtes en attente en une seule passe d'inférence — fenêtre de 2 ms, file bornée, un seul worker, activé par défaut et réglable via jingembed.batching.* — a transformé la mesure en démonstration. On n'a pas cru au batching : on l'a mesuré.

**L'arène ORT multi-sessions, écartée par la mesure.** Nous avons testé l'idée de plusieurs sessions de calcul ONNX Runtime en parallèle — une « arène » de sessions. Résultat mesuré : sur une machine unique, aucun levier — le plafond est le processeur, pas le nombre de sessions. L'idée est morte par la mesure, là où une conviction aurait coûté des semaines. C'est la fonction la plus économique d'un benchmark : tuer les fausses bonnes idées.

**Le bug wait-ms, 10 s devenus 60 s.** Des requêtes en file derrière plusieurs lots pleins dépassaient le délai de 10 s et mouraient en 503. La mesure a reproduit le bug — 4×64 textes — puis a vérifié la correction : 0 rejet avec un délai porté à 60 s. Un bug qu'on sait reproduire est à moitié corrigé ; un bug qu'on sait mesurer est entièrement vérifié.

**Les flags JVM mesurés.** Sans réglage, la JVM réservait 25 % de la RAM de notre poste de 16 Go : ~3,8 Go, pour un tas qui n'en utilise réellement qu'environ 200 Mo. Les flags bornent ces plafonds ; la mémoire native, dominée par ONNX Runtime, reste ce qu'elle est — environ 1,1 Go à froid, 1,3 Go sous charge (et jusqu'à 4,4 Go au pire cas de textes longs, mesuré 2026-12-07 — d'où la borne de file en caractères). La Partie IX détaille le mécanisme ; ici, retiens la méthode : on a mesuré avant de régler.

**Le rate limiting prouvé.** Avant de déployer quoi que ce soit, un proxy de test a reçu 60 requêtes instantanées : environ 32 réponses 200 et 28 réponses 503 — la politique (10 requêtes par seconde, rafale de 30 tolérée) laisse passer la rafale supportable et refuse le reste. Le vrai nginx n'est validé qu'ensuite, en syntaxe et de bout en bout, par le job de CI nginx-e2e à chaque push. La preuve précède le déploiement, jamais l'inverse.

### 6.2 La leçon finale

Chaque décision de cette liste a coûté du temps de mesure : écrire le script, lancer les runs, consigner, reproduire. C'est le prix du métier. Mais regarde ce qu'il achète : des faits à la place des paris. Le sémaphore n'est pas une opinion, le batching n'est pas un espoir, les flags ne sont pas une superstition — ce sont des réponses à des questions mesurées.

Et c'est exactement la définition du niveau expert que ce volume vise. L'expert n'est pas celui qui connaît le plus de chiffres : c'est celui qui sait les produire, les défendre et les utiliser pour trancher — y compris contre ses propres idées, comme l'arène ORT l'a appris au projet. La règle fondatrice boucle la boucle : rien ne s'affirme sans mesure ni démonstration. Tu sais désormais, de l'intérieur, ce que cette phrase coûte — et ce qu'elle vaut.

> À retenir :

- Six décisions, six mesures : sémaphore et 503, dynamic batching (2 ms), arène ORT écartée, wait-ms 10 s → 60 s, flags JVM, rate limiting.
- Une mesure sert aussi à tuer une fausse bonne idée — c'est sa fonction la plus économique.
- Un bug reproduit par la mesure est à moitié corrigé ; vérifié par la mesure, il est clos.
- La mesure coûte du temps et remplace les paris par des faits : c'est la définition même du niveau expert.

**Mini-lexique :**

- registre de décisions : la liste des choix et de la mesure qui les fonde
- arène (de sessions) : plusieurs sessions de calcul prêtes en parallèle
- 503 : code HTTP « service indisponible » — ici, un signal de protection, pas un accident
- preuve avant déploiement : valider par la mesure avant de mettre en production

---

## 7. Exercices progressifs

**Objectifs :** vérifier la lecture experte du tableau sur papier, reproduire et varier les mesures sur le vrai projet, puis écrire ton propre mini-benchmark — avec, à chaque niveau, un critère de réussite chiffré.

### 7.1 Niveau 1 — Sur papier : lire le tableau comme un expert

1. Recopie le tableau du chapitre 1 sur une feuille. Pour chacune des cinq lignes, écris une phrase qui nomme au moins une condition du scénario et ce que le p50 raconte.
2. Explique en trois phrases pourquoi la moyenne serait trompeuse ici : pense à la file qui fait monter le p50 à 6,8 s à 64 concurrentes, alors que le débit, lui, plafonne.
3. Vérifie la cohérence : 64 textes servis à environ 9,3 textes/s, à quel moment sort le dernier ? Compare ce calcul au p50 mesuré de 6,8 s et explique le lien en une phrase.
4. Récris la phrase canonique « ce système, dans ces conditions, a ces performances » avec les vraies conditions du tableau : machine Windows, processeur seul, bge-m3 int8, textes courts d'environ 28 tokens, date du 30 novembre 2026.

**Critère de réussite :** tes cinq phrases nomment chacune une condition et une lecture du p50 ; ton explication de la moyenne mentionne la file ou la queue ; ton calcul tombe entre 6,5 et 7,5 s et tu sais dire pourquoi le p50 mesuré et le calcul se ressemblent.

### 7.2 Niveau 2 — Sur le vrai projet : reproduire, varier, surveiller

Prérequis : le serveur lancé comme en Partie IV, le modèle en cache, et Node installé.

1. Chauffe : lance une requête et jette le résultat.
2. Reproduis les cinq lignes du tableau avec les commandes de la section 5.4.
3. Varie la concurrence : relance avec --concurrency 16, puis 32, puis 64 — 64 requêtes à chaque fois — et note le p50 et le débit de chaque run.
4. Compare au tableau : la forme doit tenir — 0 rejet, débit qui plafonne vers 9 textes/s, p50 qui grimpe. Si tes valeurs diffèrent, écris au moins une raison plausible.
5. Pendant un run à 64, ouvre le gestionnaire des tâches et surveille la colonne mémoire du processus ; note la valeur en fin de run, puis la valeur à froid après un redémarrage.

**Critère de réussite :** tes trois runs à 16 / 32 / 64 finissent avec 0 rejet ; ton débit reste dans l'ordre de grandeur du tableau (entre 8 et 10 textes/s) ; ton p50 croît avec la concurrence ; ton RSS observé est de l'ordre de 1,1 à 1,3 Go ; ton journal contient la date, les commandes exactes et tes cinq chiffres.

### 7.3 Niveau 3 — Écrire ton propre mini-benchmark

D'abord, les percentiles sur histogramme. Choisis des tranches — par exemple : jusqu'à 1 ms, puis 2, 5, 10, 20, 50, 100, 200, 500, 1 000 ms et au-delà —, fais tomber des latences réelles dedans, puis calcule p50, p90 et p99 par cumul des tranches et interpolation. Exemple à la main : dix latences — 0,5 ; 0,8 ; 1,5 ; 3 ; 4 ; 6 ; 9 ; 15 ; 40 ; 120 ms. Le p50 (la moitié en dessous) tombe entre la 5e et la 6e valeur triées, entre 4 et 6 : disons 5 ms. Pour le p90 (neuf valeurs sur dix en dessous), on cherche la 9e valeur : 40 ms. Le cumul des tranches fait exactement ce tri, mais sans garder chaque mesure : chaque tranche compte ses habitants, et l'on additionne jusqu'à franchir 50 % ou 90 %. Vérifie ton calcul contre un simple tri du même échantillon : les deux doivent coïncider à une tranche près.

Ensuite, le coordinated omission, en vrai. Ce script simule un serveur factice qui traite une tâche à la fois, chacune en 20 ms ; le client naïf dort 30 ms entre deux requêtes, le client corrigé envoie à cadence fixe de 10 ms :

```js
// coordinated.js — deux clients, un serveur factice, deux vérités
const serviceMs = 20;
let busyUntil = 0;
function handle(t) {
  const start = Math.max(t, busyUntil);
  busyUntil = start + serviceMs;
  return Promise.resolve(start + serviceMs);
}
const pct = (tri, p) => tri[Math.min(tri.length - 1, Math.floor(tri.length * p / 100))];
async function naif(n, reposMs) {
  const lat = [];
  for (let i = 0; i < n; i++) {
    const t0 = Date.now();
    lat.push((await handle(t0)) - t0);
    await new Promise(r => setTimeout(r, reposMs));
  }
  return lat;
}
async function corrige(n, toutesLesMs) {
  const lat = await Promise.all(Array.from({ length: n }, (_, i) => {
    const t0 = i * toutesLesMs;
    return handle(t0).then(fin => fin - t0);
  }));
  return lat;
}
async function main() {
  const n = 20;
  busyUntil = 0;
  const a = (await naif(n, 30)).sort((x, y) => x - y);
  busyUntil = 0;
  const b = (await corrige(n, 10)).sort((x, y) => x - y);
  console.log('client naïf    p99 :', pct(a, 99), 'ms');
  console.log('client corrigé p99 :', pct(b, 99), 'ms');
}
main();
```

Enregistre ce code dans un fichier coordinated.js puis exécute-le avec node coordinated.js et compare les deux p99 : le client naïf voit un serveur parfait, le client corrigé voit la file qui se forme quand les requêtes arrivent plus vite que le service ne les traite.

**Critère de réussite :** tes percentiles sur histogramme coïncident avec ceux du tri à une tranche près ; dans la simulation, ton p99 naïf vaut environ 20 ms et ton p99 corrigé dépasse 100 ms — au moins cinq fois plus — ; et tu expliques en deux phrases quel temps le client naïf a oublié de mesurer.

> À retenir :

- Niveau 1 : lire le tableau, débusquer la moyenne, vérifier la cohérence arithmétique.
- Niveau 2 : reproduire les cinq lignes sur le vrai serveur et surveiller le RSS pendant la charge.
- Niveau 3 : construire un histogramme à percentiles et voir le coordinated omission de ses propres yeux.
- Chaque niveau a un critère chiffré : pas de réussite au sentiment.

**Mini-lexique :**

- interpolation : estimation d'une valeur entre deux tranches connues
- cadence fixe : envoi des requêtes à intervalle constant, sans attendre les réponses
- p99 corrigé : le percentile que voit un client qui mesure l'attente réelle

---

## 8. Pistes bibliographiques

**Objectifs :** disposer de la bibliothèque de référence de la méthodologie de benchmark — huit titres réels et vérifiables, sans URL — et savoir par lequel commencer.

1. « How NOT to Measure Latency », Gil Tene, 2015 — la conférence fondatrice : le coordinated omission, les percentiles et la file d'attente expliqués par celui qui a donné ses outils au domaine ; commence par elle.
2. « HdrHistogram », Gil Tene — la bibliothèque et la méthode : un histogramme à coût fixe qui garde la distribution entière et répond à n'importe quel percentile après coup, exactement ce que ton exercice de niveau 3 imite.
3. « Little's law », Little, 1961, Operations Research — la loi file = débit × attente : le pont mathématique entre nos 8,7 à 9,3 textes/s et nos p50 de 1,9 à 6,8 s.
4. « The Tail at Scale », Dean et Barroso, 2013, Communications of the ACM — pourquoi le p99 domine l'expérience quand un service enchaîne des milliers d'appels : la queue devient le quotidien de l'utilisateur.
5. « Systems Performance », Gregg, 2e édition, 2020, Addison-Wesley — la méthode USE (utilisation, saturation, erreurs) et le tour complet du métier de l'ingénieur performance.
6. « BPF Performance Tools », Gregg, Addison-Wesley — l'observation côté serveur : voir ce que le système fait réellement pendant que ton benchmark tourne.
7. « Site Reliability Engineering », Beyer et al., 2016, O'Reilly — transformer les mesures en engagements : objectifs de service, budgets d'erreur, alertes fondées sur des faits.
8. « Designing Data-Intensive Applications », Kleppmann, 2017, O'Reilly — latence, débit, files et systèmes distribués expliqués en profondeur : le socle conceptuel de toute cette partie.

L'ordre conseillé : la conférence de Tene d'abord — une heure qui change la façon de lire un nombre —, puis la loi de Little pour l'ossature mathématique, puis les livres selon tes besoins du moment.

> À retenir :

- Huit références réelles suffisent : un talk, un outil, une loi, un papier et quatre livres.
- Chacune apporte une brique : le piège, l'outil, le calcul, la queue, la méthode, l'observation, l'engagement, les concepts.
- Le premier pas : « How NOT to Measure Latency » — avant tout autre livre.

**Mini-lexique :**

- conférence fondatrice : présentation qui a introduit les idées devenues standard du domaine
- loi (mathématique) : relation établie entre des grandeurs — ici, file, débit et attente
- USE : méthode d'analyse utilisation / saturation / erreurs

---
