# camp-probes.ps1 — mission Champion 2026-12-20 (agent mesure) : sondes API (F SEED + F3 + F4 +
# SECU headers/CORS/body/traversal/405/415/metrics/logs) sur les DEUX binaires : GELE v0.2.3 puis
# jar main (.work-rerank). Serveur demarre en allow-remote=true + jingembed.api-token (probe token
# /q/metrics = SEED F). Deux legs dans UN appel pwsh. Verrou .bench-lock try/finally, un serveur
# a la fois, kill de SON pid, hygiene entre legs et en fin, grep des logs console (0 fuite).
param([int]$Port = 8858)
$ErrorActionPreference = 'Stop'
$repo = 'C:\Users\thoma\Projets\DeepSeekHarness\AppliDeFolie'
$base = "$repo\docs\verification-6-axes-2026-12-20"
$scriptDir = "$base\data\campagne"
$stamp = (Get-Date).ToString('yyyy-MM-ddTHHmmss')
$outDir = "$base\data\probes-api-$stamp"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
$lock = Join-Path $repo '.bench-lock'
$frozenJar = Join-Path $repo 'target\quarkus-app\quarkus-run.jar'
$mainJar = Join-Path $repo '.work-rerank\target\quarkus-app\quarkus-run.jar'
$started = Get-Date
$lockAcquired = $false
$status = 'NON-EXECUTEE'
$probeToken = 'SECU-PROBE-TOKEN-20261220'
$uniqueText = 'SECU-SONDE-UNIQUE-42'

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

