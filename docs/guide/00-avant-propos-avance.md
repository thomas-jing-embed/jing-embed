# Avant-propos — de héros à expert mondial

## Bienvenue dans le volume 2

Tu l'as fait. Tu es parti de « c'est quoi un fichier ? » et tu arrives ici, au seuil du niveau expert. Le Grand Guide t'a emmené de zéro à héros : tu sais lancer Jing-Embed, l'interroger avec curl, brancher un agent MCP dessus, lire le pom.xml, expliquer pourquoi l'image fait 217 Mo. Tu n'es plus un débutant. Mais entre le héros et l'expert mondial, il reste un étage — et c'est exactement celui que ce volume construit, brique par brique.

L'expert mondial, c'est celui qui ne dit pas « le modèle calcule un embedding » mais qui sait **ce qui se passe à l'intérieur** : comment l'attention transforme tes mots en 1024 nombres, pourquoi l'int8 est presque aussi bon que le fp32, ce que la JVM fait de ta mémoire pendant qu'ONNX Runtime transpire sur le CPU, pourquoi ta file d'attente fond sous la charge et comment un attaquant — humain ou assisté par une IA — essaiera de te faire tomber, toi précisément.

Ce volume est ta montée vers ce niveau. Chaque partie est une salle de musculation : on démonte, on regarde à l'intérieur, on remonte, on mesure. Comme dans le volume 1, tout s'ancre dans un vrai projet : Jing-Embed. Mais cette fois, on ouvre les capots que le volume 1 laissait fermés — volontairement, parce que tu n'étais pas prêt. Tu l'es maintenant.

## Ce que tu sais déjà (et qu'on va dépasser)

Rappel en six points, pour vérifier que les fondations tiennent :

1. Un embedding est une liste de 1024 nombres qui résume le sens d'un texte ; le cosinus mesure la proximité de deux sens.
2. Jing-Embed exécute le modèle bge-m3 (BAAI, licence MIT) en local, via ONNX Runtime, dans un serveur Java/Quarkus, sur le port 8848.
3. Sous charge, le serveur mutualise les requêtes en lots dynamiques : 0 rejet à 64 requêtes concurrentes, au prix d'une latence individuelle qui grandit — c'est un choix assumé.
4. La JVM est bridée par des flags mesurés, pas devinés : heap réel ~200 Mo, mémoire native ~1,1 Go à froid, et la facture totale est expliquée, pas subie.
5. La sécurité du projet repose sur des choix concrets : SHA-256 épinglés, exposition réseau refusée par défaut, entrées validées, erreurs qui ne fuient pas.
6. Un principe gouverne tout : **rien ne s'affirme sans mesure ni démonstration**.

Le volume 1 t'a donné les résultats ; ce volume te donne les **mécanismes** qui produisent ces résultats — pour que tu puisses un jour reproduire, dépasser, ou remettre en cause chacun d'eux. C'est ça, l'autonomie de l'expert.

## La carte du volume 2

Huit parties, du cœur du modèle jusqu'au marché :

- **Partie VI — À l'intérieur des transformeurs et de bge-m3** : attention, couches, tokenization XLM-R, pooling CLS, sorties dense/sparse/ColBERT. À la fin, tu lis le papier BGE M3-Embedding sans te noyer.
- **Partie VII — ONNX et ONNX Runtime en profondeur** : le graphe, la quantification int8, les execution providers, les threads intra/inter-op, le profiling. Tu comprendras enfin ce que fait la machine pendant ces 134 millisecondes.
- **Partie VIII — MCP au niveau spécification** : JSON-RPC, transports, sessions, stateless, et pourquoi la protection DNS-rebinding existe. De « je sais utiliser MCP » à « je peux lire et appliquer la spec ».
- **Partie IX — La JVM pour l'ingénieur** : GC G1 et ZGC, JIT, virtual threads, mémoire native, et nos flags mesurés, expliqués un par un.
- **Partie X — Performance et scalabilité** : loi d'Amdahl, files d'attente, backpressure, caches, architectures multi-instances, Kubernetes. De la machine unique aux millions d'utilisateurs — en sachant ce qui coûte vraiment.
- **Partie XI — Sécurité défensive** : modèles de menace, OWASP, supply chain, cryptographie appliquée, et la défense face aux attaques assistées par IA. Pour construire un serveur qui tient sous l'attaque, pas seulement en temps calme.
- **Partie XII — La méthodologie de benchmark** : protocoles, percentiles, pièges de mesure. L'art de prouver que ton système est rapide — sans te mentir à toi-même.
- **Partie XIII — Le 5e axe, l'excellence fonctionnelle** : anticiper le besoin, analyser le marché avec franchise, la Chine d'abord, le monde ensuite. Parce qu'un moteur parfait dans une voiture que personne n'achète n'est pas une voiture parfaite.

Ces huit parties couvrent les cinq axes d'excellence du projet — performance, scalabilité, sécurité, design et fonctionnel. Les quatre premiers vivent dans les parties techniques ; le cinquième, dans la Partie XIII, ferme la boucle : le marché tranche, pas l'ego.

Chaque partie se termine par des exercices progressifs (trois niveaux, du contrôle de compréhension à la création) et des pistes bibliographiques : des livres et des papiers réels, vérifiables, sans URL inventée — à toi de les chercher, c'est une partie du travail de l'expert.

