# diag-tei-2.ps1 — sonde /health pendant 6 min pour mesurer la duree de chargement du modele.
$ErrorActionPreference = 'Continue'
docker rm -f tei-diag 2>&1 | Out-Null
docker run -d --name tei-diag -p 8090:80 -e MKL_ENABLE_INSTRUCTIONS=AVX2 `
  -v C:\Users\thoma\tei-cache\bge-m3-model:/data/model --memory 6g `
  ghcr.io/huggingface/text-embeddings-inference:cpu-1.10.1 `
  --model-id /data/model --pooling cls --max-client-batch-size 64 --max-batch-tokens 16384 2>&1 | Out-Null
$t0 = Get-Date
$ready = $false
while (((Get-Date) - $t0).TotalSeconds -lt 360) {
  $state = (docker inspect -f '{{.State.Status}}' tei-diag 2>$null)
  if (-not $state -or $state -eq 'exited') {
    Write-Output "conteneur disparu/arrete (state=$state) apres $([math]::Round(((Get-Date)-$t0).TotalSeconds,0)) s"
    docker logs tei-diag 2>&1 | Select-Object -Last 30
    break
  }
  try {
    $h = Invoke-WebRequest -Uri 'http://127.0.0.1:8090/health' -UseBasicParsing -TimeoutSec 5
    if ($h.StatusCode -eq 200) { $ready = $true; break }
  } catch { }
  if ([math]::Round(((Get-Date)-$t0).TotalSeconds,0) % 30 -eq 0) {
    Write-Output "t+$([math]::Round(((Get-Date)-$t0).TotalSeconds,0))s : pas encore pret"
    docker logs tei-diag 2>&1 | Select-Object -Last 3 | ForEach-Object { Write-Output ("  log: " + $_.Substring(0, [Math]::Min(140, $_.Length))) }
  }
  Start-Sleep 5
}
Write-Output ("RESULTAT : ready=$ready apres $([math]::Round(((Get-Date)-$t0).TotalSeconds,0)) s")
if ($ready) {
  (Invoke-WebRequest -Uri 'http://127.0.0.1:8090/info' -UseBasicParsing -TimeoutSec 10).Content
  Invoke-WebRequest -Uri 'http://127.0.0.1:8090/v1/embeddings' -Method POST -ContentType 'application/json' -Body '{"input":["smoke"]}' -UseBasicParsing -TimeoutSec 120 | Select-Object -ExpandProperty Content | Select-Object -First 1
}
docker logs tei-diag 2>&1 | Select-Object -Last 8
docker rm -f tei-diag 2>&1 | Out-Null
