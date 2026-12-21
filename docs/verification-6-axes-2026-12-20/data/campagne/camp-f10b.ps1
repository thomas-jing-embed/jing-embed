# camp-f10b.ps1 — mission Champion 2026-12-20 (agent mesure) : complements F10 :
#   r6b : QUARKUS_HTTP_HOST=0.0.0.0 + JINGEMBED_ALLOW_REMOTE=true SANS token -> refus attendu
#         ("requires jingembed.api-token") — prouve que le controle existe hors loopback ;
#   r6c : QUARKUS_HTTP_HOST=0.0.0.0 seul -> refus attendu ("without authentication") ;
#   r12b: JINGEMBED_MODEL_BASE_URL=http://127.0.0.1:9 + repo VALIDE + dir modele vide
#         -> echec de telechargement mentionnant 127.0.0.1:9 (prouve base-url lu).
# Canal env uniquement. UN appel pwsh, 3 runs sequentiels, verrou, kill de SON pid, hygiene.
param([int]$Port = 8858)
$ErrorActionPreference = 'Stop'
$repo = 'C:\Users\thoma\Projets\DeepSeekHarness\AppliDeFolie'
$base = "$repo\docs\verification-6-axes-2026-12-20"
$scriptDir = "$base\data\campagne"
$stamp = (Get-Date).ToString('yyyy-MM-ddTHHmmss')
$outDir = "$base\data\f10b-$stamp"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
$lock = Join-Path $repo '.bench-lock'
$jar = Join-Path $repo 'target\quarkus-app\quarkus-run.jar'
$started = Get-Date
$lockAcquired = $false
$status = 'NON-EXECUTEE'

