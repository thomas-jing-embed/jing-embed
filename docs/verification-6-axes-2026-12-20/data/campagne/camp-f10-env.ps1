# camp-f10-env.ps1 — mission Champion 2026-12-20 (agent mesure) : F10 (mapping JINGEMBED_* sur le
# binaire GELÉ, canal env = celui du binaire packagé, AUCUN -D de config) + F5 (503 slots_full)
# via le canal env. Une variable (ou un bloc modele intrinsequement couple) a la fois.
# 12 runs sequentiels, chacun demarre/kille SON serveur dans UN appel pwsh.
# Verrou .bench-lock try/finally, hygiene entre runs et en fin.
param([int]$Port = 8858)
$ErrorActionPreference = 'Stop'
$repo = 'C:\Users\thoma\Projets\DeepSeekHarness\AppliDeFolie'
$base = "$repo\docs\verification-6-axes-2026-12-20"
$scriptDir = "$base\data\campagne"
$stamp = (Get-Date).ToString('yyyy-MM-ddTHHmmss')
$outDir = "$base\data\f10-env-$stamp"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
$lock = Join-Path $repo '.bench-lock'
$jar = Join-Path $repo 'target\quarkus-app\quarkus-run.jar'
$started = Get-Date
$lockAcquired = $false
$status = 'NON-EXECUTEE'
$envToken = 'ENV-PROBE-TOKEN-20261220'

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

function Clear-JingEnv {
  Get-ChildItem Env: | Where-Object { $_.Name -like 'JINGEMBED_*' } | ForEach-Object { Remove-Item ("Env:" + $_.Name) -ErrorAction SilentlyContinue }
}

