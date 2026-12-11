# campagne-tei-s1s3.ps1  rattrapage S1+S3 de la campagne TEI (passe Excellence, marche 1).
# La v6 a produit S2 valide (drift 0) mais S1/S3 ont 4 runs sur 6 avec drift d'emission
# > 50 ms (seuil du protocole) : re-mesure avec REJET automatique des runs driftes
# (3 tentatives max par repetition, espacees de 60 s pour laisser retomber la charge).
$ErrorActionPreference = 'Continue'
$repo    = Split-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) -Parent
$passe   = Split-Path $PSScriptRoot -Parent
$data    = Join-Path $passe 'data\tei'
$lock    = Join-Path $repo '.bench-lock'
New-Item -ItemType Directory -Force -Path $data | Out-Null
$logFile = Join-Path $data 'campagne-s1s3.log'
function Log($m) { $line = "[$(Get-Date -Format o)] $m"; Write-Output $line; Add-Content -Path $logFile -Value $line -Encoding utf8 }
Set-Location $repo
if (-not (Test-Path (Join-Path $repo 'scripts\bench.js'))) { throw "Assertion: pas la racine du repo ($repo)" }

$IMAGE  = 'ghcr.io/huggingface/text-embeddings-inference:cpu-1.10.1'
$NAME   = 'tei-bge-m3'
$URL    = 'http://127.0.0.1:8090/v1/embeddings'
$STATUS = 'NON-EXECUTEE'
$MODEL_DIR = "$env:USERPROFILE\tei-cache\bge-m3-model"

try {
  if (Test-Path $lock) { $STATUS = 'CAMPAGNE-FAILED: bench-lock detenu'; throw 'bench-lock detenu' }
  Set-Content -Path $lock -Value "TEI-s1s3 pid=$PID $(Get-Date -Format o)" -Encoding utf8
  Log "verrou acquis ($PID)"

  $dockerOk = $false
  for ($i = 0; $i -lt 15; $i++) {
    docker info 2>$null | Out-Null
    if ($LASTEXITCODE -eq 0) { $dockerOk = $true; break }
    if ($i -eq 0) { Start-Process 'C:\Program Files\Docker\Docker\Docker Desktop.exe' }
    Start-Sleep 20
  }
  if (-not $dockerOk) { $STATUS = 'CAMPAGNE-FAILED: docker'; throw 'moteur docker indisponible' }
  Log 'moteur docker OK'

  docker rm -f $NAME 2>&1 | Out-Null
  docker run -d --name $NAME -p 8090:80 `
    -e MKL_ENABLE_INSTRUCTIONS=AVX2 `
    -v "${MODEL_DIR}:/data/model" `
    --memory 10g `
    $IMAGE `
    --model-id /data/model --pooling cls `
    --max-client-batch-size 64 --max-batch-tokens 8192 2>&1 | Out-Null
  if ($LASTEXITCODE -ne 0) { $STATUS = 'CAMPAGNE-FAILED: docker-run'; throw 'docker run a echoue' }
  Log "conteneur demarre ($NAME)"

  $ready = $false
  $t0 = Get-Date
  while (((Get-Date) - $t0).TotalMinutes -lt 20) {
    $state = (docker inspect -f '{{.State.Status}}' $NAME 2>$null).Trim()
    if ($state -eq 'exited' -or $state -eq 'dead' -or $state -eq '') {
      $ec = (docker inspect -f '{{.State.ExitCode}}' $NAME 2>$null).Trim()
      $oom = (docker inspect -f '{{.State.OOMKilled}}' $NAME 2>$null).Trim()
      docker logs $NAME 2>&1 | Set-Content (Join-Path $data 'tei-server.log') -Encoding utf8
      $STATUS = "CAMPAGNE-FAILED: mort exit=$ec oom=$oom"; throw "TEI mort (exit=$ec oom=$oom)"
    }
    try {
      $h = Invoke-WebRequest -Uri 'http://127.0.0.1:8090/health' -UseBasicParsing -TimeoutSec 8
      if ($h.StatusCode -eq 200) { $ready = $true; break }
    } catch { }
    Start-Sleep 20
  }
  if (-not $ready) { $STATUS = 'CAMPAGNE-FAILED: timeout-modele'; throw 'modele non charge en 20 min' }
  Log "modele pret apres $([math]::Round(((Get-Date)-$t0).TotalMinutes,1)) min"

  $URL = 'http://127.0.0.1:8090/v1/embeddings'
  Start-Sleep 10

  function Run-Bench([string]$outPath, [string[]]$benchArgs) {
    # Retourne le drift max ; rejette (recommence) si > 50 ms, 3 tentatives max.
    for ($try = 1; $try -le 3; $try++) {
      node scripts/bench.js --url $URL @benchArgs --warmup 50 --json |
        Set-Content $outPath -Encoding utf8
      if ($LASTEXITCODE -ne 0) { throw "node exit=$LASTEXITCODE" }
      $j = Get-Content $outPath -Raw | ConvertFrom-Json
      if ($j.maxDriftMs -le 50) { return $j }
      Log "  drift $($j.maxDriftMs) ms > 50  tentative $try/3 rejetee, pause 60 s"
      Start-Sleep 60
    }
    throw "drift toujours > 50 ms apres 3 tentatives"
  }

  Log 'chauffe...'
  node scripts/bench.js --url $URL --open-loop --rate 3 --requests 50 --warmup 0 --json | Out-Null

  foreach ($s in @(@{id='s1'; args=@('--open-loop','--rate','3','--requests','120')}, @{id='s3'; args=@('--open-loop','--rate','6','--requests','180')})) {
    for ($rep = 1; $rep -le 3; $rep++) {
      Log "matrice $($s.id) rep $rep/3 ..."
      $j = Run-Bench (Join-Path $data "tei-$($s.id)-rep$rep-r2.json") $s.args
      Log "  OK: ok=$($j.measuredOk)/$($j.measuredAll) p50=$([math]::Round($j.latenciesOkMs.p50,1)) ms p99=$([math]::Round($j.latenciesOkMs.p99,1)) ms goodput=$([math]::Round($j.goodputTextsS,2)) t/s drift=$($j.maxDriftMs) ms"
    }
  }
  Log 'rattrapage S1+S3 termine'
  $STATUS = 'CAMPAGNE-OK'
}
catch {
  Log "EXCEPTION: $($_.Exception.Message)"
  if ($STATUS -notlike 'CAMPAGNE-*') { $STATUS = "CAMPAGNE-FAILED: $($_.Exception.Message)" }
}
finally {
  docker stop $NAME 2>$null | Out-Null
  docker rm -f $NAME 2>$null | Out-Null
  Log "conteneur arrete"
  if (Test-Path $lock) { Remove-Item $lock -Force; Log 'verrou libere' }
  Log "STATUT FINAL: $STATUS"
}
