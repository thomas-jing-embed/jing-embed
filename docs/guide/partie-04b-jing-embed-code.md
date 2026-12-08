# Partie IV (suite) — Le code, fichier par fichier

---

## 6. La carte des fichiers

Objectifs : savoir te repérer dans le projet, retrouver chaque fichier et comprendre son rôle.

Voici l'arborescence réelle de notre projet, commentée :

```
AppliDeFolie/
├── pom.xml                    ← la carte d'identité Maven : versions, dépendances
├── LICENSE                    ← la licence Apache-2.0
├── README.md                  ← la porte d'entrée (anglais)
├── README_ZH.md               ← la porte d'entrée chinoise (mandarin)
├── .gitignore                 ← les fichiers à ne PAS versionner (cibles de build…)
├── .github/workflows/release.yml  ← la CI qui construit les releases
├── docs/
│   ├── POSITIONNEMENT.md      ← notre stratégie et l'analyse des concurrents
│   └── LANCEMENT-CHINE.md     ← la checklist de publication
└── src/
    ├── main/
    │   ├── java/io/jingembed/
    │   │   ├── api/           ← la porte d'entrée HTTP (REST)
    │   │   │   ├── EmbeddingsResource.java
    │   │   │   ├── EmbeddingsRequest.java
    │   │   │   └── EmbeddingsResponse.java
    │   │   ├── embedding/     ← le cœur : les moteurs
    │   │   │   ├── EmbeddingEngine.java
    │   │   │   ├── DelegatingEmbeddingEngine.java
    │   │   │   ├── OnnxEmbeddingEngine.java
    │   │   │   ├── HashEmbeddingEngine.java
    │   │   │   └── Vectors.java
    │   │   ├── mcp/           ← la porte d'entrée MCP
    │   │   │   └── EmbeddingMcpTools.java
    │   │   └── model/         ← le livreur de modèles
    │   │       └── ModelDownloader.java
    │   └── resources/
    │       └── application.properties   ← toute la configuration
    └── test/                  ← les tests (10, tous verts)
        ├── java/io/jingembed/
        │   ├── EmbeddingsResourceTest.java
        │   ├── embedding/VectorsTest.java
        │   └── model/ModelDownloaderTest.java
        └── resources/application.properties  ← config spéciale pour les tests
```

Trois familles : les **portes d'entrée** (api/ et mcp/), le **cœur** (embedding/), et les **services** (model/). Règle de lecture : commence toujours par les portes d'entrée, descends vers le cœur, et finis par les services.

> À retenir : dans un projet bien rangé, le nom d'un dossier raconte déjà son rôle. api = ce qu'on expose en HTTP ; embedding = le métier ; model = la logistique.

Mini-lexique :
- arborescence : l'organisation en dossiers et fichiers
- CI : intégration continue — des machines qui construisent et testent le code à chaque changement
- versionner : enregistrer des versions d'un fichier dans git

---

## 7. pom.xml : la carte d'identité du projet

Objectifs : comprendre ce que fait le fichier pom.xml et pourquoi on a épinglé ces versions précises.

`pom.xml` est le fichier de configuration de Maven, l'outil qui compile et teste notre projet. Les morceaux importants, dans l'ordre :

```xml
<groupId>io.jingembed</groupId>
<artifactId>jing-embed</artifactId>
<version>0.2.0-SNAPSHOT</version>
```

C'est notre identité : le groupe, le nom, la version. Le suffixe SNAPSHOT signifie « en cours de développement » ; on le retirera pour la version publiée. Note de mise à jour (30 novembre 2026) : la v0.1 est gelée — le tag v0.1.0 est posé localement — et le développement continue sur la 0.2.0-SNAPSHOT. La suite de l'histoire (dynamic batching, flags JVM mesurés, rate limiting) est racontée dans le Guide Avancé, le volume 2 de ce livre.

```xml
<quarkus.version>3.40.1.2</quarkus.version>
<mcp.version>2.1.0</mcp.version>
<ort.version>1.32.0</ort.version>
<djl.version>0.40.0</djl.version>
```