function Invoke-Leg([string]$label, [string]$jar) {
  $legDir = Join-Path $outDir $label
  New-Item -ItemType Directory -Force -Path $legDir | Out-Null
  Log "=== leg $label : $jar ==="
  $server = $null
  try {
    $javaArgs = @(
      '-Xms256m', '-Xmx1g', '-XX:MaxDirectMemorySize=512m', '-XX:MaxMetaspaceSize=256m',
      '-XX:+ExitOnOutOfMemoryError', '-Djava.awt.headless=true', '--enable-native-access=ALL-UNNAMED',
      ('-Djingembed.model.dir=' + $repo + '\.models'),
      ('-Dquarkus.http.port=' + $Port),
      '-Djingembed.allow-remote=true',
      ('-Djingembed.api-token=' + $probeToken),
      '-jar', $jar
    )
    $serverOut = Join-Path $legDir 'server.out.log'
    $serverErr = Join-Path $legDir 'server.err.log'
    $server = Start-Process -FilePath 'java' -ArgumentList $javaArgs -WorkingDirectory $repo -PassThru `
      -RedirectStandardOutput $serverOut -RedirectStandardError $serverErr
    Log "leg $label serveur pid=$($server.Id), attente readiness..."

    $ready = $false
    $t0 = Get-Date
    while (((Get-Date) - $t0).TotalSeconds -lt 300) {
      if (-not (Get-Process -Id $server.Id -ErrorAction SilentlyContinue)) {
        throw "leg $label : serveur mort avant readiness : $((Get-Content $serverErr -Tail 20 -ErrorAction SilentlyContinue) -join ' | ')"
      }
      $ho = Join-Path $legDir 'health.json'
      $code = Invoke-Fetch "http://127.0.0.1:$Port/v1/health" $ho
      if ($code -eq 0 -and (Test-Path $ho) -and ((Get-Content $ho -Raw) -match '"status":"ok"')) { $ready = $true; break }
      Start-Sleep -Seconds 2
    }
    if (-not $ready) { throw "leg $label : serveur non pret apres 300 s" }
    $readyS = [math]::Round(((Get-Date) - $t0).TotalSeconds, 1)
    Log "leg $label ready en $readyS s"

    $probeJson = Join-Path $legDir 'probes-api.json'
    $probeStdout = Join-Path $legDir 'probes-api.stdout.log'
    $probeStderr = Join-Path $legDir 'probes-api.stderr.log'
    $null = & node (Join-Path $scriptDir 'probes-api.mjs') '--port', $Port, '--token', $probeToken, '--label', $label, '--json', $probeJson 1> $probeStdout 2> $probeStderr
    $code = $LASTEXITCODE
    Log ("[probes-api] exit=" + $code)
    if ($code -ne 0) { throw ("probes-api KO : " + (((Get-Content $probeStderr -Encoding UTF8 -Tail 20 -ErrorAction SilentlyContinue) -join ' | '))) }
    $probe = Get-Content $probeJson -Raw -Encoding UTF8 | ConvertFrom-Json

    # SECU logs : 0 occurrence du texte unique NI du token dans les logs console.
    Start-Sleep -Seconds 2
    $outRaw = if (Test-Path $serverOut) { Get-Content $serverOut -Raw -Encoding UTF8 } else { '' }
    $errRaw = if (Test-Path $serverErr) { Get-Content $serverErr -Raw -Encoding UTF8 } else { '' }
    $allRaw = $outRaw + "`n" + $errRaw
    $textLeak = $allRaw.Contains($uniqueText)
    $tokenLeak = $allRaw.Contains($probeToken)

    $script:legResult = [ordered]@{
      label = $label
      jar = $jar
      jarSha256 = (Get-FileHash $jar -Algorithm SHA256).Hash.ToLower()
      readyS = $readyS
      probe = $probe
      logLeak = [ordered]@{ uniqueTextLeaked = $textLeak; tokenLeaked = $tokenLeak; uniqueText = $uniqueText }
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
  Set-Content -Path $lock -Encoding utf8 -Value ("mesure probes-api pid=$PID " + (Get-Date -Format o))
  $lockAcquired = $true
  $busy = Get-NetTCPConnection -LocalPort $Port -ErrorAction SilentlyContinue
  if ($busy) { throw "port $Port deja occupe : $busy" }
  if (-not (Test-Path $frozenJar)) { throw "jar gele introuvable : $frozenJar" }
  if (-not (Test-Path $mainJar)) { throw "jar main introuvable : $mainJar" }

  $shaFrozenBefore = (Get-FileHash $frozenJar -Algorithm SHA256).Hash.ToLower()
  $shaAppBefore = (Get-FileHash (Join-Path $repo 'target\quarkus-app\app\jing-embed-0.2.0-SNAPSHOT.jar') -Algorithm SHA256).Hash.ToLower()
  $shaMainBefore = (Get-FileHash $mainJar -Algorithm SHA256).Hash.ToLower()

  $legs = @()
  $script:legResult = $null
  Invoke-Leg 'frozen' $frozenJar
  $legs += $script:legResult
  Start-Sleep -Seconds 5
  Invoke-Leg 'main' $mainJar
  $legs += $script:legResult

  $shaFrozenAfter = (Get-FileHash $frozenJar -Algorithm SHA256).Hash.ToLower()
  $shaAppAfter = (Get-FileHash (Join-Path $repo 'target\quarkus-app\app\jing-embed-0.2.0-SNAPSHOT.jar') -Algorithm SHA256).Hash.ToLower()
  $shaMainAfter = (Get-FileHash $mainJar -Algorithm SHA256).Hash.ToLower()

  $meta = [ordered]@{
    generatedAt = (Get-Date -Format o)
    startedAt = $started.ToString('o')
    hostname = $env:COMPUTERNAME
    machine = 'Ryzen 5 7520U / 16 Go / JDK 25 / Windows 10 / CPU only'
    port = $Port
    protocol = 'probes-api.mjs (models/health/gzip/CORS x3/4Mo/traversal/405/415/metrics token+dups/texte unique) - allow-remote=true + api-token - frozen puis main'
    frozenJarSha256Before = $shaFrozenBefore
    frozenAppJarSha256Before = $shaAppBefore
    frozenJarIntact = ($shaFrozenBefore -eq 'f82be2a4e2663979366d14f7dbb881298ec86276e3232e9de7cdc5f898ecc9f8' -and $shaFrozenAfter -eq 'f82be2a4e2663979366d14f7dbb881298ec86276e3232e9de7cdc5f898ecc9f8' -and $shaAppBefore -eq '05f4fd3e75d239a31132edea23c1f3dccc279291c5757513e96e86f9306171e8' -and $shaAppAfter -eq '05f4fd3e75d239a31132edea23c1f3dccc279291c5757513e96e86f9306171e8')
    mainJarSha256Before = $shaMainBefore
    mainJarSha256After = $shaMainAfter
    gitCommit = (git -C $repo rev-parse HEAD)
    workRerankCommit = (git -C "$repo\.work-rerank" rev-parse HEAD)
    legs = $legs
  }
  $meta | ConvertTo-Json -Depth 10 | Set-Content -Path (Join-Path $outDir 'meta.json') -Encoding utf8
  $status = 'CAMPAGNE-PROBES-OK'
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
