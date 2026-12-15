# t18-memory.ps1 — C-B1 : protocole d'attribution mémoire (campagne T18).
# Une exécution = un run auto-contenu : verrou .bench-lock (try/finally), serveur int8
# port 8858 (flags production), échantillonnage toutes les 2 s (1 s pendant la requête)
# de WorkingSet64 / PrivateMemorySize64 / VirtualMemorySize64, corrélation avec les
# jalons console (ONNX warmup done, Jing-Embed ready), 30 s repos → requête dense
# 64 × ~512 tokens → 30 s après, kill de SON PID, libération du verrou. Jamais de build ici.
# Usage : -Variant reference|reduced -Run 1|2
param(
  [ValidateSet('reference', 'reduced')][string]$Variant = 'reference',
  [int]$Run = 1,
  [int]$Port = 8858
)
$ErrorActionPreference = 'Stop'

$repo = 'C:\Users\thoma\Projets\DeepSeekHarness\AppliDeFolie'
$flash = Join-Path $repo 'docs\passe-code-2026-12-14\flash'
$scriptDir = Join-Path $flash 'scripts'
$outDir = Join-Path $flash ("data\T18-" + $Variant + "\run" + $Run)
$lock = Join-Path $repo '.bench-lock'
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

$server = $null
$lockAcquired = $false
$status = 'NON-EXECUTEE'
$rows = New-Object System.Collections.Generic.List[string]
$rows.Add('timestamp,phase,workingSetBytes,privateBytes,virtualBytes')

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

function Read-Log([string]$path) {
    try {
        if (Test-Path $path) { return (Get-Content -Path $path -Raw -ErrorAction Stop) }
    } catch { }
    return ''
}

function Sample-Server([int]$serverId, [string]$phase) {
    $p = Get-Process -Id $serverId -ErrorAction SilentlyContinue
    if (-not $p) { return $false }
    $rows.Add((Get-Date -Format o) + ',' + $phase + ',' + $p.WorkingSet64 + ',' + $p.PrivateMemorySize64 + ',' + $p.VirtualMemorySize64)
    return $true
}

