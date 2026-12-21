#!/usr/bin/env bash
# gpu-bench.sh — campagne GPU Jing-Embed v0.2.3.
# ADAPTATION datée 2026-12-21 de docs/passe-nuit-excellence-2026-12-13/flash/scripts/gpu-bench.sh
# (voir CHANGES.md de ce dossier pour la liste complète des différences et pourquoi).
# Statut : aucun résultat GPU à ce jour — campagne préparée, exécution en attente de l'accord
# de dépense de Thomas.
#
# A exécuter DANS le pod GPU, depuis n'importe quel sous-dossier du dépôt cloné AU TAG v0.2.3.
# Auto-contenu : deux builds (jar CPU de référence + jar GPU), serveur démarré, mesures
# (latence S1/S2/S3 ×3, balayage 16/32/64, collecte corpus, égalité cosinus CPU<->GPU),
# serveur tué — jamais de kill-all.
# Prérequis pod : image nvidia/cuda:13.0.0-cudnn-runtime-ubuntu24.04, JDK 21, Maven 3.9+,
# Node >= 20.19 (NodeSource 24.x recommandé), git, curl, unzip, ~30 Go de disque.
set -euo pipefail

PORT="${PORT:-8858}"
MODEL_DIR="${MODEL_DIR:-/models}"
REPO="$(git rev-parse --show-toplevel)"
RESULTS="$REPO/docs/passe-preuve-gpu-2026-12-21/data/gpu"
mkdir -p "$RESULTS"
cd "$REPO"

# --- Environnement daté (preuve de machine, consignée avec les résultats) ---
{
  echo "# gpu-bench.sh v2 (2026-12-21) — $(date -Is)"
  echo "uname=$(uname -a)"
  node --version
  java -version 2>&1 | head -1
  mvn -version 2>/dev/null | head -1 || true
  nvidia-smi --query-gpu=name,driver_version,memory.total --format=csv,noheader 2>/dev/null || echo "nvidia-smi indisponible"
} | tee "$RESULTS/environment.txt"

# --- Garde-fous ---
TAG="$(git describe --tags --exact-match 2>/dev/null || echo '?')"
if [ "$TAG" != "v0.2.3" ]; then
  echo "ERREUR : le dépôt doit être au tag v0.2.3 (git checkout v0.2.3) — tag actuel : $TAG" >&2
  exit 1
fi
if ! node --check scripts/bench.js >/dev/null 2>&1; then
  echo "ERREUR : node trop ancien pour scripts/bench.js (module ESM sans package.json) — installer NodeSource 24.x" >&2
  exit 1
fi
if [ ! -f docs/passe-excellence-2026-12-10/tei/compare-cos.mjs ]; then
  echo "ERREUR : compare-cos.mjs absent du dépôt (attendu au tag v0.2.3)" >&2
  exit 1
fi

# --- Nettoyage global (trap EXIT) : même si une commande échoue sous set -e, le serveur et le
#     sampler nvidia-smi sont tués (jamais de kill-all : seuls NOS processus sont visés). ---
SRV=""
SMIPS=""
cleanup_server() {
  if [ -n "$SRV" ]; then kill "$SRV" 2>/dev/null || true; wait "$SRV" 2>/dev/null || true; SRV=""; fi
  if [ -n "$SMIPS" ]; then kill "$SMIPS" 2>/dev/null || true; SMIPS=""; fi
}
trap cleanup_server EXIT

# --- Builds (l'ordre compte : clean détruit target, on sauve donc le jar CPU d'abord) ---
if [ ! -f target/quarkus-app/quarkus-run.jar ] || [ ! -d target-cpu-quarkus-app ]; then
  echo "[$(date -Is)] build CPU (jar de référence — même moteur que le binaire v0.2.3 publié)"
  mvn -B -ntp -DskipTests clean package
  cp -r target/quarkus-app target-cpu-quarkus-app
  echo "[$(date -Is)] build GPU (profil gpu, onnxruntime_gpu 1.32.0 — ne JAMAIS lancer sans clean)"
  mvn -B -ntp -P gpu -DskipTests clean package
fi
# Preuve des deux artefacts : quel jar embarque quel ORT (et pas l'inverse).
ls -l target/quarkus-app/lib/main/ 2>/dev/null | grep -i onnxruntime | tee "$RESULTS/ort-jar-gpu.txt" || true
ls -l target-cpu-quarkus-app/lib/main/ 2>/dev/null | grep -i onnxruntime | tee "$RESULTS/ort-jar-cpu.txt" || true

