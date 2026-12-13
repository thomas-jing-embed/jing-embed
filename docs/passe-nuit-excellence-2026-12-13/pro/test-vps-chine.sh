#!/usr/bin/env bash
# =============================================================================
# test-vps-chine.sh — Jing-Embed : test du chemin Chine (ModelScope fp32) depuis
# un VPS en Chine continentale. UN SEUL script, idempotent, fail-visible.
#
# Usage :
#   ./test-vps-chine.sh ./jing-embed-jar-linux-x64.zip
#
# Ce que le script fait :
#   1. Vérifie/installe le JDK 21 (apt, Ubuntu 22.04/24.04).
#   2. Dézippe le fat-jar (jing-embed-jar-linux-x64.zip, release v0.2.2 — transféré
#      par scp, cf. pack-vps-chine.md §2.4).
#   3. Démarre le serveur avec la configuration Chine EXACTE du README_ZH :
#      base-url=modelscope.cn, repo=BAAI/bge-m3, revision 40-hex épinglée,
#      4 SHA-256 épinglés (valeurs PUBLIQUES, déjà dans le repo — pas des secrets).
#   4. Attend /v1/ready (jusqu'à 45 min : téléchargement 2,3 Go + warmup fp32).
#   5. Chronomètre UNE embedding (smoke, PAS un benchmark — 1 appel, pas de warmup 50).
#   6. Écrit un rapport daté : vps-chine-result-YYYYMMDD-HHMMSS.txt
#
# Sécurité : le serveur écoute 127.0.0.1 (pas d'allow-remote, pas de token) ;
# AUCUN port ouvert ; AUCUN secret dans ce script.
# =============================================================================
set -euo pipefail

ZIP="${1:?Usage: $0 <chemin/jing-embed-jar-linux-x64.zip>}"
WORKDIR="$HOME/jing-china-test"
OUT="$HOME/vps-chine-result-$(date +%Y%m%d-%H%M%S).txt"
PORT=8848
READY_TIMEOUT_S=2700   # 45 min (téléchargement 2,3 Go + chargement + warmup)

# Empreintes PUBLIQUES (identiques au repo : application.properties / README_ZH /
# docs/passe-excellence-2026-12-10/data/china-test/RESULTAT-2026-12-12.md).
REVISION="e44369c5623cc146f016da906583db4ee0e3488d"
SHA_MODEL="f84251230831afb359ab26d9fd37d5936d4d9bb5d1d5410e66442f630f24435b"
SHA_DATA="1eebfb28493f67bba03ce0ef64bfdc7fc5a3bd9d7493f818bb1d78cd798416b4"
SHA_TOK="21106b6d7dab2952c1d496fb21d5dc9db75c28ed361a05f5020bbba27810dd08"
SHA_SPM="cfc8146abe2a0488e9e2a0c56de7952f7c11ab059eca145a0a727afce0db2865"

log() { echo "[$(date '+%H:%M:%S')] $*" | tee -a "$OUT"; }

log "=== Test VPS Chine Jing-Embed — début $(date '+%Y-%m-%d %H:%M:%S %Z') ==="
log "Instance : $(hostname) / $(uname -m) / $(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2 | xargs) / $(free -h | awk '/^Mem:/{print $2}') RAM"

# --- 1. JDK 21 --------------------------------------------------------------
if command -v java >/dev/null 2>&1 && java -version 2>&1 | grep -q 'version "21'; then
  log "JDK 21 déjà présent : $(java -version 2>&1 | head -n1)"
else
  log "Installation du JDK 21 (apt)…"
  sudo apt-get update -qq
  sudo apt-get install -y -qq openjdk-21-jre-headless unzip curl >/dev/null
  log "JDK : $(java -version 2>&1 | head -n1)"
fi
command -v unzip >/dev/null 2>&1 || sudo apt-get install -y -qq unzip >/dev/null
command -v curl >/dev/null 2>&1 || sudo apt-get install -y -qq curl >/dev/null

# --- 2. Dézip ----------------------------------------------------------------
mkdir -p "$WORKDIR"
cd "$WORKDIR"
if [ ! -f quarkus-app/quarkus-run.jar ]; then
  log "Dézippage de $ZIP …"
  unzip -oq "$ZIP"
fi
[ -f quarkus-app/quarkus-run.jar ] || { log "ERREUR : quarkus-run.jar introuvable après dézip"; exit 1; }

