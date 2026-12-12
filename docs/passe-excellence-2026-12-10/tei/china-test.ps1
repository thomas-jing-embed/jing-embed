# china-test.ps1  test du CHEMIN CHINE en local : config ModelScope complete
# (BAAI/bge-m3 fp32, revision epinglee 40-hex, 4 SHA-256 officiels), telechargement
# reel ~2,3 Go depuis modelscope.cn, verification fail-closed, demarrage, smoke.
# Auto-contenu : serveur -> health -> smoke -> kill de SON PID.
$ErrorActionPreference = 'Continue'
# TROIS niveaux : tei -> passe-excellence -> docs -> racine.
$repo = Split-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) -Parent
Set-Location $repo
if (-not (Test-Path 'target\quarkus-app\quarkus-run.jar')) { throw "Assertion: jar introuvable" }

$dataDir = Join-Path $repo 'docs\passe-excellence-2026-12-10\data\china-test'
$modelDir = Join-Path $dataDir 'models'
New-Item -ItemType Directory -Force -Path $modelDir | Out-Null
$report = Join-Path $dataDir 'china-test-report.json'
$t0 = Get-Date

$pins = Get-Content (Join-Path $dataDir 'pins.json') -Raw | ConvertFrom-Json
$rev = $pins.revision
$shaSpec = (@('onnx/model.onnx','onnx/model.onnx_data','tokenizer.json','sentencepiece.bpe.model') | ForEach-Object { "$_=$($pins.pins.$_)" }) -join ','
Write-Output "config: ModelScope BAAI/bge-m3 rev=$rev"

$env:JINGEMBED_MODEL_DIR = $modelDir
$env:JINGEMBED_MODEL_BASE_URL = 'https://modelscope.cn'
$env:JINGEMBED_MODEL_REPO = 'BAAI/bge-m3'
$env:JINGEMBED_MODEL_FILE = 'onnx/model.onnx'
$env:JINGEMBED_MODEL_EXTRA_FILES = 'onnx/model.onnx_data,tokenizer.json,sentencepiece.bpe.model'
$env:JINGEMBED_MODEL_REVISION = $rev
$env:JINGEMBED_MODEL_EXPECTED_SHA256 = $shaSpec
$env:QUARKUS_HTTP_PORT = '8859'

$logOut = Join-Path $dataDir 'server-out.log'
$logErr = Join-Path $dataDir 'server-err.log'
$p = Start-Process java -ArgumentList '-Xms256m','-Xmx1g','-XX:MaxDirectMemorySize=1024m','-jar','target\quarkus-app\quarkus-run.jar' -PassThru -NoNewWindow -RedirectStandardOutput $logOut -RedirectStandardError $logErr
$result = [ordered]@{ startedAt = $t0.ToString('o'); serverPid = $p.Id; ready = $false; models = $null; smokeDim = $null; smokeTokens = $null; error = $null; durationS = $null }
try {
  $deadline = (Get-Date).AddMinutes(50)
  $ready = $false
  $lastLog = 0
  while ((Get-Date) -lt $deadline) {
    if ($p.HasExited) {
      $result.error = "serveur mort (exit $($p.ExitCode))"
      break
    }
    try {
      $h = Invoke-WebRequest -Uri 'http://127.0.0.1:8859/v1/health' -UseBasicParsing -TimeoutSec 3
      if ($h.StatusCode -eq 200) { $ready = $true; break }
    } catch { }
    $elapsed = [math]::Round(((Get-Date) - $t0).TotalSeconds, 0)
    if ($elapsed - $lastLog -ge 120) {
      $lastLog = $elapsed
      $sz = 0
      if (Test-Path $modelDir) { $sz = (Get-ChildItem $modelDir -Recurse -File -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum }
      Write-Output "t+${elapsed}s : telecharge $([math]::Round($sz/1MB,0)) Mo"
    }
    Start-Sleep 10
  }
  if (-not $ready -and -not $result.error) { $result.error = 'timeout 50 min (health jamais 200)' }
  if ($ready) {
    $result.ready = $true
    $m = Invoke-WebRequest -Uri 'http://127.0.0.1:8859/v1/models' -UseBasicParsing -TimeoutSec 10
    $result.models = ($m.Content | ConvertFrom-Json).data[0].id
    $r = Invoke-WebRequest -Uri 'http://127.0.0.1:8859/v1/embeddings' -Method POST -ContentType 'application/json' -Body '{"input":["Test du chemin Chine : le modele fp32 de ModelScope fonctionne."]}' -UseBasicParsing -TimeoutSec 300
    $j = $r.Content | ConvertFrom-Json
    $result.smokeDim = $j.data[0].embedding.Count
    $result.smokeTokens = $j.usage.prompt_tokens
    Write-Output "SMOKE OK: dim=$($result.smokeDim) tokens=$($result.smokeTokens)"
  }
}
finally {
  if (-not $p.HasExited) { Stop-Process -Id $p.Id -Force; Write-Output "serveur arrete (PID $($p.Id))" }
  $result.durationS = [math]::Round(((Get-Date) - $t0).TotalSeconds, 0)
  $result | ConvertTo-Json | Set-Content $report -Encoding utf8
  Write-Output "RAPPORT: $report"
}
