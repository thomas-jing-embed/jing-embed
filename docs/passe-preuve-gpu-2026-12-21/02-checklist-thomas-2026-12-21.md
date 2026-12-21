# 02 — Checklist « louer-coller » pour Thomas (RunPod, campagne GPU v0.2.3)

**Rédigée le 2026-12-21 (Europe/Paris).** **Statut : aucun résultat GPU à ce jour — campagne
préparée, exécution en attente de l'accord de dépense de Thomas.**

Cette checklist te fait faire UNE seule chose : louer, coller, collecter, détruire. **Tes comptes
RunPod/Vast.ai et ton paiement sont à toi** — rien ici ne les touche. Budget de principe accordé :
**10-40 €** ; la campagne A5000 complète coûte **≈ 1-2 $** pour 4 h (voir 01 §4).

---

## Étape A — LOUER (RunPod Secure Cloud A5000, ~5 min)

- [ ] Se connecter sur [console.runpod.io](https://console.runpod.io) avec ton compte.
- [ ] **Deploy** → **Pods** → **Secure Cloud** → choisir **RTX A5000** (24 Go, ~0,27 $/h).
- [ ] Template : **Custom** (ou « custom template ») → champ **Container image** :
      `nvidia/cuda:13.0.0-cudnn-runtime-ubuntu24.04`
      (tag vérifié actif le 2026-12-21 — jamais de `:latest`, il est mutable).
- [ ] Disque conteneur ≥ **30 Go** (si le champ existe, sinon laisser le défaut et vérifier
      avec `df -h` au premier bloc).
- [ ] **Deploy** puis ouvrir le **Web Terminal** (ou noter l'adresse/port SSH affichés).
- [ ] Noter ici l'heure de début : `___:___` (Europe/Paris) — pour dater la campagne.

> Libellés d'interface RunPod susceptibles de varier ; référence :
> [docs.runpod.io/pods/templates/create-custom-template](https://docs.runpod.io/pods/templates/create-custom-template) (consultée 2026-12-21).

## Étape B — COLLER (dans le Web Terminal du pod, dans l'ordre)

### B1. Vérifier le GPU et le pilote (PREMIER geste, jamais négociable)

```bash
nvidia-smi
```

- [ ] Pilote affiché **≥ R580** (exigence du jar onnxruntime_gpu 1.32.0) ; sinon : **détruire
      ce pod** et relouer un autre hôte. Copier la sortie : c'est une preuve.
- [ ] `df -h` : vérifier ≥ 30 Go libres sur `/`.

### B2. Outils système + Node 24 (apt nodejs 18.19.1 est TROP ANCIEN pour bench.js)

```bash
apt-get update -qq && apt-get install -y -qq git curl unzip openjdk-21-jdk ca-certificates gnupg tmux
curl -fsSL https://deb.nodesource.com/setup_24.x | bash -
apt-get install -y -qq nodejs
```

### B3. Maven 3.9.9 (Quarkus 3.40.1.2 exige Maven ≥ 3.9.0 ; apt ne fournit que 3.8.7)

```bash
cd /opt
curl -fsSLO https://archive.apache.org/dist/maven/maven-3/3.9.9/binaries/apache-maven-3.9.9-bin.tar.gz
tar xzf apache-maven-3.9.9-bin.tar.gz && ln -sf /opt/apache-maven-3.9.9/bin/mvn /usr/local/bin/mvn
cd /
```

- [ ] Vérifier : `node --version` (≥ 20.19, attendu 24.x), `mvn -version` (3.9.9), `java -version` (21).

### B4. Cloner le dépôt public au tag exact du binaire publié

```bash
git clone https://github.com/thomas-jing-embed/jing-embed.git
cd jing-embed && git checkout v0.2.3 && git describe --tags --exact-match
```

- [ ] Le dernier affichage dit **v0.2.3** (sinon, tout ce qui suit mesurerait autre chose).

### B5. Amener les deux scripts du dossier (depuis TON poste, pas dans le pod)

```bash
# Sur TON poste Windows (PowerShell), adapter l'adresse/le port donnés par RunPod :
scp -P <PORT_SSH> "docs\passe-preuve-gpu-2026-12-21\scripts\gpu-bench.sh" "docs\passe-preuve-gpu-2026-12-21\scripts\collect-corpus.mjs" root@<ADRESSE_POD>:/root/jing-embed/scripts/
```

> Alternative si scp te résiste : ouvre chaque fichier sur ton poste, copie le contenu, et dans
> le pod : `nano scripts/gpu-bench.sh` → coller → Ctrl+O → Ctrl+X (idem pour collect-corpus.mjs).
> Vérifie ensuite que les fichiers collés contiennent bien tout (dernière ligne = le `echo TERMINE`).

- [ ] `head -5 scripts/gpu-bench.sh` dans le pod affiche l'en-tête « ADAPTATION datée 2026-12-21 ».

### B6. Lancer la campagne (~30-60 min ; tmux pour survivre aux coupures réseau)

```bash
mkdir -p /models
tmux new -s bench
MODEL_DIR=/models bash scripts/gpu-bench.sh 2>&1 | tee campaign.log
```

- [ ] Le script affiche ses garde-fous (tag v0.2.3, node, compare-cos.mjs) puis les deux builds
      (CPU d'abord, GPU ensuite — ne pas lancer de commande Maven manuelle entre les deux).
- [ ] La matrice `cpu-same-day` se termine, puis `cuda` commence.
- [ ] À la fin : le script imprime `egalite CPU<->GPU tenue (meanCos=…)` (ou un avertissement
      explicite) et `TERMINE — rapatrier … puis DETRUIRE LE POD`.
- [ ] Si tu dois quitter : `Ctrl+B` puis `D` (détache), et `tmux attach -t bench` pour revenir.

> Durée indicative : S1+S2+S3 ×3 ≈ 40 min par matrice + préchauffe + balayage + corpus — compter
> **1 h de marge** ; à 0,27 $/h, une heure de plus coûte 0,27 $.

## Étape C — COLLECTER (rapatrier les JSON bruts)

```bash
# Sur TON poste Windows :
scp -r -P <PORT_SSH> root@<ADRESSE_POD>:/root/jing-embed/docs/passe-preuve-gpu-2026-12-21/data/gpu "docs\passe-preuve-gpu-2026-12-21\"
```

- [ ] Vérifier que `docs\passe-preuve-gpu-2026-12-21\data\gpu\SHA256SUMS` est là et que
      `certutil -hashfile <fichier> SHA256` (ou `Get-FileHash`) colle avec une ligne du fichier.
- [ ] Les fichiers attendus : `environment.txt`, `ort-jar-cpu.txt`, `ort-jar-gpu.txt`,
      `server-cpu-same-day.log`, `server-cuda.log`, `cuda-proof-cuda.txt`, `gpu-cuda.csv`,
      `prechauffe-*.json`, `s1/s2/s3-*-rep1..3.json` (×2 modes), `sweep-c16/32/64-*.json` (×2),
      `corpus-*.json` (×2), `cos-cpu-cuda.json` + `.summary`, `SHA256SUMS`.

## Étape D — DÉTRUIRE LE POD (la facturation continue à l'arrêt du script)

- [ ] **Terminate** le pod dans la console RunPod (et confirmer). Le script qui se termine ne
      coupe RIEN : tant que le pod existe, tu paies.
- [ ] Vérifier dans la console que le pod est bien « terminated » et noter le **coût total
      affiché** ici : `___ $` (attendu ≈ 1-2 $ pour la campagne A5000).
- [ ] Noter la date/heure de fin : `___:___` — la campagne est alors datée début/fin.

---

**Rappels** : comptes et paiement = les tiens (hors périmètre de ce dossier) ; aucune
publication sans GO explicite de Thomas ; les résultats devront être publiés datés avec machine
et JSON bruts — jamais un chiffre nu.
