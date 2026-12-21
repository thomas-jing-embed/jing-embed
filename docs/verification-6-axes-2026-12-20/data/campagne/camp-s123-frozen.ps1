# camp-s123-frozen.ps1 — mission Champion 2026-12-20 (agent mesure) : campagne S1/S2/S3
# sur le binaire v0.2.3 GELE (target/quarkus-app/). Protocole identique au 13/12
# (docs/passe-nuit-excellence-2026-12-13/flash/scripts/campagne.ps1 mode dense) :
# prechauffe 16c x 64 (warmup 0), S1 open-loop 3/s x 120, S2 ferme 16c x 512,
# S3 open-loop 6/s x 180, 3 reps, drift <= 50 ms (retry 3 tentatives, pause 60 s).
# Verrou .bench-lock try/finally, kill de SON pid, hygiene verifiee en fin.
param([int]$Port = 8858, [int]$Reps = 3)
$ErrorActionPreference = 'Stop'
$repo = 'C:\Users\thoma\Projets\DeepSeekHarness\AppliDeFolie'
$base = "$repo\docs\verification-6-axes-2026-12-20"
$scriptDir = "$base\data\campagne"
$stamp = (Get-Date).ToString('yyyy-MM-ddTHHmmss')
$outDir = "$base\data\s123-frozen-$stamp"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
$lock = Join-Path $repo '.bench-lock'
$url = "http://127.0.0.1:$Port/v1/embeddings"
$jar = Join-Path $repo 'target\quarkus-app\quarkus-run.jar'
$server = $null
$lockAcquired = $false
$status = 'NON-EXECUTEE'
$started = Get-Date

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