# Demarre le serveur avec les variables d'environnement courantes. Retourne le process.
function Start-Server([string]$runDir) {
  $javaArgs = @(
    '-Xms256m', '-Xmx1g', '-XX:MaxDirectMemorySize=512m', '-XX:MaxMetaspaceSize=256m',
    '-XX:+ExitOnOutOfMemoryError', '-Djava.awt.headless=true', '--enable-native-access=ALL-UNNAMED',
    '-jar', $jar
  )
  return Start-Process -FilePath 'java' -ArgumentList $javaArgs -WorkingDirectory $repo -PassThru `
    -RedirectStandardOutput (Join-Path $runDir 'server.out.log') -RedirectStandardError (Join-Path $runDir 'server.err.log')
}

function Wait-Ready([System.Diagnostics.Process]$server, [string]$runDir, [int]$timeoutS) {
  $t0 = Get-Date
  while (((Get-Date) - $t0).TotalSeconds -lt $timeoutS) {
    if (-not (Get-Process -Id $server.Id -ErrorAction SilentlyContinue)) { return $false }
    $ho = Join-Path $runDir 'health.json'
    $code = Invoke-Fetch "http://127.0.0.1:$Port/v1/health" $ho
    if ($code -eq 0 -and (Test-Path $ho) -and ((Get-Content $ho -Raw) -match '"status":"ok"')) { return $true }
    Start-Sleep -Seconds 2
  }
  return $false
}

function Stop-Server([System.Diagnostics.Process]$server, [string]$label) {
  if ($server) {
    $p = Get-Process -Id $server.Id -ErrorAction SilentlyContinue
    if ($p -and $p.ProcessName -eq 'java') {
      Stop-Process -Id $server.Id -Force -ErrorAction SilentlyContinue
      Wait-Process -Id $server.Id -Timeout 15 -ErrorAction SilentlyContinue
    }
  }
  Start-Sleep -Seconds 3
  $portFree = -not (Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue)
  $javaCount = (Get-Process java -ErrorAction SilentlyContinue | Measure-Object).Count
  Log "run $label hygiene: port libre=$portFree java=$javaCount"
  if (-not $portFree -or $javaCount -gt 0) { throw "run $label : hygiene KO" }
}

function Invoke-Probe([string]$runDir, [string]$action, [string]$name) {
  $json = Join-Path $runDir ($name + '.json')
  $stdout = Join-Path $runDir ($name + '.stdout.log')
  $stderr = Join-Path $runDir ($name + '.stderr.log')
  $null = & node (Join-Path $scriptDir 'probe-env.mjs') $action '--url', "http://127.0.0.1:$Port", '--token', $envToken, '--json', $json 1> $stdout 2> $stderr
  $code = $LASTEXITCODE
  if ($code -ne 0) { throw ("probe " + $action + " KO : " + (((Get-Content $stderr -Encoding UTF8 -Tail 15 -ErrorAction SilentlyContinue) -join ' | '))) }
  return (Get-Content $json -Raw -Encoding UTF8 | ConvertFrom-Json)
}

try {
  if (Test-Path $lock) { throw "verrou .bench-lock deja detenu : $(Get-Content $lock -Raw)" }
  Set-Content -Path $lock -Encoding utf8 -Value ("mesure F10 env pid=$PID " + (Get-Date -Format o))
  $lockAcquired = $true
  $busy = Get-NetTCPConnection -LocalPort $Port -ErrorAction SilentlyContinue
  if ($busy) { throw "port $Port deja occupe : $busy" }
  if (-not (Test-Path $jar)) { throw "jar gele introuvable : $jar" }

  $runs = @()

  # --- R1 : JINGEMBED_ENGINE=hash ---
  Clear-JingEnv
  $env:QUARKUS_HTTP_PORT = "$Port"
  $env:JINGEMBED_MODEL_DIR = "$repo\.models"
  $env:JINGEMBED_ENGINE = 'hash'
  $d = Join-Path $outDir 'r1-engine-hash'; New-Item -ItemType Directory -Force -Path $d | Out-Null
  $srv = Start-Server $d
  Log "r1 engine=hash serveur pid=$($srv.Id)"
  if (-not (Wait-Ready $srv $d 120)) { throw "r1 : serveur non pret (engine=hash)" }
  $p = Invoke-Probe $d 'models' 'probe'
  $runs += [ordered]@{ run = 'r1'; key = 'JINGEMBED_ENGINE'; value = 'hash'; ok = ($p.status -eq 200 -and $p.body -match 'hash'); detail = ($p.body.Substring(0, [math]::Min(200, $p.body.Length))) }
  Stop-Server $srv 'r1'

  # --- R2 : JINGEMBED_DIM=384 (avec engine hash) ---
  Clear-JingEnv
  $env:QUARKUS_HTTP_PORT = "$Port"
  $env:JINGEMBED_MODEL_DIR = "$repo\.models"
  $env:JINGEMBED_ENGINE = 'hash'
  $env:JINGEMBED_DIM = '384'
  $d = Join-Path $outDir 'r2-dim384'; New-Item -ItemType Directory -Force -Path $d | Out-Null
  $srv = Start-Server $d
  Log "r2 dim=384 serveur pid=$($srv.Id)"
  if (-not (Wait-Ready $srv $d 120)) { throw "r2 : serveur non pret" }
  $p = Invoke-Probe $d 'models' 'probe'
  $runs += [ordered]@{ run = 'r2'; key = 'JINGEMBED_DIM'; value = '384'; ok = ($p.status -eq 200 -and $p.body -match '384'); detail = ($p.body.Substring(0, [math]::Min(200, $p.body.Length))) }
  Stop-Server $srv 'r2'

  # --- R3 : JINGEMBED_MAX_BATCH=2 ---
  Clear-JingEnv
  $env:QUARKUS_HTTP_PORT = "$Port"
  $env:JINGEMBED_MODEL_DIR = "$repo\.models"
  $env:JINGEMBED_MAX_BATCH = '2'
  $d = Join-Path $outDir 'r3-max-batch-2'; New-Item -ItemType Directory -Force -Path $d | Out-Null
  $srv = Start-Server $d
  Log "r3 max-batch=2 serveur pid=$($srv.Id)"
  if (-not (Wait-Ready $srv $d 180)) { throw "r3 : serveur non pret" }
  $p = Invoke-Probe $d 'batch3' 'probe'
  $runs += [ordered]@{ run = 'r3'; key = 'JINGEMBED_MAX_BATCH'; value = '2'; ok = ($p.res.status -eq 400 -and $p.res.raw -match 'maximum is 2'); detail = $p.res.raw }
  Stop-Server $srv 'r3'

  # --- R4 : JINGEMBED_MAX_CHARS=100 ---
  Clear-JingEnv
  $env:QUARKUS_HTTP_PORT = "$Port"
  $env:JINGEMBED_MODEL_DIR = "$repo\.models"
  $env:JINGEMBED_MAX_CHARS = '100'
  $d = Join-Path $outDir 'r4-max-chars-100'; New-Item -ItemType Directory -Force -Path $d | Out-Null
  $srv = Start-Server $d
  Log "r4 max-chars=100 serveur pid=$($srv.Id)"
  if (-not (Wait-Ready $srv $d 180)) { throw "r4 : serveur non pret" }
  $p = Invoke-Probe $d 'chars101' 'probe'
  $runs += [ordered]@{ run = 'r4'; key = 'JINGEMBED_MAX_CHARS'; value = '100'; ok = ($p.res.status -eq 400 -and $p.res.raw -match 'maximum is 100'); detail = $p.res.raw }
  Stop-Server $srv 'r4'

  # --- R5 : JINGEMBED_MAX_TOKENS=64 ---
  Clear-JingEnv
  $env:QUARKUS_HTTP_PORT = "$Port"
  $env:JINGEMBED_MODEL_DIR = "$repo\.models"
  $env:JINGEMBED_MAX_TOKENS = '64'
  $d = Join-Path $outDir 'r5-max-tokens-64'; New-Item -ItemType Directory -Force -Path $d | Out-Null
  $srv = Start-Server $d
  Log "r5 max-tokens=64 serveur pid=$($srv.Id)"
  if (-not (Wait-Ready $srv $d 180)) { throw "r5 : serveur non pret" }
  $p = Invoke-Probe $d 'tokens64' 'probe'
  $runs += [ordered]@{ run = 'r5'; key = 'JINGEMBED_MAX_TOKENS'; value = '64'; ok = ($p.usage -ne $null -and $p.usage.prompt_tokens -eq 64 -and $p.usage.truncated -eq $true); detail = ($p.usage | ConvertTo-Json -Compress) }
  Stop-Server $srv 'r5'

  # --- R6 : JINGEMBED_ALLOW_REMOTE=true SANS token -> demarrage refuse ---
  Clear-JingEnv
  $env:QUARKUS_HTTP_PORT = "$Port"
  $env:JINGEMBED_MODEL_DIR = "$repo\.models"
  $env:JINGEMBED_ALLOW_REMOTE = 'true'
  $d = Join-Path $outDir 'r6-allow-remote-no-token'; New-Item -ItemType Directory -Force -Path $d | Out-Null
  $srv = Start-Server $d
  Log "r6 allow-remote sans token pid=$($srv.Id)"
  Start-Sleep -Seconds 12
  $alive = [bool](Get-Process -Id $srv.Id -ErrorAction SilentlyContinue)
  $errTail = Get-Content (Join-Path $d 'server.err.log') -Tail 15 -Encoding UTF8 -ErrorAction SilentlyContinue | Out-String
  $runs += [ordered]@{ run = 'r6'; key = 'JINGEMBED_ALLOW_REMOTE'; value = 'true (sans api-token)'; ok = (-not $alive -and $errTail -match 'requires jingembed.api-token'); detail = $errTail.Trim() }
  if ($alive) { Stop-Process -Id $srv.Id -Force -ErrorAction SilentlyContinue; Wait-Process -Id $srv.Id -Timeout 15 -ErrorAction SilentlyContinue }
  Start-Sleep -Seconds 3

  # --- R7 : JINGEMBED_ALLOW_REMOTE=true + JINGEMBED_API_TOKEN ---
  Clear-JingEnv
  $env:QUARKUS_HTTP_PORT = "$Port"
  $env:JINGEMBED_MODEL_DIR = "$repo\.models"
  $env:JINGEMBED_ALLOW_REMOTE = 'true'
  $env:JINGEMBED_API_TOKEN = $envToken
  $d = Join-Path $outDir 'r7-allow-remote-token'; New-Item -ItemType Directory -Force -Path $d | Out-Null
  $srv = Start-Server $d
  Log "r7 allow-remote + token pid=$($srv.Id)"
  if (-not (Wait-Ready $srv $d 180)) { throw "r7 : serveur non pret" }
  $pNoAuth = Invoke-Probe $d 'metricsNoAuth' 'probeNoAuth'
  $pAuth = Invoke-Probe $d 'metricsAuth' 'probeAuth'
  $eNoAuth = Invoke-Probe $d 'embNoAuth' 'probeEmbNoAuth'
  $eAuth = Invoke-Probe $d 'embAuth' 'probeEmbAuth'
  $runs += [ordered]@{ run = 'r7'; key = 'JINGEMBED_API_TOKEN'; value = '<token de sonde>'; ok = ($pNoAuth.status -eq 401 -and $pAuth.status -eq 200 -and $eNoAuth.res.status -eq 401 -and $eAuth.res.status -eq 200); detail = [ordered]@{ metricsNoAuth = $pNoAuth.status; metricsAuth = $pAuth.status; embNoAuth = $eNoAuth.res.status; embAuth = $eAuth.res.status; metricsNoAuthBody = $pNoAuth.body } }
  Stop-Server $srv 'r7'

  # --- R8 : JINGEMBED_BATCHING_ENABLED=false + JINGEMBED_INFERENCE_SLOTS=1 -> F5 slots_full ---
  Clear-JingEnv
  $env:QUARKUS_HTTP_PORT = "$Port"
  $env:JINGEMBED_MODEL_DIR = "$repo\.models"
  $env:JINGEMBED_BATCHING_ENABLED = 'false'
  $env:JINGEMBED_INFERENCE_SLOTS = '1'
  $d = Join-Path $outDir 'r8-f5-slots-full'; New-Item -ItemType Directory -Force -Path $d | Out-Null
  $srv = Start-Server $d
  Log "r8 batching off slots 1 pid=$($srv.Id)"
  if (-not (Wait-Ready $srv $d 180)) { throw "r8 : serveur non pret" }
  $p = Invoke-Probe $d 'slotsFull' 'probe'
  $runs += [ordered]@{ run = 'r8'; key = 'JINGEMBED_BATCHING_ENABLED+JINGEMBED_INFERENCE_SLOTS'; value = 'false + 1'; ok = ($p.fourth.status -eq 503 -and $p.fourth.retryAfter -eq '1' -and $p.fourth.errorCause -eq 'slots_full'); detail = [ordered]@{ req1 = $p.req1.status; req2 = $p.req2.status; fourth = $p.fourth } }
  Stop-Server $srv 'r8'

  # --- R9 : JINGEMBED_EXECUTION_PROVIDER=cuda -> fail-fast ---
  Clear-JingEnv
  $env:QUARKUS_HTTP_PORT = "$Port"
  $env:JINGEMBED_MODEL_DIR = "$repo\.models"
  $env:JINGEMBED_EXECUTION_PROVIDER = 'cuda'
  $d = Join-Path $outDir 'r9-cuda-failfast'; New-Item -ItemType Directory -Force -Path $d | Out-Null
  $srv = Start-Server $d
  Log "r9 execution-provider=cuda pid=$($srv.Id)"
  Start-Sleep -Seconds 15
  $alive = [bool](Get-Process -Id $srv.Id -ErrorAction SilentlyContinue)
  $errTail = Get-Content (Join-Path $d 'server.err.log') -Tail 20 -Encoding UTF8 -ErrorAction SilentlyContinue | Out-String
  $runs += [ordered]@{ run = 'r9'; key = 'JINGEMBED_EXECUTION_PROVIDER'; value = 'cuda'; ok = (-not $alive -and $errTail -match 'CUDA|cuda|session failed'); detail = $errTail.Trim() }
  if ($alive) { Stop-Process -Id $srv.Id -Force -ErrorAction SilentlyContinue; Wait-Process -Id $srv.Id -Timeout 15 -ErrorAction SilentlyContinue }
  Start-Sleep -Seconds 3

  # --- R10 : bloc modele fp32 (REPO/REVISION/FILE/EXTRA_FILES/EXPECTED_SHA256) via env ---
  Clear-JingEnv
  $env:QUARKUS_HTTP_PORT = "$Port"
  $env:JINGEMBED_MODEL_DIR = "$repo\.models"
  $fp32Dir = "$repo\.models\a-ivanovitch-bge-m3-onnx"
  $mfile = 'model_fp32.renamed.onnx'
  $sha = @{}
  foreach ($f in @($mfile, 'model_fp32.onnx.data', 'tokenizer.json', 'sentencepiece.bpe.model')) {
    $sha[$f] = (Get-FileHash (Join-Path $fp32Dir $f) -Algorithm SHA256).Hash.ToLower()
  }
  $env:JINGEMBED_MODEL_REPO = 'a-ivanovitch/bge-m3-onnx'
  $env:JINGEMBED_MODEL_REVISION = '4a0a20c57a639a00cc7e548bfac9e72ecb71db35'
  $env:JINGEMBED_MODEL_FILE = $mfile
  $env:JINGEMBED_MODEL_EXTRA_FILES = 'model_fp32.onnx.data,tokenizer.json,sentencepiece.bpe.model'
  $env:JINGEMBED_MODEL_EXPECTED_SHA256 = "$mfile=$($sha[$mfile]),model_fp32.onnx.data=$($sha['model_fp32.onnx.data']),tokenizer.json=$($sha['tokenizer.json']),sentencepiece.bpe.model=$($sha['sentencepiece.bpe.model'])"
  $d = Join-Path $outDir 'r10-model-env-fp32'; New-Item -ItemType Directory -Force -Path $d | Out-Null
  $srv = Start-Server $d
  Log "r10 modele fp32 via env pid=$($srv.Id)"
  if (-not (Wait-Ready $srv $d 600)) { throw "r10 : serveur non pret" }
  $p = Invoke-Probe $d 'sparseOk' 'probe'
  $runs += [ordered]@{ run = 'r10'; key = 'JINGEMBED_MODEL_REPO/REVISION/FILE/EXTRA_FILES/EXPECTED_SHA256 (bloc couple)'; value = 'fp32 renomme'; ok = ($p.res.status -eq 200 -and $p.entries -ne $null); detail = [ordered]@{ status = $p.res.status; entries = $p.entries } }
  Stop-Server $srv 'r10'

  # --- R11 : JINGEMBED_MODEL_EXPECTED_SHA256 FAUX -> demarrage refuse ---
  Clear-JingEnv
  $env:QUARKUS_HTTP_PORT = "$Port"
  $env:JINGEMBED_MODEL_DIR = "$repo\.models"
  $env:JINGEMBED_MODEL_EXPECTED_SHA256 = 'model_quantized.onnx=deadbeefdeadbeefdeadbeefdeadbeefdeadbeefdeadbeefdeadbeefdeadbeef'
  $d = Join-Path $outDir 'r11-sha-mismatch'; New-Item -ItemType Directory -Force -Path $d | Out-Null
  $srv = Start-Server $d
  Log "r11 sha faux pid=$($srv.Id)"
  Start-Sleep -Seconds 15
  $alive = [bool](Get-Process -Id $srv.Id -ErrorAction SilentlyContinue)
  $errTail = Get-Content (Join-Path $d 'server.err.log') -Tail 20 -Encoding UTF8 -ErrorAction SilentlyContinue | Out-String
  $runs += [ordered]@{ run = 'r11'; key = 'JINGEMBED_MODEL_EXPECTED_SHA256'; value = 'sha faux'; ok = (-not $alive -and $errTail -match 'SHA|sha256|expected|mismatch|refus'); detail = $errTail.Trim() }
  if ($alive) { Stop-Process -Id $srv.Id -Force -ErrorAction SilentlyContinue; Wait-Process -Id $srv.Id -Timeout 15 -ErrorAction SilentlyContinue }
  Start-Sleep -Seconds 3

  # --- R12 : JINGEMBED_MODEL_BASE_URL + REPO inexistant -> echec de telechargement explicite ---
  Clear-JingEnv
  $env:QUARKUS_HTTP_PORT = "$Port"
  $env:JINGEMBED_MODEL_DIR = "$repo\.models"
  $env:JINGEMBED_MODEL_BASE_URL = 'http://127.0.0.1:9'
  $env:JINGEMBED_MODEL_REPO = 'probe-non-existent-repo'
  $env:JINGEMBED_MODEL_REVISION = ''
  $d = Join-Path $outDir 'r12-base-url'; New-Item -ItemType Directory -Force -Path $d | Out-Null
  $srv = Start-Server $d
  Log "r12 base-url bad pid=$($srv.Id)"
  Start-Sleep -Seconds 20
  $alive = [bool](Get-Process -Id $srv.Id -ErrorAction SilentlyContinue)
  $errTail = Get-Content (Join-Path $d 'server.err.log') -Tail 20 -Encoding UTF8 -ErrorAction SilentlyContinue | Out-String
  $runs += [ordered]@{ run = 'r12'; key = 'JINGEMBED_MODEL_BASE_URL'; value = 'http://127.0.0.1:9 (injoignable)'; ok = (-not $alive -and $errTail -match '127.0.0.1:9|download|Download|probe-non-existent'); detail = $errTail.Trim() }
  if ($alive) { Stop-Process -Id $srv.Id -Force -ErrorAction SilentlyContinue; Wait-Process -Id $srv.Id -Timeout 15 -ErrorAction SilentlyContinue }
  Start-Sleep -Seconds 3

  $meta = [ordered]@{
    generatedAt = (Get-Date -Format o)
    startedAt = $started.ToString('o')
    hostname = $env:COMPUTERNAME
    machine = 'Ryzen 5 7520U / 16 Go / JDK 25 / Windows 10 / CPU only'
    port = $Port
    protocol = 'F10 : canal env uniquement (JINGEMBED_* + QUARKUS_HTTP_PORT), aucun -D de config, une variable a la fois (bloc modele couple) ; F5 (slots_full) via env en r8'
    artifact = $jar
    artifactSha256 = (Get-FileHash $jar -Algorithm SHA256).Hash.ToLower()
    appJarSha256 = (Get-FileHash (Join-Path $repo 'target\quarkus-app\app\jing-embed-0.2.0-SNAPSHOT.jar') -Algorithm SHA256).Hash.ToLower()
    gitCommit = (git -C $repo rev-parse HEAD)
    runs = $runs
  }
  $meta | ConvertTo-Json -Depth 8 | Set-Content -Path (Join-Path $outDir 'meta.json') -Encoding utf8
  $status = 'CAMPAGNE-F10-OK'
}
catch {
  $status = 'CAMPAGNE-FAILED: ' + $_.Exception.Message
  Log ("EXCEPTION: " + $_.Exception.Message)
}
finally {
  Clear-JingEnv
  if ($lockAcquired -and (Test-Path $lock)) { Remove-Item $lock -Force; Log 'verrou libere' }
  Start-Sleep -Seconds 2
  $portFree = -not (Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue)
  $javaCount = (Get-Process java -ErrorAction SilentlyContinue | Measure-Object).Count
  $lockGone = -not (Test-Path $lock)
  Log "hygiene finale: port $Port libre=$portFree java=$javaCount verrou absent=$lockGone"
  Add-Content -Path (Join-Path $outDir 'campagne.log') -Encoding utf8 -Value ('STATUT FINAL: ' + $status)
  Write-Output ('STATUT FINAL: ' + $status)
}
