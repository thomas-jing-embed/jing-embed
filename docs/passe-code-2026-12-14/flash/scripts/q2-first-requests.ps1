# q2-first-requests.ps1 — Q2/C-B1 : mesure du warmup réduit (variante locale, non committée).
# Campagne auto-contenue : verrou .bench-lock (try/finally), serveur int8 port 8858
# (flags production), cold start mesuré, PREMIERS appels réels (q2-first-requests.mjs),
# préchauffe 16c×64 + S1 open-loop 3 req/s × 120 × 3 (protocole identique au 13/12 / T21),
# kill de SON PID, libération du verrou. Écrit dans flash/data/Q2-reduced-warmup/ UNIQUEMENT.
param([int]$Port = 8858, [int]$Reps = 3)
$ErrorActionPreference = 'Stop'

$repo = 'C:\Users\thoma\Projets\DeepSeekHarness\AppliDeFolie'
$flash = Join-Path $repo 'docs\passe-code-2026-12-14\flash'
$scriptDir = Join-Path $flash 'scripts'
$outDir = Join-Path $flash 'data\Q2-reduced-warmup'
$lock = Join-Path $repo '.bench-lock'
$url = "http://127.0.0.1:$Port/v1/embeddings"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

$server = $null
$lockAcquired = $false
$status = 'NON-EXECUTEE'

function Invoke-Fetch([string]$url, [string]$out) {
    $prev = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $null = & node (Join-Path $scriptDir 't17-fetch.mjs') $url $out 2>&1
        return $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $prev
    }
}