Les quatre versions critiques, épinglées après vérification. Pourquoi 3.40.1.2 et pas Quarkus 4 ? Parce que l'extension MCP 2.1.0 est construite et testée contre 3.40.1.2 : c'est la paire garantie compatible. Une version neuve n'est pas toujours le meilleur choix ; la version **testée ensemble** l'est.

```xml
<dependencyManagement>
  <dependency>
    <groupId>io.quarkus.platform</groupId>
    <artifactId>quarkus-bom</artifactId>
    <version>${quarkus.version}</version>
    <type>pom</type>
    <scope>import</scope>
  </dependency>
```

Un **BOM** (Bill Of Materials, « liste des composants ») est un catalogue qui fixe les versions compatibles entre elles. En l'important, on n'a plus besoin d'écrire la version de chaque brique Quarkus : le BOM s'en charge. C'est comme commander un menu complet au lieu de choisir chaque plat séparément — le chef a déjà garanti les accords.

Puis les dépendances, chacune avec son rôle :

- **quarkus-arc** : le système d'« injection » — il câble automatiquement les morceaux entre eux.
- **quarkus-rest-jackson** : le serveur HTTP + la traduction automatique entre objets Java et JSON. (À noter : en Quarkus 3.40, cet artefact a été renommé — il s'appelait avant quarkus-resteasy-reactive-jackson. On a appris ça par un message d'erreur.)
- **quarkus-mcp-server-http** : le serveur MCP.
- **onnxruntime** : le moteur d'exécution ONNX (Microsoft), avec les bibliothèques natives intégrées.
- **ai.djl.huggingface:tokenizers** : le découpeur de texte (tokenizer) issu du projet Deep Java Library.
- **quarkus-junit** et **rest-assured** (tests) : le harnais de test.

> À retenir : pom.xml répond à trois questions : qui sommes-nous, quelles briques utilisons-nous, dans quelles versions. Quand le build casse, c'est souvent la réponse à la troisième qui est fausse.

Mini-lexique :
- Maven : outil de construction (build) des projets Java
- BOM : catalogue de versions compatibles
- dépendance : bibliothèque externe utilisée par notre code
- artefact : une brique publiée, identifiée par groupe + nom + version
- épingler une version : la fixer explicitement pour éviter les surprises

---

## 8. application.properties : toute la configuration en un fichier

Objectifs : comprendre chaque ligne de configuration et savoir quoi changer sans rien casser.

```properties
quarkus.http.host=127.0.0.1
quarkus.http.port=8848
```

L'adresse et le port. `127.0.0.1` signifie « cette machine uniquement » — personne sur le réseau ne peut nous joindre, c'est notre choix « local d'abord ». Le port 8848 est un clin d'œil à l'Everest (8 848 mètres), le sommet chinois par excellence.

```properties
jingembed.engine=onnx
jingembed.max-tokens=512
```

Le moteur actif (onnx = le vrai ; hash = le mannequin de test) et la longueur maximale des textes (512 tokens : au-delà, on coupe). Diminuer max-tokens = moins de mémoire ; augmenter = textes plus longs acceptés.

```properties
# jingembed.model.repo=gpahal/bge-m3-onnx-int8      # int8 ~570 Mo (défaut)
# jingembed.model.repo=BAAI/bge-m3                  # export officiel fp32 ~2,3 Go
# jingembed.model.base-url=https://huggingface.co   # le hub par défaut
# jingembed.model.base-url=https://modelscope.cn    # le miroir chinois
```

Les lignes commençant par `#` sont des commentaires : des exemples prêts à décommenter. Changer de modèle ou de hub = enlever un `#`, modifier la valeur, redémarrer. C'est tout.

> À retenir : toute la configuration tient dans un fichier texte lisible. La règle d'or : ne jamais coder en dur ce qui peut se configurer.

Mini-lexique :
- port : numéro qui identifie un service parmi tous ceux d'une machine
- localhost / 127.0.0.1 : « cette machine-ci »
- coder en dur : écrire une valeur directement dans le code, sans possibilité de la changer

---

## 9. Le contrat : EmbeddingEngine, HashEmbeddingEngine et Vectors

Objectifs : comprendre l'interface (le contrat), le moteur d'entraînement, et les maths de la similarité.

### 9.1 L'interface EmbeddingEngine : un contrat en trois lignes