try {
  if (Test-Path $lock) { throw "verrou .bench-lock deja detenu : $(Get-Content $lock -Raw)" }
  Set-Content -Path $lock -Encoding utf8 -Value ("mesure C S123 frozen pid=$PID " + (Get-Date -Format o))
  $lockAcquired = $true
  $busy = Get-NetTCPConnection -LocalPort $Port -ErrorAction SilentlyContinue
  if ($busy) { throw "port $Port deja occupe : $busy" }
  if (-not (Test-Path $jar)) { throw "artefact introuvable : $jar" }

  $javaArgs = @(
    '-Xms256m', '-Xmx1g', '-XX:MaxDirectMemorySize=512m', '-XX:MaxMetaspaceSize=256m',
    '-XX:+ExitOnOutOfMemoryError', '-Djava.awt.headless=true', '--enable-native-access=ALL-UNNAMED',
    ('-Djingembed.model.dir=' + $repo + '\.models'),
    ('-Dquarkus.http.port=' + $Port),
    '-jar', $jar
  )
  $server = Start-Process -FilePath 'java' -ArgumentList $javaArgs -WorkingDirectory $repo -PassThru `
    -RedirectStandardOutput (Join-Path $outDir 'server.out.log') -RedirectStandardError (Join-Path $outDir 'server.err.log')
  Log "serveur demarre pid=$($server.Id), attente readiness..."

  $ready = $false
  $t0 = Get-Date
  while (((Get-Date) - $t0).TotalSeconds -lt 300) {
    if (-not (Get-Process -Id $server.Id -ErrorAction SilentlyContinue)) {
      throw "serveur mort avant readiness : $((Get-Content (Join-Path $outDir 'server.err.log') -Tail 20 -ErrorAction SilentlyContinue) -join ' | ')"
    }
    $healthOut = Join-Path $outDir 'health.json'
    $code = Invoke-Fetch "http://127.0.0.1:$Port/v1/health" $healthOut
    if ($code -eq 0 -and (Test-Path $healthOut) -and ((Get-Content $healthOut -Raw) -match '"status":"ok"')) { $ready = $true; break }
    Start-Sleep -Seconds 2
  }
  if (-not $ready) { throw "serveur non pret apres 300 s" }
  Log ("ready en " + [math]::Round(((Get-Date) - $t0).TotalSeconds, 1) + " s")

  $warm = Run-Bench (Join-Path $outDir 'prechauffe-16c64.json') (Join-Path $outDir 'prechauffe.err.log') @('--concurrency', '16', '--requests', '64', '--warmup', '0')
  Log ("prechauffe OK : ok=" + $warm.measuredOk + "/" + $warm.measuredAll + " p50=" + $warm.latenciesOkMs.p50 + " ms")
  Start-Sleep -Seconds 5

  $scenarios = @(
    @{ id = 's1'; args = @('--open-loop', '--rate', '3', '--requests', '120', '--warmup', '0') },
    @{ id = 's2'; args = @('--concurrency', '16', '--requests', '512', '--warmup', '0') },
    @{ id = 's3'; args = @('--open-loop', '--rate', '6', '--requests', '180', '--warmup', '0') }
  )
  $runs = @()
  foreach ($s in $scenarios) {
    for ($rep = 1; $rep -le $Reps; $rep++) {
      $attempt = 0
      $done = $false
      while (-not $done -and $attempt -lt 3) {
        $attempt++
        Log "matrice $($s.id) rep $rep/$Reps (tentative $attempt/3)..."
        $name = "$($s.id)-rep$rep"
        $outFile = Join-Path $outDir ($name + '.json')
        $j = Run-Bench $outFile (Join-Path $outDir ($name + '.err.log')) $s.args
        if ($j.maxDriftMs -le 50 -or $s.id -eq 's2') {
          $mem = Get-Process -Id $server.Id -ErrorAction SilentlyContinue
          $runs += [ordered]@{
            scenario = $s.id; rep = $rep; attempt = $attempt; file = $outFile
            ok = $j.measuredOk; all = $j.measuredAll
            p50 = $j.latenciesOkMs.p50; p99 = $j.latenciesOkMs.p99
            goodput = $j.goodputRequestsS; drift = $j.maxDriftMs
            warmup = $j.warmup
            workingSetBytes = if ($mem) { $mem.WorkingSet64 } else { $null }
            privateBytes = if ($mem) { $mem.PrivateMemorySize64 } else { $null }
          }
          Log ("  ok=" + $j.measuredOk + "/" + $j.measuredAll + " p50=" + $j.latenciesOkMs.p50 + " ms p99=" + $j.latenciesOkMs.p99 + " ms drift=" + $j.maxDriftMs + " ms")
          $done = $true
        } else {
          Log "  drift $($j.maxDriftMs) ms > 50 -> run rejete"
          Move-Item -Force $outFile (Join-Path $outDir ($name + '-drift' + $attempt + '.json'))
          Start-Sleep -Seconds 60
        }
      }
      if (-not $done) { throw "drift > 50 ms sur 3 tentatives ($($s.id) rep $rep)" }
    }
  }

  $meta = [ordered]@{
    generatedAt = (Get-Date -Format o)
    startedAt = $started.ToString('o')
    hostname = $env:COMPUTERNAME
    machine = 'Ryzen 5 7520U / 16 Go / JDK 25 / Windows 10 / CPU only'
    processorCount = [Environment]::ProcessorCount
    port = $Port
    scenario = 'S1 open-loop 3/s x120 ; S2 ferme 16c x512 ; S3 open-loop 6/s x180 ; prechauffe 16c x64 ; 3 reps ; warmup 0 (protocole identique 13/12)'
    warmupNote = 'ecart vs consigne mission (warmup 50) : le protocole historique Jing exact (13/12 flash campagne.ps1 mode dense + 14/12 t21-s1.ps1) utilise warmup 0 + prechauffe 16c x64 ; warmup 50 appartient aux campagnes TEI'
    artifact = $jar
    artifactSha256 = (Get-FileHash $jar -Algorithm SHA256).Hash.ToLower()
    appJarSha256 = (Get-FileHash (Join-Path $repo 'target\quarkus-app\app\jing-embed-0.2.0-SNAPSHOT.jar') -Algorithm SHA256).Hash.ToLower()
    javaArgs = ($javaArgs -join ' ')
    java = (cmd /c "java -version 2>&1" | Select-Object -First 1)
    gitCommit = (git -C $repo rev-parse HEAD)
    prechauffe = [ordered]@{ ok = $warm.measuredOk; all = $warm.measuredAll; p50 = $warm.latenciesOkMs.p50 }
    runs = $runs
    command = 'java -Xms256m -Xmx1g -XX:MaxDirectMemorySize=512m -XX:MaxMetaspaceSize=256m -XX:+ExitOnOutOfMemoryError -Djava.awt.headless=true --enable-native-access=ALL-UNNAMED -Djingembed.model.dir=<repo>\.models -Dquarkus.http.port=8858 -jar target\quarkus-app\quarkus-run.jar ; prechauffe 16c x64 ; bench.js S1/S2/S3 x3'
  }
  $meta | ConvertTo-Json -Depth 8 | Set-Content -Path (Join-Path $outDir 'meta.json') -Encoding utf8
  $status = 'CAMPAGNE-OK'
}
catch {
  $status = 'CAMPAGNE-FAILED: ' + $_.Exception.Message
  Log ("EXCEPTION: " + $_.Exception.Message)
}
finally {
  if ($server) {
    $p = Get-Process -Id $server.Id -ErrorAction SilentlyContinue
    if ($p -and $p.ProcessName -eq 'java') {
      Stop-Process -Id $server.Id -Force -ErrorAction SilentlyContinue
      Wait-Process -Id $server.Id -Timeout 15 -ErrorAction SilentlyContinue
      Log "serveur pid=$($server.Id) arrete (kill de SON pid uniquement)"
    }
  }
  if ($lockAcquired -and (Test-Path $lock)) { Remove-Item $lock -Force; Log 'verrou libere' }
  Start-Sleep -Seconds 2
  $portFree = -not (Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue)
  $javaCount = (Get-Process java -ErrorAction SilentlyContinue | Measure-Object).Count
  $lockGone = -not (Test-Path $lock)
  Log "hygiene: port $Port libre=$portFree java=$javaCount verrou absent=$lockGone"
  Add-Content -Path (Join-Path $outDir 'campagne.log') -Encoding utf8 -Value ('STATUT FINAL: ' + $status)
  Write-Output ('STATUT FINAL: ' + $status)
}
