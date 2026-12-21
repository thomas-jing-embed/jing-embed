# 01 — Protocole GPU revalidé au 2026-12-21 (RunPod / Vast.ai)

**Rédigé le 2026-12-21 (Europe/Paris).** **Statut : aucun résultat GPU à ce jour — campagne
préparée, exécution en attente de l'accord de dépense de Thomas.** Rien dans ce dossier n'est un
résultat ; rien ne quitte ce dossier sans GO explicite de Thomas (porte de communication fermée).

Ce document **remplace** le protocole daté du 13/12
`docs/passe-nuit-excellence-2026-12-13/flash/09-protocole-gpu-runpod-vast.md` (document
historique, non modifié) en le référençant. Répond à l'item P2 n°6 du backlog 6 axes
(`docs/verification-6-axes-2026-12-20/11-backlog-priorise.md`) : « campagne GPU datée — seul
chemin honnête vers “plus rapide du monde” ».

## 1. Question à laquelle cette campagne répond

Le profil Maven `gpu` compile et se package (CI `build-gpu` verte) mais **l'exécution CUDA n'a
jamais été mesurée** sur aucune machine (au 2026-12-21). La campagne doit produire, sur un pod
loué, avec l'instrument `scripts/bench.js` v2 (identique au tag v0.2.3, vérifié le 2026-12-21) :

1. la latence S1/S2/S3 de Jing-Embed int8 avec `-Djingembed.execution-provider=cuda` ;
2. le débit de saturation GPU (balayage 16/32/64 en boucle fermée) — le genou CPU ~9,5-10 req/s
   du poste Windows est un repère de motivation, pas un seuil de validation ;
3. l'égalité numérique CPU↔GPU (cosinus des vecteurs **denses** sur les 60 textes du corpus
   2026-12-08) — une accélération qui change les vecteurs n'est pas publiable ;
4. la preuve d'exécution CUDA réelle (log ORT + `nvidia-smi`), jamais une supposition.

## 2. Ce qui change vs le protocole du 13/12

| # | Point | 13/12 | 21/12 |
|---|---|---|---|
| 1 | Tag mesuré | v0.2.2 | **v0.2.3** (`git checkout v0.2.3`, tag `53b3d9c`, ancêtre de main) — le binaire publié à caractériser |
| 2 | Build GPU | `mvn -B -ntp -P gpu -DskipTests package` | **deux builds avec `clean`** : jar CPU de référence puis jar GPU (`mvn -B -ntp -P gpu -DskipTests clean package`) — l'EP CPU du jar GPU n'ayant jamais été vérifié, la référence CPU même-jour utilise le jar CPU |
| 3 | Maven | « Maven 3.9+ » supposé | **exigence confirmée et durcie** : Quarkus 3.40.1.2 déclare `[3.9.0,)` (pom `quarkus-build-parent`, Maven Central) ; apt Ubuntu 24.04 = 3.8.7 → **étape tarball 3.9.9 ajoutée** |
| 4 | Node | « node 24 » supposé | **étape d'installation ajoutée** : bench.js est un module ESM sans `package.json` (détection de syntaxe ESM nécessaire, Node ≥ 20.19) ; apt Ubuntu 24.04 = 18.19.1 → **NodeSource 24.x** |
| 5 | Warmup | « 126-148 s int8 CPU (13/12) → start-period » | **chiffre re-daté** : il valait pour v0.2.2 (9 démarrages, 126,7-146,7 s) ; au tag v0.2.3 le warmup est **minimal** (un texte court, cold start 8,7-10,7 s mesurés T18 2026-12-14). La boucle santé 15 min + la préchauffe restent par sécurité, et le premier démarrage sur pod inclut le téléchargement du modèle (~570 Mo) |
| 6 | Égalité CPU↔GPU | exigée §5, non scriptée | **scriptée** : collecte des 60 vecteurs dans chaque mode (`scripts/collect-corpus.mjs`), verdict cosinus automatique (seuil 1e-5) |
| 7 | `nvidia-smi` | annoncé par le 09, absent du script | **réellement implémenté** (CSV toutes les 5 s + bloc GPU/pilote) |
| 8 | `gpu-bench.sh` | bug de chemin racine (5 niveaux au lieu de 4) | corrigé (`git rev-parse --show-toplevel`) — détails : `scripts/CHANGES.md` |

