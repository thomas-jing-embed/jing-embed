# diag-tei-4.ps1 — cartographie des routes HTTP de TEI 1.10.1 (conteneur vivant).
$ErrorActionPreference = 'Continue'
docker rm -f tei-diag 2>&1 | Out-Null
docker run -d --name tei-diag -p 8090:80 -e MKL_ENABLE_INSTRUCTIONS=AVX2 `
  -v C:\Users\thoma\tei-cache\bge-m3-model:/data/model --memory 10g `
  ghcr.io/huggingface/text-embeddings-inference:cpu-1.10.1 `
  --model-id /data/model --pooling cls --max-client-batch-size 64 --max-batch-tokens 16384 2>&1 | Out-Null
$t0 = Get-Date
$ready = $false
while (((Get-Date) - $t0).TotalMinutes -lt 15) {
  $state = (docker inspect -f '{{.State.Status}}' tei-diag 2>&1).Trim()
  if (-not $state -or $state -eq 'exited') { Write-Output "conteneur mort (state=$state)"; docker logs tei-diag 2>&1 | Select-Object -Last 15; break }
  try {
    $h = Invoke-WebRequest -Uri 'http://127.0.0.1:8090/health' -UseBasicParsing -TimeoutSec 5
    if ($h.StatusCode -eq 200) { $ready = $true; break }
  } catch { }
  Start-Sleep 20
}
Write-Output "ready=$ready apres $([math]::Round(((Get-Date)-$t0).TotalMinutes,0)) s"
if ($ready) {
  foreach ($route in @('/health', '/info', '/v1/models', '/metrics')) {
    try {
      $r = Invoke-WebRequest -Uri ("http://127.0.0.1:8090" + $route) -UseBasicParsing -TimeoutSec 10
      $body = $r.Content
      if ($body.Length -gt 160) { $body = $body.Substring(0, 160) + '...' }
      Write-Output "GET  $route -> $($r.StatusCode) : $body"
    } catch {
      $code = 0
      try { $code = [int]$_.Exception.Response.StatusCode } catch { }
      Write-Output "GET  $route -> $code (erreur)"
    }
  }
  foreach ($probe in @(
    @{ path = '/v1/embeddings'; body = '{"input":["smoke"]}' },
    @{ path = '/v1/embeddings'; body = '{"input":["smoke"],"model":"bge-m3"}' },
    @{ path = '/embed'; body = '{"inputs":["smoke"]}' }
  )) {
    try {
      $r = Invoke-WebRequest -Uri ("http://127.0.0.1:8090" + $probe.path) -Method POST -ContentType 'application/json' -Body $probe.body -UseBasicParsing -TimeoutSec 120
      $body = $r.Content
      if ($body.Length -gt 200) { $body = $body.Substring(0, 200) + '...' }
      Write-Output "POST $($probe.path) [$($probe.body)] -> $($r.StatusCode) : $body"
    } catch {
      $code = 0
      try { $code = [int]$_.Exception.Response.StatusCode } catch { }
      Write-Output "POST $($probe.path) -> $code (erreur)"
    }
  }
  Write-Output '=== LOGS (routes annoncees) ==='
  docker logs tei-diag 2>&1 | Select-Object -Last 12
}
docker rm -f tei-diag 2>&1 | Out-Null