```java
public interface EmbeddingEngine {
    String name();       // quel modèle ? (ex : "bge-m3-onnx-int8")
    int dimension();     // combien de nombres ? (1024 chez nous)
    float[] embed(String text);  // texte → vecteur de nombres
}
```

Une **interface** est un contrat : « tout moteur digne de ce nom sait dire son nom, sa dimension, et transformer un texte en vecteur ». L'intérêt : le reste du programme parle au CONTRAT, jamais à un moteur précis. Remplacer le moteur devient trivial — c'est exactement comme remplacer une ampoule : peu importe la marque, tant que le culot est standard.

### 9.2 HashEmbeddingEngine : le mannequin d'entraînement

```java
public float[] embed(String text) {
    float[] v = new float[dim];
    for (String token : text.toLowerCase().split("[^\\p{L}\\p{N}]+")) {
        long h = hash(token);                       // empreinte numérique du mot
        int idx = (int) Math.floorMod(h, dim);      // position dans le vecteur
        float sign = ((h >>> 32) & 1L) == 0L ? 1f : -1f;  // +1 ou -1
        v[idx] += sign;                             // on coche la case
    }
    return Vectors.l2Normalize(v);
}
```

Lecture ligne par ligne : on découpe le texte en mots ; chaque mot donne une position (via un hachage, une sorte d'empreinte numérique) ; on ajoute +1 ou -1 dans cette case ; on normalise à la fin. Résultat : un vecteur **déterministe** (le même texte donne toujours le même vecteur) mais **sans aucune sémantique** (« baleine » et « whale » n'ont rien en commun). C'est parfait pour tester la tuyauterie sans télécharger 570 Mo — notre mannequin de crash-test.

### 9.3 Vectors : le cosinus, le juge de la similarité

```java
public static double cosine(float[] a, float[] b) {
    double dot = 0, na = 0, nb = 0;
    for (int i = 0; i < a.length; i++) {
        dot += (double) a[i] * b[i];    // produits croisés
        na += (double) a[i] * a[i];     // longueur² de a
        nb += (double) b[i] * b[i];     // longueur² de b
    }
    return Math.max(0d, Math.min(1d, dot / Math.sqrt(na * nb)));
}
```

Le cosinus mesure l'angle entre deux flèches : 1 = même direction (même sens), 0 = perpendiculaires (sans rapport), entre les deux = plus ou moins proches. Notre mesure réelle : « la baleine explore les profondeurs » contre « the whale explores the deep ocean » → 0,81 ; contre « j'achète du pain » → 0,41. **Le modèle a compris le sens, au-delà des langues.** C'est ce 0,81 qui prouve que tout fonctionne.

> À retenir : une interface est un contrat qui rend les pièces interchangeables ; le cosinus est l'outil qui juge si deux textes veulent dire la même chose.

Mini-lexique :
- interface (Java) : contrat que des classes s'engagent à respecter
- hachage : fonction qui transforme un texte en empreinte numérique
- déterministe : qui donne toujours le même résultat pour la même entrée
- sémantique : relatif au sens
- cosinus : mesure d'angle entre vecteurs, ici mesure de similarité

---

## 10. OnnxEmbeddingEngine : le cœur qui bat

Objectifs : comprendre pas à pas ce qui se passe quand on transforme un vrai texte en vecteur.

### 10.1 Le chargement : télécharger, ouvrir, préparer

```java
public static OnnxEmbeddingEngine load(Path modelDir, String repo, String modelFile, ...) {
    ModelDownloader downloader = new ModelDownloader(baseUrl, repo);
    if (!Files.exists(modelPath)) downloader.download(modelFile, modelPath);
    ...
    OrtEnvironment env = OrtEnvironment.getEnvironment();
    OrtSession session = env.createSession(modelPath.toString(), options);
    HuggingFaceTokenizer tokenizer = HuggingFaceTokenizer.newInstance(tokenizerPath);
```

Trois étapes : **télécharger** (si le fichier n'existe pas dans le cache), **ouvrir une session ONNX** (charger le réseau de neurones en mémoire, avec autant de cœurs CPU que la machine en a), **créer le tokenizer** (l'outil qui découpe le texte en tokens que le modèle comprend). Ensuite, on découvre DYNAMIQUEMENT les noms des entrées et sorties du modèle :