## Le contrat de lisibilité : zéro maths supposées

Avant d'aller plus loin, une précision qui engage tout le volume. Tu es développeur Java de gestion : tu maîtrises le code métier, les API, les bases de données, le cycle de vie d'un logiciel — et c'est un socle formidable, bien plus utile ici qu'un bagage de mathématiques. Mais les maths, l'algorithmique et les réseaux de neurones, tu ne les as jamais appris formellement. Très bien : ce volume ne suppose rien.

Voici le contrat que chaque partie respecte : **aucune équation n'arrive sans être dépliée en mots d'abord**, puis posée sur un exemple chiffré que tu peux refaire à la main, comme tu déroulerais un programme ligne par ligne. Aucun terme n'est utilisé avant d'avoir été défini à sa première rencontre. Et chaque notion abstraite porte une analogie de la vie courante — ton cerveau retient les histoires, pas les symboles.

Surtout : tes maths s'apprendront ici comme tu as appris à coder — **en les exécutant**. Chaque partie se termine par des exercices où tu calcules toi-même, à la main ou dans un script. Un softmax que tu as calculé une fois ne t'intimide plus jamais. Les parties VIII, IX et X parlent même ta langue maternelle : protocoles, JVM, threads, performance — c'est du génie logiciel, ton terrain. Les parties VI et VII, elles, t'ouvrent les réseaux de neurones par l'intérieur, doucement, brique par brique.

Un mot enfin : ne confonds jamais « novice en maths » et « incapable ». Le papier « Attention Is All You Need » qui a lancé toute l'ère des LLM tient en une poignée d'opérations — produits scalaires, additions, exponentielles. Rien que tu ne saches déjà faire avec une calculette. Ce qui t'a manqué jusqu'ici, ce n'est pas le talent : c'est quelqu'un pour te montrer que c'était à ta portée. C'est exactement le travail de ce livre.

## Le pacte d'honnêteté

Avant qu'on plonge, un pacte entre nous, le même que dans le volume 1 mais encore plus strict — parce qu'au niveau expert, l'erreur coûte cher :

- **Aucun chiffre inventé.** Tous les nombres qui concernent Jing-Embed viennent de mesures réelles, datées et reproductibles (scripts/bench.js, journal du projet). Quand un ordre de grandeur est générique, c'est dit. Quand un nombre manque, le texte dit « à vérifier » au lieu d'en inventer un.
- **« À vérifier » est un outil, pas un aveu de faiblesse.** Les meilleurs ingénieurs du monde l'utilisent tous les jours. L'affirmation non sourcée, elle, est une dette qui se paie toujours.
- **Un point sensible, dit une fois pour toutes** : tu as cité « Fable 5.2 » comme référence d'une menace offensive avancée assistée par IA. À la date de rédaction de ce volume, **son existence et ses capacités n'ont pas été vérifiées** par recherche web — cette vérification est prévue pour une discussion ultérieure. Dans la Partie XI, ce nom est donc toujours présenté comme « cité par l'utilisateur, statut à vérifier », jamais comme un fait établi. C'est exactement la discipline que ce volume t'apprend : distinguer ce qu'on sait, ce qu'on croit, et ce qu'on doit vérifier.
- **Les papiers cités existent.** Les références bibliographiques sont des travaux réels du domaine ; aucune URL n'est inventée. Si un jour tu trouves une référence introuvable, dis-le-moi : on la corrige ensemble.

## Comment lire ce volume

Les trois règles d'or du volume 1 restent : pas de lecture d'une traite, manipule plus que tu ne lis, pose tes questions sans honte. J'y ajoute la règle de l'expert :

**Vérifie tout.** Chaque fois qu'une partie avance un chiffre sur le projet, reprends la mesure toi-même. Chaque fois qu'elle décrit un mécanisme, cherche à le voir à l'œuvre — un log, un profileur, une sortie de modèle. L'expert n'est pas celui qui sait beaucoup : c'est celui qui a vérifié beaucoup. Ce volume te donne les clés ; la porte, c'est toi qui l'ouvres.

À la fin de ce livre, tu ne sauras pas seulement **que** Jing-Embed est rapide, solide et sécurisé — tu sauras **pourquoi**, **comment le prouver**, et **comment faire encore mieux**. C'est le niveau où l'on ne suit plus les décisions des autres : on les prend.

Bonne montée, poto. On se retrouve en haut. 🐋

---

> À retenir : ce volume te mène du héros à l'expert mondial en ouvrant les mécanismes que le volume 1 laissait fermés ; tout s'ancre dans Jing-Embed réel, avec ses mesures vraies ; le pacte d'honnêteté est non négociable — aucun chiffre inventé, « à vérifier » assumé, références réelles ; « Fable 5.2 » reste à statut « citée par l'utilisateur, existence à vérifier » tant qu'une recherche web ne l'a pas confirmée ; la règle de l'expert : vérifie tout, toi-même.

Mini-lexique :
- volume 1 : le Grand Guide, de zéro à héros, déjà publié
- volume 2 : ce livre, de héros à expert mondial
- pacte d'honnêteté : l'engagement de ne jamais inventer un chiffre ni une référence
- « à vérifier » : le marqueur de l'affirmation non encore confirmée — un outil d'expert, pas une faute
---
