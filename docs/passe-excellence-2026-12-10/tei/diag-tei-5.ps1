# diag-tei-5.ps1 — run EXACT de la campagne + doubles sondes (node fetch ET Invoke-WebRequest) + corps 404 + logs.
$ErrorActionPreference = 'Continue'
docker rm -f tei-bge-m3 2>&1 | Out-Null
docker run -d --name tei-bge-m3 -p 8090:80 `
  -e MKL_ENABLE_INSTRUCTIONS=AVX2 `
  -v "$env:USERPROFILE\tei-cache\bge-m3-model:/data/model" `
  --memory 10g `
  ghcr.io/huggingface/text-embeddings-inference:cpu-1.10.1 `
  --model-id /data/model --pooling cls `
  --max-client-batch-size 64 --max-batch-tokens 16384 2>&1 | Out-Null
Write-Output "run exit=$LASTEXITCODE"
$t0 = Get-Date
$ready = $false
while (((Get-Date) - $t0).TotalMinutes -lt 15) {
  $state = (docker inspect -f '{{.State.Status}}' tei-bge-m3 2>&1).Trim()
  if (-not $state -or $state -eq 'exited') { Write-Output "conteneur mort (state=$state)"; docker logs tei-bge-m3 2>&1 | Select-Object -Last 15; break }
  try {
    $h = Invoke-WebRequest -Uri 'http://127.0.0.1:8090/health' -UseBasicParsing -TimeoutSec 5
    if ($h.StatusCode -eq 200) { $ready = $true; break }
  } catch { }
  Start-Sleep 20
}
Write-Output "health ready=$ready"
Start-Sleep 10
Write-Output '=== node fetch /v1/embeddings ==='
node docs\passe-excellence-2026-12-10\tei\probe-tei.mjs http://127.0.0.1:8090/v1/embeddings
Write-Output '=== Invoke-WebRequest /v1/embeddings ==='
try {
  $r = Invoke-WebRequest -Uri 'http://127.0.0.1:8090/v1/embeddings' -Method POST -ContentType 'application/json' -Body '{"input":["smoke test"]}' -UseBasicParsing -TimeoutSec 60
  $body = $r.Content
  if ($body.Length -gt 250) { $body = $body.Substring(0, 250) + '...' }
  Write-Output "IWR -> $($r.StatusCode) : $body"
} catch {
  $code = 0
  $body = ''
  try {
    $code = [int]$_.Exception.Response.StatusCode
    $stream = $_.Exception.Response.GetResponseStream()
    $reader = New-Object System.IO.StreamReader($stream)
    $body = $reader.ReadToEnd()
  } catch { }
  Write-Output "IWR -> $code : $body"
}
Write-Output '=== docker logs (dernieres lignes) ==='
docker logs tei-bge-m3 2>&1 | Select-Object -Last 15
docker rm -f tei-bge-m3 2>&1 | Out-Null
