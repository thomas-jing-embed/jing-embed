# camp-fp32.ps1 — mission Champion 2026-12-20 (agent mesure) : sondes sur l'export fp32 local
# a-ivanovitch (aucun changement au binaire). 4 legs dans UN appel pwsh :
#   leg1 frozen-400  : modele NON renomme (model_fp32.onnx) sur binaire GELE  -> 400 tete absente v0.2.3
#   leg2 main-400    : idem sur jar main                                     -> 400 liste les sorties reelles
#   leg3 frozen-f7a  : modele RENOMME sur GELE, max-tokens par defaut (512)  -> controle F7 (cap non atteignable)
#   leg4 frozen-f7b  : modele RENOMME sur GELE, -Djingembed.max-tokens=8192  -> cap 2048 exercable
# Verrou .bench-lock try/finally, un serveur a la fois, kill de SON pid, hygiene entre legs et en fin.
param([int]$Port = 8858)
$ErrorActionPreference = 'Stop'
$repo = 'C:\Users\thoma\Projets\DeepSeekHarness\AppliDeFolie'
$base = "$repo\docs\verification-6-axes-2026-12-20"
$scriptDir = "$base\data\campagne"
$stamp = (Get-Date).ToString('yyyy-MM-ddTHHmmss')
$outDir = "$base\data\fp32-$stamp"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
$lock = Join-Path $repo '.bench-lock'
$frozenJar = Join-Path $repo 'target\quarkus-app\quarkus-run.jar'
$mainJar = Join-Path $repo '.work-rerank\target\quarkus-app\quarkus-run.jar'
$fp32Dir = Join-Path $repo '.models\a-ivanovitch-bge-m3-onnx'
$started = Get-Date
$lockAcquired = $false
$status = 'NON-EXECUTEE'

function Log([string]$m) {
  $line = '[' + (Get-Date -Format o) + '] ' + $m
  Write-Output $line
  Add-Content -Path (Join-Path $outDir 'campagne.log') -Value $line -Encoding utf8
}

function Invoke-Fetch([string]$u, [string]$out) {
  $prev = $ErrorActionPreference
  $ErrorActionPreference = 'Continue'
  try {
    $null = & node (Join-Path $scriptDir 'fetch-helper.mjs') $u $out 2>&1
    return $LASTEXITCODE
  } finally { $ErrorActionPreference = $prev }
}

function Get-Pins([string]$modelFile) {
  $dataFile = 'model_fp32.onnx.data'
  $sha = @{}
  foreach ($f in @($modelFile, $dataFile, 'tokenizer.json', 'sentencepiece.bpe.model')) {
    $sha[$f] = (Get-FileHash (Join-Path $fp32Dir $f) -Algorithm SHA256).Hash.ToLower()
  }
  return "$modelFile=$($sha[$modelFile]),$dataFile=$($sha[$dataFile]),tokenizer.json=$($sha['tokenizer.json']),sentencepiece.bpe.model=$($sha['sentencepiece.bpe.model'])"
}