function Log([string]$m) {
  $line = '[' + (Get-Date -Format o) + '] ' + $m
  Write-Output $line
  Add-Content -Path (Join-Path $outDir 'campagne.log') -Value $line -Encoding utf8
}
function Clear-JingEnv {
  Get-ChildItem Env: | Where-Object { $_.Name -like 'JINGEMBED_*' -or $_.Name -like 'QUARKUS_HTTP_*' } | ForEach-Object { Remove-Item ("Env:" + $_.Name) -ErrorAction SilentlyContinue }
}
function Start-Server([string]$runDir) {
  $javaArgs = @(
    '-Xms256m', '-Xmx1g', '-XX:MaxDirectMemorySize=512m', '-XX:MaxMetaspaceSize=256m',
    '-XX:+ExitOnOutOfMemoryError', '-Djava.awt.headless=true', '--enable-native-access=ALL-UNNAMED',
    '-jar', $jar
  )
  return Start-Process -FilePath 'java' -ArgumentList $javaArgs -WorkingDirectory $repo -PassThru `
    -RedirectStandardOutput (Join-Path $runDir 'server.out.log') -RedirectStandardError (Join-Path $runDir 'server.err.log')
}
function Wait-DeadOrReady([System.Diagnostics.Process]$server, [int]$waitS) {
  Start-Sleep -Seconds $waitS
  return [bool](Get-Process -Id $server.Id -ErrorAction SilentlyContinue)
}
function Kill-Server([System.Diagnostics.Process]$server) {
  if ($server -and (Get-Process -Id $server.Id -ErrorAction SilentlyContinue)) {
    Stop-Process -Id $server.Id -Force -ErrorAction SilentlyContinue
    Wait-Process -Id $server.Id -Timeout 15 -ErrorAction SilentlyContinue
  }
}

try {
  if (Test-Path $lock) { throw "verrou .bench-lock deja detenu : $(Get-Content $lock -Raw)" }
  Set-Content -Path $lock -Encoding utf8 -Value ("mesure F10b pid=$PID " + (Get-Date -Format o))
  $lockAcquired = $true
  $busy = Get-NetTCPConnection -LocalPort $Port -ErrorAction SilentlyContinue
  if ($busy) { throw "port $Port deja occupe : $busy" }
  if (-not (Test-Path $jar)) { throw "jar gele introuvable : $jar" }

  $runs = @()

  # --- r6b : hote 0.0.0.0 + allow-remote=true sans token -> refus ---
  Clear-JingEnv
  $env:QUARKUS_HTTP_HOST = '0.0.0.0'
  $env:QUARKUS_HTTP_PORT = "$Port"
  $env:JINGEMBED_MODEL_DIR = "$repo\.models"
  $env:JINGEMBED_ALLOW_REMOTE = 'true'
  $d = Join-Path $outDir 'r6b-host-0000-allowremote-notoken'; New-Item -ItemType Directory -Force -Path $d | Out-Null
  $srv = Start-Server $d
  Log "r6b pid=$($srv.Id)"
  $alive = Wait-DeadOrReady $srv 15
  $logTail = ((Get-Content (Join-Path $d 'server.out.log') -Encoding UTF8 -ErrorAction SilentlyContinue) + (Get-Content (Join-Path $d 'server.err.log') -Encoding UTF8 -ErrorAction SilentlyContinue)) -join "`n"
  $runs += [ordered]@{ run = 'r6b'; key = 'QUARKUS_HTTP_HOST + JINGEMBED_ALLOW_REMOTE'; value = '0.0.0.0 + true (sans token)'; refused = (-not $alive); matched = ($logTail -match 'requires jingembed.api-token'); detail = ($logTail -split "`n" | Select-String -Pattern 'requires|expose|Failed to start' | Select-Object -First 3 | ForEach-Object { $_.Line }) -join ' | ' }
  Kill-Server $srv
  Start-Sleep -Seconds 3

  # --- r6c : hote 0.0.0.0 seul -> refus "without authentication" ---
  Clear-JingEnv
  $env:QUARKUS_HTTP_HOST = '0.0.0.0'
  $env:QUARKUS_HTTP_PORT = "$Port"
  $env:JINGEMBED_MODEL_DIR = "$repo\.models"
  $d = Join-Path $outDir 'r6c-host-0000-alone'; New-Item -ItemType Directory -Force -Path $d | Out-Null
  $srv = Start-Server $d
  Log "r6c pid=$($srv.Id)"
  $alive = Wait-DeadOrReady $srv 15
  $logTail = ((Get-Content (Join-Path $d 'server.out.log') -Encoding UTF8 -ErrorAction SilentlyContinue) + (Get-Content (Join-Path $d 'server.err.log') -Encoding UTF8 -ErrorAction SilentlyContinue)) -join "`n"
  $runs += [ordered]@{ run = 'r6c'; key = 'QUARKUS_HTTP_HOST'; value = '0.0.0.0 (allow-remote absent)'; refused = (-not $alive); matched = ($logTail -match 'WITHOUT authentication'); detail = ($logTail -split "`n" | Select-String -Pattern 'expose|Failed to start' | Select-Object -First 3 | ForEach-Object { $_.Line }) -join ' | ' }
  Kill-Server $srv
  Start-Sleep -Seconds 3

  # --- r12b : base-url injoignable + repo valide + dir modele vide -> echec reseau explicite ---
  Clear-JingEnv
  $emptyModelDir = Join-Path $outDir 'r12b-empty-modeldir'
  New-Item -ItemType Directory -Force -Path $emptyModelDir | Out-Null
  $env:QUARKUS_HTTP_PORT = "$Port"
  $env:JINGEMBED_MODEL_DIR = $emptyModelDir
  $env:JINGEMBED_MODEL_BASE_URL = 'http://127.0.0.1:9'
  $env:JINGEMBED_MODEL_REPO = 'gpahal/bge-m3-onnx-int8'
  $env:JINGEMBED_MODEL_REVISION = '2b34e84df040034d4b9eabb62383a87c18955822'
  $d = Join-Path $outDir 'r12b-base-url-bad'; New-Item -ItemType Directory -Force -Path $d | Out-Null
  $srv = Start-Server $d
  Log "r12b pid=$($srv.Id)"
  $alive = Wait-DeadOrReady $srv 25
  $logTail = ((Get-Content (Join-Path $d 'server.out.log') -Encoding UTF8 -ErrorAction SilentlyContinue) + (Get-Content (Join-Path $d 'server.err.log') -Encoding UTF8 -ErrorAction SilentlyContinue)) -join "`n"
  $runs += [ordered]@{ run = 'r12b'; key = 'JINGEMBED_MODEL_BASE_URL'; value = 'http://127.0.0.1:9 (repo valide, dir vide)'; refused = (-not $alive); matched = ($logTail -match '127.0.0.1:9'); detail = ($logTail -split "`n" | Select-String -Pattern '127.0.0.1:9|Download|download|Failed to start|Connect' | Select-Object -First 4 | ForEach-Object { $_.Line }) -join ' | ' }
  Kill-Server $srv
  Start-Sleep -Seconds 3

  $meta = [ordered]@{
    generatedAt = (Get-Date -Format o)
    startedAt = $started.ToString('o')
    hostname = $env:COMPUTERNAME
    machine = 'Ryzen 5 7520U / 16 Go / JDK 25 / Windows 10 / CPU only'
    port = $Port
    protocol = 'F10b : preuves complementaires (hote non-loopback refuse sans jeton ; base-url injoignable mentionnee) - canal env uniquement'
    artifact = $jar
    artifactSha256 = (Get-FileHash $jar -Algorithm SHA256).Hash.ToLower()
    appJarSha256 = (Get-FileHash (Join-Path $repo 'target\quarkus-app\app\jing-embed-0.2.0-SNAPSHOT.jar') -Algorithm SHA256).Hash.ToLower()
    gitCommit = (git -C $repo rev-parse HEAD)
    runs = $runs
  }
  $meta | ConvertTo-Json -Depth 6 | Set-Content -Path (Join-Path $outDir 'meta.json') -Encoding utf8
  $status = 'CAMPAGNE-F10B-OK'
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