run_matrix() {
  local provider="$1"   # cpu | cuda
  local tag="$2"        # cpu-same-day | cuda
  local jar="$3"        # chemin du quarkus-run.jar à utiliser
  echo "[$(date -Is)] demarrage $tag (provider=$provider, jar=$jar)"
  java -Xms256m -Xmx1g -XX:MaxDirectMemorySize=512m -XX:MaxMetaspaceSize=256m \
    -XX:+ExitOnOutOfMemoryError -Djava.awt.headless=true --enable-native-access=ALL-UNNAMED \
    "-Djingembed.execution-provider=$provider" "-Djingembed.model.dir=$MODEL_DIR" \
    "-Dquarkus.http.port=$PORT" \
    -jar "$jar" > "$RESULTS/server-$tag.log" 2>&1 &
  SRV=$!

  # Échantillon nvidia-smi toutes les 5 s (uniquement en mode cuda) : preuve d'exécution GPU réelle.
  if [ "$provider" = "cuda" ] && command -v nvidia-smi >/dev/null 2>&1; then
    ( while :; do
        nvidia-smi --query-gpu=timestamp,utilization.gpu,memory.used,power.draw,temperature.gpu --format=csv,noheader
        sleep 5
      done ) > "$RESULTS/gpu-$tag.csv" 2>&1 &
    SMIPS=$!
  fi

  # Boucle d'attente santé : jusqu'à 15 min (couvre téléchargement du modèle int8 ~570 Mo
  # au premier démarrage + cold start ; au tag v0.2.3 le warmup est minimal, 8,7-10,7 s mesurés
  # T18 2026-12-14 — la start-period 126-148 s du 13/12 valait pour v0.2.2).
  local ok=0
  for i in $(seq 1 450); do
    if curl -sf "http://127.0.0.1:$PORT/v1/health" >/dev/null; then ok=1; break; fi
    sleep 2
  done
  if [ "$ok" -ne 1 ]; then
    echo "SERVEUR MORT ($tag)"; tail -60 "$RESULTS/server-$tag.log"
    return 1
  fi
  echo "[$(date -Is)] $tag pret — occurrences CUDA/Provider dans le log : $(grep -ciE 'cuda|provider' "$RESULTS/server-$tag.log" || true)"
  grep -i -E 'cuda|provider|execution' "$RESULTS/server-$tag.log" | head -20 > "$RESULTS/cuda-proof-$tag.txt" || true

  # Chauffe 16c x 64 (JIT/autotuning GPU compris — jamais mesurée : c'est le but de la campagne)
  node scripts/bench.js --url "http://127.0.0.1:$PORT/v1/embeddings" --concurrency 16 --requests 64 --warmup 0 --json > "$RESULTS/prechauffe-$tag.json"

  local scenarios=( "s1:--open-loop --rate 3 --requests 120" "s2:--concurrency 16 --requests 512" "s3:--open-loop --rate 6 --requests 180" )
  for s in "${scenarios[@]}"; do
    local id="${s%%:*}"; local args="${s#*:}"
    for rep in 1 2 3; do
      local out="$RESULTS/$id-$tag-rep$rep.json"
      local attempt=0
      while true; do
        attempt=$((attempt+1))
        node scripts/bench.js --url "http://127.0.0.1:$PORT/v1/embeddings" $args --warmup 50 --json > "$out"
        local drift
        drift=$(node -e "const j=require('$out');console.log(j.maxDriftMs)" 2>/dev/null || echo 999)
        if [ "$id" = "s2" ] || awk "BEGIN{exit !($drift<=50)}"; then break; fi
        if [ "$attempt" -ge 3 ]; then echo "drift persistant $drift — matrice $id $tag invalide"; return 1; fi
        echo "drift $drift > 50 -> re-mesure"
        sleep 60
      done
      echo "[$(date -Is)] $id $tag rep$rep drift=$drift"
    done
  done

  # Balayage de saturation (16/32/64 en boucle fermée)
  for c in 16 32 64; do
    node scripts/bench.js --url "http://127.0.0.1:$PORT/v1/embeddings" --concurrency "$c" --requests $((c*16)) --warmup 8 --json \
      > "$RESULTS/sweep-c$c-$tag.json"
  done

  # Égalité CPU<->GPU : collecte des 60 vecteurs du corpus (textes embarqués, corpus-60.json
  # ignoré par git) dans CE mode, pendant que le serveur est chaud.
  node scripts/collect-corpus.mjs --url "http://127.0.0.1:$PORT/v1/embeddings" \
    --out "$RESULTS/corpus-$tag.json" --engine "jing-embed-v0.2.3-$tag"

  cleanup_server
  echo "[$(date -Is)] $tag serveur arrete"
}

# 1) référence CPU le même jour (jar CPU), 2) CUDA (jar GPU — le résultat qui compte)
run_matrix cpu cpu-same-day target-cpu-quarkus-app/quarkus-run.jar
run_matrix cuda cuda target/quarkus-app/quarkus-run.jar

# 3) Égalité numérique CPU<->GPU : cosinus des 60 vecteurs denses, seuil 1e-5.
#    Tout écart > 1e-5 invalide la comparaison de vitesse (à expliquer avant publication).
node docs/passe-excellence-2026-12-10/tei/compare-cos.mjs \
  "$RESULTS/corpus-cpu-same-day.json" "$RESULTS/corpus-cuda.json" "$RESULTS/cos-cpu-cuda.json" \
  > "$RESULTS/cos-cpu-cuda.summary" 2>&1 || true
cat "$RESULTS/cos-cpu-cuda.summary"
MC=$(node -e "try{const j=require('$RESULTS/cos-cpu-cuda.json');console.log(j.meanCos)}catch(e){console.log('null')}" 2>/dev/null || echo null)
awk -v mc="$MC" 'BEGIN{
  if (mc == "null") { print "EGALITE NON CALCULEE — comparer les JSON bruts avant toute publication"; exit 0 }
  if (mc < 0.99999) print "EGALITE CPU<->GPU NON TENUE (meanCos=" mc ", seuil 1e-5) — toute comparaison de vitesse est INVALIDEE";
  else print "egalite CPU<->GPU tenue (meanCos=" mc ", seuil 1e-5)";
}'

# 4) Empreinte des résultats (preuve de non-altération après coup)
sha256sum "$RESULTS"/*.json > "$RESULTS/SHA256SUMS" 2>/dev/null || true
echo "TERMINE — rapatrier $RESULTS puis DETRUIRE LE POD (la facturation continue à l'arrêt du script)."
