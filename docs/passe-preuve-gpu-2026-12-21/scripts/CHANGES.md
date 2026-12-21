# CHANGES — gpu-bench.sh adapté (2026-12-21) vs l'original du 13/12

**Statut : aucun résultat GPU à ce jour — campagne préparée, exécution en attente de l'accord de
dépense de Thomas. Rédigé le 2026-12-21 (Europe/Paris).**

Original : `docs/passe-nuit-excellence-2026-12-13/flash/scripts/gpu-bench.sh` (daté 2026-12-13,
**non modifié** — document historique). Adapté : `scripts/gpu-bench.sh` de CE dossier.

| # | Modification | Pourquoi |
|---|---|---|
| 1 | `REPO="$(git rev-parse --show-toplevel)"` au lieu de `cd "$(dirname …)/../../../../.."` | **Bug de l'original** : le script vit à `docs/<passe>/scripts/`, la racine est à **4** niveaux au-dessus ; l'original remontait de 5 (`../../../../..`) et atterrissait au-dessus de la racine. `git rev-parse` est robuste quel que soit l'endroit d'où le script est appelé. |
| 2 | `RESULTS` → `docs/passe-preuve-gpu-2026-12-21/data/gpu` (au lieu de `docs/passe-nuit-excellence-2026-12-13/flash/data/gpu`) | Les résultats de la campagne datée 2026-12-21 appartiennent au dossier de la campagne, pas au dossier historique du 13/12. |
| 3 | Garde-fou tag : `git describe --tags --exact-match` doit valoir `v0.2.3` (l'original checkoutait v0.2.2 dans la séquence, sans vérification) | Le binaire publié à caractériser est **v0.2.3** (tag `53b3d9c`, ancêtre de main) ; mesurer autre chose serait trompeur. Vérifié le 2026-12-21 : le profil `gpu` (onnxruntime_gpu 1.32.0) existe au tag ; `scripts/bench.js` est **identique** entre le tag et HEAD (`git diff v0.2.3 -- scripts/bench.js` vide). |
| 4 | **Deux builds** : jar CPU (`mvn -B -ntp -DskipTests clean package`, copié en `target-cpu-quarkus-app`) **puis** jar GPU (`mvn -B -ntp -P gpu -DskipTests clean package`) ; la matrice cpu utilise le jar CPU, la matrice cuda le jar GPU | L'original ne buildait que le jar GPU et lançait `provider=cpu` dessus. La présence de l'EP CPU dans `onnxruntime_gpu` n'a **jamais été vérifiée** (le CI build-gpu ne fait que compiler) — en utilisant le jar CPU pour la référence, l'inconnue est levée par construction, et la référence CPU même-jour est exactement le moteur du binaire v0.2.3 publié. |
| 5 | `clean package` au lieu de `package` | Consigne écrite dans le `pom.xml` au tag : « Toujours `mvn clean package -P gpu` (jamais sans clean : binaire hybride silencieux) » — un build GPU sur un `target` CPU préexistant produit un jar hybride inutilisable pour la preuve. |
| 6 | **Échantillonnage `nvidia-smi` réellement implémenté** (CSV toutes les 5 s pendant la matrice cuda + bloc `gpu-info`) | Le document 09 du 13/12 annonçait « enregistre `nvidia-smi` pendant les runs » et un « CSV GPU », mais le script fourni ne contenait **aucune** commande `nvidia-smi`. C'est une preuve exigée par le protocole (exécution CUDA réelle) : elle est maintenant produite. |
| 7 | Étape **égalité CPU↔GPU intégrée** : `collect-corpus.mjs` dans chaque matrice + `compare-cos.mjs` (du dépôt, présent au tag) en fin de campagne, seuil 1e-5 imprimé en clair | Le 09 l'exigeait (§5) sans la scripter. La campagne ne peut pas publier une accélération qui changerait les vecteurs ; le script refuse désormais de finir sans ce verdict. |
| 8 | Nouveau fichier `scripts/collect-corpus.mjs` : les **60 textes sont embarqués** dans le script | `docs/passe-perfection-2026-12-08/data/perf-comparatif/corpus/corpus-60.json` est **ignoré par git** (`.gitignore` ligne `docs/passe-perfection-2026-12-08/data/` — vérifié le 2026-12-21 via `git check-ignore`) : il ne sera jamais dans un clone au tag v0.2.3. Copie verbatim des 60 textes (2026-12-08), avec la provenance dans l'en-tête du script. |
| 9 | Garde-fous ajoutés : `node --check scripts/bench.js` (échec clair si Node 18 apt), présence de `compare-cos.mjs`, journal `environment.txt` (uname, versions node/java/maven, GPU + pilote) | Ubuntu 24.04 apt fournit nodejs 18.19.1, qui ne sait pas parser un module ESM sans `package.json` (le dépôt n'en a pas) : bench.js échouerait. Le garde-fou donne l'erreur exacte au lieu d'un échec cryptique ; `environment.txt` est la preuve de machine datée exigée par les règles du projet. |
| 10 | Nettoyage par **trap EXIT global** (PIDs serveur + sampler dans des variables globales), au lieu du `trap RETURN` de l'original | Le `trap RETURN` ne se déclenche pas si une commande échoue sous `set -e` (le script sort directement) : le serveur serait resté vivant — et facturé. Le trap EXIT tue NOS processus même en cas d'échec. Toujours aucun kill-all : seuls le serveur démarré par la matrice et son sampler sont visés (et `wait` n'est appelé que sur un PID non vide). |
| 11 | En-tête et commentaires datés 2026-12-21 + bandeau « aucun résultat GPU à ce jour » | Règle du chantier : chaque livrable porte sa date et son statut honnête ; rien ici n'est un résultat. |

**Non modifié (volontairement)** : scénarios S1/S2/S3 (`--open-loop --rate 3/6`, `--concurrency 16`,
warmup 50, 3 répétitions, rejet drift > 50 ms), balayage 16/32/64, flags JVM (`-Xmx1g`,
`-XX:MaxDirectMemorySize=512m`, `--enable-native-access=ALL-UNNAMED`), port 8858,
`MODEL_DIR=/models`, boucle santé 450 × 2 s, `SHA256SUMS`. Ce sont exactement les paramètres de
l'instrument `scripts/bench.js` v2 (identiques au tag v0.2.3, vérifié le 2026-12-21).
