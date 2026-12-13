#!/usr/bin/env bash
# gpu-bench.sh -- campagne GPU Jing-Embed (a executer DANS le pod GPU, depuis la racine du depot).
# Aucune mesure GPU n'existe encore : ce script produit les premieres preuves datees.
# Il est auto-contenu : serveur demarre, mesures, serveur tue en trap EXIT (jamais kill-all).
# Prerequis : mvn -P gpu deja package (ou laisse le script le faire), modele int8 dans MODEL_DIR.
set -euo pipefail

PORT="${PORT:-8858}"
MODEL_DIR="${MODEL_DIR:-/models}"
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../../.." && pwd)"
RESULTS="$REPO/docs/passe-nuit-excellence-2026-12-13/flash/data/gpu"
mkdir -p "$RESULTS"
cd "$REPO"

if [ ! -f target/quarkus-app/quarkus-run.jar ]; then
  mvn -B -ntp -P gpu -DskipTests package
fi
# Preuve que le jar embarque bien ORT GPU (et pas le jar CPU).
unzip -l target/quarkus-app/lib/main/io.jingembed.jing-embed-*.jar 2>/dev/null | grep -i onnxruntime || true
ls -l target/quarkus-app/lib/main/ 2>/dev/null | grep -i onnxruntime | tee "$RESULTS/ort-jar.txt" || true

run_matrix() {
  local provider="$1"   # cpu | cuda
  local tag="$2"
  echo "[$(date -Is)] demarrage $tag (provider=$provider)"
  java -Xms256m -Xmx1g -XX:MaxDirectMemorySize=512m -XX:MaxMetaspaceSize=256m \
    -XX:+ExitOnOutOfMemoryError -Djava.awt.headless=true --enable-native-access=ALL-UNNAMED \
    "-Djingembed.execution-provider=$provider" "-Djingembed.model.dir=$MODEL_DIR" \
    "-Dquarkus.http.port=$PORT" \
    -jar target/quarkus-app/quarkus-run.jar > "$RESULTS/server-$tag.log" 2>&1 &
  local srv=$!
  trap 'kill '"$srv"' 2>/dev/null || true' RETURN
  local ok=0
  for i in $(seq 1 450); do
    if curl -sf "http://127.0.0.1:$PORT/v1/health" >/dev/null; then ok=1; break; fi
    sleep 2
  done
  if [ "$ok" -ne 1 ]; then echo "SERVEUR MORT ($tag)"; tail -60 "$RESULTS/server-$tag.log"; kill "$srv" 2>/dev/null || true; return 1; fi
  echo "[$(date -Is)] $tag pret — log CUDA: $(grep -ci cuda "$RESULTS/server-$tag.log" || true) lignes"
  grep -i -E 'cuda|provider' "$RESULTS/server-$tag.log" | head -20 > "$RESULTS/cuda-proof-$tag.txt" || true

  # Chauffe 16c x 64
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
        if [ "$attempt" -ge 3 ]; then echo "drift persistant $drift"; return 1; fi
        echo "drift $drift > 50 -> re-mesure"
        sleep 60
      done
      echo "[$(date -Is)] $id $tag rep$rep drift=$drift"
    done
  done

  # Balayage de saturation (16/32/64 en boucle fermee)
  for c in 16 32 64; do
    node scripts/bench.js --url "http://127.0.0.1:$PORT/v1/embeddings" --concurrency "$c" --requests $((c*16)) --warmup 8 --json \
      > "$RESULTS/sweep-c$c-$tag.json"
  done

  kill "$srv" 2>/dev/null || true
  wait "$srv" 2>/dev/null || true
  echo "[$(date -Is)] $tag serveur arrete"
}

# 1) reference CPU le meme jour, 2) CUDA (le resultat qui compte)
run_matrix cpu cpu-same-day
run_matrix cuda cuda

# 3) Empreinte des resultats
sha256sum "$RESULTS"/*.json > "$RESULTS/SHA256SUMS" 2>/dev/null || true
echo "TERMINE — rapatrier $RESULTS puis DETRUIRE LE POD."
