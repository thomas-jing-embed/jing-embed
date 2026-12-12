# smoke-truncated.ps1 — preuve reelle de usage.truncated sur le modele int8 local.
# Court texte -> false ; texte > 512 tokens -> true. Auto-contenu + kill du PID.
$ErrorActionPreference = 'Continue'
$repo = Split-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) -Parent
Set-Location $repo
$modelDir = Join-Path $repo 'docs\passe-excellence-2026-12-10\data\v03smoke'
if (-not (Test-Path (Join-Path $modelDir 'gpahal-bge-m3-onnx-int8\model_quantized.onnx'))) { throw "modele int8 absent de $modelDir" }
$env:JINGEMBED_MODEL_DIR = $modelDir
$env:QUARKUS_HTTP_PORT = '8860'
$outLog = Join-Path $repo 'docs\passe-excellence-2026-12-10\data\truncated-server.log'
$p = Start-Process java -ArgumentList '-Xms256m','-Xmx1g','-XX:MaxDirectMemorySize=512m','-XX:MaxMetaspaceSize=256m','-jar','target\quarkus-app\quarkus-run.jar' -PassThru -RedirectStandardOutput $outLog -RedirectStandardError (Join-Path $repo 'docs\passe-excellence-2026-12-10\data\truncated-server.err')
try {
  $ready = $false
  for ($i = 0; $i -lt 120; $i++) {
    try {
      $h = Invoke-WebRequest -Uri 'http://127.0.0.1:8860/v1/health' -UseBasicParsing -TimeoutSec 3
      if ($h.StatusCode -eq 200) { $ready = $true; break }
    } catch { }
    if ($p.HasExited) { Write-Output "SERVEUR MORT (exit $($p.ExitCode))"; break }
    Start-Sleep 2
  }
  if (-not $ready) { Write-Output 'HEALTH-TIMEOUT'; exit 1 }
  $phrase = 'Le modele bge-m3 calcule des embeddings multilingues de haute qualite pour la recherche semantique. '
  $longText = ($phrase * 60)
  $shortBody = '{"input":["Bonjour"]}'
  $longBody = '{"input":["' + $longText + '"]}'
  $r1 = Invoke-WebRequest -Uri 'http://127.0.0.1:8860/v1/embeddings' -Method POST -ContentType 'application/json' -Body $shortBody -UseBasicParsing -TimeoutSec 180
  $j1 = $r1.Content | ConvertFrom-Json
  Write-Output "COURT: status=$($r1.StatusCode) tokens=$($j1.usage.prompt_tokens) truncated=$($j1.usage.truncated)"
  $r2 = Invoke-WebRequest -Uri 'http://127.0.0.1:8860/v1/embeddings' -Method POST -ContentType 'application/json' -Body $longBody -UseBasicParsing -TimeoutSec 180
  $j2 = $r2.Content | ConvertFrom-Json
  Write-Output "LONG(60x): status=$($r2.StatusCode) tokens=$($j2.usage.prompt_tokens) truncated=$($j2.usage.truncated) dims=$($j2.data[0].embedding.Count)"
  Write-Output 'SMOKE-TRUNCATED-DONE'
}
finally {
  if (-not $p.HasExited) { Stop-Process -Id $p.Id -Force; Write-Output "serveur arrete (PID $($p.Id))" }
  Write-Output '=== DBG logs ==='
  Get-Content $outLog -ErrorAction SilentlyContinue | Select-String -Pattern 'DBG' | Select-Object -Last 8 | ForEach-Object { $_.Line.Trim() }
}
