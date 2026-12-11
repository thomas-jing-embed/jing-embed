# campagne-tei.ps1 - campagne de mesure TEI (passe Excellence 2026-12-10, marche 1)
# AUTO-CONTENUE : verrou .bench-lock (try/finally) + Docker Desktop + image cpu-1.10.1
# + modele BAAI/bge-m3 (revision epinglee) + warmup + matrice S1/S2/S3 x3 + corpus 60
# + metriques + logs + kill du CONTENEUR (notre PID) + liberation du verrou.
# Execution : UN SEUL appel pwsh (escalade - Docker/WSL2 inaccessible sous sandbox).
$ErrorActionPreference = 'Continue'
# TROIS niveaux au-dessus du script : tei -> passe-excellence -> docs -> racine du repo.
# (Deux niveaux suffisaient a atterrir dans docs/ : tous les node scripts/bench.js ont
# echoue en MODULE_NOT_FOUND sur la v5  piege mesure 2026-12-11.)
$repo    = Split-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) -Parent
$passe   = Split-Path $PSScriptRoot -Parent
$data    = Join-Path $passe 'data\tei'
$lock    = Join-Path $repo '.bench-lock'
New-Item -ItemType Directory -Force -Path $data | Out-Null
$logFile = Join-Path $data 'campagne.log'
function Log($m) { $line = "[$(Get-Date -Format o)] $m"; Write-Output $line; Add-Content -Path $logFile -Value $line -Encoding utf8 }
Set-Location $repo
if (-not (Test-Path (Join-Path $repo 'scripts\bench.js'))) {
  throw "Assertion: scripts\bench.js introuvable depuis $repo  $repo n'est pas la racine du repo"
}

$IMAGE  = 'ghcr.io/huggingface/text-embeddings-inference:cpu-1.10.1'
$NAME   = 'tei-bge-m3'
$URL    = 'http://127.0.0.1:8090/v1/embeddings'
$REV    = '5617a9f61b028005a4858fdac845db406aefb181'
$STATUS = 'NON-EXECUTEE'
# v2 (2026-12-10 ~14h15) : le telechargement HF du fichier de poids (2,27 Go) a echoue en cours
# de route le matin (lien domestique instable, pas de reprise cote TEI). Contournement mesure :
# pre-telechargement HOTE avec curl resumable (-C - --retry), bind mount, --model-id chemin local.
$MODEL_DIR = "$env:USERPROFILE\tei-cache\bge-m3-model"
$HF_BASE   = "https://huggingface.co/BAAI/bge-m3/resolve/$REV"
$FILES = @(
  @{ path = 'config.json';                     size = $null },
  @{ path = 'config_sentence_transformers.json'; size = $null },
  @{ path = 'sentence_bert_config.json';       size = $null },
  @{ path = 'tokenizer.json';                  size = $null },
  @{ path = 'tokenizer_config.json';           size = $null },
  @{ path = '1_Pooling/config.json';           size = $null },
  @{ path = 'onnx/model.onnx';                 size = 724923 },
  @{ path = 'onnx/model.onnx_data';            size = 2266820608 }
)

