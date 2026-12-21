# camp-perf-extras.ps1 — mission Champion 2026-12-20 (agent mesure) : campagnes PERF demandees
# (append agent perf 23:15) sur le binaire GELÉ v0.2.3 : tail-latency 64c x 512 (warmup 50, x3),
# 16c x 512 (warmup 50, x3), solo pur (concurrency 1, 30 requetes, warmup 50, x3).
# Meme protocole historique (prechauffe 16c x64 warmup 0 avant chaque scenario). UN serveur,
# UN appel pwsh. Verrou .bench-lock try/finally, kill de SON pid, hygiene en fin.
param([int]$Port = 8858)
$ErrorActionPreference = 'Stop'
$repo = 'C:\Users\thoma\Projets\DeepSeekHarness\AppliDeFolie'
$base = "$repo\docs\verification-6-axes-2026-12-20"
$scriptDir = "$base\data\campagne"
$stamp = (Get-Date).ToString('yyyy-MM-ddTHHmmss')
$outDir = "$base\data\perf-extras-$stamp"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
$lock = Join-Path $repo '.bench-lock'
$url = "http://127.0.0.1:$Port/v1/embeddings"
$jar = Join-Path $repo 'target\quarkus-app\quarkus-run.jar'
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

$server = $null
try {
  if (Test-Path $lock) { throw "verrou .bench-lock deja detenu : $(Get-Content $lock -Raw)" }
  Set-Content -Path $lock -Encoding utf8 -Value ("mesure PERF extras pid=$PID " + (Get-Date -Format o))
  $lockAcquired = $true
  $busy = Get-NetTCPConnection -LocalPort $Port -ErrorAction SilentlyContinue
  if ($busy) { throw "port $Port deja occupe : $busy" }
  if (-not (Test-Path $jar)) { throw "jar gele introuvable : $jar" }

  $javaArgs = @(
    '-Xms256m', '-Xmx1g', '-XX:MaxDirectMemorySize=512m', '-XX:MaxMetaspaceSize=256m',
    '-XX:+ExitOnOutOfMemoryError', '-Djava.awt.headless=true', '--enable-native-access=ALL-UNNAMED',
    ('-Djingembed.model.dir=' + $repo + '\.models'),
    ('-Dquarkus.http.port=' + $Port),
    '-jar', $jar
  )
  $server = Start-Process -FilePath 'java' -ArgumentList $javaArgs -WorkingDirectory $repo -PassThru `
    -RedirectStandardOutput (Join-Path $outDir 'server.out.log') -RedirectStandardError (Join-Path $outDir 'server.err.log')
  Log "serveur pid=$($server.Id), attente readiness..."

  $ready = $false
  $t0 = Get-Date
  while (((Get-Date) - $t0).TotalSeconds -lt 300) {
    if (-not (Get-Process -Id $server.Id -ErrorAction SilentlyContinue)) {
      throw "serveur mort avant readiness : $((Get-Content (Join-Path $outDir 'server.err.log') -Tail 20 -ErrorAction SilentlyContinue) -join ' | ')"
    }
    $ho = Join-Path $outDir 'health.json'
    $code = Invoke-Fetch "http://127.0.0.1:$Port/v1/health" $ho
    if ($code -eq 0 -and (Test-Path $ho) -and ((Get-Content $ho -Raw) -match '"status":"ok"')) { $ready = $true; break }
    Start-Sleep -Seconds 2
  }
  if (-not $ready) { throw "serveur non pret apres 300 s" }
  $readyS = [math]::Round(((Get-Date) - $t0).TotalSeconds, 1)
  Log "ready en $readyS s"

  $warm = Run-Bench (Join-Path $outDir 'prechauffe-16c64.json') (Join-Path $outDir 'prechauffe.err.log') @('--concurrency', '16', '--requests', '64', '--warmup', '0')
  Log ("prechauffe OK : ok=" + $warm.measuredOk + "/" + $warm.measuredAll + " p50=" + $warm.latenciesOkMs.p50 + " ms")
  Start-Sleep -Seconds 5

  $scenarios = @(
    @{ id = 'p64c512'; args = @('--concurrency', '64', '--requests', '512', '--warmup', '50') },
    @{ id = 'p16c512'; args = @('--concurrency', '16', '--requests', '512', '--warmup', '50') },
    @{ id = 'solo'; args = @('--concurrency', '1', '--requests', '30', '--warmup', '50') }
  )
  $runs = @()
  foreach ($s in $scenarios) {
    for ($rep = 1; $rep -le 3; $rep++) {
      Log "scenario $($s.id) rep $rep/3..."
      $name = "$($s.id)-rep$rep"
      $outFile = Join-Path $outDir ($name + '.json')
      $j = Run-Bench $outFile (Join-Path $outDir ($name + '.err.log')) $s.args
      $mem = Get-Process -Id $server.Id -ErrorAction SilentlyContinue
      $runs += [ordered]@{
        scenario = $s.id; rep = $rep; file = $outFile
        ok = $j.measuredOk; all = $j.measuredAll
        p50 = $j.latenciesOkMs.p50; p95 = $j.latenciesOkMs.p95; p99 = $j.latenciesOkMs.p99; max = $j.latenciesOkMs.max
        rejectedOrTimeout = ($j.measuredAll - $j.measuredOk)
        goodput = $j.goodputRequestsS; drift = $j.maxDriftMs; warmup = $j.warmup
        workingSetBytes = if ($mem) { $mem.WorkingSet64 } else { $null }
        privateBytes = if ($mem) { $mem.PrivateMemorySize64 } else { $null }
      }
      Log ("  ok=" + $j.measuredOk + "/" + $j.measuredAll + " p50=" + [math]::Round($j.latenciesOkMs.p50, 2) + " ms p95=" + [math]::Round($j.latenciesOkMs.p95, 2) + " ms p99=" + [math]::Round($j.latenciesOkMs.p99, 2) + " ms max=" + [math]::Round($j.latenciesOkMs.max, 2) + " ms")
    }
  }

  $meta = [ordered]@{
    generatedAt = (Get-Date -Format o)
    startedAt = $started.ToString('o')
    hostname = $env:COMPUTERNAME
    machine = 'Ryzen 5 7520U / 16 Go / JDK 25 / Windows 10 / CPU only'
    processorCount = [Environment]::ProcessorCount
    port = $Port
    protocol = 'tail-latency 64c x512 (warmup 50) x3 ; 16c x512 (warmup 50) x3 ; solo concurrency 1 x30 (warmup 50) x3 ; prechauffe 16c x64 (warmup 0) ; bench.js v2'
    artifact = $jar
    artifactSha256 = (Get-FileHash $jar -Algorithm SHA256).Hash.ToLower()
    appJarSha256 = (Get-FileHash (Join-Path $repo 'target\quarkus-app\app\jing-embed-0.2.0-SNAPSHOT.jar') -Algorithm SHA256).Hash.ToLower()
    javaArgs = ($javaArgs -join ' ')
    gitCommit = (git -C $repo rev-parse HEAD)
    readyS = $readyS
    prechauffe = [ordered]@{ ok = $warm.measuredOk; all = $warm.measuredAll; p50 = $warm.latenciesOkMs.p50 }
    runs = $runs
    reference = [ordered]@{
      p99_20261206_64c = 'p50 6,86 s / p95 8,59 s / p99 8,61 s / max 8,68 s, 0 rejet'
      p99_20261206_16c = '1,74 / 2,29 / 2,49 s'
      solo_20261130 = '~134 ms (temoins : 134 ms le 2026-12-07, min 135,5 ms le 2026-12-08)'
    }
    command = 'java <flags production> -jar target\quarkus-app\quarkus-run.jar ; bench.js --concurrency 64 --requests 512 --warmup 50 x3 ; --concurrency 16 --requests 512 --warmup 50 x3 ; --concurrency 1 --requests 30 --warmup 50 x3'
  }
  $meta | ConvertTo-Json -Depth 8 | Set-Content -Path (Join-Path $outDir 'meta.json') -Encoding utf8
  $status = 'CAMPAGNE-PERF-OK'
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
  Log "hygiene finale: port $Port libre=$portFree java=$javaCount verrou absent=$lockGone"
  Add-Content -Path (Join-Path $outDir 'campagne.log') -Encoding utf8 -Value ('STATUT FINAL: ' + $status)
  Write-Output ('STATUT FINAL: ' + $status)
}
