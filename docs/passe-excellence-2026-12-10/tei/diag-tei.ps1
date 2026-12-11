# diag-tei.ps1 — diagnostic du demarrage TEI (60 s) : logs + code de sortie exact.
# Lancement : powershell.exe -NoProfile -ExecutionPolicy Bypass -File <chemin> (escalade requise).
$ErrorActionPreference = 'Continue'
docker rm -f tei-diag 2>&1 | Out-Null
docker run -d --name tei-diag -p 8090:80 -e MKL_ENABLE_INSTRUCTIONS=AVX2 `
  -v C:\Users\thoma\tei-cache\bge-m3-model:/data/model --memory 6g `
  ghcr.io/huggingface/text-embeddings-inference:cpu-1.10.1 `
  --model-id /data/model --pooling cls --max-client-batch-size 64 --max-batch-tokens 16384 2>&1 | Out-Null
Start-Sleep 60
Write-Output '=== LOGS (60 s) ==='
docker logs tei-diag 2>&1 | Select-Object -Last 50
Write-Output '=== ETAT ==='
docker inspect tei-diag --format 'status={{.State.Status}} exit={{.State.ExitCode}}' 2>&1
docker rm -f tei-diag 2>&1 | Out-Null
