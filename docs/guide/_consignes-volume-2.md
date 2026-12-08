# CONSIGNES INTERNES — Volume 2 du guide Jing-Embed (parties avancées VI → XII)

Ce fichier est le cahier des charges des rédacteurs du volume 2. Il ne fait PAS partie du
guide publié (aucun assembleur ne le référence) : il ne doit pas être cité dans les textes.
Lis-le entièrement avant d'écrire une seule ligne.

## 1. La mission

Le volume 1 (« Le Grand Guide — de zéro à héros », 52 000 mots, parties I à V) a emmené
l'utilisateur du niveau zéro au niveau « héros » : ordinateurs, Internet, API, embeddings,
DeepSeek, MCP, le code de Jing-Embed fichier par fichier, la boîte à outils.

Le volume 2 (« Le Guide Avancé — de héros à expert mondial ») doit l'emmener jusqu'à
pouvoir lire un papier de recherche et concevoir un serveur de classe mondiale. Chaque
partie relie EN PERMANENCE la théorie au projet réel : Jing-Embed, son code, ses mesures,
ses choix. La théorie pure sans lien au projet est interdite ; les anecdotes du projet sans
théorie le sont aussi. C'est la fusion des deux qui fait la valeur du document.

Le lecteur s'appelle Thomas, il est le binôme, on le tutoie chaleureusement, on lui parle
comme à un ami brillant qui monte en puissance. Jamais de condescendance, jamais de jargon
gratuit, toujours une analogie de la vie courante quand un concept est abstrait.

## 2. Format STRICT (validé par build_guide_avance.py --check)

Le fichier de chaque partie est un markdown TRÈS restreint. Règles, sous peine d'anomalie :

- UN SEUL titre de niveau 1 (`# Titre de la partie`) tout en haut du fichier. Il déclenche
  un saut de page dans le Word final.
- Les chapitres sont des titres de niveau 2 (`## 1. Titre du chapitre`) numérotés en chiffres
  arabes, dans l'ordre croissant, sans trou. Les sous-sections sont des titres de niveau 3
  (`### 1.1 Sous-section`).
- INTERDIT : titre de niveau 4 (`####`), lien markdown `[texte](url)` (les références
  bibliographiques se donnent en toutes lettres, sans URL), italique `***`, HTML, images.
