# campagne-tei.ps1 -- re-run TEI 1.10.1 le MEME JOUR que Jing (session FLASH, 2026-12-13).
# But : supprimer la reserve "cellules de jours differents" du comparatif (Jing 12-09/12-13,
# TEI 12-11) en re-mesurant TEI avec la matrice et l'instrument exacts.
# Proto : S1 open-loop 3 req/s x120, S2 ferme 16c x512, S3 open-loop 6 req/s x180 ; warmup 50 ;
# 3 repetitions ; drift d'emission <= 50 ms exige (rejet + re-mesure, 3 tentatives max).
# Auto-contenu : verrou .bench-lock + conteneur + mesures + arret du conteneur + liberation.
# NECESSITE un acces Docker hors sandbox (npipe bloquee sous workspace-write).
# NB : ErrorActionPreference = Continue (et non Stop) : docker ecrit des WARNING sur stderr
# (ex. "No blkio throttle.read_bps_device support") que PowerShell 5.1 transformerait en
# exception terminante ; chaque etape critique verifie explicitement $LASTEXITCODE / throw.
param(
  [int]$Port = 8090,
  [int]$Reps = 3,
  # Tranches courtes : chaque appel doit rester sous la limite d'un appel avant-plan
  # (les jobs d'arriere-plan sont suspendus entre deux tours).
  [string]$Scenarios = 's1,s2,s3',
  # Chargement TEI fp32 : 7,3-9 min mesures le 2026-12-10/11 ; 20 min a echoue le 13/12
  # (WSL2 froid) -> relancer avec -WaitMinutes 40.
  [int]$WaitMinutes = 20,
  # Le conteneur a deja ete demarre (chargement long) : ne pas le relancer/arreter.
  [switch]$SkipContainer
)
$ErrorActionPreference = 'Continue'

$repo = Split-Path (Split-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) -Parent) -Parent
$flash = Join-Path $repo 'docs\passe-nuit-excellence-2026-12-13\flash'
$data = Join-Path $flash 'data\tei'
$lock = Join-Path $repo '.bench-lock'
New-Item -ItemType Directory -Force -Path $data | Out-Null
$logFile = Join-Path $data 'campagne-tei.log'

$IMAGE = 'ghcr.io/huggingface/text-embeddings-inference:cpu-1.10.1'
$NAME = 'tei-bge-m3'
$MODEL_DIR = "$env:USERPROFILE\tei-cache\bge-m3-model"
$URL = "http://127.0.0.1:$Port/v1/embeddings"
$HEALTH = "http://127.0.0.1:$Port/health"
$status = 'NON-EXECUTEE'
$dockerStarted = $false
$lockAcquired = $false

Set-Location $repo
if (-not (Test-Path (Join-Path $repo 'scripts\bench.js'))) { throw "ASSERTION: pas la racine du repo ($repo)" }
if (-not (Test-Path $MODEL_DIR)) { throw "ASSERTION: modele TEI absent $MODEL_DIR" }

function Log([string]$m) {
  $line = '[' + (Get-Date -Format o) + '] ' + $m
  Write-Output $line
  Add-Content -Path $logFile -Value $line -Encoding utf8
}

function Read-JsonOutput([string]$outFile, [string]$errFile, [string]$label) {
  if (-not (Test-Path $outFile)) { throw "$label : JSON absent ($outFile)" }
  $raw = Get-Content $outFile -Raw -Encoding utf8
  if (-not $raw) { throw "$label : JSON vide" }
  try { return ($raw | ConvertFrom-Json) } catch {
    $errText = if (Test-Path $errFile) { Get-Content $errFile -Raw } else { '' }
    throw "$label : JSON invalide ($($_.Exception.Message)). stderr: $errText"
  }
}