try {
  # ---------- 0. verrou ----------
  if (Test-Path $lock) {
    $holder = (Get-Content $lock -Raw).Trim()
    Log "VERROU PRESENT: $holder"
    $STATUS = 'CAMPAGNE-FAILED: bench-lock detenu'
    throw 'bench-lock detenu'
  }
  Set-Content -Path $lock -Value "TEI-campagne pid=$PID $(Get-Date -Format o)" -Encoding utf8
  Log "verrou acquis ($PID)"

  # ---------- 1. meta machine ----------
  $meta = [ordered]@{
    generatedAt = (Get-Date -Format o)
    hostname    = $env:COMPUTERNAME
    cpu         = (Get-CimInstance Win32_Processor | Select-Object -First 1).Name
    ramGB       = [math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB, 1)
    gitCommit   = (git rev-parse HEAD)
    disk        = (fsutil volume diskfree C: | Out-String).Trim()
    image       = $IMAGE
    model       = 'BAAI/bge-m3'
    revision    = $REV
  }
  $meta | ConvertTo-Json | Set-Content (Join-Path $data 'tei-meta.json') -Encoding utf8
  Log "machine: $($meta.cpu) / $($meta.ramGB) Go RAM"

  # ---------- 2. moteur Docker ----------
  # v3 (2026-12-10 ~21h30) : le conteneur 6g etait OOM-KILLED au warmup (exit 137, mesure).
  # La VM WSL2 de Docker Desktop plafonne par defaut a 50 % de la RAM (8 Go sur 16) :
  # on monte la VM a 12 Go (.wslconfig) AVANT de demarrer le moteur, puis conteneur 10g.
  $wslConfig = "$env:USERPROFILE\.wslconfig"
  $want = @"
[wsl2]
memory=12GB
"@
  $changed = $false
  if (-not (Test-Path $wslConfig)) { Set-Content -Path $wslConfig -Value $want -Encoding ascii; $changed = $true }
  else {
    $cur = (Get-Content $wslConfig -Raw)
    if ($cur -notmatch 'memory=12GB') {
      $merged = $cur.TrimEnd() + "`nmemory=12GB`n"
      Set-Content -Path $wslConfig -Value $merged -Encoding ascii
      $changed = $true
    }
  }
  if ($changed) {
    Log '.wslconfig modifie (memory=12GB)  wsl --shutdown pour appliquer'
    wsl --shutdown 2>&1 | Out-Null
    Start-Sleep 10
  }
  $dockerOk = $false
  for ($i = 0; $i -lt 15; $i++) {
    docker info 2>$null | Out-Null
    if ($LASTEXITCODE -eq 0) { $dockerOk = $true; break }
    if ($i -eq 0) {
      $dd = 'C:\Program Files\Docker\Docker\Docker Desktop.exe'
      if (Test-Path $dd) { Log 'demarrage Docker Desktop...'; Start-Process $dd } else { Log "Docker Desktop introuvable ($dd)"; $STATUS = 'CAMPAGNE-FAILED: docker-desktop-absent'; throw 'docker desktop absent' }
    }
    Start-Sleep 20
  }
  if (-not $dockerOk) { $STATUS = 'CAMPAGNE-FAILED: moteur-docker-indisponible'; throw 'moteur docker indisponible apres 5 min' }
  Log "moteur docker OK ($(docker version --format '{{.Server.Version}}'))"

  # ---------- 3. pull image ----------
  Log "docker pull $IMAGE ..."
  docker pull $IMAGE 2>&1 | Out-Null
  if ($LASTEXITCODE -ne 0) { $STATUS = 'CAMPAGNE-FAILED: docker-pull'; throw 'docker pull a echoue' }
  Log "image presente"

  # ---------- 4. pre-telechargement hote (resumable) ----------
  New-Item -ItemType Directory -Force -Path (Join-Path $MODEL_DIR '1_Pooling') | Out-Null
  New-Item -ItemType Directory -Force -Path (Join-Path $MODEL_DIR 'onnx') | Out-Null
  foreach ($f in $FILES) {
    $dest = Join-Path $MODEL_DIR ($f.path.Replace('/', '\'))
    $need = $true
    if ((Test-Path $dest) -and $f.size) {
      $cur = (Get-Item $dest).Length
      if ($cur -eq $f.size) { $need = $false }
    }
    if ($need) {
      Log "telechargement $($f.path) ..."
      # NB : variable $fileUrl et NON $url  PowerShell est insensible a la casse :
      # $url aurait ecrase $URL (l'URL des embeddings)  piege mesure 2026-12-10 (404 HF).
      $fileUrl = "$HF_BASE/$($f.path)"
      # --retry-all-errors + -C - : reprise du transfert apres coupure (lien instable mesure)
      curl.exe -L -C - --retry 30 --retry-delay 5 --max-time 300 -o $dest $fileUrl 2>&1 | Out-Null
      if ($LASTEXITCODE -ne 0 -or -not (Test-Path $dest)) {
        Log "reprise finale $($f.path) ..."
        curl.exe -L -C - --retry 10 --retry-delay 10 --max-time 900 -o $dest $fileUrl 2>&1 | Out-Null
      }
      if (-not (Test-Path $dest)) { $STATUS = "CAMPAGNE-FAILED: telechargement $($f.path)"; throw "echec telechargement $($f.path)" }
      if ($f.size -and (Get-Item $dest).Length -ne $f.size) {
        $sizeNow = (Get-Item $dest).Length
        Log "taille $($f.path) = $sizeNow attendu $($f.size) - NOUVEL ESSAI"
        Remove-Item $dest -Force
        curl.exe -L --retry 20 --retry-delay 5 --max-time 600 -o $dest $fileUrl 2>&1 | Out-Null
        if ((Get-Item $dest).Length -ne $f.size) { $STATUS = "CAMPAGNE-FAILED: taille $($f.path)"; throw "taille incorrecte $($f.path)" }
      }
      $sizeNow = (Get-Item $dest).Length
      Log "$($f.path) OK ($sizeNow octets)"
    } else {
      Log "$($f.path) deja en cache ($($f.size) octets)"
    }
  }
  Log 'modele pre-telecharge sur l hote'

  # ---------- 5. run conteneur (bind mount + chemin local, 10g, SANS --rm : l'etat reste inspectable) ----------
  # v4 (2026-12-10 23h15) : --max-batch-tokens 8192 au lieu de 16384  le warmup TEI (lot de
  # max-batch-tokens) s'est fige >13 min sur cette machine (variance mesuree) ; 8192 le divise
  # par deux sans toucher a nos mesures (batch materiel ORT = 8 requetes x ~29 tokens = 232).
  docker rm -f $NAME 2>$null | Out-Null
  docker run -d --name $NAME -p 8090:80 `
    -e MKL_ENABLE_INSTRUCTIONS=AVX2 `
    -v "${MODEL_DIR}:/data/model" `
    --memory 10g `
    $IMAGE `
    --model-id /data/model --pooling cls `
    --max-client-batch-size 64 --max-batch-tokens 8192 2>&1 | Out-Null
  if ($LASTEXITCODE -ne 0) { $STATUS = 'CAMPAGNE-FAILED: docker-run'; throw 'docker run a echoue' }
  Log "conteneur demarre ($NAME)"

  # ---------- 6. attente modele (15 min + UN redemarrage du conteneur en cas de warmup fige) ----------
  $ready = $false
  foreach ($essai in 1..2) {
    $t0 = Get-Date
    while (((Get-Date) - $t0).TotalMinutes -lt 15) {
      $state = (docker inspect -f '{{.State.Status}}' $NAME 2>$null).Trim()
      if ($state -eq 'exited' -or $state -eq 'dead' -or $state -eq '') {
        $ec = (docker inspect -f '{{.State.ExitCode}}' $NAME 2>$null).Trim()
        $oom = (docker inspect -f '{{.State.OOMKilled}}' $NAME 2>$null).Trim()
        docker logs $NAME 2>&1 | Set-Content (Join-Path $data 'tei-server.log') -Encoding utf8
        Log "conteneur MORT exit=$ec oom=$oom (132=SIGILL, 137=OOM) apres $([math]::Round(((Get-Date)-$t0).TotalMinutes,1)) min"
        $STATUS = "CAMPAGNE-FAILED: conteneur-mort exit=$ec oom=$oom"
        throw "TEI mort au demarrage (exit=$ec oom=$oom)"
      }
      try {
        $h = Invoke-WebRequest -Uri 'http://127.0.0.1:8090/health' -UseBasicParsing -TimeoutSec 8
        if ($h.StatusCode -eq 200) { $ready = $true; break }
      } catch { }
      if ([math]::Round(((Get-Date)-$t0).TotalSeconds, 0) % 60 -eq 0) {
        Log "attente modele (essai $essai/2)... t+$([math]::Round(((Get-Date)-$t0).TotalSeconds,0))s"
      }
      Start-Sleep 20
    }
    if ($ready) { break }
    docker logs $NAME 2>&1 | Set-Content (Join-Path $data 'tei-server.log') -Encoding utf8
    Log "essai $essai/2 sans readiness en 15 min  redemarrage du conteneur"
    docker rm -f $NAME 2>&1 | Out-Null
    Start-Sleep 5
    docker run -d --name $NAME -p 8090:80 `
      -e MKL_ENABLE_INSTRUCTIONS=AVX2 `
      -v "${MODEL_DIR}:/data/model" `
      --memory 10g `
      $IMAGE `
      --model-id /data/model --pooling cls `
      --max-client-batch-size 64 --max-batch-tokens 8192 2>&1 | Out-Null
  }
  if (-not $ready) { docker logs $NAME 2>&1 | Set-Content (Join-Path $data 'tei-server.log') -Encoding utf8; $STATUS = 'CAMPAGNE-FAILED: timeout-modele'; throw 'modele non charge en 2 x 15 min' }
  Log "modele pret apres $([math]::Round(((Get-Date)-$t0).TotalMinutes,1)) min"

  # ---------- 6. /info (best-effort) + smoke RESILIENT (routeur OpenAI monte ~1 s apres health-200 : 404 transitoire mesure) ----------
  # Ceinture anti-piege : reaffectation explicite (voir la note $fileUrl ci-dessus).
  $URL = 'http://127.0.0.1:8090/v1/embeddings'
  Start-Sleep 10
  try {
    (Invoke-WebRequest -Uri 'http://127.0.0.1:8090/info' -UseBasicParsing -TimeoutSec 15).Content |
      Set-Content (Join-Path $data 'tei-info.json') -Encoding utf8
  } catch {
    Log 'GET /info indisponible (best-effort)  capture des logs a la place'
  }
  $smoke = $null
  $smokeAttempts = 0
  while ($null -eq $smoke -and $smokeAttempts -lt 12) {
    $smokeAttempts++
    try {
      $smoke = Invoke-WebRequest -Uri $URL -Method POST -ContentType 'application/json' `
        -Body '{"input":["smoke test"]}' -UseBasicParsing -TimeoutSec 60
    } catch {
      $code = 0
      try { $code = [int]$_.Exception.Response.StatusCode } catch { }
      Log "smoke tentative $smokeAttempts/12 : code $code  attente 5 s"
      Start-Sleep 5
    }
  }
  if ($null -eq $smoke) { $STATUS = 'CAMPAGNE-FAILED: smoke-404'; throw 'smoke /v1/embeddings toujours indisponible' }
  $smokeJson = $smoke.Content | ConvertFrom-Json
  $dim = $smokeJson.data[0].embedding.Count
  Log "smoke: dim=$dim tokens=$($smokeJson.usage.prompt_tokens) (attendu 1024) apres $smokeAttempts tentative(s)"
  if ($dim -ne 1024) { $STATUS = 'CAMPAGNE-FAILED: dim-inattendue'; throw "dim=$dim" }

  # ---------- 7. chauffe + matrice ----------
  Log 'chauffe (open-loop 3 req/s x 50)...'
  node scripts/bench.js --url $URL --open-loop --rate 3 --requests 50 --warmup 0 --json | Out-Null
  if ($LASTEXITCODE -ne 0) { $STATUS = 'CAMPAGNE-FAILED: chauffe'; throw "chauffe: node exit=$LASTEXITCODE" }

  foreach ($s in @(@{id='s1'; args='--open-loop --rate 3 --requests 120'}, @{id='s3'; args='--open-loop --rate 6 --requests 180'})) {
    for ($rep = 1; $rep -le 3; $rep++) {
      Log "matrice $($s.id) rep $rep/3 ..."
      node scripts/bench.js --url $URL $s.args.Split(' ') --warmup 50 --json |
        Set-Content (Join-Path $data "tei-$($s.id)-rep$rep.json") -Encoding utf8
      if ($LASTEXITCODE -ne 0) { $STATUS = "CAMPAGNE-FAILED: matrice $($s.id)-$rep"; throw "matrice $($s.id) rep $rep : node exit=$LASTEXITCODE" }
    }
  }
  for ($rep = 1; $rep -le 3; $rep++) {
    Log "matrice s2 rep $rep/3 (16c x 512 + docker stats)..."
    $rssJob = Start-Job -ScriptBlock {
      param($n, $d)
      while ($true) { docker stats --no-stream --format '{{.MemUsage}} {{.CPUPerc}}' $n 2>$null; Start-Sleep 10 }
    } -ArgumentList $NAME, $data
    node scripts/bench.js --url $URL --concurrency 16 --requests 512 --warmup 50 --json |
      Set-Content (Join-Path $data "tei-s2-rep$rep.json") -Encoding utf8
    $nodeExit = $LASTEXITCODE
    Stop-Job $rssJob
    Receive-Job $rssJob | Set-Content (Join-Path $data "tei-s2-rep$rep-rss.txt") -Encoding utf8
    Remove-Job $rssJob -Force
    if ($nodeExit -ne 0) { $STATUS = "CAMPAGNE-FAILED: matrice s2-$rep"; throw "matrice s2 rep $rep : node exit=$nodeExit" }
  }
  Log 'matrice terminee (9 runs)'

  # ---------- 8. corpus 60 textes ----------
  Log 'corpus 60 textes (precision)...'
  node docs/passe-excellence-2026-12-10/tei/tei-corpus.mjs $URL `
    docs/passe-perfection-2026-12-08/data/perf-comparatif/corpus/corpus-60.json `
    (Join-Path $data 'tei-corpus.json') 2>&1 | Out-Null
  if ($LASTEXITCODE -ne 0) { $STATUS = 'CAMPAGNE-FAILED: corpus'; throw "corpus: node exit=$LASTEXITCODE" }
  node docs/passe-excellence-2026-12-10/tei/compare-cos.mjs `
    (Join-Path $data 'tei-corpus.json') `
    docs/passe-perfection-2026-12-08/data/perf-comparatif/results/torch-corpus.json `
    (Join-Path $data 'tei-precision.json') 2>&1 | Out-Null
  if ($LASTEXITCODE -ne 0) { $STATUS = 'CAMPAGNE-FAILED: precision'; throw "precision: node exit=$LASTEXITCODE" }

  # ---------- 9. metriques + logs ----------
  try { (Invoke-WebRequest -Uri 'http://127.0.0.1:8090/metrics' -UseBasicParsing -TimeoutSec 15).Content |
    Set-Content (Join-Path $data 'tei-metrics.txt') -Encoding utf8 } catch { Log 'metrics indisponibles' }
  docker logs $NAME 2>&1 | Set-Content (Join-Path $data 'tei-server.log') -Encoding utf8
  Log 'logs captures'

  $STATUS = 'CAMPAGNE-OK'
}
catch {
  Log "EXCEPTION: $($_.Exception.Message)"
  if ($STATUS -notlike 'CAMPAGNE-*') { $STATUS = "CAMPAGNE-FAILED: $($_.Exception.Message)" }
}
finally {
  # kill de NOTRE conteneur (son PID), jamais de kill-all
  docker stop $NAME 2>$null | Out-Null
  docker rm -f $NAME 2>$null | Out-Null
  Log "conteneur arrete"
  if (Test-Path $lock) { Remove-Item $lock -Force; Log 'verrou libere' }
  Log "STATUT FINAL: $STATUS"
  Set-Content -Path (Join-Path $data 'tei-status.txt') -Value "$STATUS $(Get-Date -Format o)" -Encoding utf8
}
