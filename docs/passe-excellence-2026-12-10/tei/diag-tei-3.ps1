# diag-tei-3.ps1 — attend la mort du conteneur et capture exit code + OOMKilled + logs.
$ErrorActionPreference = 'Continue'
docker rm -f tei-diag 2>&1 | Out-Null
docker run -d --name tei-diag -p 8090:80 -e MKL_ENABLE_INSTRUCTIONS=AVX2 `
  -v C:\Users\thoma\tei-cache\bge-m3-model:/data/model --memory 6g `
  ghcr.io/huggingface/text-embeddings-inference:cpu-1.10.1 `
  --model-id /data/model --pooling cls --max-client-batch-size 64 --max-batch-tokens 16384 2>&1 | Out-Null
$t0 = Get-Date
while (((Get-Date) - $t0).TotalSeconds -lt 300) {
  $state = (docker inspect -f '{{.State.Status}}' tei-diag 2>&1).Trim()
  if (-not $state -or $state -eq 'exited' -or $state -eq 'dead') {
    Write-Output "conteneur TERMINE (state=$state) apres $([math]::Round(((Get-Date)-$t0).TotalSeconds,0)) s"
    break
  }
  Start-Sleep 5
}
Write-Output '=== EXIT CODE / OOM ==='
docker inspect tei-diag --format 'exit={{.State.ExitCode}} oomKilled={{.State.OOMKilled}} error={{.State.Error}}' 2>&1
Write-Output '=== LOGS FINAUX ==='
docker logs tei-diag 2>&1 | Select-Object -Last 25
docker rm -f tei-diag 2>&1 | Out-Null