try {
  if (Test-Path $lock) { throw "verrou .bench-lock deja detenu : $(Get-Content $lock -Raw)" }
  Set-Content -Path $lock -Encoding utf8 -Value ("campagne TEI flash pid=$PID " + (Get-Date -Format o))
  $lockAcquired = $true
  Log "verrou acquis (pid=$PID)"

  # Docker Desktop : demarrage eventuel (npipe OK hors sandbox uniquement).
  $dockerOk = $false
  for ($i = 0; $i -lt 15; $i++) {
    docker info 2>$null | Out-Null
    if ($LASTEXITCODE -eq 0) { $dockerOk = $true; break }
    if ($i -eq 0) {
      if (Test-Path 'C:\Program Files\Docker\Docker\Docker Desktop.exe') {
        Start-Process 'C:\Program Files\Docker\Docker\Docker Desktop.exe'
        $dockerStarted = $true
        Log 'Docker Desktop demarre (attente)'
      }
    }
    Start-Sleep 20
  }
  if (-not $dockerOk) { throw 'moteur docker indisponible' }
  $dockerVersion = (docker version --format '{{.Server.Version}}' 2>$null)
  $imageId = (docker image inspect $IMAGE --format '{{.Id}}' 2>$null)
  Log "docker OK version=$dockerVersion image=$imageId"

  # Provenance du modele (sha256 des fichiers locaux, deja verifies en 12-11).
  $modelHashes = @()
  foreach ($f in @('onnx\model.onnx', 'onnx\model.onnx_data', 'tokenizer.json')) {
    $p = Join-Path $MODEL_DIR $f
    if (Test-Path $p) {
      $h = (Get-FileHash $p -Algorithm SHA256).Hash.ToLower()
      $modelHashes += ($f + '=' + $h)
      Log "modele $f sha256=$h"
    }
  }

  if ($SkipContainer) {
    $state = (docker inspect -f '{{.State.Status}}' $NAME 2>$null).Trim()
    if ($state -ne 'running') { throw "SkipContainer demande mais le conteneur $NAME n'est pas running (state=$state)" }
    Log "SkipContainer : conteneur $NAME deja demarre, attente de sante"
  } else {
    docker rm -f $NAME 2>&1 | Out-Null
    docker run -d --name $NAME -p "${Port}:80" `
      -e MKL_ENABLE_INSTRUCTIONS=AVX2 `
      -v "${MODEL_DIR}:/data/model" `
      --memory 10g `
      $IMAGE `
      --model-id /data/model --pooling cls `
      --max-client-batch-size 64 --max-batch-tokens 8192 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'docker run a echoue' }
    Log "conteneur demarre ($NAME) sur le port $Port"
  }

  $ready = $false
  $t0 = Get-Date
  while (((Get-Date) - $t0).TotalMinutes -lt $WaitMinutes) {
    $state = (docker inspect -f '{{.State.Status}}' $NAME 2>$null).Trim()
    if ($state -eq 'exited' -or $state -eq 'dead' -or $state -eq '') {
      $ec = (docker inspect -f '{{.State.ExitCode}}' $NAME 2>$null).Trim()
      $oom = (docker inspect -f '{{.State.OOMKilled}}' $NAME 2>$null).Trim()
      docker logs $NAME 2>&1 | Set-Content (Join-Path $data 'tei-server.log') -Encoding utf8
      throw "TEI mort (exit=$ec oom=$oom)"
    }
    try {
      $h = Invoke-WebRequest -Uri $HEALTH -UseBasicParsing -TimeoutSec 8
      if ($h.StatusCode -eq 200) { $ready = $true; break }
    } catch { }
    Start-Sleep 20
  }
  if (-not $ready) { throw "modele TEI non charge en $WaitMinutes min" }
  Log ("modele TEI pret apres " + [math]::Round(((Get-Date) - $t0).TotalMinutes, 1) + " min")
  Start-Sleep 10

  function Run-BenchWithRss([string]$outPath, [string[]]$benchArgs, [string]$rssPath) {
    for ($attempt = 1; $attempt -le 3; $attempt++) {
      $errPath = $outPath + '.err.log'
      $argList = @('scripts/bench.js', '--url', $URL) + $benchArgs + @('--warmup', '50', '--json')
      $nodeProc = Start-Process -FilePath 'node' -ArgumentList $argList -WorkingDirectory $repo -PassThru `
        -RedirectStandardOutput $outPath -RedirectStandardError $errPath
      $rssLines = New-Object System.Collections.Generic.List[string]
      $rssLines.Add('timestamp,memUsage') | Out-Null
      while ($true) {
        $n = Get-Process -Id $nodeProc.Id -ErrorAction SilentlyContinue
        if (-not $n) { break }
        $mem = (docker stats --no-stream --format '{{.MemUsage}}' $NAME 2>$null)
        if ($mem) { $rssLines.Add(((Get-Date -Format o) + ',' + $mem)) | Out-Null }
        Start-Sleep -Seconds 2
      }
      $nodeProc.WaitForExit()
      Set-Content -Path $rssPath -Value $rssLines -Encoding utf8
      $j = Read-JsonOutput $outPath $errPath ("TEI " + (Split-Path $outPath -Leaf))
      if ($j.maxDriftMs -le 50 -or ($benchArgs -contains '--concurrency')) {
        return [pscustomobject]@{ json = $j; attempt = $attempt }
      }
      Log "  drift $($j.maxDriftMs) ms > 50 -> re-mesure ($attempt/3)"
      Move-Item -Force $outPath ($outPath + '.drift' + $attempt)
      Start-Sleep 60
    }
    throw "drift > 50 ms apres 3 tentatives ($outPath)"
  }

  Log 'chauffe TEI...'
  node scripts/bench.js --url $URL --open-loop --rate 3 --requests 50 --warmup 0 --json | Out-Null
  if ($LASTEXITCODE -ne 0) { throw 'chauffe TEI echouee' }

  $meta = [ordered]@{
    generatedAt = (Get-Date -Format o)
    engine = 'TEI 1.10.1 cpu'
    image = $IMAGE
    imageId = $imageId
    dockerVersion = $dockerVersion
    modelDir = $MODEL_DIR
    modelHashes = $modelHashes
    containerMemory = '10g'
    flags = '--pooling cls --max-client-batch-size 64 --max-batch-tokens 8192 ; MKL_ENABLE_INSTRUCTIONS=AVX2'
    port = $Port
    gitCommit = (git rev-parse HEAD)
    hostname = $env:COMPUTERNAME
    runs = @()
  }

  $scenarioList = @(
    @{ id = 's1'; args = @('--open-loop', '--rate', '3', '--requests', '120') },
    @{ id = 's2'; args = @('--concurrency', '16', '--requests', '512') },
    @{ id = 's3'; args = @('--open-loop', '--rate', '6', '--requests', '180') }
  )
  $wanted = $Scenarios.Split(',') | ForEach-Object { $_.Trim() }
  $scenarioList = $scenarioList | Where-Object { $wanted -contains $_.id }
  if (-not $scenarioList) { throw "aucun scenario valide dans '$Scenarios'" }
  $metaTag = ($Scenarios -replace ',', '-')
  foreach ($s in $scenarioList) {
    for ($rep = 1; $rep -le $Reps; $rep++) {
      Log "matrice $($s.id) rep $rep/$Reps ..."
      $outPath = Join-Path $data ("tei-" + $s.id + "-rep" + $rep + ".json")
      $rssPath = Join-Path $data ("tei-" + $s.id + "-rep" + $rep + "-mem.txt")
      $r = Run-BenchWithRss $outPath $s.args $rssPath
      $j = $r.json
      Log ("  ok=" + $j.measuredOk + "/" + $j.measuredAll + " p50=" + $j.latenciesOkMs.p50 + " ms p99=" + $j.latenciesOkMs.p99 + " ms goodput=" + $j.goodputTextsS + " t/s drift=" + $j.maxDriftMs + " ms (tentative $($r.attempt))")
      $meta.runs += [ordered]@{
        scenario = $s.id; rep = $rep; attempt = $r.attempt; file = $outPath
        ok = $j.measuredOk; all = $j.measuredAll; p50 = $j.latenciesOkMs.p50; p99 = $j.latenciesOkMs.p99
        goodput = $j.goodputTextsS; drift = $j.maxDriftMs; memFile = $rssPath
      }
    }
  }
  $meta.finishedAt = (Get-Date -Format o)
  $meta | ConvertTo-Json -Depth 6 | Set-Content -Path (Join-Path $data ('tei-meta-' + $metaTag + '.json')) -Encoding utf8
  $status = 'CAMPAGNE-OK'
}
catch {
  $status = 'CAMPAGNE-FAILED: ' + $_.Exception.Message
  Log ('EXCEPTION: ' + $_.Exception.Message)
}
finally {
  if ($SkipContainer) {
    Log 'SkipContainer : conteneur laisse en marche (arret manuel ensuite)'
  } else {
    try { docker stop $NAME 2>$null | Out-Null; docker rm -f $NAME 2>$null | Out-Null; Log 'conteneur arrete' } catch { }
  }
  if ($lockAcquired -and (Test-Path $lock)) { Remove-Item $lock -Force; Log 'verrou libere' }
  Add-Content -Path $logFile -Encoding utf8 -Value ('STATUT FINAL: ' + $status)
  Write-Output ('STATUT FINAL: ' + $status)
}