```java
String inputIds = requireName(session.getInputNames(), "input_ids", "entrées");
String mask = requireName(session.getInputNames(), "attention_mask", "entrées");
String output = findName(session.getOutputNames(), "last_hidden_state");
```

Pourquoi découvrir au lieu de coder en dur ? Parce que l'export officiel et l'export int8 n'ont pas exactement les mêmes noms internes. Notre code s'adapte : il fonctionne avec les DEUX modèles sans modification. C'est le genre de détail qui rend un outil robuste.

### 10.2 L'inférence : du texte au vecteur, pas à pas

```java
Encoding encoding = tokenizer.encode(text);
long[] ids = encoding.getIds();
long[] mask = encoding.getAttentionMask();
if (ids.length > maxTokens) { /* on coupe */ }

try (OnnxTensor idsTensor = OnnxTensor.createTensor(env, new long[][]{ids});
     OnnxTensor maskTensor = OnnxTensor.createTensor(env, new long[][]{mask});
     OrtSession.Result result = session.run(Map.of(inputIdsName, idsTensor, attentionMaskName, maskTensor))) {
    ...
    float[] flat = new float[buf.remaining()];
    buf.get(flat);
    return Vectors.l2Normalize(Arrays.copyOfRange(flat, 0, dim));
}
```

Décortiquons le voyage d'un texte :

