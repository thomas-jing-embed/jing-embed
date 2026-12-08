# Partie VI — À l'intérieur des transformeurs et de bge-m3

Bienvenue dans le volume 2, poto. Jusqu'ici, tu sais utiliser bge-m3 : du texte entre dans ton serveur, 1 024 nombres sortent, et le cosinus fait le reste — 0,81 entre une phrase française et sa traduction, 0,41 face à un mot hors sujet. Cette partie te fait passer de l'autre côté du capot : tu vas découvrir ce qui se passe entre la phrase que tu envoies et le vecteur que tu reçois — sous-mots, couches, attention, pooling — et comprendre pourquoi une requête seule prend environ 134 millisecondes. Au bout du chemin, Thomas, tu pourras ouvrir le papier de bge-m3 et suivre ses équations sans te perdre. On y va, couche par couche.

---

## 1. Pourquoi démonter la boîte noire

**Objectifs :** comprendre ce qu'est une boîte noire et ce que l'on gagne à l'ouvrir ; voir comment la théorie répond à trois besoins concrets — choisir un modèle, déboguer un serveur, lire un papier ; et relier chaque chiffre réel de Jing-Embed à une explication qui viendra dans les chapitres suivants.

Une boîte noire, c'est un système dont tu connais l'entrée et la sortie, mais pas l'intérieur. Pour toi, bge-m3 est une boîte noire parfaite : tu envoies « la baleine plonge », tu reçois 1 024 nombres. Beaucoup de développeurs s'arrêtent là, et ils ont tort : ouvrir la boîte noire sépare celui qui subit les choix de l'outil de celui qui les comprend.

D'abord, choisir un modèle. Une fiche de modèle dit des choses comme « 1 024 dimensions », « vocabulaire de 250 000 sous-mots », « jusqu'à 8 192 tokens ». Si ces mots sont du chinois pour toi, tu choisiras au hasard. Après cette partie, tu sauras que « 1 024 dimensions » décrit la largeur des couches, que « 250 000 sous-mots » décrit le vocabulaire du tokenizer, et que « 8 192 tokens » décrit la longueur maximale d'un texte : les fiches de modèles se liront comme un journal.

Ensuite, déboguer. Ton serveur refuse de démarrer, renvoie un cosinus bizarre, ou met des secondes à répondre sous charge. Sans théorie, tu redémarres et tu pries ; avec elle, tu lis les logs avec un plan : le tokenizer a-t-il produit les bons ids ? Le modèle est-il chargé en mémoire ? Le batching fait-il son travail ? La Partie IV t'a appris à lire le code ; cette partie t'apprend à lire ce que le code exécute.

Enfin, lire les papiers. Le but affiché du volume 2 : ouvrir « BGE M3-Embedding » (Chen et al., 2024) et suivre les équations. Les papiers n'écrivent pas en prose : ils écrivent en équations, et chaque équation suppose que tu connais la brique précédente. Après cette partie, tu connaîtras les briques — attention, softmax, normalisation, objectifs d'entraînement — et les équations deviendront des résumés de choses que tu sais faire à la main.

Et tout cela colle à nos chiffres réels : 1 024 dimensions = la largeur des couches de bge-m3 ; ~570 Mo en int8 = ces couches compressées quatre fois par rapport au fp32 (~2,3 Go) ; 134 ms pour une requête seule = 24 couches de calcul sur un texte d'environ 28 tokens, sur un processeur classique.

On ne va pas refaire toutes les mathématiques du domaine : le but est de reconnaître chaque brique dans une équation, dans un log ou dans une fiche de modèle — la différence entre le pilote et le mécanicien.

> À retenir :

- Ouvrir la boîte noire n'est pas un luxe : c'est ce qui permet de choisir, déboguer et lire la recherche.
- Les chiffres des fiches de modèles (dimensions, vocabulaire, longueur) deviennent limpides avec un peu de théorie.
- Nos chiffres à nous — 1 024 dimensions, ~570 Mo en int8, 134 ms — ont chacun leur explication dans cette partie.
- Le but n'est pas de tout redémontrer, mais de reconnaître chaque brique quand on la croise.

**Mini-lexique :**