# --- 3. Informations réseau (pour le rapport) ---------------------------------
log "DNS/routage vers modelscope.cn :"
curl -s -o /dev/null -w '  connect=%{time_connect}s total=%{time_total}s http=%{http_code}\n' \
  --max-time 30 https://modelscope.cn || log "  (échec de la requête de contrôle modelscope.cn)"
curl -s -o /dev/null -w '  github.com -> http=%{http_code} total=%{time_total}s\n' \
  --max-time 30 https://github.com || log "  (github.com : échec — sans conséquence, le zip est local)"

# --- 4. Démarrage serveur (config Chine exacte) --------------------------------
export JINGEMBED_MODEL_BASE_URL="https://modelscope.cn"
export JINGEMBED_MODEL_REPO="BAAI/bge-m3"
export JINGEMBED_MODEL_REVISION="$REVISION"
export JINGEMBED_MODEL_FILE="onnx/model.onnx"
export JINGEMBED_MODEL_EXTRA_FILES="onnx/model.onnx_data,tokenizer.json,sentencepiece.bpe.model"
export JINGEMBED_MODEL_EXPECTED_SHA256="onnx/model.onnx=$SHA_MODEL,onnx/model.onnx_data=$SHA_DATA,tokenizer.json=$SHA_TOK,sentencepiece.bpe.model=$SHA_SPM"

START=$(date +%s)
log "Démarrage du serveur (log complet : server.log ; attente ready ≤ ${READY_TIMEOUT_S}s)…"
nohup java -Xms256m -Xmx1g -XX:MaxDirectMemorySize=512m -XX:MaxMetaspaceSize=256m \
  -XX:+ExitOnOutOfMemoryError -Djava.awt.headless=true -Dquarkus.http.host=127.0.0.1 \
  -Dquarkus.http.port=$PORT -jar quarkus-app/quarkus-run.jar > server.log 2>&1 &
SERVER_PID=$!
trap 'kill "$SERVER_PID" 2>/dev/null || true' EXIT

ready=0
for i in $(seq 1 "$READY_TIMEOUT_S"); do
  if curl -sf --max-time 5 "http://127.0.0.1:$PORT/v1/ready" >/dev/null 2>&1; then
    ready=1; break
  fi
  if ! kill -0 "$SERVER_PID" 2>/dev/null; then
    log "ERREUR : le serveur est mort avant le ready — tail de server.log :"
    tail -n 30 server.log | tee -a "$OUT"
    exit 1
  fi
  sleep 1
done
if [ "$ready" != 1 ]; then
  log "ERREUR : ready non atteint en ${READY_TIMEOUT_S}s — tail de server.log :"
  tail -n 30 server.log | tee -a "$OUT"
  exit 1
fi
STARTUP_S=$(( $(date +%s) - START ))
log "Ready atteint en ${STARTUP_S}s (téléchargement + vérification + chargement + warmup compris)."

# --- 5. Smoke : une embedding chronométrée --------------------------------------
log "GET /v1/models :"
curl -s --max-time 10 "http://127.0.0.1:$PORT/v1/models" | tee -a "$OUT"; echo | tee -a "$OUT"

log "POST /v1/embeddings (1 texte, chronométré — smoke, PAS un benchmark) :"
EMB_JSON=$(curl -s --max-time 120 -w '\n%{time_total}' \
  -H "Content-Type: application/json" \
  -d '{"input":"来自中国大陆的测试请求"}' \
  "http://127.0.0.1:$PORT/v1/embeddings")
EMB_TIME=$(echo "$EMB_JSON" | tail -n1)
EMB_BODY=$(echo "$EMB_JSON" | head -n -1)
echo "  temps total = ${EMB_TIME}s" | tee -a "$OUT"
echo "  corps (400 premiers caractères) :" | tee -a "$OUT"
echo "$EMB_BODY" | head -c 400 | tee -a "$OUT"; echo | tee -a "$OUT"
DIM=$(echo "$EMB_BODY" | grep -o '"embedding":\[' | wc -l)
[ "$DIM" -ge 1 ] && log "SMOKE OK : embedding dense reçue." || log "ATTENTION : pas d'embedding dense dans la réponse."

# --- 6. Rapport ----------------------------------------------------------------
log "=== Fin $(date '+%Y-%m-%d %H:%M:%S %Z') — rapport : $OUT ==="
log "Résumé : startup=${STARTUP_S}s, embedding=${EMB_TIME}s, ready=OK"
log "Rappel : ceci est un SMOKE réseau (1 appel, pas de warmup 50, pas 3 reps) —"
log "aucun chiffre de performance n'en sera tiré ; instance à DÉTRUIRE (释放) après lecture."