function Invoke-Leg([string]$label, [string]$jar, [string]$modelFile, [string]$probeName, [int]$maxTokens) {
  $legDir = Join-Path $outDir $label
  New-Item -ItemType Directory -Force -Path $legDir | Out-Null
  Log "=== leg $label : $jar modele=$modelFile maxTokens=$maxTokens ==="
  $server = $null
  try {
    $pins = Get-Pins $modelFile
    $javaArgs = @(
      '-Xms256m', '-Xmx1g', '-XX:MaxDirectMemorySize=512m', '-XX:MaxMetaspaceSize=256m',
      '-XX:+ExitOnOutOfMemoryError', '-Djava.awt.headless=true', '--enable-native-access=ALL-UNNAMED',
      ('-Djingembed.model.dir=' + $repo + '\.models'),
      '-Djingembed.model.repo=a-ivanovitch/bge-m3-onnx',
      ('-Djingembed.model.file=' + $modelFile),
      '-Djingembed.model.extra-files=model_fp32.onnx.data,tokenizer.json,sentencepiece.bpe.model',
      '-Djingembed.model.revision=4a0a20c57a639a00cc7e548bfac9e72ecb71db35',
      ('-Djingembed.model.expected-sha256=' + $pins),
      ('-Djingembed.max-tokens=' + $maxTokens),
      ('-Dquarkus.http.port=' + $Port),
      '-jar', $jar
    )
    $serverOut = Join-Path $legDir 'server.out.log'
    $serverErr = Join-Path $legDir 'server.err.log'
    $server = Start-Process -FilePath 'java' -ArgumentList $javaArgs -WorkingDirectory $repo -PassThru `
      -RedirectStandardOutput $serverOut -RedirectStandardError $serverErr
    Log "leg $label serveur pid=$($server.Id), attente readiness (modele fp32)..."

    $ready = $false
    $t0 = Get-Date
    while (((Get-Date) - $t0).TotalSeconds -lt 600) {
      if (-not (Get-Process -Id $server.Id -ErrorAction SilentlyContinue)) {
        throw "leg $label : serveur mort avant readiness : $((Get-Content $serverErr -Tail 25 -ErrorAction SilentlyContinue) -join ' | ')"
      }
      $ho = Join-Path $legDir 'health.json'
      $code = Invoke-Fetch "http://127.0.0.1:$Port/v1/health" $ho
      if ($code -eq 0 -and (Test-Path $ho) -and ((Get-Content $ho -Raw) -match '"status":"ok"')) { $ready = $true; break }
      Start-Sleep -Seconds 3
    }
    if (-not $ready) { throw "leg $label : serveur non pret apres 600 s" }
    $readyS = [math]::Round(((Get-Date) - $t0).TotalSeconds, 1)
    Log "leg $label ready en $readyS s"

    $probeJson = Join-Path $legDir ($probeName + '.json')
    $probeStdout = Join-Path $legDir ($probeName + '.stdout.log')
    $probeStderr = Join-Path $legDir ($probeName + '.stderr.log')
    $null = & node (Join-Path $scriptDir $probeName) '--url', "http://127.0.0.1:$Port", '--json', $probeJson, '--label', $label 1> $probeStdout 2> $probeStderr
    $code = $LASTEXITCODE
    Log ("[" + $probeName + "] exit=" + $code)
    if ($code -ne 0) { throw ("probe KO : " + (((Get-Content $probeStderr -Encoding UTF8 -Tail 20 -ErrorAction SilentlyContinue) -join ' | '))) }
    $probe = Get-Content $probeJson -Raw -Encoding UTF8 | ConvertFrom-Json

    $script:legResult = [ordered]@{
      label = $label
      jar = $jar
      jarSha256 = (Get-FileHash $jar -Algorithm SHA256).Hash.ToLower()
      modelFile = $modelFile
      maxTokens = $maxTokens
      readyS = $readyS
      probe = $probe
    }
  }
  finally {
    if ($server) {
      $p = Get-Process -Id $server.Id -ErrorAction SilentlyContinue
      if ($p -and $p.ProcessName -eq 'java') {
        Stop-Process -Id $server.Id -Force -ErrorAction SilentlyContinue
        Wait-Process -Id $server.Id -Timeout 15 -ErrorAction SilentlyContinue
        Log "leg $label serveur pid=$($server.Id) arrete (kill de SON pid uniquement)"
      }
    }
    Start-Sleep -Seconds 3
    $portFree = -not (Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue)
    $javaCount = (Get-Process java -ErrorAction SilentlyContinue | Measure-Object).Count
    Log "leg $label hygiene: port libre=$portFree java=$javaCount"
    if (-not $portFree -or $javaCount -gt 0) { throw "leg $label : hygiene KO (port libre=$portFree, java=$javaCount)" }
  }
}

try {
  if (Test-Path $lock) { throw "verrou .bench-lock deja detenu : $(Get-Content $lock -Raw)" }
  Set-Content -Path $lock -Encoding utf8 -Value ("mesure fp32 400+F7 pid=$PID " + (Get-Date -Format o))
  $lockAcquired = $true
  $busy = Get-NetTCPConnection -LocalPort $Port -ErrorAction SilentlyContinue
  if ($busy) { throw "port $Port deja occupe : $busy" }
  foreach ($f in @('model_fp32.onnx', 'model_fp32.onnx.data', 'model_fp32.renamed.onnx', 'tokenizer.json', 'sentencepiece.bpe.model')) {
    if (-not (Test-Path (Join-Path $fp32Dir $f))) { throw "absent : $fp32Dir\$f" }
  }

  $shaFrozenBefore = (Get-FileHash $frozenJar -Algorithm SHA256).Hash.ToLower()
  $shaMainBefore = (Get-FileHash $mainJar -Algorithm SHA256).Hash.ToLower()

  $legs = @()
  $script:legResult = $null
  Invoke-Leg 'frozen-400' $frozenJar 'model_fp32.onnx' 'probe-head-absent.mjs' 512
  $legs += $script:legResult
  Invoke-Leg 'main-400' $mainJar 'model_fp32.onnx' 'probe-head-absent.mjs' 512
  $legs += $script:legResult
  Invoke-Leg 'frozen-f7a-default512' $frozenJar 'model_fp32.renamed.onnx' 'probe-sparse-cap.mjs' 512
  $legs += $script:legResult
  Invoke-Leg 'frozen-f7b-8192' $frozenJar 'model_fp32.renamed.onnx' 'probe-sparse-cap.mjs' 8192
  $legs += $script:legResult

  $shaFrozenAfter = (Get-FileHash $frozenJar -Algorithm SHA256).Hash.ToLower()
  $shaMainAfter = (Get-FileHash $mainJar -Algorithm SHA256).Hash.ToLower()

  $meta = [ordered]@{
    generatedAt = (Get-Date -Format o)
    startedAt = $started.ToString('o')
    hostname = $env:COMPUTERNAME
    machine = 'Ryzen 5 7520U / 16 Go / JDK 25 / Windows 10 / CPU only'
    port = $Port
    protocol = 'fp32 local a-ivanovitch : 400 tete absente (non renomme) gelé vs main ; F7 cap sparse 2048 (renomme) gelé, max-tokens 512 puis 8192'
    frozenJarSha256Before = $shaFrozenBefore
    frozenJarIntact = ($shaFrozenBefore -eq 'f82be2a4e2663979366d14f7dbb881298ec86276e3232e9de7cdc5f898ecc9f8' -and $shaFrozenAfter -eq 'f82be2a4e2663979366d14f7dbb881298ec86276e3232e9de7cdc5f898ecc9f8')
    mainJarSha256Before = $shaMainBefore
    mainJarSha256After = $shaMainAfter
    gitCommit = (git -C $repo rev-parse HEAD)
    workRerankCommit = (git -C "$repo\.work-rerank" rev-parse HEAD)
    legs = $legs
  }
  $meta | ConvertTo-Json -Depth 10 | Set-Content -Path (Join-Path $outDir 'meta.json') -Encoding utf8
  $status = 'CAMPAGNE-FP32-OK'
}
catch {
  $status = 'CAMPAGNE-FAILED: ' + $_.Exception.Message
  Log ("EXCEPTION: " + $_.Exception.Message)
}
finally {
  if ($lockAcquired -and (Test-Path $lock)) { Remove-Item $lock -Force; Log 'verrou libere' }
  Start-Sleep -Seconds 2
  $portFree = -not (Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue)
  $javaCount = (Get-Process java -ErrorAction SilentlyContinue | Measure-Object).Count
  $lockGone = -not (Test-Path $lock)
  Log "hygiene finale: port $Port libre=$portFree java=$javaCount verrou absent=$lockGone"
  Add-Content -Path (Join-Path $outDir 'campagne.log') -Encoding utf8 -Value ('STATUT FINAL: ' + $status)
  Write-Output ('STATUT FINAL: ' + $status)
}