1. **Tokenisation** : « La baleine » devient une liste de numéros (chaque token a un numéro dans le dictionnaire du modèle — 250 002 entrées pour bge-m3). Le masque d'attention indique quels tokens sont réels.
2. **Création des tenseurs** : on emballe les numéros dans les structures que ONNX Runtime attend.
3. **session.run** : le grand moment — le réseau de neurones (24 couches, 16 têtes d'attention) calcule. Pour CHAQUE token, il produit 1024 nombres qui résument ce token DANS le contexte de la phrase.
4. **Pooling CLS** : on ne garde que le premier vecteur, celui du token spécial [CLS] (position 0). Pour les modèles BGE, c'est lui qui résume toute la phrase.
5. **Normalisation L2** : on ramène le vecteur à une longueur de 1, pour que les cosinus soient comparables.
6. **Retour** : un tableau de 1024 nombres flottants, prêt à être renvoyé en JSON.

> À retenir : l'inférence = découper, numéroter, calculer, résumer, normaliser. Les cinq gestes du cœur de Jing-Embed.

Mini-lexique :
- tokenizer : le découpeur de texte en tokens
- tenseur : tableau multidimensionnel de nombres (le format des modèles)
- masque d'attention : liste qui dit quels tokens sont réels
- pooling : opération qui résume plusieurs vecteurs en un seul
- [CLS] : token spécial placé en tête de phrase, dont le vecteur résume la phrase

---

## 11. ModelDownloader : le livreur qui connaît deux adresses

Objectifs : comprendre le téléchargement des modèles, les deux hubs, et le bug célèbre qu'on a évité.

```java
static String resolveUrl(String baseUrl, String repo, String file) {
    if (base.contains("modelscope")) {
        return base + "/api/v1/models/" + repo + "/repo?Revision=master&FilePath=" + file;
    }
    return base + "/" + repo + "/resolve/main/" + file;
}
```

Deux adresses, un même service. HuggingFace (le standard mondial) : `https://huggingface.co/gpahal/bge-m3-onnx-int8/resolve/main/model_quantized.onnx`. ModelScope (le miroir chinois) : `https://modelscope.cn/api/v1/models/BAAI/bge-m3/repo?Revision=master&FilePath=onnx/model.onnx`. On a VÉRIFIÉ par des sondes HTTP que le miroir chinois contient bien bge-m3 — c'est documenté dans notre mémoire de projet.

Le téléchargement lui-même est volontairement simple : streamer la réponse dans un fichier `.part`, puis le renommer une fois complet (pour qu'un téléchargement interrompu ne laisse jamais un fichier à moitié complet qui passerait pour un vrai modèle).

**L'histoire du bug** : notre première version utilisait la fonction toute prête `BodyHandlers.ofFileDownload` du JDK. Résultat : « non-existent directory » alors que le dossier existait — un bug connu de cette API. La leçon générale : une bibliothèque officielle peut avoir des bugs, et le symptôme le plus évident peut être trompeur. On a remplacé par un streaming manuel, simple et maîtrisé.

> À retenir : télécharger un modèle, c'est trivial — SAUF si on veut que ce soit fiable (reprise, cache, deux hubs, fichiers jamais corrompus). Et un bug peut se cacher dans la bibliothèque la plus officielle.

Mini-lexique :
- streamer : lire et écrire au fur et à mesure, sans tout charger en mémoire
- hub : plateforme d'hébergement de modèles
- sonder : envoyer une requête de test pour vérifier qu'un service répond
- JDK : le kit de développement Java (bibliothèques officielles)

---

## 12. DelegatingEmbeddingEngine : le chef d'orchestre honnête

Objectifs : comprendre la sélection du moteur — et pourquoi l'honnêteté est un choix technique.

```java
@ConfigProperty(name = "jingembed.engine", defaultValue = "onnx")
String engineName;

@PostConstruct
void init() {
    if ("hash".equalsIgnoreCase(engineName)) {
        delegate = new HashEmbeddingEngine(dim);
        LOG.warn("moteur hash actif — placeholder sans valeur sémantique");
        return;
    }
    try {
        delegate = OnnxEmbeddingEngine.load(resolveModelDir(), modelRepo, modelFile, extraFiles, baseUrl, maxTokens);
    } catch (Exception e) {
        throw new IllegalStateException("Impossible de charger le moteur ONNX : " + e.getMessage()
                + " — vérifiez la connexion, ou démarrez avec jingembed.engine=hash", e);
    }
}
```

Deux comportements, deux philosophies :

- `engine=hash` : démarrage immédiat, zéro téléchargement — mais on affiche un AVERTISSEMENT clair : ce moteur ne comprend rien au sens.
- `engine=onnx` (défaut) : on charge le vrai moteur. Si ça échoue (pas de réseau, fichier corrompu…), le serveur **refuse de démarrer** avec un message qui dit exactement quoi faire.

La tentation aurait été le « repli silencieux » : si ONNX échoue, basculer sur hash sans rien dire. On l'a refusé. Pourquoi ? Parce qu'un utilisateur qui croit avoir des embeddings sémantiques et qui obtient du bruit déterministe, c'est une trahison silencieuse. **En informatique, les pannes bruyantes sont des cadeaux ; les dégradations silencieuses sont des pièges.**

La méthode `resolveModelDir()` mérite aussi un mot : si la configuration ne donne pas de dossier, on utilise `~/.jing-embed/models` (le dossier personnel de l'utilisateur). Et la config est lue en `Optional<String>` : une leçon apprise après un bug où `defaultValue=""` était traité comme « propriété obligatoire » par SmallRye.

> À retenir : un programme doit échouer fort et clairement plutôt que réussir à moitié en silence. Et la configuration absente se gère avec Optional, pas avec une chaîne vide.

Mini-lexique :
- @PostConstruct : méthode exécutée automatiquement juste après la création d'un objet
- déléguer : confier le travail à un autre objet
- Optional : enveloppe Java qui dit « il y a peut-être une valeur, peut-être pas »
- SmallRye : la bibliothèque de configuration de Quarkus

---

## 13. Les portes d'entrée : REST et MCP

Objectifs : comprendre les deux langues que parle Jing-Embed, et le cycle complet d'une requête.

### 13.1 La porte REST : EmbeddingsResource

```java
@Path("/v1")
public class EmbeddingsResource {

    @POST
    @Path("/embeddings")
    public EmbeddingsResponse embeddings(EmbeddingsRequest request) {
        List<String> texts = request.texts();
        List<EmbeddingsResponse.Data> data = new ArrayList<>(texts.size());
        for (int i = 0; i < texts.size(); i++) {
            data.add(new EmbeddingsResponse.Data("embedding", i, engine.embed(texts.get(i))));
        }
        return new EmbeddingsResponse("list", data, engine.name(), Map.of("prompt_tokens", tokens, "total_tokens", tokens));
    }
}
```

`@Path` et `@POST` déclarent l'adresse et la méthode HTTP. La requête arrive en JSON ; Quarkus la traduit automatiquement en objet Java (`EmbeddingsRequest`). On calcule un vecteur par texte, on remballe en `EmbeddingsResponse`, et Quarkus retraduit en JSON. La compatibilité OpenAI, c'est ça : mêmes noms de champs (`input`, `data`, `embedding`, `model`, `usage`), donc n'importe quel outil qui sait parler à OpenAI sait nous parler.

### 13.2 La porte MCP : EmbeddingMcpTools

```java
public class EmbeddingMcpTools {

    @Tool(description = "Calcule le vecteur d'embedding d'un texte avec le moteur local. Aucune donnée ne quitte la machine.")
    public String embed(String text) { ... }

    @Tool(description = "Similarité cosinus entre deux textes (0..1), calculée en local.")
    public String similarity(String a, String b) { ... }
}
```

L'annotation `@Tool` suffit : l'extension Quarkus MCP transforme ces deux méthodes en outils MCP, exposés sur `/mcp`. Un assistant IA branché en MCP voit deux outils, avec leur description, et peut les appeler. (Détail vécu : l'extension refuse les retours `double` — notre outil `similarity` renvoie donc du JSON en texte. Un piège de plus dans le journal de bord de la Partie V.)

### 13.3 Le cycle complet d'une requête, de bout en bout

Imaginons : `curl -s http://127.0.0.1:8848/v1/embeddings -d '{"input": "DeepSeek 鲸"}'`

1. curl ouvre une connexion vers le port 8848 et envoie la requête HTTP avec le corps JSON.
2. Quarkus route la requête vers `EmbeddingsResource.embeddings` et convertit le JSON en objet `EmbeddingsRequest`.
3. `engine.embed("DeepSeek 鲸")` est appelé — le chef d'orchestre délègue au moteur ONNX.
4. Le tokenizer découpe « DeepSeek 鲸 » en tokens et les numérote.
5. ONNX Runtime exécute le réseau bge-m3 : 1024 nombres par token.
6. On garde le vecteur du token [CLS] et on normalise.
7. `EmbeddingsResponse` repart en JSON : `{"object":"list","data":[{"embedding":[...1024 nombres...]}],...}`.
8. curl affiche la réponse dans ton terminal. Temps total : quelques millisecondes de calcul (le modèle, lui, est déjà en mémoire).

> À retenir : une requête, c'est un voyage : HTTP → objet Java → moteur → réseau de neurones → vecteur → JSON → HTTP. La comprendre, c'est comprendre tout le projet.

Mini-lexique :
- @Path / @POST : annotations qui déclarent les routes HTTP
- JSON-RPC : le format de messages du protocole MCP
- annotation : étiquette dans le code qui configure un comportement
- millisecondes : millièmes de seconde

---

## 14. Les tests : 10 filets de sécurité

Objectifs : comprendre pourquoi on teste, ce que nos 10 tests prouvent, et comment les lancer.

Nos 10 tests, et ce que chacun PROUVE :

- **VectorsTest (4)** : la normalisation donne bien une longueur de 1 ; un vecteur nul reste nul ; le cosinus vaut 1 pour des vecteurs identiques, 0 pour des perpendiculaires ; le moteur hash est déterministe et normalisé.
- **EmbeddingsResourceTest (3)** : POST /v1/embeddings répond 200 avec la bonne structure (object=list, 2 entrées, 512 dimensions en mode hash) ; l'entrée peut être une chaîne simple ; /v1/healthz répond « ok ».
- **ModelDownloaderTest (3)** : les URL construites pour HuggingFace et ModelScope sont exactes, y compris avec un slash en trop.

Pourquoi les tests utilisent-ils le moteur hash ? Parce qu'un test doit être **hermétique** : rapide, sans réseau, sans téléchargement de 570 Mo. Le fichier `src/test/resources/application.properties` contient une seule ligne — `jingembed.engine=hash` — qui force le mannequin pendant les tests. Le vrai moteur, lui, a été validé par le smoke test manuel (celui du 0,81 contre 0,41).

Lancer les tests : `mvn package` les exécute automatiquement. Et la règle d'or du métier : **on ne modifie jamais un comportement sans un test qui le verrouille.**

> À retenir : un test, c'est une promesse écrite que le code se comportera comme prévu. 10 promesses, 10 filets — et le filet du modèle réel, c'est le smoke test manuel.

Mini-lexique :
- hermétique : qui ne dépend pas de l'extérieur (réseau, fichiers, hasard)
- smoke test : test de fumée — vérification rapide que « ça démarre et ça répond »
- régler : se comporter conformément aux attentes

---

## 15. Le packaging : d'un dossier de code à « un fichier à installer »

Objectifs : comprendre comment on passe du code source au binaire de 217 Mo, et pourquoi GraalVM attendra.

La chaîne, en trois maillons :

1. **mvn package** : compile le code, exécute les tests, et produit `target/quarkus-app/` — notre application prête à lancer avec `java -jar target/quarkus-app/quarkus-run.jar`.
2. **jpackage** : l'outil du JDK qui emballe tout — notre app, ses bibliothèques, ET un JRE (une machine Java complète) — dans un dossier `jing-embed/` avec un `jing-embed.exe` qui se lance en double-cliquant. L'utilisateur n'a RIEN à installer.
3. **La CI** (`.github/workflows/release.yml`) : à chaque tag `v*` poussé sur GitHub, des machines construisent automatiquement les versions Windows, macOS et Linux avec leurs sommes de contrôle SHA-256.

Les 217 Mo, honnêtement : c'est le prix du JRE embarqué + les bibliothèques natives ONNX pour toutes les plateformes. GraalVM pourrait descendre à 30-40 Mo, mais la combinaison GraalVM + ONNX est documentée comme douloureuse. **On a choisi de livrer 217 Mo qui marchent aujourd'hui plutôt que 35 Mo qui ne marchent pas demain.** La v2 s'y attaquera.

> À retenir : « un fichier à installer » n'est pas un miracle, c'est une chaîne d'outils (Maven → jpackage → CI). Et la taille n'est pas un bug : c'est le prix de la simplicité d'installation.

Mini-lexique :
- compiler : traduire du code source en instructions exécutables
- JRE : machine virtuelle Java + bibliothèques, pour exécuter du Java
- somme de contrôle : empreinte d'un fichier qui prouve qu'il n'a pas été altéré
- tag : étiquette posée sur un commit git (ex : v0.1.0)

---

## 16. La Chine : pourquoi tout ce travail de distribution

Objectifs : comprendre les choix « Chine-first » — et ce qu'il reste à faire par l'utilisateur.

Trois réalités chinoises qui ont dicté nos choix :

1. **HuggingFace est lent ou inaccessible** en Chine continentale sans VPN. D'où le miroir ModelScope, vérifié : bge-m3 y est bien présent, et notre téléchargeur connaît son URL. (Seule réserve honnête : le débit réel depuis la Chine reste à confirmer sur place.)
2. **GitHub est lent** : d'où les miroirs Gitee et GitCode, prévus dans la checklist de lancement.
3. **La proximité compte** : l'histoire de « Frère Baleine » le prouve — ce qui a fait sa popularité, ce ne sont pas ses lignes de code, c'est sa documentation en mandarin, ses miroirs accessibles, et sa présence sur WeChat. D'où notre README_ZH en tête de repo et la checklist « docs/LANCEMENT-CHINE.md » du projet.

Ce qui reste à faire — et c'est la seule partie qui échappe à l'assistant, faute de comptes : créer le repo public GitHub, pousser le code (le tag v0.1.0 est déjà posé localement depuis le 30 novembre 2026 — la CI construira les releases dès que le tag sera poussé), créer les miroirs Gitee/GitCode, puis exécuter la checklist : soumission HelloGitHub, article OSCHINA, post V2EX — jamais de star-farming.

> À retenir : un outil open source se distribue comme un produit : la technique est la moitié du travail, la distribution est l'autre moitié — surtout quand ton public est de l'autre côté d'un pare-feu.

Mini-lexique :
- Chine-first : pensé d'abord pour les utilisateurs chinois
- Gitee / GitCode : plateformes de code chinoises (équivalents de GitHub)
- ModelScope : plateforme chinoise de modèles IA (équivalent de HuggingFace)
- star-farming : gonfler artificiellement sa popularité — à ne jamais faire

---