- boîte noire : système dont on connaît l'entrée et la sortie, pas l'intérieur
- fiche de modèle : document qui décrit un modèle (taille, dimensions, langues, limites)
- papier de recherche : article scientifique qui décrit une méthode et ses résultats
- équation : résumé mathématique d'une relation, le langage des papiers
- étage (d'un système) : niveau précis de la chaîne de traitement où chercher une cause

---

## 2. Du mot au nombre : les embeddings de mots

**Objectifs :** découvrir l'ancêtre des embeddings modernes — word2vec ; comprendre comment des vecteurs de mots apprennent le sens à partir des contextes ; et mesurer leurs limites, qui expliquent pourquoi les transformeurs existent.

L'idée « un mot = un vecteur » n'est pas née avec bge-m3 : elle date d'environ 2013, avec word2vec (Mikolov et al., 2013). Comprendre sa logique éclaire tout le reste.

L'intuition de départ tient en une phrase : un mot se définit par ses fréquentations. « Baleine » apparaît entouré d'« océan », « plonger », « mammifère » ; « pain » entouré de « boulanger », « farine ». Si deux mots apparaissent dans les mêmes contextes, ils ont probablement des sens voisins — c'est l'hypothèse distributionnelle, le socle de la linguistique informatique depuis les années 1950. Pas besoin de dictionnaire : le contexte suffit.

word2vec transforme cette intuition en apprentissage, par un jeu à trous : on donne au modèle une petite fenêtre de texte, et il doit soit deviner le mot central à partir de ses voisins (variante CBOW), soit l'inverse — deviner les voisins à partir du mot central (variante skip-gram). Le modèle commence avec des vecteurs au hasard, se trompe, corrige, et recommence des milliards de fois : à la fin, les mots qui partagent leurs contextes ont convergé vers des vecteurs proches.

L'analogie : deux personnes qui lisent les mêmes livres et fréquentent les mêmes amis finissent par se ressembler, même sans s'être rencontrées. Le résultat est l'espace de sens de la Partie II, avec ses propriétés étonnantes : les vecteurs de « roi » et « reine » diffèrent à peu près comme ceux de « homme » et « femme », au point qu'on peut calculer « roi - homme + femme ≈ reine ». La Partie II t'a montré le cadastre de la ville ; word2vec en est l'arpenteur.

Mais word2vec a une limite de taille, et c'est elle qui justifie tout le reste de cette partie : un mot, un vecteur, pour toujours. « Avocat » — le fruit et la profession — n'a droit qu'à un seul vecteur, compromis entre ses deux sens ; « la baleine plonge » et « la baleine est échouée » utilisent le même vecteur pour « baleine », alors que les deux phrases ne racontent pas la même chose. Le vecteur est figé : appris une fois, hors contexte.

Or le sens d'un mot dépend du contexte, toujours : « banque » ne veut pas dire la même chose dans « banque centrale » et « banque de la Seine ». Un mot n'est pas une île, c'est un acteur qui change de rôle selon la scène. C'est exactement ce que les transformeurs résolvent : au lieu d'un vecteur fixe par mot, ils recalculent un vecteur par mot, à chaque phrase, en regardant tous les autres. Les embeddings de bge-m3 sont les héritiers directs de cette idée, avec le contexte en plus : les chapitres 4 et 5 montrent comment.

> À retenir :

- Un mot se définit par ses contextes : c'est l'hypothèse distributionnelle.
- word2vec apprend des vecteurs de mots en jouant à deviner un mot à partir de ses voisins, ou l'inverse.
- L'espace obtenu encode des relations (roi - homme + femme ≈ reine) — observées, en ordre de grandeur.
- Sa limite : un mot = un vecteur figé, alors que le sens dépend du contexte.

**Mini-lexique :**

- hypothèse distributionnelle : idée qu'un mot se définit par les contextes où il apparaît
- word2vec : famille de méthodes (2013) qui apprennent un vecteur fixe par mot
- CBOW : variante qui devine le mot central à partir de ses voisins
- skip-gram : variante qui devine les voisins à partir du mot central
- polysémie : fait qu'un mot a plusieurs sens selon le contexte

---

## 3. La tokenization XLM-R en profondeur

**Objectifs :** comprendre pourquoi l'on découpe les textes en sous-mots ; dérouler BPE pas à pas sur un exemple français ; voir comment SentencePiece l'adapte au chinois ; connaître le vocabulaire d'environ 250 000 sous-mots de bge-m3 et ses tokens spéciaux ; et comprendre pourquoi le tokenizer de Jing-Embed doit produire exactement les mêmes ids que l'entraînement.

### 3.1 Pourquoi des sous-mots ?

Le tokenizer est la porte d'entrée du modèle : c'est lui qui décide ce que le modèle « voit ». Pourquoi ne pas utiliser les mots entiers ? Un dictionnaire de mots entiers compterait des millions d'entrées, une par forme (« baleine », « baleines », « baleinier »…), et il resterait toujours des mots inconnus — nom propre, néologisme, faute de frappe.

La solution : découper en sous-mots, des morceaux qui se combinent comme des Lego. Un mot rare se décompose en pièces connues — « baleinier » devient peut-être « baleine » + « ier » — et un mot totalement inconnu peut presque toujours se décomposer en caractères, avec le token <unk> comme filet. Le compromis est superbe : un vocabulaire de taille raisonnable qui couvre tous les textes possibles.

Deux papiers fondateurs : BPE (Sennrich, Haddow et Birch, 2016) et SentencePiece, qui rend l'idée indépendante de la langue (Kudo et Richardson, 2018). C'est SentencePiece que bge-m3 utilise : le fichier de son tokenizer s'appelle sentencepiece.bpe.model, croisé à la Partie II.

### 3.2 BPE : l'algorithme, pas à pas

BPE signifie Byte Pair Encoding. Le principe : on part des caractères, et l'on fusionne, encore et encore, la paire de symboles la plus fréquente. On découpe un grand corpus en caractères en marquant la fin des mots, on compte les paires adjacentes, on fusionne la plus fréquente, on recommence — des dizaines de milliers de fois. Exemple à la main :

```text
Corpus : « baleine » ×5, « baleines » ×2, « plonge » ×4 (</w> marque la fin d'un mot)
b a l e i n e </w>      b a l e i n e s </w>      p l o n g e </w>
Fusion 1 : e + </w>     9 occurrences (5 + 4)          → « e</w> »
Fusion 2 : b + a        7 occurrences (5 + 2)          → « ba »
Fusion 3 : a + l        7 occurrences                  → « bal »
Fusion 4 : l + e        7 occurrences                  → « bale »
Fusion 5 : e + i        7 occurrences                  → « balei »
Fusion 6 : i + n        7 occurrences                  → « balein »
Fusion 7 : n + e        7 occurrences                  → « baleine »
Fusion 8 : baleine + e</w>   5 occurrences             → « baleine</w> »
Fusion 9 : p + l        4 occurrences                  → « pl »
... et ainsi de suite, jusqu'à « plonge</w> », puis des dizaines de milliers de fusions sur un vrai corpus.
```

Les fusions 2 à 7 ont reconstruit « baleine » morceau par morceau, parce que c'était la séquence la plus fréquente du corpus. Sur un corpus réel, « baleine » devient un token unique, la marque du pluriel « s » garde souvent son token, et un mot rare comme « baleinière » reste découpé en morceaux connus.

Et le chinois, qui n'a pas d'espaces ? SentencePiece traite le texte comme un flux brut de caractères : si « 鲸维 » (jing-wei, la baleine des dimensions) est fréquent dans les données d'entraînement, il deviendra un token unique ; sinon, il restera « 鲸 » + « 维 ». Autre détail malin : SentencePiece remplace l'espace par un caractère visible (noté ▁), pour que le découpage reste réversible — les découpages exacts, tu les vérifieras à l'exercice du chapitre 10.

Précision d'honnêteté : SentencePiece existe en plusieurs variantes (BPE, unigram) ; la variante exacte de XLM-R est un point d'implémentation à vérifier.

### 3.3 Le vocabulaire de bge-m3 et les tokens spéciaux

Le vocabulaire du tokenizer de bge-m3, hérité de XLM-RoBERTa, compte environ 250 000 sous-mots — un ordre de grandeur du domaine, et le vocabulaire réellement utilisé par bge-m3 (le fichier du modèle en liste 250 002 entrées, comme la Partie IV l'a déjà noté). Chaque sous-mot a un numéro, son id : la ligne du dictionnaire que le modèle consulte à chaque token.

S'y ajoutent quelques tokens spéciaux : le premier, en tête de chaque texte, joue le rôle du CLS de la Partie II — chez XLM-R il se note <s>, et c'est son vecteur qui résumera la phrase au pooling (chapitre 6). Un second, </s>, est le séparateur de fin : le SEP de la famille BERT. Viennent ensuite <pad> pour le bourrage, <unk> pour l'inconnu, et <mask> pour l'entraînement. Leurs ids exacts sont un détail à vérifier ; ce qui compte, c'est le rôle de chacun, et la position 0 du premier token.

### 3.4 Pourquoi les ids doivent être exacts — et le flux réel de Jing-Embed

Conséquence la plus concrète : le découpage doit produire exactement les mêmes ids que ceux de l'entraînement, car l'id d'un token est le numéro de sa ligne dans la grande table des plongements du modèle (chapitre 4). Si ton tokenizer découpe « baleine » en deux tokens au lieu d'un, ou décale d'un cran l'id de « 鲸 », le modèle lit la mauvaise ligne et calcule avec le mauvais vecteur : un embedding faux est une erreur silencieuse, déguisée en succès.

Comme deux radioamateurs dont les codebooks diffèrent d'une ligne, un tokenizer qui décale un id transforme la phrase en bruit — c'est pour cela que Jing-Embed n'écrit pas le sien : la bibliothèque DJL tokenizers (0.40.0) charge le fichier livré avec le modèle, ce fameux sentencepiece.bpe.model, et reproduit les mêmes ids que l'entraînement.

Et voilà le flux complet dans ton serveur : le texte arrive, DJL le découpe et produit deux listes — les ids et le masque d'attention, qui indique quelles positions sont de vrais tokens. Ces deux listes deviennent deux tenseurs, input_ids et attention_mask, les entrées que ONNX Runtime attend. Le masque est essentiel dès qu'on regroupe plusieurs textes en un lot — le quotidien du dynamic batching : les textes sont complétés avec <pad>, et le masque dit à l'attention d'ignorer le bourrage. Texte → ids → tenseurs : zéro magie.

> À retenir :

- Les sous-mots permettent un vocabulaire compact qui couvre tous les textes, même inconnus.
- BPE fusionne la paire de symboles la plus fréquente, des dizaines de milliers de fois, en partant des caractères.
- SentencePiece travaille sur un flux brut de caractères : idéal pour le chinois, qui n'a pas d'espaces.
- Des ids faux = des embeddings faux, sans aucun message d'erreur : le tokenizer doit reproduire exactement l'entraînement.

**Mini-lexique :**

- sous-mot : morceau de mot qui sert de pièce de base au vocabulaire
- BPE : algorithme qui fusionne la paire de symboles la plus fréquente
- SentencePiece : outil de tokenization indépendant de la langue, utilisé par XLM-R
- vocabulaire : liste des symboles connus, chacun avec son id
- token spécial : symbole réservé à un rôle (<s>, </s>, <pad>…), hors données
- masque d'attention : liste indiquant quelles positions sont de vrais tokens
- tenseur : tableau de nombres, le format d'entrée et de sortie des modèles

---

## 4. Les briques d'une couche : plongements, positions, attention multi-têtes

**Objectifs :** suivre le trajet d'un id jusqu'à un vecteur de token ; comprendre les plongements de position ; dérouler l'attention à la main — requêtes, clés, valeurs, produit scalaire mis à l'échelle, softmax — et saisir pourquoi l'on divise par la racine de d_k ; découvrir les têtes multiples et le mot RoPE.

### 4.1 Des ids aux vecteurs : plongements et positions

Notre phrase est devenue une liste d'ids, disons six tokens. Chaque id est converti en vecteur par un geste de bibliothécaire : le modèle contient une grande table, la matrice de plongements, avec environ 250 000 lignes et 1 024 colonnes. L'id donne le numéro de ligne ; on recopie cette ligne — et c'est pour cela que des ids faux donnaient des vecteurs faux.

Ce vecteur décrit le token seul, hors contexte : le descendant direct de word2vec. Mais il manque l'ordre : « Le pêcheur a mangé la baleine » et « la baleine a mangé le pêcheur » contiennent exactement les mêmes tokens. On ajoute donc le plongement de position : la famille BERT — et XLM-R avec elle — apprend un vecteur par position possible, qu'on additionne au plongement du token. Le même mot à deux endroits différents reçoit deux vecteurs différents.

Un mot sur RoPE, que tu croiseras partout : la méthode de positions relatives apparue après XLM-R (Su et al., 2021, l'article « RoFormer »), qui fait « tourner » les vecteurs d'un angle proportionnel à leur position ; la famille LLaMA l'utilise. Précision d'honnêteté : XLM-R, plus ancien, utilise des positions absolues apprises, à la manière de BERT — si une fiche précise dit autre chose, vérifie.

### 4.2 L'attention : la grande conversation

Maintenant, la brique qui a tout changé, celle du papier fondateur « Attention Is All You Need » (Vaswani et al., 2017) : l'attention. Le vecteur d'un token ne sait rien des autres, or le sens de « la » dépend de « baleine » : chaque token doit aller consulter les autres.

L'idée est une conversation de salle de réunion : chaque token fabrique trois vecteurs, grâce à trois transformations apprises — la requête Q (« ce que je cherche chez les autres »), la clé K (« ce que j'affiche pour qu'on me trouve »), la valeur V (« ce que je raconte une fois qu'on m'écoute »).

Le calcul tient en trois lignes. Pour chaque token : on compare sa requête aux clés de tous les tokens avec un produit scalaire — la mesure d'accord de la Partie II —, on transforme ces scores en poids avec un softmax (positifs, somme 1), puis on fait la somme des valeurs, pondérée par ces poids :

```text
score(i, j)  = (Q_i · K_j) / racine(d_k)                le produit scalaire, mis à l'échelle
poids(i, j)  = exp(score(i, j)) / somme_j(exp(score(i, j)))   le softmax
nouveau_vecteur(i) = somme_j( poids(i, j) × V_j )       la moyenne pondérée des valeurs
```

Le softmax mérite qu'on s'y arrête, car tu le reverras partout : il prend des scores quelconques, passe chacun par l'exponentielle — qui écrase les petits et amplifie les grands — puis divise par le total. Sur 2, 1 et 0,5, on obtient environ 0,63, 0,23 et 0,14 : le plus fort gagne, mais pas tout.

Reste le mystère de la racine de d_k : le produit scalaire de deux vecteurs de grande dimension a tendance à être grand, car il cumule les hasards de toutes les composantes. Sans correction, les scores seraient énormes, le softmax saturerait — des poids à 0,9999 et 0,0001 — et l'apprentissage perdrait son signal. En divisant par la racine de la dimension, on garde un softmax « doux » et informatif : le genre de détail qui tue un papier si on le saute.

### 4.3 Plusieurs têtes, plusieurs regards

Si l'on s'arrêtait là, chaque token n'aurait qu'un seul regard, alors qu'une phrase contient plusieurs relations à la fois — grammaire, pronoms, sujet, objet. La solution : multiplier les regards. Le modèle calcule non pas un triplet Q/K/V, mais plusieurs en parallèle — 16 têtes chez bge-m3, comme la Partie IV l'a déjà compté — chacune avec ses propres transformations. Chaque tête produit son vecteur, on les concatène, et le tout repart dans la couche. L'analogie : un comité de 16 experts qui écoutent la même réunion, chacun attentif à une chose — la spécialisation exacte de chaque tête émerge de l'entraînement.

Un ordre de grandeur pour finir : sur un texte de 28 tokens — la longueur typique de nos textes de test — chaque token se compare aux 28 autres : 28 × 28 = 784 scores par tête, fois 16 têtes, environ 12 500 scores par couche ; sur 24 couches, environ 300 000 scores par texte. C'est cette masse de petits calculs que ton processeur exécute en 134 millisecondes.

> À retenir :

- L'id d'un token sélectionne une ligne de la matrice de plongements : son vecteur hors contexte.
- Les plongements de position (appris chez XLM-R) ajoutent l'information d'ordre ; RoPE est la méthode relative venue ensuite.
- L'attention compare chaque requête Q aux clés K, pèse les valeurs V par un softmax, et fait la moyenne pondérée.
- 16 têtes = 16 regards parallèles, concaténés : la phrase est vue sous tous ses angles.

**Mini-lexique :**

- matrice de plongements : grande table de vecteurs, une ligne par token du vocabulaire
- plongement de position : vecteur appris qui code la position d'un token dans la phrase
- RoPE : codage de positions relatives par rotation, utilisé par les modèles récents
- requête / clé / valeur : les trois rôles que chaque token joue dans l'attention
- softmax : fonction qui transforme des scores en poids positifs de somme 1
- tête d'attention : un regard parallèle, avec ses propres Q/K/V

---

## 5. Le reste de la couche : FFN, GELU, LayerNorm, connexions résiduelles

**Objectifs :** compléter la couche du transformeur avec les quatre briques restantes ; comprendre le rôle de chacune par une analogie ; et saisir pourquoi empiler 24 couches produit de la profondeur sémantique.

L'attention est la star, mais une couche contient d'autres briques, tout aussi indispensables — leur ordre exact varie d'un modèle à l'autre.

**Le FFN : la réflexion personnelle.** Après la conversation collective de l'attention, chaque token passe par un petit réseau personnel, le FFN. Là où l'attention mélange les tokens, le FFN travaille chacun dans son coin : il projette le vecteur dans un espace plus large — souvent quatre fois plus large, un ordre de grandeur de la famille BERT, à vérifier pour XLM-R — applique une non-linéarité, puis re-projette vers les 1 024 dimensions de départ. Analogie : la réunion terminée, chacun rentre chez soi réfléchir seul et prendre ses notes. Le FFN porte l'essentiel des paramètres — donc une bonne part de tes ~570 Mo.

**GELU : la porte qui s'ouvre en douceur.** La non-linéarité du FFN s'appelle GELU (Hendrycks et Gimpel, 2016), et sans elle tout s'effondre : si chaque couche ne faisait que des additions et des multiplications — des transformations linéaires —, empiler 24 couches ne servirait à rien, car 24 transformations linéaires d'affilée équivalent à une seule. La non-linéarité est la charnière qui donne à la pile son pouvoir. GELU est la version « arrondie » du bon vieux ReLU, qui coupe brutalement tout ce qui est négatif : interrupteur contre variateur.

**LayerNorm : l'accordeur.** Après ces transformations, les nombres dérivent : certains vecteurs s'envolent, d'autres s'écrasent. LayerNorm (Ba et al., 2016) remet de l'ordre : pour chaque token, elle recentre ses 1 024 composantes (moyenne nulle) et les réétale (écart-type unitaire), puis applique un facteur d'échelle appris. Analogie : avant chaque mouvement, le chef d'orchestre demande à chacun de se réaccorder sur le même diapason — sinon, après 24 mouvements, plus personne ne joue dans la même tonalité.

**Les connexions résiduelles : la voie de secours.** Chaque sous-bloc reçoit une entrée, produit une transformation, et l'on additionne les deux : sortie = entrée + transformation (He et al., 2016). Analogie : un comité de relecture qui ne réécrit jamais le texte, mais propose des corrections ajoutées au brouillon ; si une correction est mauvaise, le brouillon d'origine reste lisible en dessous. Ce chemin direct rend entraînables les réseaux très profonds, nos 24 couches comprises.

**L'empilement : pourquoi 24 fois, ça change tout.** Chaque couche fait circuler l'information entre tokens (attention, 16 têtes), puis raffine chaque token (FFN), sous contrôle (LayerNorm) et avec filet (résiduels). À chaque étage, les vecteurs gagnent en abstraction : les premières couches observent des régularités locales — orthographe des sous-mots, grammaire de surface —, les dernières des notions globales — qui fait quoi, de quoi parle la phrase. Ces observations restent des tendances, pas des lois ; retiens l'image : la profondeur transforme le temps de calcul en compréhension.

> À retenir :

- Le FFN travaille chaque token isolément et porte l'essentiel des paramètres du modèle.
- Sans non-linéarité (GELU), empiler des couches ne servirait à rien : 24 étages linéaires n'en font qu'un.
- LayerNorm réaccorde les vecteurs à chaque étage pour garder des valeurs saines.
- Les connexions résiduelles (sortie = entrée + transformation) rendent les réseaux profonds entraînables.

**Mini-lexique :**

- FFN : petit réseau personnel de chaque token, la « réflexion » après la conversation
- non-linéarité : la charnière qui donne à l'empilement son pouvoir
- ReLU : non-linéarité brutale qui coupe les valeurs négatives
- GELU : ReLU adouci, utilisé dans la famille BERT/XLM-R
- LayerNorm : recentrage et réétalement des vecteurs, avec échelle apprise
- connexion résiduelle : addition de l'entrée à la sortie d'un bloc, la voie de secours

---

## 6. De la dernière couche à l'embedding final

**Objectifs :** comprendre le pooling CLS et ce que fait réellement l'export ONNX de bge-m3 ; savoir pourquoi l'on normalise en norme L2 ; retrouver pourquoi le cosinus égale le produit scalaire après normalisation ; et relire le smoke test 0,81 / 0,41 à la lumière de toute la chaîne.

À la sortie de la couche 24, nous avons un vecteur de 1 024 nombres par token, enrichi du contexte. L'API doit renvoyer un seul vecteur par texte : il faut condenser, et c'est le pooling.

**Le pooling CLS : le secrétaire de séance.** La solution de la famille BERT : garder le vecteur du premier token, celui du <s> — le CLS de la Partie II. Pourquoi lui ? Parce qu'il a passé les 24 couches à écouter tout le monde : dès la première couche, il pouvait regarder tous les autres tokens, et il a été entraîné pour résumer. C'est le secrétaire de séance : il ne dit rien, note tout, et son carnet résume la réunion. D'autres modèles préfèrent le mean pooling — la moyenne des vecteurs de tous les tokens. bge-m3 utilise le pooling CLS.

**Ce que fait réellement l'export ONNX du projet.** Une précision qui t'évitera des confusions : dans l'export ONNX que Jing-Embed exécute, la sortie dense — dense_vecs — est déjà le résultat du pooling CLS, déjà normalisée L2. Le fichier du modèle livre directement l'embedding final, prêt à comparer. Ton serveur lit cette sortie et la renvoie telle quelle — la normalisation de précaution du code ne change rien à un vecteur déjà normalisé, puisque diviser par une norme qui vaut déjà 1 laisse le vecteur intact. C'est un contrat entre l'export et le serveur : si un jour tu changes de modèle, la première question est « que contient sa sortie dense ? ».

**Pourquoi normaliser L2.** Tu connais la normalisation L2 depuis la Partie II : on divise le vecteur par sa norme pour qu'il mesure exactement 1. La comparaison d'abord : le cosinus divise déjà par les normes ; si elles valent 1, cette division disparaît, et le cosinus se réduit au simple produit scalaire — 1 024 multiplications et une addition, le calcul le plus court du métier. La stabilité ensuite : tout le monde travaille dans un espace uniforme, où seules les directions comptent. Géométriquement, les embeddings vivent sur la sphère de rayon 1 d'un espace à 1 024 dimensions — l'hypersphère — et « textes proches » signifie « points voisins sur la sphère » :

```text
cosinus(u, v) = (u · v) / (||u|| × ||v||)      la définition vue à la Partie II
si ||u|| = 1 et ||v|| = 1, alors cosinus(u, v) = u · v      le cadeau de la normalisation
```

**La relecture du smoke test.** Reprends le premier test réel avec tes nouvelles lunettes : la phrase française est découpée par SentencePiece — ids exacts, sinon tout s'effondre —, les ids deviennent des vecteurs, les 24 couches les enrichissent du contexte, le vecteur du <s> résume le tout, l'export le normalise, et le serveur renvoie 1 024 nombres. Même voyage pour la traduction anglaise et pour « pain ». Résultat mesuré : 0,81 entre la phrase et sa traduction, 0,41 avec « pain » — des mots entièrement différents, dans deux langues, pointent presque dans la même direction. Ce 0,81 n'est pas du marketing : c'est la signature de toute la chaîne, mesurée sur la version int8.

> À retenir :

- Le pooling CLS garde le vecteur du premier token, le secrétaire qui résume la phrase.
- Dans l'export ONNX du projet, dense_vecs est déjà poolé CLS et normalisé L2 : le serveur lit le résultat final.
- Après normalisation L2, le cosinus se réduit au produit scalaire : le calcul le plus court du métier.
- 0,81 / 0,41 : la signature de toute la chaîne — tokenizer, 24 couches, pooling, normalisation.

**Mini-lexique :**

- pooling : opération qui condense plusieurs vecteurs en un seul
- pooling CLS : garder le vecteur du premier token, entraîné à résumer
- mean pooling : faire la moyenne des vecteurs de tous les tokens, l'alternative
- dense_vecs : nom de la sortie dense de l'export ONNX du projet
- norme L2 : longueur d'un vecteur, racine carrée de la somme des carrés
- hypersphère : la sphère de rayon 1 dans un espace à beaucoup de dimensions

---

## 7. Comment on apprend tout ça

**Objectifs :** comprendre les objectifs d'entraînement derrière les modèles — le MLM de BERT, les objectifs contrastifs façon SimCSE, la distillation d'auto-connaissance de bge-m3 ; et saisir la notion de langue de travail multilingue de XLM-R.

Tout ce que tu viens de lire — les couches, l'attention, le pooling — n'est que l'architecture. L'autre moitié, c'est l'apprentissage : comment ces 24 couches de nombres sont-elles arrivées à produire du sens ? Rappelle-toi la Partie II : l'entraînement ajuste les paramètres une fois, l'inférence se contente de les exécuter. Ton serveur ne fait que la seconde.

**MLM : le jeu des trous.** Le premier objectif vient de BERT (Devlin et al., 2019) : le MLM, masked language modeling. On cache au hasard environ 15 % des tokens d'une phrase — remplacés par <mask> — et le modèle doit deviner les mots cachés. Pour y arriver, il doit lire tout le contexte, gauche et droite à la fois : c'est ton exercice de texte à trous — remplir n'importe quel trou d'un texte jamais vu démontre qu'on comprend la langue, pas qu'on l'a mémorisée. Et pendant ce jeu, le token <s> apprend à résumer la phrase, car résumer aide à deviner : le secrétaire de séance du chapitre 6 est né de ce jeu-là.

**Les objectifs contrastifs : mêmes sens, même quartier.** Le MLM donne des représentations de qualité, mais ne garantit pas que « baleine » et « whale » aient des vecteurs proches. C'est le travail des objectifs contrastifs : on prend des paires de textes de même sens — une phrase et sa paraphrase, sa traduction, ou la même phrase passée deux fois avec un peu de hasard différent, l'astuce minimaliste de SimCSE (Gao, Yao et Chen, 2021) — et l'on rapproche leurs vecteurs, tout en éloignant les textes sans rapport. C'est le « même sens = même quartier » de la Partie II, dont le résultat mesuré est notre 0,81.

**XLM-R : une langue de travail pour une centaine de langues.** Comment un seul modèle couvre-t-il le français, l'anglais et le chinois ? XLM-R (Conneau et al., 2020), la base de bge-m3, a été pré-entraîné sur une centaine de langues à la fois, avec un vocabulaire commun — les ~250 000 sous-mots servent toutes les langues. Le MLM se joue en cent langues, et les textes parallèles font le reste : quand la phrase française et sa traduction anglaise apparaissent côte à côte, le modèle apprend qu'elles doivent atterrir au même endroit — ce socle commun, c'est lui qui explique pourquoi ta question française retrouve un document anglais.

**La distillation d'auto-connaissance de bge-m3.** Dernier étage de la recette (Chen et al., 2024), sans sur-promettre : la distillation fait apprendre à un modèle élève, plus petit, les réponses d'un modèle enseignant, plus grand. Chez bge-m3, l'« auto » signifie que les enseignants appartiennent à la même famille : l'élève apprend à produire d'un coup les trois représentations — dense, sparse, ColBERT (chapitre 8) — en s'alignant sur des enseignants spécialisés dans chacune. Les chiffres exacts sont dans le papier : le genre de chose que tu sais maintenant y lire.

> À retenir :

- Le MLM cache environ 15 % des tokens et force le modèle à lire tout le contexte — le texte à trous de l'IA.
- Les objectifs contrastifs rapprochent les mêmes sens et éloignent les autres : d'où le 0,81.
- XLM-R a pré-entraîné une langue de travail commune sur une centaine de langues.
- La distillation fait apprendre à un petit modèle les réponses d'un grand ; bge-m3 la pratique entre modèles de sa famille.

**Mini-lexique :**

- MLM : jeu qui consiste à deviner des tokens masqués à partir du contexte
- masquage : remplacement d'environ 15 % des tokens par <mask> pendant l'entraînement
- objectif contrastif : entraînement qui rapproche les paires de même sens, éloigne le reste
- texte parallèle : traduction alignée, le pont entre les langues
- langue de travail : socle commun où une centaine de langues partagent un vocabulaire
- distillation : transfert des réponses d'un modèle enseignant vers un modèle élève

---

## 8. bge-m3, les trois fonctions

**Objectifs :** comprendre précisément les trois représentations de bge-m3 — dense, sparse, ColBERT ; savoir ce que contiennent les sorties sparse_vecs et colbert_vecs de l'export ONNX du projet ; découvrir leurs cas d'usage — hybride, RRF, recherche multilingue — ; et situer la multi-granularité jusqu'à 8 192 tokens, avec un mot sur Matryoshka.

La Partie II t'a présenté les trois super-pouvoirs d'un trait ; maintenant que tu connais les couches qui les produisent, on peut aller au fond : une passe dans les 24 couches fabrique, en même temps, les trois représentations — trois sorties, un seul calcul.

| Sortie | Contenu | Point fort | Point faible |
|---|---|---|---|
| dense_vecs | Un vecteur de 1 024 nombres par texte | Le sens, à travers les langues | Les termes exacts et rares |
| sparse_vecs | Des poids pour les ~250 000 sous-mots, quasi tous nuls | Les termes exacts, les codes | Ne traverse pas les langues |
| colbert_vecs | Un vecteur de 1 024 nombres par token | La précision token à token | La mémoire, un vecteur par token |

**Dense : le sens, condensé.** C'est la sortie que tu connais : un vecteur de 1 024 nombres par texte, poolé CLS et normalisé. Son point fort, le sens — paraphrase, traduction, reformulation ; son point faible, l'exactitude : un terme rare, un code produit, un nom propre presque jamais vu.

**Sparse : le lexique, pesé.** La sortie sparse ressemble à l'ancienne école — BM25, que la Partie II t'a présentée — mais en version apprise : un vecteur de la taille du vocabulaire (~250 000), presque entièrement nul, où chaque sous-mot reçoit un poids qui mesure son importance. « Le » pèse zéro, « baleine » pèse lourd. La différence avec BM25 : les poids ne sortent pas d'une formule de fréquences, ils sont calculés par le modèle — un surligneur qui a appris ce qui mérite d'être surligné. En revanche, le sparse ne traverse pas les langues : « whale » ne matchera jamais « baleine ».

**ColBERT : l'interaction tardive.** La troisième sortie vient de ColBERT (Khattab et Zaharia, 2020) : au lieu de condenser le texte, on garde un vecteur par token — les 1 024 nombres de chaque sous-mot, contextualisés par les 24 couches. La comparaison se fait token à token : chaque token de la question cherche le token du document qui lui ressemble le plus, on garde le meilleur appariement de chaque côté, et l'on additionne. C'est l'interaction tardive : question et document n'interagissent qu'à la toute fin, là où le dense résume tout dès le départ — une rencontre de délégations où chacun trouve son meilleur interlocuteur en face. C'est la représentation la plus fine, mais la plus lourde : un vecteur par token à stocker.

**Les sorties de l'export ONNX du projet.** Dans l'export que Jing-Embed exécute, les trois sortent ensemble : dense_vecs (poolé CLS et normalisé), sparse_vecs (les poids lexicaux) et colbert_vecs (un vecteur par token) — pas de sortie brute des couches cachées. L'API de ton serveur expose le dense au format OpenAI, le standard des bases vectorielles et de Dify. Les deux autres sorties sont calculées à chaque inférence ; les exposer proprement est une piste d'évolution naturelle du projet.

**Hybride, RRF, multilingue.** Le meilleur usage des trois sorties n'est pas de choisir, c'est de combiner : c'est la recherche hybride. On lance en parallèle une recherche dense et une recherche sparse, puis l'on fusionne les deux listes par RRF, la fusion de rangs réciproques : chaque résultat marque des points selon son rang dans chaque liste — premier gagne plus que dixième — et l'on additionne. Le dense apporte le sens, le sparse l'exactitude ; ensemble, ils font mieux que séparément. En multilingue : le dense traverse les langues (le 0,81 fr~en), le sparse excelle quand question et document partagent les termes, et ColBERT peut reclasser les meilleurs candidats en fin de chaîne.

**Multi-granularité, et un mot sur Matryoshka.** Dernier « multi » : la granularité. Le papier de bge-m3 (Chen et al., 2024) présente le modèle comme capable de traiter du texte court — une question de quelques tokens — jusqu'à de longs documents de 8 192 tokens. Ton serveur applique sa propre limite par défaut : jingembed.max-tokens vaut 512 — au-delà, on coupe — et l'on peut monter en connaissance de cause, car le coût de l'attention grandit avec le carré de la longueur. Matryoshka (Kusupati et al., 2022) est autre chose : une technique qui rend un vecteur « tronquable », les premières dimensions suffisant pour une précision dégradée. bge-m3 standard produit 1 024 dimensions fixes : ne confonds pas les deux, sauf documentation contraire.

> À retenir :

- Dense = le sens condensé (1 024 nombres) ; sparse = le lexique pesé (vecteur de ~250 000, quasi nul) ; ColBERT = un vecteur par token.
- L'export ONNX du projet sort les trois d'un coup : dense_vecs, sparse_vecs, colbert_vecs.
- L'API de Jing-Embed expose le dense au format OpenAI ; exposer sparse et ColBERT est une piste d'évolution.
- bge-m3 accepte jusqu'à 8 192 tokens ; le serveur coupe par défaut à 512, une limite réglable.

**Mini-lexique :**

- poids lexical : mesure apprise de l'importance d'un sous-mot dans un texte
- vecteur creux : vecteur presque entièrement nul, stocké de façon compacte
- interaction tardive : comparaison token à token à la toute fin du calcul
- hybride : combinaison de recherches dense et sparse
- RRF : fusion de listes par addition des rangs réciproques
- Matryoshka : entraînement qui rend un vecteur tronquable en dimensions

---

## 9. Ce que Jing-Embed fait (et ne fait pas) avec tout ça

**Objectifs :** délimiter précisément le rôle de ton serveur — exécuter l'inférence, livrer les sorties — et ce qu'il ne fait pas ; puis montrer trois endroits où la théorie des chapitres précédents te rend concret : lire les logs, choisir fp32 ou int8, comprendre le coût CPU.

**Ce qu'il fait.** Jing-Embed est, strictement, un exécutant d'inférence : il reçoit du texte, le découpe avec le tokenizer exact du chapitre 3, exécute les 24 couches via ONNX Runtime, lit les sorties de l'export — dense, sparse, ColBERT — et renvoie le vecteur dense au format OpenAI. Tout le reste — découper tes documents en chunks, les stocker, chercher, fusionner — appartient à la plateforme qui l'entoure (Dify, une base vectorielle, un pipeline RAG) : chacun son étage.

**Ce qu'il ne fait pas.** Aucun apprentissage ne tourne dans ton serveur : pas d'entraînement, pas de fine-tuning, pas un seul pas de descente de gradient. Les paramètres sont lus depuis le fichier du modèle et traités comme un livre imprimé : consultables, jamais modifiables — c'est pour cela que la vérification SHA-256 a tant de sens : des poids altérés, c'est la même maladie que des ids faux. Ton serveur ne ré-entraîne rien, ne stocke rien, ne logue aucun texte, n'envoie aucune télémétrie : il transforme, et c'est tout.

**Où la théorie te rend concret.** D'abord, lire les logs. Au démarrage, ton serveur annonce le moteur actif, la dimension, le port 8848 ; s'il ne trouve pas le modèle ou si sa somme de contrôle ne correspond pas, il refuse de démarrer — l'échec franc de la Partie IV. Avec la théorie, chaque ligne se lit à un étage : téléchargement, chargement des poids, création du tokenizer, découverte des entrées et sorties de l'export.

Ensuite, choisir fp32 ou int8. Tu connais les deux camps depuis la Partie II : ~2,3 Go en fp32, ~570 Mo en int8 — les mêmes paramètres dans des cases quatre fois plus petites, le « JPEG » des modèles. Le critère décisif : ce qui compte, c'est la similarité entre textes, pas la valeur exacte des calculs intermédiaires. Or le smoke test — 0,81 contre 0,41 — a été mesuré sur la version int8 : l'ordre des similarités est préservé, et c'est cet ordre que la recherche utilise. L'int8 par défaut est le bon choix pour un serveur local, le fp32 restant l'option référence.

Enfin, comprendre le coût CPU. Une requête seule, un texte court d'environ 28 tokens, répond en ~134 ms (p50), soit ~6,8 textes par seconde. Pourquoi « seulement » ? Chaque texte traverse 24 couches, et l'attention seule aligne environ 300 000 scores par texte (chapitre 4), sans compter les FFN — des millions d'opérations sur un processeur classique, sans carte graphique. Et pourquoi un lot de 16 textes ne prend-il que ~1,7 s au lieu de 16 × 134 ms ≈ 2,1 s ? Le gros du modèle se traverse en une passe commune : regrouper amortit. C'est ce que le dynamic batching exploite : une fenêtre de 2 ms rassemble les requêtes qui arrivent ensemble, et sous 64 requêtes concurrentes, le serveur tient ~9,3 textes par seconde avec 0 rejet — le plafond du CPU. Avant ce mécanisme, la même charge recevait 89 à 95 % de réponses 503 ; aujourd'hui, l'attente est mise en file : équité plutôt que latence individuelle.

La boucle est bouclée, poto : la théorie, c'est l'outil de lecture de ton propre serveur.

> À retenir :

- Jing-Embed exécute l'inférence et livre les sorties ; il ne ré-entraîne rien, ne stocke rien, ne logue aucun texte.
- Les poids sont un livre imprimé : lire, jamais écrire — d'où le SHA-256 qui les protège.
- Lire les logs = diagnostiquer étage par étage : tokenizer, poids, export.
- L'int8 gagne par défaut parce que l'ordre des similarités est préservé — prouvé par le 0,81.

**Mini-lexique :**

- fine-tuning : réentraînement partiel d'un modèle — jamais fait par Jing-Embed
- descente de gradient : l'algorithme qui ajuste les paramètres à l'entraînement
- somme de contrôle : empreinte d'un fichier, ici le SHA-256 des poids
- p50 : médiane des latences — la moitié des requêtes répond plus vite que ça
- amortir : partager un coût fixe (les couches) entre plusieurs textes d'un même lot
- plafond CPU : limite de débit imposée par le processeur, pas par le logiciel

---

## 10. Exercices progressifs

**Objectifs :** vérifier la compréhension sur papier, manipuler le vrai projet, puis créer un calcul d'attention à la main — trois niveaux, chacun avec son critère de réussite explicite.

Comme dans la Partie V : lire, c'est 20 %, faire, c'est 80 %. Niveau 1 : papier et calculs à la main. Niveau 2 : le vrai Jing-Embed, avec curl. Niveau 3 : implémenter l'attention toi-même.

### 10.1 Niveau 1 — BPE et softmax à la main

**Objectif :** refaire deux fusions de BPE sur un corpus, puis transformer des scores en poids avec un softmax, à la main.

**Étapes :**

1. Prends le corpus « baleine » ×5, « baleines » ×2, « plonge » ×4, découpe tout en caractères avec la marque de fin de mot, et compte toutes les paires adjacentes.
2. Identifie la paire la plus fréquente et fusionne-la. Recommence une deuxième fois.
3. Vérifie tes deux premières fusions contre le chapitre 3 : tu dois obtenir « e</w> » puis « ba ».
4. Ensuite, calcule le softmax des scores 1, 2 et 3 à la main : exponentielle de chacun, somme, division.

**Critère de réussite :** tes deux fusions sont « e</w> » (9 occurrences) puis « ba » (7) ; ton softmax donne environ 0,09, 0,24 et 0,67, dont la somme vaut 1 à l'arrondi près ; et tu sais dire en une phrase pourquoi la somme des poids vaut toujours 1.

### 10.2 Niveau 2 — Le vrai projet : dense, tokens, cosinus

**Objectif :** observer sur le vrai serveur la chaîne complète — tokenization, 1 024 dimensions, cosinus multilingues — avec curl et un tout petit script.

**Prérequis :** le serveur lancé comme au chapitre 2 de la Partie IV, moteur onnx par défaut, modèle en cache sous ~/.jing-embed/models.

**Étapes :**

1. Interroge la santé : curl http://127.0.0.1:8848/v1/health. Tu dois y lire le nom du modèle et sa dimension : 1024.
2. Envoie quatre textes au serveur, un par requête : « la baleine explore les profondeurs », « the whale explores the deep ocean », « 鲸鱼探索深海 », et « j'achète du pain ». Sauvegarde chaque réponse JSON dans un fichier (a.json, b.json, c.json, d.json).
3. Regarde le champ usage de chaque réponse : ce sont les vrais comptes de tokens. Une même idée en français, en anglais et en chinois donne-t-elle le même nombre de tokens ?
4. Calcule les cosinus avec ce petit script Node, qui lit deux réponses et compare leurs vecteurs :

```js
// cosine.js — usage : node cosine.js a.json b.json
const fs = require('fs');
const emb = f => JSON.parse(fs.readFileSync(f, 'utf8')).data[0].embedding;
const a = emb(process.argv[2]), b = emb(process.argv[3]);
let dot = 0, na = 0, nb = 0;
for (let i = 0; i < a.length; i++) { dot += a[i]*b[i]; na += a[i]*a[i]; nb += b[i]*b[i]; }
console.log('dimension', a.length, 'cosinus', (dot / Math.sqrt(na*nb)).toFixed(4));
```

5. Lance les trois comparaisons : fr~en, fr~zh, fr~pain.

**Critère de réussite :** chaque réponse contient 1 024 nombres ; cos(fr~en) retombe près de 0,81 — les textes exacts du smoke test — ; cos(fr~pain) près de 0,41 ; cos(fr~zh), texte nouveau, tombe entre 0,7 et 0,9. Des valeurs légèrement différentes ? Vérifie la version du modèle : l'ordre de grandeur, lui, doit tenir.

### 10.3 Niveau 3 — L'attention à la main, et les ordres de grandeur

**Objectif :** implémenter l'attention par produit scalaire mis à l'échelle en Python ou en Node, vérifier ses propriétés, puis calculer deux ordres de grandeur qui éclairent les chiffres du projet.

**Étapes :**

1. Choisis une suite de 5 « tokens » fictifs, une dimension d = 16, et tire au hasard — graine fixe, pour la reproductibilité — les matrices Q, K et V de tailles 5 × 16.
2. Calcule les scores : produit scalaire de chaque requête avec chaque clé, divisé par 4 (la racine carrée de 16).
3. Applique le softmax ligne par ligne, puis fais la somme des valeurs pondérées : la sortie, de taille 5 × 16.
4. Vérifie trois propriétés : chaque ligne de poids a une somme égale à 1 (à 10⁻⁶ près) ; la sortie a bien la taille 5 × 16 ; et si tu remplaces une requête par une clé exacte, le poids correspondant domine largement les autres.
5. Termine par les deux ordres de grandeur du chapitre 4 : combien de scores d'attention un texte de 28 tokens traverse-t-il sur 24 couches et 16 têtes ? Et combien d'octets pèse un vecteur de 1 024 nombres en fp32 ?

**Critère de réussite :** ton script tourne ; les sommes des lignes de poids valent 1 à 10⁻⁶ près ; la concentration sur une clé exacte dépasse 0,9 ; et tes deux réponses sont environ 300 000 scores et 4 096 octets (≈ 4 Ko), reliés en une phrase à nos ~134 ms.

> À retenir :

- Niveau 1 ancre les deux gestes de base : fusionner les paires, adoucir les scores.
- Niveau 2 prouve sur le vrai serveur que la chaîne tient : 1 024 nombres, cosinus multilingues, tokens comptés.
- Niveau 3 fait de toi quelqu'un qui a écrit l'attention : plus personne ne te la racontera.
- Chaque niveau se juge sur un critère chiffré : pas de « je crois que ça marche ».

**Mini-lexique :**

- graine : valeur qui fixe le hasard d'un programme, pour des résultats reproductibles
- 10⁻⁶ : un millionième, la tolérance des vérifications numériques
- ordre de grandeur : résultat approché qui vérifie qu'on est dans les bons ordres

---

## 11. Pistes bibliographiques

**Objectifs :** disposer de la bibliothèque minimale du chapitre — dix papiers, tous réels et vérifiables, sans URL — et savoir par lequel commencer.

Voici les dix références qui comptent pour cette partie, chacune avec ce qu'elle t'apporte ; toutes sont trouvables par leur titre. L'ordre conseillé n'est pas chronologique : commence par les plus lisibles.

1. « Attention Is All You Need », Vaswani et al., 2017, NeurIPS — le papier fondateur du Transformer : l'attention telle que tu viens de l'implémenter, avec Q, K, V et le facteur racine de d_k.
2. « Efficient Estimation of Word Representations in Vector Space », Mikolov et al., 2013 — word2vec : l'ancêtre des embeddings, l'hypothèse distributionnelle mise en équations.
3. « Neural Machine Translation of Rare Words with Subword Units », Sennrich, Haddow et Birch, 2016, ACL — le BPE appliqué au texte : d'où viennent les sous-mots du chapitre 3.
4. « SentencePiece: A simple and language independent subword tokenizer », Kudo et Richardson, 2018, EMNLP — l'outil qui traite le texte comme un flux de caractères, celui du fichier sentencepiece.bpe.model.
5. « BERT: Pre-training of Deep Bidirectional Transformers », Devlin et al., 2019, NAACL — le MLM, le token CLS et le pooling : la moitié de la recette de bge-m3.
6. « XLM-R: Unsupervised Cross-lingual Representation Learning at Scale », Conneau et al., 2020, ACL — la base multilingue de bge-m3 : une centaine de langues, un vocabulaire commun.
7. « Sentence-BERT: Sentence Embeddings using Siamese BERT-Networks », Reimers et Gurevych, 2019, EMNLP — comment transformer un modèle de langage en modèle d'embeddings de phrases, avec ses poolings.
8. « ColBERT: Efficient and Effective Passage Search via Contextualized Late Interaction over BERT », Khattab et Zaharia, 2020, SIGIR — l'interaction tardive token à token, la troisième sortie de bge-m3.
9. « RoFormer: Enhanced Transformer with Rotary Position Embedding », Su et al., 2021 — RoPE, les positions relatives par rotation que tu croiseras partout.
10. « BGE M3-Embedding: Multi-Lingual, Multi-Functionality, Multi-Granularity Text Embeddings Through Self-Knowledge Distillation », Chen et al., 2024 — le papier de ton modèle : désormais, tu peux suivre ses équations.

Un conseil de lecture : les papiers se lisent en plusieurs passes — résumé, figures, conclusion, puis le corps ; la première passe sert à attraper la carte. Garde cette liste sous la main : les prochaines parties du volume 2 construiront dessus.

> À retenir :

- Dix papiers réels suffisent pour couvrir cette partie, du word2vec au papier de bge-m3.
- Chaque référence est vérifiable par son titre et ses auteurs — aucune URL à retenir.
- Un papier se lit par passes : résumé, figures, conclusion, puis le corps.
- Ces dix références sont les fondations des parties suivantes du volume 2.

**Mini-lexique :**

- NeurIPS, ACL, EMNLP, SIGIR, NAACL : grandes conférences scientifiques du domaine
- papier fondateur : article qui introduit une idée devenue centrale
- relecture par les pairs : validation d'un papier par d'autres chercheurs avant publication
- liste blanche : ensemble de références vérifiées, seule source des citations du guide

---