try {
    if (Test-Path $lock) {
        throw "verrou .bench-lock deja detenu : $(Get-Content $lock -Raw)"
    }
    Set-Content -Path $lock -Encoding utf8 -Value ("passe-code T18 $Variant run$Run pid=$PID " + (Get-Date -Format o))
    $lockAcquired = $true
    $busy = Get-NetTCPConnection -LocalPort $Port -ErrorAction SilentlyContinue
    if ($busy) { throw "port $Port deja occupe : $busy" }

    $jar = Join-Path $repo 'target\quarkus-app\quarkus-run.jar'
    if (-not (Test-Path $jar)) { throw "artefact introuvable : $jar (build manquant)" }
    $javaArgs = @(
        '-Xms256m', '-Xmx1g', '-XX:MaxDirectMemorySize=512m', '-XX:MaxMetaspaceSize=256m',
        '-XX:+ExitOnOutOfMemoryError', '-Djava.awt.headless=true', '--enable-native-access=ALL-UNNAMED',
        ('-Djingembed.model.dir=' + $repo + '\.models'),
        ('-Dquarkus.http.port=' + $Port),
        '-jar', $jar
    )
    $serverOut = Join-Path $outDir 'server.out.log'
    $serverErr = Join-Path $outDir 'server.err.log'
    $t0 = Get-Date
    $server = Start-Process -FilePath 'java' -ArgumentList $javaArgs -WorkingDirectory $repo -PassThru `
        -RedirectStandardOutput $serverOut -RedirectStandardError $serverErr
    Write-Output ("serveur int8 pid=$($server.Id) demarre ($Variant run$Run)")

    $milestones = [ordered]@{ startedAt = (Get-Date -Format o) }
    $warmupSeen = $false
    $ready = $false
    $deadline = (Get-Date).AddSeconds(420)
    while (-not $ready -and (Get-Date) -lt $deadline) {
        $phase = 'start'
        if ($warmupSeen) { $phase = 'warmup' }
        if (-not (Sample-Server $server.Id $phase)) {
            throw "serveur mort avant readiness : $(Get-Content $serverErr -Tail 20 -ErrorAction SilentlyContinue | Out-String)"
        }
        $logText = Read-Log $serverOut
        if (-not $warmupSeen -and $logText -match 'ONNX warmup done') {
            $warmupSeen = $true
            $milestones.warmupDoneAt = (Get-Date -Format o)
            Write-Output ("warmup done detecte a " + $milestones.warmupDoneAt)
        }
        if ($logText -match 'Jing-Embed ready') {
            $code = Invoke-Fetch "http://127.0.0.1:$Port/v1/health" (Join-Path $outDir 'health.json')
            if ($code -eq 0 -and (Test-Path (Join-Path $outDir 'health.json')) -and ((Get-Content (Join-Path $outDir 'health.json') -Raw) -match '"status":"ok"')) {
                $ready = $true
                $milestones.readyAt = (Get-Date -Format o)
                Write-Output ("ready a " + $milestones.readyAt + " (cold start " + [math]::Round(((Get-Date) - $t0).TotalSeconds, 1) + " s)")
                break
            }
        }
        Start-Sleep -Seconds 2
    }
    if (-not $ready) { throw "serveur non pret apres 420 s" }
    [void](Sample-Server $server.Id 'ready')

    # 30 s au repos (le serveur vient de finir le warmup).
    for ($i = 0; $i -lt 15; $i++) {
        Start-Sleep -Seconds 2
        if (-not (Sample-Server $server.Id 'idle')) { throw 'serveur mort pendant le repos' }
    }

    # Requête dense 64 × ~512 tokens, échantillonnage 1 s pendant l'exécution.
    $reqOut = Join-Path $outDir 'request.json'
    $milestones.requestStartedAt = (Get-Date -Format o)
    $nodeProc = Start-Process -FilePath 'node' -ArgumentList @((Join-Path $scriptDir 't18-request.mjs'), "http://127.0.0.1:$Port", $reqOut) `
        -WorkingDirectory $repo -PassThru `
        -RedirectStandardOutput (Join-Path $outDir 'request.stdout.log') -RedirectStandardError (Join-Path $outDir 'request.err.log')
    while (-not $nodeProc.HasExited) {
        if (-not (Sample-Server $server.Id 'request')) { throw 'serveur mort pendant la requete' }
        Start-Sleep -Milliseconds 1000
    }
    $nodeProc.WaitForExit()
    $milestones.requestClientEndedAt = (Get-Date -Format o)
    $req = $null
    if (Test-Path $reqOut) {
        try { $req = Get-Content $reqOut -Raw -Encoding UTF8 | ConvertFrom-Json } catch { }
    }
    if ($req) { Write-Output ("requete dense 64x512 : status=" + $req.status + " ms=" + $req.ms + " dims=" + $req.dims) }

    # Le client a pu expirer (503 wait_timeout à 60 s) pendant que l'ouvrier infère encore :
    # on échantillonne jusqu'à la fin RÉELLE du lot (queue vide + heartbeat < 3 s).
    $hzFile = Join-Path $outDir 'healthz.json'
    $idleDeadline = (Get-Date).AddSeconds(480)
    $workerIdle = $false
    while ((Get-Date) -lt $idleDeadline) {
        if (-not (Sample-Server $server.Id 'drain')) { throw 'serveur mort pendant le drain' }
        $null = Invoke-Fetch "http://127.0.0.1:$Port/v1/healthz" $hzFile
        if (Test-Path $hzFile) {
            try {
                $h = Get-Content $hzFile -Raw -Encoding UTF8 | ConvertFrom-Json
                if ($h.queueDepth -eq 0 -and $h.lastBatchAgeMs -lt 3000) { $workerIdle = $true; break }
            } catch { }
        }
        Start-Sleep -Seconds 1
    }
    if (-not $workerIdle) { Write-Output 'ATTENTION: worker non idle apres 480 s' }
    $milestones.workerIdleAt = (Get-Date -Format o)
    Write-Output ("worker idle a " + $milestones.workerIdleAt)

    # 30 s après la fin réelle du lot.
    for ($i = 0; $i -lt 15; $i++) {
        Start-Sleep -Seconds 2
        if (-not (Sample-Server $server.Id 'after')) { throw 'serveur mort pendant la phase apres' }
    }

    # Scrape final : durée d'inférence réelle du lot (Timer) + tailles + rejets.
    $metricsFile = Join-Path $outDir 'metrics.txt'
    $metricsCode = Invoke-Fetch "http://127.0.0.1:$Port/q/metrics" $metricsFile
    $metrics = $null
    if ($metricsCode -eq 0 -and (Test-Path $metricsFile)) {
        $mt = Get-Content $metricsFile -Raw
        $infSum = [regex]::Match($mt, '(?m)^jingembed_inference_duration_seconds_sum\{[^}]*\}\s+([0-9.eE+-]+)').Groups[1].Value
        $infCount = [regex]::Match($mt, '(?m)^jingembed_inference_duration_seconds_count\{[^}]*\}\s+([0-9.eE+-]+)').Groups[1].Value
        $infMax = [regex]::Match($mt, '(?m)^jingembed_inference_duration_seconds_max\{[^}]*\}\s+([0-9.eE+-]+)').Groups[1].Value
        $bsSum = [regex]::Match($mt, '(?m)^jingembed_batch_size_sum\{[^}]*\}\s+([0-9.eE+-]+)').Groups[1].Value
        $bsCount = [regex]::Match($mt, '(?m)^jingembed_batch_size_count\{[^}]*\}\s+([0-9.eE+-]+)').Groups[1].Value
        $timeouts = [regex]::Match($mt, '(?m)^jingembed_overloaded_total\{[^}]*reason="timeout"[^}]*\}\s+([0-9.eE+-]+)').Groups[1].Value
        $metrics = [ordered]@{
            inferenceSumSeconds = $infSum
            inferenceCount = $infCount
            inferenceMaxSeconds = $infMax
            batchSizeSum = $bsSum
            batchSizeCount = $bsCount
            timeoutOverloaded = $timeouts
            file = $metricsFile
        }
        Write-Output ("metriques : inference_sum=" + $infSum + " s count=" + $infCount + " max=" + $infMax + " | batch_size_sum=" + $bsSum + " count=" + $bsCount + " | timeouts=" + $timeouts)
    } else {
        Write-Output ("ATTENTION: scrape metrics final en echec (" + $metricsCode + ")")
    }
    $milestones.finishedAt = (Get-Date -Format o)

    $rows | Set-Content -Path (Join-Path $outDir 'run-rss.csv') -Encoding utf8
    $data = @()
    foreach ($row in $rows) {
        $parts = $row.Split(',')
        if ($parts.Count -ge 5 -and $parts[0] -ne 'timestamp') {
            $data += [pscustomobject]@{ ts = $parts[0]; phase = $parts[1]; ws = [int64]$parts[2]; pv = [int64]$parts[3]; virt = [int64]$parts[4] }
        }
    }
    $phaseStats = @()
    foreach ($g in ($data | Group-Object phase)) {
        $phaseStats += [ordered]@{
            phase = $g.Name
            samples = $g.Count
            maxWorkingSetBytes = ($g.Group | Measure-Object ws -Maximum).Maximum
            maxPrivateBytes = ($g.Group | Measure-Object pv -Maximum).Maximum
            maxVirtualBytes = ($g.Group | Measure-Object virt -Maximum).Maximum
        }
    }
    $meta = [ordered]@{
        generatedAt = (Get-Date -Format o)
        variant = $Variant
        run = $Run
        hostname = $env:COMPUTERNAME
        port = $Port
        artifact = $jar
        artifactSha256 = (Get-FileHash $jar -Algorithm SHA256).Hash.ToLower()
        javaArgs = ($javaArgs -join ' ')
        java = (cmd /c "java -version 2>&1" | Select-Object -First 1)
        gitCommit = (git -C $repo rev-parse HEAD)
        gitStatusShort = (git -C $repo status --short | Out-String).Trim()
        milestones = $milestones
        request = $req
        metrics = $metrics
        peaks = [ordered]@{
            maxWorkingSetBytes = ($data | Measure-Object ws -Maximum).Maximum
            maxPrivateBytes = ($data | Measure-Object pv -Maximum).Maximum
            maxVirtualBytes = ($data | Measure-Object virt -Maximum).Maximum
            samples = $data.Count
        }
        phaseStats = $phaseStats
        csv = (Join-Path $outDir 'run-rss.csv')
        command = 'java <flags production> -Djingembed.model.dir=<repo>\.models -Dquarkus.http.port=8858 -jar target/quarkus-app/quarkus-run.jar; echantillons Get-Process toutes les 2 s (1 s pendant la requete)'
    }
    $meta | ConvertTo-Json -Depth 8 | Set-Content -Path (Join-Path $outDir 'run-meta.json') -Encoding utf8
    Write-Output ("pics : WS=" + [math]::Round($meta.peaks.maxWorkingSetBytes / 1MB, 1) + " Mo private=" + [math]::Round($meta.peaks.maxPrivateBytes / 1MB, 1) + " Mo virtuel=" + [math]::Round($meta.peaks.maxVirtualBytes / 1MB, 1) + " Mo (" + $data.Count + " echantillons)")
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