function Run-Bench([string]$outFile, [string]$errFile, [string[]]$benchArgs) {
    $argList = @('scripts/bench.js', '--url', $url) + $benchArgs + @('--json')
    $p = Start-Process -FilePath 'node' -ArgumentList $argList -WorkingDirectory $repo -PassThru `
        -RedirectStandardOutput $outFile -RedirectStandardError $errFile
    $p.WaitForExit()
    if (-not (Test-Path $outFile)) { throw "bench : sortie absente ($outFile)" }
    $raw = Get-Content $outFile -Raw -Encoding UTF8
    if (-not $raw) { throw "bench : sortie vide ($outFile)" }
    return ($raw | ConvertFrom-Json)
}

try {
    if (Test-Path $lock) { throw "verrou .bench-lock deja detenu : $(Get-Content $lock -Raw)" }
    Set-Content -Path $lock -Encoding utf8 -Value ("passe-code Q2 warmup reduit pid=$PID " + (Get-Date -Format o))
    $lockAcquired = $true
    $busy = Get-NetTCPConnection -LocalPort $Port -ErrorAction SilentlyContinue
    if ($busy) { throw "port $Port deja occupe : $busy" }

    $jar = Join-Path $repo 'target\quarkus-app\quarkus-run.jar'
    if (-not (Test-Path $jar)) { throw "artefact introuvable : $jar" }
    $javaArgs = @(
        '-Xms256m', '-Xmx1g', '-XX:MaxDirectMemorySize=512m', '-XX:MaxMetaspaceSize=256m',
        '-XX:+ExitOnOutOfMemoryError', '-Djava.awt.headless=true', '--enable-native-access=ALL-UNNAMED',
        ('-Djingembed.model.dir=' + $repo + '\.models'),
        ('-Dquarkus.http.port=' + $Port),
        '-jar', $jar
    )
    $t0 = Get-Date
    $server = Start-Process -FilePath 'java' -ArgumentList $javaArgs -WorkingDirectory $repo -PassThru `
        -RedirectStandardOutput (Join-Path $outDir 'server.out.log') -RedirectStandardError (Join-Path $outDir 'server.err.log')
    Write-Output ("serveur int8 pid=$($server.Id) demarre (Q2 warmup reduit), attente readiness...")

    $ready = $false
    while (((Get-Date) - $t0).TotalSeconds -lt 120) {
        if (-not (Get-Process -Id $server.Id -ErrorAction SilentlyContinue)) {
            throw "serveur mort avant readiness : $(Get-Content (Join-Path $outDir 'server.err.log') -Tail 20 -ErrorAction SilentlyContinue | Out-String)"
        }
        $code = Invoke-Fetch "http://127.0.0.1:$Port/v1/health" (Join-Path $outDir 'health.json')
        if ($code -eq 0 -and (Test-Path (Join-Path $outDir 'health.json')) -and ((Get-Content (Join-Path $outDir 'health.json') -Raw) -match '"status":"ok"')) {
            $ready = $true; break
        }
        Start-Sleep -Milliseconds 250
    }
    if (-not $ready) { throw "serveur non pret apres 120 s" }
    $readySeconds = [math]::Round(((Get-Date) - $t0).TotalSeconds, 2)
    Write-Output ("ready en " + $readySeconds + " s")

    # PREMIERS appels réels, immédiatement après ready (aucune chauffe).
    $firstJson = Join-Path $outDir 'first-requests.json'
    $np = Start-Process -FilePath 'node' -ArgumentList @((Join-Path $scriptDir 'q2-first-requests.mjs'), "http://127.0.0.1:$Port", $firstJson) `
        -WorkingDirectory $repo -PassThru `
        -RedirectStandardOutput (Join-Path $outDir 'first-requests.stdout.log') -RedirectStandardError (Join-Path $outDir 'first-requests.err.log')
    $np.WaitForExit()
    Get-Content (Join-Path $outDir 'first-requests.stdout.log') | ForEach-Object { Write-Output ("  " + $_) }
    $first = $null
    if (Test-Path $firstJson) { try { $first = Get-Content $firstJson -Raw -Encoding UTF8 | ConvertFrom-Json } catch { } }
    if (-not $first) { throw "first-requests : JSON absent ou illisible" }

    # Ensuite : pré-chauffe 16c×64 + S1 ×3 (protocole identique T21 / 13/12).
    $warm = Run-Bench (Join-Path $outDir 'prechauffe-16c64.json') (Join-Path $outDir 'prechauffe.err.log') @('--concurrency', '16', '--requests', '64', '--warmup', '0')
    Write-Output ("prechauffe OK : ok=" + $warm.measuredOk + "/" + $warm.measuredAll + " p50=" + $warm.latenciesOkMs.p50 + " ms")
    Start-Sleep -Seconds 5

    $runs = @()
    for ($rep = 1; $rep -le $Reps; $rep++) {
        $attempt = 0
        $done = $false
        while (-not $done -and $attempt -lt 3) {
            $attempt++
            Write-Output ("S1 rep $rep/$Reps (tentative $attempt/3)...")
            $outFile = Join-Path $outDir ("s1-rep" + $rep + ".json")
            $j = Run-Bench $outFile (Join-Path $outDir ("s1-rep" + $rep + ".err.log")) @('--open-loop', '--rate', '3', '--requests', '120', '--warmup', '0')
            if ($j.maxDriftMs -le 50) {
                $runs += [ordered]@{ rep = $rep; attempt = $attempt; ok = $j.measuredOk; all = $j.measuredAll; p50 = $j.latenciesOkMs.p50; p99 = $j.latenciesOkMs.p99; drift = $j.maxDriftMs }
                Write-Output ("  ok=" + $j.measuredOk + "/" + $j.measuredAll + " p50=" + $j.latenciesOkMs.p50 + " ms p99=" + $j.latenciesOkMs.p99 + " ms drift=" + $j.maxDriftMs + " ms")
                $done = $true
            } else {
                Write-Output ("  drift " + $j.maxDriftMs + " ms > 50 -> run rejete")
                Move-Item -Force $outFile (Join-Path $outDir ("s1-rep" + $rep + "-drift" + $attempt + ".json"))
                Start-Sleep -Seconds 60
            }
        }
        if (-not $done) { throw "drift > 50 ms sur 3 tentatives (S1 rep $rep)" }
    }

    $meta = [ordered]@{
        generatedAt = (Get-Date -Format o)
        variant = 'warmup reduit (1 texte court) — arbre de travail non committe, mesure Q2'
        hostname = $env:COMPUTERNAME
        processorCount = [Environment]::ProcessorCount
        port = $Port
        coldStartSeconds = $readySeconds
        artifact = $jar
        artifactSha256 = (Get-FileHash $jar -Algorithm SHA256).Hash.ToLower()
        javaArgs = ($javaArgs -join ' ')
        java = (cmd /c "java -version 2>&1" | Select-Object -First 1)
        gitCommit = (git -C $repo rev-parse HEAD)
        gitStatusShort = (git -C $repo status --short | Out-String).Trim()
        firstRequests = $first.results
        prechauffe = [ordered]@{ ok = $warm.measuredOk; all = $warm.measuredAll; p50 = $warm.latenciesOkMs.p50 }
        s1 = $runs
        command = 'java <flags production> -Djingembed.model.dir=<repo>\.models -Dquarkus.http.port=8858 -jar target/quarkus-app/quarkus-run.jar (warmup reduit); q2-first-requests.mjs; prechauffe 16c x64; bench.js --open-loop --rate 3 --requests 120 --warmup 0 x3'
    }
    $meta | ConvertTo-Json -Depth 8 | Set-Content -Path (Join-Path $outDir 'meta.json') -Encoding utf8
    $status = 'CAMPAGNE-OK'
}
catch {
    $status = 'CAMPAGNE-FAILED: ' + $_.Exception.Message
    Write-Output ("EXCEPTION: " + $_.Exception.Message)
}
finally {
    if ($server) {
        $p = Get-Process -Id $server.Id -ErrorAction SilentlyContinue
        if ($p -and $p.ProcessName -eq 'java') {
            Stop-Process -Id $server.Id -Force -ErrorAction SilentlyContinue
            Wait-Process -Id $server.Id -Timeout 15 -ErrorAction SilentlyContinue
            Write-Output "serveur pid=$($server.Id) arrete (kill de SON pid uniquement)"
        }
    }
    if ($lockAcquired -and (Test-Path $lock)) { Remove-Item $lock -Force; Write-Output 'verrou libere' }
    Write-Output ('STATUT FINAL: ' + $status)
}
