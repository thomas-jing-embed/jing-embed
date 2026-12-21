# camp-ab-s1.ps1 — mission Champion 2026-12-20 (agent mesure) : A/B MEME JOUR, S1 dense,
# binaire GELÉ v0.2.3 (target/quarkus-app/) vs jar main (jar 8383716 construit dans
# .work-rerank). Deux legs dos a dos dans UN SEUL appel pwsh (meme heure, memes conditions,
# un seul serveur a la fois). Protocole S1 identique au 13/12 : prechauffe 16c x 64 (warmup 0),
# puis bench.js --open-loop --rate 3 --requests 120 --warmup 0, 3 reps, drift <= 50 ms
# (retry 3 tentatives, pause 60 s). Verrou .bench-lock try/finally, kill de SON pid,
# hygiene (port libre + 0 java) verifiee entre les legs et en fin.
param([int]$Port = 8858, [int]$Reps = 3)
$ErrorActionPreference = 'Stop'
$repo = 'C:\Users\thoma\Projets\DeepSeekHarness\AppliDeFolie'
$base = "$repo\docs\verification-6-axes-2026-12-20"
$scriptDir = "$base\data\campagne"
$stamp = (Get-Date).ToString('yyyy-MM-ddTHHmmss')
$outDir = "$base\data\ab-s1-$stamp"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
$lock = Join-Path $repo '.bench-lock'
$url = "http://127.0.0.1:$Port/v1/embeddings"
$frozenJar = Join-Path $repo 'target\quarkus-app\quarkus-run.jar'
$mainJar = Join-Path $repo '.work-rerank\target\quarkus-app\quarkus-run.jar'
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