## 3. Revalidation point par point (fait du 13/12 → constat du 21/12 → source datée)

Chaque source ci-dessous a été consultée le **2026-12-21** (Europe/Paris) ; les relevés de prix
agrégés portent leur propre date de capture.

| Fait du 13/12 | Constat du 21/12 | Source (URL, date) |
|---|---|---|
| RunPod A5000 Secure Cloud **0,27 $/h** | **CONFIRMÉ, inchangé** — 0,27 $/GPU-h on-demand Secure Cloud (capture du 2026-12-09 16:40 UTC depuis runpod.io/pricing) ; page runpod.io/pricing elle-même consultée le 2026-12-21 (page dynamique) | [gpueconomy.com/providers/runpod/rtx-a5000](https://gpueconomy.com/providers/runpod/rtx-a5000) (capture 2026-12-09) ; [runpod.io/pricing](https://www.runpod.io/pricing) (consultée 2026-12-21) |
| RunPod RTX 4090 **0,89 $/h** Secure / 0,34 Community | **CONFIRMÉ, inchangé** — 0,89 $/h Secure Cloud, 0,34 $/h Community ; le taux on-demand est inchangé depuis le 2026-10-08 selon l'agrégateur | [gpueconomy.com/providers/runpod](https://gpueconomy.com/providers/runpod) (capture 2026-12-09 16:40 UTC) ; [runpod.io/gpu-models/rtx-4090](https://www.runpod.io/gpu-models/rtx-4090) (consultée 2026-12-21, page dynamique) |
| Vast.ai RTX 4090 « à partir de ~0,37 $/h » | **ÉVOLUTION** : dernier relevé agrégé = plancher **0,40 $/h** (machines multi-GPU) / 0,43 $/h (simple), toujours sans tarif on-demand garanti (capture 2026-12-09) ; au moment de la consultation (2026-12-21) la page Vast indiquait « No current offers » pour la 4090 — marché spot vide à l'instant T | [gpueconomy.com/providers/vast-ai/rtx-4090](https://gpueconomy.com/providers/vast-ai/rtx-4090) (capture 2026-12-09) ; [vast.ai/pricing/gpu/RTX-4090](https://vast.ai/pricing/gpu/RTX-4090) (consultée 2026-12-21) |
| Image pod « `nvidia/cuda:13.0.0-cudnn-runtime-ubuntu24.04` (à vérifier) » | **CONFIRMÉE EXISTANTE ET ACTIVE** : API Docker Hub = `tag_status: active`, amd64 + arm64, ~1,96 Go compressé, digest manifest-list `sha256:f2c12914…28c6e`, dernier push 2025-08-09, **dernier pull 2026-12-21 11:18 UTC** (usage récent constaté) ; le manifeste officiel NVIDIA liste ce tag (`dist/13.0.0/ubuntu24.04/runtime/cudnn`) | [hub.docker.com/r/nvidia/cuda/tags](https://hub.docker.com/r/nvidia/cuda/tags) (consultée 2026-12-21) ; API [hub.docker.com/v2/repositories/nvidia/cuda/tags/13.0.0-cudnn-runtime-ubuntu24.04](https://hub.docker.com/v2/repositories/nvidia/cuda/tags/13.0.0-cudnn-runtime-ubuntu24.04) (consultée 2026-12-21) |
| Images Docker Hub personnalisées utilisables sur RunPod | **CONFIRMÉ** : la doc RunPod couvre les templates « custom » (champ Container image ; mise en garde explicite sur les tags `:latest` mutables — nous épinglons un tag exact) | [docs.runpod.io/pods/templates/create-custom-template](https://docs.runpod.io/pods/templates/create-custom-template) (consultée 2026-12-21) |
| Exigences jar `onnxruntime_gpu` 1.32.0 : pilote **R580+**, CUDA 13, cuDNN 9, CC ≥ 7,5 | **INCHANGÉ** (lecture DT_NEEDED du jar, interne, 2026-12-06). A5000 = CC 8.6, 4090 = CC 8.9 → compatibles. L'image couvre CUDA 13 + cuDNN 9 (variante `runtime/cudnn`). Le **pilote hôte** reste à contrôler par `nvidia-smi` au premier pod (inconnue résiduelle, jamais vérifiée) | pom du projet (tag v0.2.3, commentaire daté 2026-12-06) ; [gitlab.com/nvidia/container-images/cuda](https://gitlab.com/nvidia/container-images/cuda) (manifeste image, via recherche datée 2026-12-21) |
| « Maven 3.9+ dans le pod » | **EXIGENCE CONFIRMÉE** : `quarkus-build-parent` 3.40.1.2 déclare `<supported-maven-versions>[3.9.0,)</supported-maven-versions>` (plage interprétée par les enforcer-rules Quarkus) ; apt Ubuntu 24.04 fournit 3.8.7 → hors plage. Étape tarball 3.9.9 ajoutée à la séquence | [repo1.maven.org/.../quarkus-build-parent/3.40.1.2/quarkus-build-parent-3.40.1.2.pom](https://repo1.maven.org/maven2/io/quarkus/quarkus-build-parent/3.40.1.2/quarkus-build-parent-3.40.1.2.pom) (consultée 2026-12-21) |
| « node 24 pour bench.js » | **CONFIRMÉ + étape d'installation ajoutée** : le dépôt n'a aucun `package.json` et bench.js utilise `import` + top-level await + `fetch` + `AbortSignal.timeout` (détection de syntaxe ESM par défaut uniquement à partir de Node 20.19/22.7) ; apt Ubuntu 24.04 = 18.19.1 → échec garanti. Vérifié le 2026-12-21 sur le poste de Thomas : `node --check scripts/bench.js` OK sur Node **24.14.0**. Le script d'installation NodeSource 24.x existe et est servi | scripts/bench.js (tag v0.2.3) ; [deb.nodesource.com/setup_24.x](https://deb.nodesource.com/setup_24.x) (consultée 2026-12-21, script servi) |
| Instrument = `scripts/bench.js` v2 | **CONFIRMÉ IDENTIQUE AU TAG** : `git diff v0.2.3 -- scripts/bench.js` = vide (vérifié 2026-12-21) — la campagne mesure avec l'instrument exact du binaire publié | dépôt local, tag v0.2.3 (vérifié 2026-12-21) |
| Disque conteneur ≥ 30 Go | **INCHANGÉ** : image 1,96 Go + deux builds Maven (~1,5 Go de dépendances) + deux arbres quarkus-app (jar GPU 399 Mo) + modèle int8 ~570 Mo + résultats — à vérifier au déploiement (RunPod A5000 : disque conteneur standard suffisant, jamais mesuré par nous) | estimation interne 2026-12-21 (aucune mesure — à confirmer au premier pod) |
| Téléchargement HF depuis le pod | **INCHANGÉ** : réputé fonctionnel sur RunPod, jamais testé par nous ; les 3 empreintes SHA-256 du modèle int8 sont **épinglées au tag** (`jingembed.model.expected-sha256`, `application.properties`) — l'intégrité ne dépend pas du réseau | src/main/resources/application.properties (tag v0.2.3, vérifié 2026-12-21) |

## 4. Prix datés au 21/12 et budget re-calculé

| Offre | Prix | Source datée |
|---|---|---|
| RunPod RTX A5000 24 Go — Secure Cloud, on-demand | **0,27 $/h** (inchangé vs 13/12) | gpueconomy, capture 2026-12-09 16:40 UTC depuis runpod.io/pricing |
| RunPod RTX 4090 24 Go — Secure Cloud / Community | **0,89 $/h** / 0,34 $/h (inchangés) | idem |
| Vast.ai RTX 4090 (marché spot, aucune offre listée le 2026-12-21 à la consultation) | plancher agrégé **0,40 $/h** (multi-GPU) / 0,43 $/h | gpueconomy, capture 2026-12-09 ; vast.ai consultée 2026-12-21 (« No current offers ») |

**Budget (re-calculé le 2026-12-21)** : 2 h d'A5000 = 0,54 $ ; 4 h = 1,08 $ ; même 24 h
(une journée entière de mise au point) = 6,48 $. 4 h de 4090 = 3,56 $ ; 10 h = 8,90 $. Vast
4090 (si offre dispo) : 4 h ≈ 1,6-1,7 $. Même avec un taux €/$ défavorable (1 € = 0,9 $), 4 h
d'A5000 ≈ 1,2 € et une journée complète ≈ 7,2 € : **largement sous le budget 10-40 € accordé**.
La limite n'est pas le budget, c'est le temps humain d'exécution et l'accord explicite de Thomas.

**Recommandation inchangée et renforcée** : RunPod **Secure Cloud A5000** (tarif fixe, même
hôte, pas de marché spot ; et le spot Vast était vide le 21/12 à la consultation). Une passe
4090 en option si le premier résultat laisse croire que le GPU est le facteur limitant.

## 5. Image pod (référence exacte)

- **Image** : `nvidia/cuda:13.0.0-cudnn-runtime-ubuntu24.04` — existante et active (voir tableau
  §3). Variante `runtime/cudnn` = bibliothèques CUDA 13 (cudart/cublas/curand…) + cuDNN 9, sans
  outillage de compilation (suffisant pour exécuter, pas pour compiler du CUDA — nous n'en
  avons pas besoin). Le **pilote** est fourni par l'hôte, pas par l'image.
- **Fallback si le tag venait à disparaître** (jamais testé, à valider au premier pod) :
  `ubuntu:24.04` + `apt-get install -y cuda-toolkit-13-0 libcudnn9-cuda-13` — noté en inconnue
  résiduelle, à n'utiliser qu'en dernier recours.

## 6. Séquence d'exécution complète (copier-coller)

Exécutée **dans le pod** (Web Terminal RunPod), depuis n'importe quel dossier :

```bash
# 0) Vérifier le GPU et le pilote (exigence : pilote >= R580, CC >= 7.5) — preuve à conserver
nvidia-smi

# 1) Outils système + Node 24 (apt nodejs 18.19.1 est TROP ANCIEN pour bench.js ESM)
apt-get update -qq && apt-get install -y -qq git curl unzip openjdk-21-jdk ca-certificates gnupg
curl -fsSL https://deb.nodesource.com/setup_24.x | bash -
apt-get install -y -qq nodejs

# 2) Maven 3.9.9 (Quarkus 3.40.1.2 exige [3.9.0,) — apt ne fournit que 3.8.7)
cd /opt
curl -fsSLO https://archive.apache.org/dist/maven/maven-3/3.9.9/binaries/apache-maven-3.9.9-bin.tar.gz
tar xzf apache-maven-3.9.9-bin.tar.gz && ln -sf /opt/apache-maven-3.9.9/bin/mvn /usr/local/bin/mvn
cd /

# 3) Vérifier les versions (attendu : node >= 20.19, mvn 3.9.9, openjdk 21)
node --version && mvn -version && java -version

# 4) Dépôt public au tag exact du binaire publié à caractériser
git clone https://github.com/thomas-jing-embed/jing-embed.git
cd jing-embed && git checkout v0.2.3 && git describe --tags --exact-match

# 5) Copier les scripts de CE dossier (depuis le poste de Thomas : scp) puis lancer la campagne
mkdir -p /models
scp -P <PORT_SSH> scripts/gpu-bench.sh scripts/collect-corpus.mjs root@<ADRESSE_POD>:/root/jing-embed/scripts/   # depuis le poste
tmux new -s bench                 # dans le pod — le run dure ~30-60 min, tmux survit aux coupures
MODEL_DIR=/models bash scripts/gpu-bench.sh 2>&1 | tee campaign.log
```

Le script : vérifie le tag, vérifie node, build CPU puis GPU (avec `clean`), prouve les deux
jars ORT, démarre le serveur `cpu` (jar CPU) puis `cuda` (jar GPU), attend `/v1/health`
(jusqu'à 15 min : téléchargement du modèle int8 épinglé + cold start), préchauffe 16c×64,
exécute S1/S2/S3 ×3 (warmup 50, rejet drift > 50 ms), balayage 16/32/64, collecte les 60
vecteurs du corpus dans chaque mode, compare les cosinus (seuil 1e-5), écrit tout sous
`docs/passe-preuve-gpu-2026-12-21/data/gpu/` + `SHA256SUMS`, puis tue son serveur.

**Étapes fragiles repérées (test mental du début à la fin)** :
1. **Pilote hôte** : si `nvidia-smi` indique un pilote < R580, le jar GPU ne chargera pas —
   choisir un autre hôte/offre avant de continuer (jamais vérifié, c'est le premier contrôle).
2. **apt nodejs** : installer NodeSource AVANT toute utilisation de `node` (sinon `node --check`
   échoue et le script s'arrête — message prévu à cet effet).
3. **Ordre des builds** : le build GPU avec `clean` détruit `target` ; la copie du jar CPU doit
   précéder le build GPU (le script le fait dans le bon ordre ; ne pas lancer de build manuel
   entre les deux).
4. **Premier démarrage** : téléchargement HF (~570 Mo) ; si le serveur meurt pendant, lire
   `server-cpu-same-day.log` (fin de log affichée par le script).
5. **Drift open-loop** : sur un pod chargé, S1/S3 peuvent dépasser 50 ms de dérive → le script
   re-mesure (jusqu'à 3 tentatives) puis échoue proprement ; ne pas « corriger » les JSON à la
   main, relancer.
6. **Fin de campagne ≠ fin de facturation** : le script s'arrête, le pod continue d'être loué.

## 7. Égalité numérique CPU↔GPU (obligatoire avant toute publication de vitesse)

Sur la **même** machine GPU, le script lance le serveur en `cpu` (jar CPU) puis en `cuda`
(jar GPU), envoie les 60 textes du corpus (2026-12-08, embarqués dans `collect-corpus.mjs` car
`corpus-60.json` est ignoré par git — vérifié 2026-12-21) et calcule le cosinus par paire avec
`docs/passe-excellence-2026-12-10/tei/compare-cos.mjs` (présent au tag v0.2.3).

- **Attendu : 1,000000** (mêmes poids int8, seuls les kernels changent).
- **Tout écart > 1e-5 invalide la comparaison de vitesse** et doit être expliqué (ordre des
  opérations, fusion de kernels) avant publication.
- Seules les sorties **denses** sont comparées ; les têtes sparse/ColBERT passent par les mêmes
  kernels mais leurs sorties ne font pas partie du critère.

## 8. Précautions (héritées du 13/12, re-datées)

- **Start-period** : au tag v0.2.3, warmup minimal (un texte court) et cold start 8,7-10,7 s
  (T18, 2026-12-14) — le « 126-148 s » du 13/12 valait pour v0.2.2 (9 démarrages, 126,7-146,7 s)
  et ne s'applique plus. La boucle santé de 15 min + la préchauffe restent par sécurité ; sur
  GPU, le premier lot couvre aussi l'initialisation CUDA et l'autotuning des kernels.
- **Mémoire** : le pic mémoire natif ORT n'est pas borné par `-Xmx` ; surveiller `memory.used`
  (modèle int8 ~570 Mo + arène) et ne refuser un GPU 16 Go qu'après mesure (A5000/4090 = 24 Go).
- **Même jour, même machine** : ne jamais comparer un chiffre GPU à un chiffre CPU de jours ou
  de machines différents sans le dire. La campagne ré-exécute la matrice CPU sur le pod le même
  jour (le script le fait : mode cpu puis mode cuda). Les chiffres du poste Windows (20/12)
  restent un repère, jamais un comparateur.
- **Détruire le pod** : la facturation continue à l'arrêt du script — rapatrier les JSON puis
  terminer le pod immédiatement (checklist 02).

## 9. Inconnues résiduelles (honnêteté datée)

1. **Pilote hôte RunPod ≥ R580** : jamais vérifié par nous (aucune page publique consultée ne le
   garantit) — premier contrôle au pod (`nvidia-smi`). Si échec : autre hôte ou Vast (pilotes
   variables par offre).
2. **Exécution réelle de l'EP CUDA d'ORT 1.32.0 en int8** : seule la compilation CI est verte ;
   l'exécution n'a jamais été mesurée nulle part — c'est précisément l'objet de la campagne.
3. **Téléchargement HF depuis le pod** : réputé OK sur RunPod, jamais testé par nous.
4. **Taille de disque et volume de l'offre louée** : dépendent de l'offre choisie au moment de la
   location (estimation ~8 Go nécessaires, à vérifier avant de lancer le build).
5. **Comparabilité** : rien de ce qui sera mesuré sur le pod ne sera comparable aux chiffres
   Windows du 20/12 (machine, OS, CPU différents) — seule la paire CPU↔GPU même pod est valide.
6. **Prix** : relevés datés du jour ; le tarif facturé est celui affiché par RunPod au moment de
   la location (périmètre hors de ce dossier : comptes et paiement de Thomas).

## 10. Ce que la campagne NE PROUVERA PAS (à écrire noir sur blanc dans toute communication)

- **« Plus rapide du monde »** — interdit : une machine, un GPU, un modèle, un jour. Un pod ne
  bat aucun record mondial ; il fournit un premier point de mesure GPU daté et reproductible.
- Le comportement multi-locataires / la scalabilité horizontale.
- La qualité des têtes sparse/ColBERT sur GPU (seules les sorties denses sont comparées).
- Le comportement depuis un réseau chinois (jamais testé depuis un réseau chinois, à ce jour).
- La supériorité sur un concurrent quelconque : aucune mesure comparative n'est prévue sur le
  pod ; tout comparatif exigerait de re-mesurer le concurrent sur la même machine, le même jour.

## 11. Références (toutes consultées et datées le 2026-12-21, sauf mention)

- Protocole historique remplacé : `docs/passe-nuit-excellence-2026-12-13/flash/09-protocole-gpu-runpod-vast.md` (2026-12-13, non modifié).
- Script original : `docs/passe-nuit-excellence-2026-12-13/flash/scripts/gpu-bench.sh` (2026-12-13, non modifié) ; différences : `scripts/CHANGES.md` de ce dossier.
- [gpueconomy.com/providers/runpod/rtx-a5000](https://gpueconomy.com/providers/runpod/rtx-a5000) — capture 2026-12-09 16:40 UTC.
- [gpueconomy.com/providers/runpod](https://gpueconomy.com/providers/runpod) — capture 2026-12-09 16:40 UTC (4090 : 0,89/0,34 $/h).
- [gpueconomy.com/providers/vast-ai/rtx-4090](https://gpueconomy.com/providers/vast-ai/rtx-4090) — capture 2026-12-09 16:40 UTC (0,40/0,43 $/h).
- [runpod.io/pricing](https://www.runpod.io/pricing) et [runpod.io/gpu-models/rtx-4090](https://www.runpod.io/gpu-models/rtx-4090) — consultées 2026-12-21 (pages dynamiques, chiffres via captures agrégées datées).
- [vast.ai/pricing/gpu/RTX-4090](https://vast.ai/pricing/gpu/RTX-4090) — consultée 2026-12-21 (« No current offers »).
- [hub.docker.com/r/nvidia/cuda/tags](https://hub.docker.com/r/nvidia/cuda/tags) et API [hub.docker.com/v2/repositories/nvidia/cuda/tags/13.0.0-cudnn-runtime-ubuntu24.04](https://hub.docker.com/v2/repositories/nvidia/cuda/tags/13.0.0-cudnn-runtime-ubuntu24.04) — consultées 2026-12-21 (tag actif, dernier pull 2026-12-21).
- [docs.runpod.io/pods/templates/create-custom-template](https://docs.runpod.io/pods/templates/create-custom-template) — consultée 2026-12-21.
- [repo1.maven.org/.../quarkus-build-parent/3.40.1.2/quarkus-build-parent-3.40.1.2.pom](https://repo1.maven.org/maven2/io/quarkus/quarkus-build-parent/3.40.1.2/quarkus-build-parent-3.40.1.2.pom) — consultée 2026-12-21 (`supported-maven-versions [3.9.0,)`).
- [deb.nodesource.com/setup_24.x](https://deb.nodesource.com/setup_24.x) — consultée 2026-12-21 (script servi).
- `docs/verification-6-axes-2026-12-20/11-backlog-priorise.md` (P2 n°6), `scripts/bench.js` (tag v0.2.3 = HEAD, vérifié 2026-12-21), `pom.xml` (tag v0.2.3).