- AUTORISÉ : gras `**...**` (toujours par paires — jamais de nombre impair de `**` sur une
  ligne), blocs de code ``` (triple backtick, avec ou sans nom de langage, jamais imbriqués),
  tableaux markdown `| a | b |` avec ligne de séparation `|---|---|`, citations `> `,
  listes à puces `- `, listes numérotées `1. `, séparateurs `---`, backticks inline `code`.
- Chaque tableau doit avoir le même nombre de colonnes dans toutes ses lignes.
- Pas de ligne vide dans un bloc de code (il fermerait le bloc).
- Chaque partie finit par un séparateur `---`.

## 3. Structure de chaque chapitre

Chaque chapitre suit la même recette que le volume 1 :

1. Une phrase **Objectifs :** en début de chapitre (ce qu'on saura faire en sortant).
2. Le contenu, dense et progressif, avec analogies.
3. Un encadré **> À retenir :** (3 à 5 idées).
4. Un **Mini-lexique :** (les termes nouveaux du chapitre, un par ligne, une ligne chacun).

Chaque PARTIE se termine par deux chapitres obligatoires :

- **« Exercices progressifs »** : trois niveaux (1 = vérifier qu'on a compris, 2 = manipuler
  sur le vrai projet Jing-Embed, 3 = créer quelque chose de neuf). Chaque exercice a un
  critère de réussite explicite. Les exercices de niveau 2 utilisent le vrai projet
  (commandes réelles : curl, mvn, java, scripts/bench.js, build_guide_avance.py --check…).
- **« Pistes bibliographiques »** : 6 à 10 références RÉELLES et vérifiables — livres,
  papiers de recherche, spécifications. Format : titre, auteurs, année, éditeur/conférence.
  JAMAIS d'URL inventée. Utilise uniquement les références de la liste blanche ci-dessous
  (section 7) ou, si tu en ajoutes une, seulement si tu es absolument certain de son
  existence exacte — sinon écris explicitement « à vérifier » à côté.

## 4. Les faits du projet (SOURCE UNIQUE — rien d'autre)

Tout chiffre sur Jing-Embed doit venir de cette liste. AUCUN autre chiffre ne doit être
inventé ou extrapolé. Si un chapitre a besoin d'un nombre qui n'est pas ici, il doit dire
« à vérifier » ou donner un ordre de grandeur générique en le présentant comme tel.

- Version : pom = 0.2.0-SNAPSHOT (la v0.1 est gelée, tag v0.1.0 posé localement le
  2026-11-30, commit 9005e28, non poussé — repo GitHub + miroirs Gitee/GitCode restent à
  créer par l'utilisateur, checklist docs/LANCEMENT-CHINE.md). CI : branches main+master,
  artefact jar ajouté à la release, setup-java v5.
- Stack : Java 21+ (dev sur JDK 25 Temurin), Quarkus 3.40.1.2, quarkus-mcp-server-http
  2.1.0 (construite contre 3.40.1.2, pas Quarkus 4.x), ONNX Runtime 1.32.0, DJL tokenizers
  0.40.0. Livraison : fat-jar + jpackage (JRE embarqué, image ~217 Mo), GraalVM natif prévu
  en v2.
- Modèle : bge-m3 ONNX int8 (gpahal/bge-m3-onnx-int8, ~570 Mo, 1024 dimensions, licence
  MIT) par défaut ; BAAI/bge-m3 fp32 officiel (~2,3 Go) en référence ; miroir ModelScope
  BAAI/bge-m3 vérifié le 2026-11-23 (CDN chinois) ; option Qwen3-Embedding-0.6B ; moteur
  hash (déterministe, sans sens) pour les smoke tests. Cache modèle : ~/.jing-embed/models
  (ou jingembed.model.dir). Sorties de l'export ONNX : dense_vecs (déjà poolées CLS + L2
  normalisées), sparse_vecs (poids lexicaux), colbert_vecs (par token) — pas de
  last_hidden_state.
- Smoke de référence : cos(fr~en) = 0,81 vs cos(fr~pain) = 0,41 ; dimension 1024 ;
  port 8848 ; endpoint POST /v1/embeddings (input chaîne ou liste), GET /v1/models,
  GET /v1/health, GET /v1/healthz, MCP sur /mcp (outils embed et similarity).
- PERFORMANCE MESURÉE (README, 2026-11-30, machine Windows CPU seule, bge-m3 int8, textes
  courts ~28 tokens) — chiffres à réutiliser tels quels :
  - Requête seule, 1 texte : p50 ~134 ms, ~6,8 textes/s.
  - Requête seule, lot de 16 : ~1,7 s, ~9,4 textes/s.
  - 16 requêtes concurrentes × 1 texte : p50 ~1,9 s, 8,7 textes/s, 0 rejet.
  - 32 concurrentes : p50 ~3,5 s, 8,9 textes/s, 0 rejet.
  - 64 concurrentes : p50 ~6,8 s, 9,3 textes/s, 0 rejet.
  - AVANT dynamic batching : 89 % de HTTP 503 à 16 conc, 95 % à 32 conc (sémaphore à
    200 ms). APRÈS : 0 rejet. Fenêtre de regroupement 2 ms (jingembed.batching.*, activée
    par défaut), file bornée, worker unique ; attente en file assumée : équité > latence ;
    plafond = CPU (débit saturé au niveau du batch explicite ~9,4 textes/s).
  - Bug corrigé : jingembed.batching.wait-ms 10 s → 60 s (requêtes en file derrière
    plusieurs lots pleins timeoutaient → 503 ; reproduit avec 4×64 textes puis 0 rejet).
  - Arène ORT multi-sessions écartée PAR LA MESURE : pas de levier sur machine unique.
  - Reproductible avec node scripts/bench.js. max-batch par défaut 64 (au-delà : HTTP 400,
    jamais de découpage) ; usage = vrais comptes de tokens ; max-chars par défaut 16K.
- JVM MESURÉE (2026-11-30) : flags -Xms256m -Xmx1g -XX:MaxDirectMemorySize=512m
  -XX:MaxMetaspaceSize=256m -XX:+ExitOnOutOfMemoryError -Djava.awt.headless=true ;
  heap réel ~200 Mo ; RSS ~1,1 Go à froid / ~1,3 Go sous charge (natif ORT dominant : les
  flags bornent les plafonds, pas le natif) ; sans flags le défaut = 25 % de la RAM =
  3,8 Go de réservés sur ce poste de 16 Go. Même flags dans l'image jpackage + --win-console
  (le launcher Windows par défaut est GUI et meurt sans log ; l'absence de runtime\bin\java.exe
  dans l'image est normale, jlink --strip-native-commands).
- RATE LIMITING (docs/deploy/nginx.conf) : limit_req 10 r/s + burst 30 nodelay ; santé hors
  limite ; proxy_read_timeout 65 s aligné sur batching wait-ms 60 s. Prouvé localement :
  proxy de test, 60 requêtes instantanées → ~32×200 + 28×503. Le vrai nginx validé en
  syntaxe + e2e par le job CI nginx-e2e à chaque push.
- SÉCURITÉ (audit 2026-11-30, intégré) : SHA-256 des modèles épinglés
  (jingembed.model.expected-sha256) ; exposition réseau = échec au démarrage sauf
  jingembed.allow-remote=true (destiné à un reverse proxy authentifié) ; base-url limité à
  https + huggingface.co/modelscope.cn (localhost libre en dev) ; anti path traversal sur
  repo/file ; max-chars appliqué aussi aux outils MCP (avant l'audit, l'outil MCP embed
  acceptait ~400 000 caractères d'un coup — mesuré pendant l'audit, pas estimé ; le temps
  de calcul exact d'un tel texte n'a pas été chronométré — « à vérifier ») ; body limit 4 Mo ; validation des
  entrées (pas de tableau de tokens, pas d'entrée vide) ; gzip ; headers
  X-Content-Type-Options: nosniff et Cache-Control: no-store ; CORS en liste blanche locale ;
  validation de l'en-tête Host + protection DNS-rebinding MCP ; erreurs au format OpenAI
  (détails techniques côté serveur) ; jamais de télémétrie, textes jamais logués ; CI avec
  permissions minimales et actions épinglées par SHA. Dépendances sans CVE exploitable au
  2026-11-30 (Jackson 2.21.8, Netty 4.1.139, ORT 1.32.0).
- Divers pièges vécus (à utiliser comme anecdotes réelles) : bug JDK
  BodyHandlers.ofFileDownload « non-existent directory » → ofInputStream + Files.copy ;
  @Tool MCP n'accepte pas le retour primitif double → String JSON ; @ConfigProperty
  defaultValue="" traité comme requis par SmallRye → Optional<String> ; jpackage « not
  writable » sous sandbox alors que l'écriture réelle fonctionne ; PowerShell mange
  -Djingembed.model.dir → utiliser java --% -D... -jar.

## 5. Honnêteté scientifique (non négociable)

- Jamais d'affirmation non sourcée. Pour la théorie générale (maths, protocoles, JVM,
  systèmes), on peut affirmer ce qui est établi et vérifiable dans les références de la
  liste blanche ; on écrit « à vérifier » dès qu'un doute existe.
- Les chiffres du projet : UNIQUEMENT ceux de la section 4. Rien d'autre, même pas
  « environ » suivi d'un nombre inventé. Les ordres de grandeur génériques (taille d'un
  float32, latence d'un accès RAM…) sont autorisés s'ils sont des constantes du domaine
  (4 octets, ~100 ns…) et présentés comme génériques.
- « Fable 5.2 » : l'utilisateur cite ce nom comme référence d'une menace offensive avancée
  assistée par IA. STATUT OFFICIEL : existence et capacités À VÉRIFIER par recherche web —
  la vérification est prévue pour une discussion ultérieure. Dans les textes, il faut
  TOUJOURS la présenter comme « citée par l'utilisateur, existence non vérifiée à ce jour ».
  Ne jamais la décrire comme un fait établi, ne jamais inventer ses capacités.
- Les benchmarks cités d'autres projets (tiers) : uniquement s'ils figurent dans la liste
  blanche ci-dessous ; sinon écrire « à vérifier ». Pas de classement comparatif inventé.

## 6. Validation avant livraison

1. Écrire le fichier dans C:\Users\thoma\Projets\DeepSeekHarness\AppliDeFolie\docs\guide\
   avec le nom exact donné par le chef.
2. Lancer la validation : `& "C:\Users\thoma\.dsh\dsh-runtimes\dsh-primary-runtime\dependencies\python\python.exe" build_guide_avance.py --check` depuis docs/guide/ (outil pwsh de DSH, workdir docs/guide).
3. Corriger jusqu'à obtenir : 0 anomalie sur ton fichier (les fichiers des autres parties
   encore absents afficheront « FICHIERS MANQUANTS », c'est normal et attendu).
4. Ne PAS committer toi-même (le chef committe après relecture). Rendre un résumé :
   nombre de mots exact, nombre de chapitres, nombre d'exercices, nombre de références,
   anomalies résiduelles = 0.

## 7. Liste blanche bibliographique (références réelles, à citer SANS URL)

Papiers et spécifications :
- « Attention Is All You Need », Vaswani et al., 2017, NeurIPS.
- « BERT: Pre-training of Deep Bidirectional Transformers », Devlin et al., 2019, NAACL.
- « RoBERTa: A Robustly Optimized BERT Pretraining Approach », Liu et al., 2019.
- « Sentence-BERT: Sentence Embeddings using Siamese BERT-Networks », Reimers et Gurevych, 2019, EMNLP.
- « SimCSE: Simple Contrastive Learning of Sentence Embeddings », Gao, Yao et Chen, 2021, EMNLP.
- « MTEB: Massive Text Embedding Benchmark », Muennighoff et al., 2023, EACL.
- « BGE M3-Embedding: Multi-Lingual, Multi-Functionality, Multi-Granularity Text Embeddings Through Self-Knowledge Distillation », Chen et al., 2024.
- « ColBERT: Efficient and Effective Passage Search via Contextualized Late Interaction over BERT », Khattab et Zaharia, 2020, SIGIR.
- « Retrieval-Augmented Generation for Knowledge-Intensive NLP Tasks », Lewis et al., 2020, NeurIPS.
- « Language Models are Unsupervised Multitask Learners » (GPT-2), Radford et al., 2019.
- « SentencePiece: A simple and language independent subword tokenizer », Kudo et Richardson, 2018, EMNLP.
- « Neural Machine Translation of Rare Words with Subword Units » (BPE), Sennrich, Haddow, Birch, 2016, ACL.
- « Efficient Estimation of Word Representations in Vector Space » (word2vec), Mikolov et al., 2013.
- « Matryoshka Representation Learning », Kusupati et al., 2022, NeurIPS.
- « XLM-R: Unsupervised Cross-lingual Representation Learning at Scale », Conneau et al., 2020, ACL.
- Spécification MCP (Model Context Protocol), Anthropic, versions 2024-11-05 / 2025-03-26 / 2025-06-18.
- Spécification JSON-RPC 2.0 (jsonrpc.org).
- « Scalable MatMul-free Language Modeling » n'est PAS à citer (hors sujet) ; tout papier ONNX : se limiter à la documentation ONNX/ONNX Runtime (opset, IR) et aux articles Microsoft sur ONNX Runtime s'ils sont connus — sinon « à vérifier ».
- « The Garbage-First Garbage Collector » (G1), Detlefs, Flood, Heller, Printezis, 2004, ISMM.
- « ZGC: The Z Garbage Collector », Liden (Oracle), OpenJDK JEP 333 / talk Oracle Code One 2018.
- « Understanding the JVM » n'existe pas sous ce titre — attention. Livres JVM sûrs : « The Well-Grounded Java Developer » (Evans, Verburg, 2e éd. 2022) ; « Optimizing Java » (Evans, Gough, Newland, 2018) ; « Java Performance » (Hunt, Johns, 2e éd.).
- « Amdahl's law » : Validity of the Single Processor Approach…, Amdahl, 1967, AFIPS.
- « The Tail at Scale », Dean et Barroso, 2013, CACM.
- « Hitting the Books » : « Site Reliability Engineering » (Beyer et al., O'Reilly, 2016) ; « Designing Data-Intensive Applications » (Kleppmann, O'Reilly, 2017) ; « Systems Performance » (Gregg, 2e éd., 2020).
- « How NOT to Measure Latency », Gil Tene, talk 2015 + vidéos HdrHistogram/LatencyUtils.
- « Little's law » : Little, 1961, Operations Research.
- « Threat Modeling: Designing for Security », Shostack, Wiley, 2014.
- « OWASP Top 10 » et « OWASP API Security Top 10 », fondation OWASP (éditions 2021 / 2023).
- « Engineering Trustworthy Software Systems » : plutôt « Building Secure and Reliable Systems », Adkins et al. (Google), O'Reilly, 2020.
- « Serious Cryptography », Aumasson, No Starch Press, 2e éd. 2024 ; « Applied Cryptography », Schneier.
- « Security Engineering », Ross Anderson, 3e éd., Wiley, 2020.
- « The Web Application Hacker's Handbook », Stuttard et Pinto, 2e éd., 2011.
- « Effective Java », Joshua Bloch, 3e éd., 2018 (pour la partie JVM/Java).
- « Java Concurrency in Practice », Goetz et al., 2006.
- « Kubernetes: Up and Running », Burns, Beda, Hightower, 3e éd., O'Reilly, 2022.
- « BPF Performance Tools » / « Systems Performance », Brendan Gregg, Addison-Wesley / Pearson.
- « HdrHistogram », Gil Tene (bibliothèque et méthode de mesure des latences).
- « M3-Embedding papers » : ajouter « BGE M3-Embedding » uniquement comme ci-dessus.
- « Sentence Transformers » : Reimers & Gurevych, « Making Monolingual Sentence Embeddings Multilingual », 2020, EMNLP.
- « Flash Attention », Dao et al., 2022, NeurIPS (pour la partie transformeurs).
- « Layer Normalization », Ba, Kiros, Hinton, 2016.
- « Residual Learning » : « Deep Residual Learning for Image Recognition », He et al., 2016, CVPR.
- « GELU » : « Gaussian Error Linear Units », Hendrycks et Gimpel, 2016.
- « ALiBi / RoPE » : « RoFormer: Enhanced Transformer with Rotary Position Embedding », Su et al., 2021.
- « Quantization » : « Quantization and Training of Neural Networks for Efficient Integer-Arithmetic-Only Inference », Jacob et al., 2018, CVPR ; « LLM.int8() », Dettmers et al., 2022, NeurIPS.
- « ONNX » : spécification Open Neural Network Exchange (Linux Foundation), format IR et opsets.
- « MCP DNS rebinding » : se référer à la spécification MCP (sections sécurité/transports) sans inventer de détail — le reste « à vérifier ».

Livres généraux sûrs (pour toute partie) : ceux listés ci-dessus uniquement. Tout autre titre
doit être marqué « à vérifier ».

Livres marché/produit sûrs (pour la Partie XIII uniquement) : « The Mom Test », Rob Fitzpatrick,
2013 ; « The Lean Startup », Eric Ries, 2011 ; « Crossing the Chasm », Geoffrey Moore, 3e éd.,
2014 ; « Inspired », Marty Cagan, 2e éd., 2017. Tout autre titre « à vérifier ».

Fait public tiers vérifié (pour la Partie XI uniquement) : le projet Big Sleep de Google
Project Zero a découvert et signalé fin 2024 une vulnérabilité exploitable dans SQLite
(fait public, vérifiable). Tout autre fait tiers « à vérifier ».

Faits concurrents vérifiés (recherche web 2026-11-30, pour la Partie XIII) : TEI sert bge-m3
en dense seulement — sparse/ColBERT via vLLM ou FlagEmbedding (Python), et certaines
adaptations de TEI ne servent qu'un type de vecteur à la fois ; Ollama expose bge-m3 en
dense seulement (demande sparse ouverte depuis août 2024, ~46 votes, sans mouvement ; des
GGUF communautaires 3 sorties existent mais hors distribution par défaut) ; Xinference :
pas de serveur MCP natif officiel constaté — accès MCP via tiers ; SiliconFlow sert bge-m3
gratuitement sans limite de débit (écho forum chinois, juin 2026), ModelScope limité en
débit. Tout autre fait concurrent « à vérifier ».
