# 09 — Protocole GPU (RunPod / Vast.ai) — prêt à exécuter, en attente d'accord de dépense

**Rédigé :** 2026-12-13 (session FLASH). **Statut :** protocole prêt ; **aucune mesure GPU
n'existe à ce jour** — rien dans ce document n'est un résultat. Toute exécution attend
l'accord de dépense de Thomas (plan §3, axe Performance, trou n°1).

## 1. Question à laquelle cette campagne répond

Le profil Maven `gpu` compile et se package (CI `build-gpu` verte, run 49038366576) mais
**l'exécution CUDA n'a jamais été mesurée** sur aucune machine. La campagne doit produire :

1. la latence S1/S2/S3 de Jing-Embed int8 avec `-Djingembed.execution-provider=cuda`,
   même matrice et même instrument (`scripts/bench.js` v2) que le CPU ;
2. le débit de saturation GPU (balayage 16/32/64 concurrence) — le genou CPU ~9,5-10 req/s
   est le chiffre à battre ;
3. l'égalité numérique CPU↔GPU (cosinus des vecteurs dense sur le corpus 60 textes) —
   une accélération qui change les vecteurs n'est pas publiable ;
4. la preuve d'exécution CUDA réelle (log ORT + `nvidia-smi`), jamais une supposition.

**Ce que la campagne ne prouvera pas :** « plus rapide du monde » (une machine, un GPU),
le comportement multi-locataires, ni la qualité des têtes sparse/ColBERT sur GPU (seules
les sorties dense seront comparées ; les têtes sont calculées par les mêmes kernels).

## 2. Fournisseurs et prix (relevés externes datés 2026-12-13)

| Offre | Prix relevé | Source |
|---|---|---|
| RunPod RTX A5000 24 Go (Secure Cloud) | **0,27 $/h** | [runpod.io/product/cloud-gpus](https://www.runpod.io/product/cloud-gpus) (page « Updated August 27, 2026 ») |
| RunPod RTX 4090 24 Go (Secure Cloud) | **0,89 $/h** (Community 0,34 $/h) | [runpod.io/gpu-models/rtx-4090](https://www.runpod.io/gpu-models/rtx-4090), [runpod.io/pricing](https://www.runpod.io/pricing) |
| Vast.ai RTX 4090 ( marché communautaire) | à partir de ~**0,37 $/h**, variable, pas de tarif on-demand garanti | [gpueconomy.com/providers/vast-ai/rtx-4090](https://gpueconomy.com/providers/vast-ai/rtx-4090) (relevé 2026-12-06) |

**Recommandation :** RunPod **Secure Cloud RTX A5000** pour la reproductibilité (tarif fixe,
même hôte, pas de marché spot) ; une passe 4090 en option si le premier résultat laisse
croire que le GPU est le facteur limitant.

**Budget :** 2-4 h de pod A5000 = **0,54-1,08 $** (~0,5-1 €) ; la même chose sur 4090 =
1,78-3,56 $. Même une journée entière de mise au point reste sous 10-25 €. Le budget
10-40 € accordé en principe n'est donc pas le facteur limitant : la limite est le temps
humain d'exécution et l'accord explicite.

## 3. Prérequis techniques (à vérifier au premier pod — marqués « à vérifier »)

- Le jar `onnxruntime_gpu` 1.32.0 exige, d'après les DT_NEEDED du jar : **pilote NVIDIA
  R580+**, **runtime CUDA 13**, **cuDNN 9**, CC ≥ 7,5. A5000 = CC 8.6, 4090 = CC 8.9 :
  compatibles CC. La disponibilité d'une image cloud avec CUDA 13 + cuDNN 9 est la
  **inconnue n°1** — à vérifier avant de recruter le pod.
- Java 21 (Temurin) + Maven 3.9+ dans le pod ; git ; curl ; node 24 pour `bench.js`.
- Disque conteneur ≥ 30 Go (dépôt + `target` + modèle int8 ~570 Mo + jar GPU 399 Mo).
- Le téléchargement du modèle depuis huggingface.co doit fonctionner depuis le pod
  (RunPod : oui en général ; Vast : variable).

## 4. Séquence d'exécution (copier-coller)

```bash
# 1) Pod RunPod : image de base CUDA 13 + cuDNN 9 (tag exact A VERIFIER au catalogue)
#    Exemple de reference : nvidia/cuda:13.0.0-cudnn-runtime-ubuntu24.04
#    (si absente : ubuntu:24.04 + apt install cuda-toolkit-13-0 libcudnn9-cuda-13)
# 2) Outils
apt-get update -qq && apt-get install -y -qq git curl maven openjdk-21-jdk nodejs npm
# 3) Dépôt au tag exact
git clone https://github.com/thomas-jing-embed/jing-embed.git
cd jing-embed && git checkout v0.2.2
# 4) Build GPU (le jar CPU n'est PAS suffisant)
mvn -B -ntp -P gpu -DskipTests package
# 5) Modèle int8 en cache local (laisse le serveur le télécharger, empreintes épinglées)
mkdir -p /models
# 6) Campagne auto-contenue (script fourni)
MODEL_DIR=/models bash docs/passe-nuit-excellence-2026-12-13/flash/scripts/gpu-bench.sh
# 7) Rapatrier les JSON (scp) PUIS DÉTRUIRE LE POD — la facturation continue à l'arrêt du script
```

Le script `gpu-bench.sh` (dans `flash/scripts/`) : démarre le serveur en mode cuda,
vérifie `/v1/health`, enregistre `nvidia-smi` pendant les runs, exécute S1/S2/S3 ×3
(warmup 50, rejet de drift >50 ms), un balayage 16/32/64 en boucle fermée, puis tue son
serveur en `trap EXIT`. Il écrit tout sous `results/` (JSON bruts + logs + CSV GPU).

## 5. Précision CPU↔GPU (obligatoire avant toute publication de vitesse)

Protocole : sur la **même** machine GPU, lancer le serveur en `cpu` puis en `cuda`, envoyer
les 60 textes du corpus `docs/passe-perfection-2026-12-08/data/perf-comparatif/corpus/corpus-60.json`,
et calculer le cosinus par paire (script `compare-cos.mjs` de la passe Excellence, déclaré
comme outil externe). Attendu : **1,000000** (mêmes poids int8, seuls les kernels changent).
Tout écart > 1e-5 invalide la comparaison de vitesse et doit être expliqué (ordre des
opérations, fusion de kernels) avant publication.

## 6. Points de vigilance mesurés ailleurs (à ne pas oublier sur GPU)

- Le warmup int8 **CPU** mesuré cette nuit est de **126-148 s** au démarrage (deux mesures,
  13/12) : sur GPU, prévoir un `start-period` équivalent avant de juger une latence.
- Le pic mémoire natif ORT n'est pas borné par `-Xmx` ; sur GPU, surveiller `memory.used`
  (le modèle int8 ~570 Mo + arène) et refuser un GPU 16 Go seulement après mesure.
- Ne jamais comparer un chiffre GPU à un chiffre CPU de **jours différents** sans le dire :
  la campagne doit ré-exécuter la matrice CPU sur le pod GPU le même jour (le script le
  prévoit : mode cpu puis mode cuda).