function Run-Bench([string]$outFile, [string]$errFile, [string[]]$benchArgs) {
  $argList = @((Join-Path $repo 'scripts\bench.js'), '--url', $url) + $benchArgs + @('--json')
  $p = Start-Process -FilePath 'node' -ArgumentList $argList -WorkingDirectory $repo -PassThru `
    -RedirectStandardOutput $outFile -RedirectStandardError $errFile
  $p.WaitForExit()
  if (-not (Test-Path $outFile)) { throw "bench : sortie absente ($outFile)" }
  $raw = Get-Content $outFile -Raw -Encoding UTF8
  if (-not $raw) { throw "bench : sortie vide ($outFile) - stderr: $((Get-Content $errFile -Raw -ErrorAction SilentlyContinue))" }
  return ($raw | ConvertFrom-Json)
}

function Invoke-LegS1([string]$label, [string]$jar) {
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
      '-jar', $jar
    )
    $server = Start-Process -FilePath 'java' -ArgumentList $javaArgs -WorkingDirectory $repo -PassThru `
      -RedirectStandardOutput (Join-Path $legDir 'server.out.log') -RedirectStandardError (Join-Path $legDir 'server.err.log')
    Log "leg $label serveur pid=$($server.Id), attente readiness..."

    $ready = $false
    $t0 = Get-Date
    while (((Get-Date) - $t0).TotalSeconds -lt 300) {
      if (-not (Get-Process -Id $server.Id -ErrorAction SilentlyContinue)) {
        throw "leg $label : serveur mort avant readiness : $((Get-Content (Join-Path $legDir 'server.err.log') -Tail 20 -ErrorAction SilentlyContinue) -join ' | ')"
      }
      $ho = Join-Path $legDir 'health.json'
      $code = Invoke-Fetch "http://127.0.0.1:$Port/v1/health" $ho
      if ($code -eq 0 -and (Test-Path $ho) -and ((Get-Content $ho -Raw) -match '"status":"ok"')) { $ready = $true; break }
      Start-Sleep -Seconds 2
    }
    if (-not $ready) { throw "leg $label : serveur non pret apres 300 s" }
    $readyS = [math]::Round(((Get-Date) - $t0).TotalSeconds, 1)
    Log "leg $label ready en $readyS s"

    $warm = Run-Bench (Join-Path $legDir 'prechauffe-16c64.json') (Join-Path $legDir 'prechauffe.err.log') @('--concurrency', '16', '--requests', '64', '--warmup', '0')
    Log "leg $label prechauffe ok=$($warm.measuredOk)/$($warm.measuredAll) p50=$($warm.latenciesOkMs.p50) ms"
    Start-Sleep -Seconds 5

    $runs = @()
    for ($rep = 1; $rep -le $Reps; $rep++) {
      $attempt = 0
      $done = $false
      while (-not $done -and $attempt -lt 3) {
        $attempt++
        $name = "s1-rep$rep"
        $outFile = Join-Path $legDir ($name + '.json')
        $j = Run-Bench $outFile (Join-Path $legDir ($name + '.err.log')) @('--open-loop', '--rate', '3', '--requests', '120', '--warmup', '0')
        if ($j.maxDriftMs -le 50) {
          $mem = Get-Process -Id $server.Id -ErrorAction SilentlyContinue
          $runs += [ordered]@{
            rep = $rep; attempt = $attempt
            ok = $j.measuredOk; all = $j.measuredAll
            p50 = $j.latenciesOkMs.p50; p99 = $j.latenciesOkMs.p99
            goodput = $j.goodputRequestsS; drift = $j.maxDriftMs
            workingSetBytes = if ($mem) { $mem.WorkingSet64 } else { $null }
            privateBytes = if ($mem) { $mem.PrivateMemorySize64 } else { $null }
          }
          Log "leg $label S1 rep $rep ok=$($j.measuredOk)/$($j.measuredAll) p50=$($j.latenciesOkMs.p50) ms p99=$($j.latenciesOkMs.p99) ms drift=$($j.maxDriftMs) ms"
          $done = $true
        } else {
          Log "leg $label S1 rep $rep drift $($j.maxDriftMs) ms > 50 -> rejete"
          Move-Item -Force $outFile (Join-Path $legDir ($name + '-drift' + $attempt + '.json'))
          Start-Sleep -Seconds 60
        }
      }
      if (-not $done) { throw "leg $label : drift > 50 ms sur 3 tentatives (rep $rep)" }
    }

    $script:legResult = [ordered]@{
      label = $label
      jar = $jar
      jarSha256 = (Get-FileHash $jar -Algorithm SHA256).Hash.ToLower()
      readyS = $readyS
      warm = [ordered]@{ ok = $warm.measuredOk; all = $warm.measuredAll; p50 = $warm.latenciesOkMs.p50 }
      runs = $runs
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
  Set-Content -Path $lock -Encoding utf8 -Value ("mesure D A/B S1 pid=$PID " + (Get-Date -Format o))
  $lockAcquired = $true
  $busy = Get-NetTCPConnection -LocalPort $Port -ErrorAction SilentlyContinue
  if ($busy) { throw "port $Port deja occupe : $busy" }
  if (-not (Test-Path $frozenJar)) { throw "jar gele introuvable : $frozenJar" }
  if (-not (Test-Path $mainJar)) { throw "jar main introuvable : $mainJar (build .work-rerank requis)" }

  $shaFrozenBefore = (Get-FileHash $frozenJar -Algorithm SHA256).Hash.ToLower()
  $shaAppBefore = (Get-FileHash (Join-Path $repo 'target\quarkus-app\app\jing-embed-0.2.0-SNAPSHOT.jar') -Algorithm SHA256).Hash.ToLower()
  $shaMainBefore = (Get-FileHash $mainJar -Algorithm SHA256).Hash.ToLower()
  Log ("SHA avant : frozen=$shaFrozenBefore app=$shaAppBefore main=$shaMainBefore")

  $legs = @()
  $script:legResult = $null
  Invoke-LegS1 'frozen' $frozenJar
  $legs += $script:legResult
  Start-Sleep -Seconds 5
  Invoke-LegS1 'main' $mainJar
  $legs += $script:legResult

  $shaFrozenAfter = (Get-FileHash $frozenJar -Algorithm SHA256).Hash.ToLower()
  $shaAppAfter = (Get-FileHash (Join-Path $repo 'target\quarkus-app\app\jing-embed-0.2.0-SNAPSHOT.jar') -Algorithm SHA256).Hash.ToLower()
  $shaMainAfter = (Get-FileHash $mainJar -Algorithm SHA256).Hash.ToLower()
  Log ("SHA apres : frozen=$shaFrozenAfter app=$shaAppAfter main=$shaMainAfter")

  $meta = [ordered]@{
    generatedAt = (Get-Date -Format o)
    startedAt = $started.ToString('o')
    hostname = $env:COMPUTERNAME
    machine = 'Ryzen 5 7520U / 16 Go / JDK 25 / Windows 10 / CPU only'
    processorCount = [Environment]::ProcessorCount
    port = $Port
    protocol = 'A/B meme jour S1 dense : prechauffe 16c x64 (warmup 0) puis bench.js --open-loop --rate 3 --requests 120 --warmup 0, 3 reps, drift <= 50 ms'
    frozenJarSha256Before = $shaFrozenBefore
    frozenAppJarSha256Before = $shaAppBefore
    frozenJarIntact = ($shaFrozenBefore -eq 'f82be2a4e2663979366d14f7dbb881298ec86276e3232e9de7cdc5f898ecc9f8' -and $shaFrozenAfter -eq 'f82be2a4e2663979366d14f7dbb881298ec86276e3232e9de7cdc5f898ecc9f8' -and $shaAppBefore -eq '05f4fd3e75d239a31132edea23c1f3dccc279291c5757513e96e86f9306171e8' -and $shaAppAfter -eq '05f4fd3e75d239a31132edea23c1f3dccc279291c5757513e96e86f9306171e8')
    mainJarSha256Before = $shaMainBefore
    mainJarSha256After = $shaMainAfter
    mainJarExpected = '1e7b1ee07b5add3dd02dcdad511f836ae5130ca016fd64e9bc8ca0e8e13c6ff0'
    mainJarMatch = ($shaMainBefore -eq '1e7b1ee07b5add3dd02dcdad511f836ae5130ca016fd64e9bc8ca0e8e13c6ff0')
    gitCommit = (git -C $repo rev-parse HEAD)
    workRerankCommit = (git -C "$repo\.work-rerank" rev-parse HEAD)
    legs = $legs
    command = '2 x (java <flags production> -jar <jar> ; prechauffe 16c x64 ; bench.js S1 x3) - frozen puis main, dos a dos'
  }
  $meta | ConvertTo-Json -Depth 8 | Set-Content -Path (Join-Path $outDir 'meta.json') -Encoding utf8
  $status = 'CAMPAGNE-AB-OK'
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
