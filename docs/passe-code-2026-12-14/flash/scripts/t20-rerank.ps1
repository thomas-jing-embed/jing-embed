# t20-rerank.ps1 — T20 / C-D1 : saturation rerank MCP (protocole securite-agent §3.5).
# Campagne auto-contenue : verrou .bench-lock (try/finally), serveur int8 port 8858
# (flags production, allow-remote=false — pas de jeton), node t20-rerank.mjs, échantillonnage
# CPU/heap du process java toutes les 2 s pendant la campagne, JSON datés, kill de SON PID,
# libération du verrou. Jamais de build ici.
param([int]$Port = 8858)
$ErrorActionPreference = 'Stop'

$repo = 'C:\Users\thoma\Projets\DeepSeekHarness\AppliDeFolie'
$flash = Join-Path $repo 'docs\passe-code-2026-12-14\flash'
$scriptDir = Join-Path $flash 'scripts'
$outDir = Join-Path $flash 'data\T20'
$lock = Join-Path $repo '.bench-lock'
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

$server = $null
$lockAcquired = $false
$status = 'NON-EXECUTEE'
$samples = New-Object System.Collections.Generic.List[string]
$samples.Add('timestamp,cpuSeconds,workingSetBytes,privateBytes')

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

try {
    if (Test-Path $lock) { throw "verrou .bench-lock deja detenu : $(Get-Content $lock -Raw)" }
    Set-Content -Path $lock -Encoding utf8 -Value ("passe-code T20 rerank pid=$PID " + (Get-Date -Format o))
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
    $server = Start-Process -FilePath 'java' -ArgumentList $javaArgs -WorkingDirectory $repo -PassThru `
        -RedirectStandardOutput (Join-Path $outDir 'server.out.log') -RedirectStandardError (Join-Path $outDir 'server.err.log')
    Write-Output ("serveur int8 pid=$($server.Id) demarre (T20), attente readiness...")

    $ready = $false
    $t0 = Get-Date
    while (((Get-Date) - $t0).TotalSeconds -lt 300) {
        if (-not (Get-Process -Id $server.Id -ErrorAction SilentlyContinue)) {
            throw "serveur mort avant readiness : $(Get-Content (Join-Path $outDir 'server.err.log') -Tail 20 -ErrorAction SilentlyContinue | Out-String)"
        }
        $code = Invoke-Fetch "http://127.0.0.1:$Port/v1/health" (Join-Path $outDir 'health.json')
        if ($code -eq 0 -and (Test-Path (Join-Path $outDir 'health.json')) -and ((Get-Content (Join-Path $outDir 'health.json') -Raw) -match '"status":"ok"')) {
            $ready = $true; break
        }
        Start-Sleep -Seconds 2
    }
    if (-not $ready) { throw "serveur non pret apres 300 s" }
    Write-Output ("ready en " + [math]::Round(((Get-Date) - $t0).TotalSeconds, 1) + " s")

    $jsonOut = Join-Path $outDir 't20-rerank.json'
    $nodeProc = Start-Process -FilePath 'node' -ArgumentList @((Join-Path $scriptDir 't20-rerank.mjs'), '--url', "http://127.0.0.1:$Port", '--out', $jsonOut) `
        -WorkingDirectory $repo -PassThru `
        -RedirectStandardOutput (Join-Path $outDir 't20.stdout.log') -RedirectStandardError (Join-Path $outDir 't20.err.log')
    while (-not $nodeProc.HasExited) {
        $p = Get-Process -Id $server.Id -ErrorAction SilentlyContinue
        if ($p) {
            $samples.Add((Get-Date -Format o) + ',' + [math]::Round($p.TotalProcessorTime.TotalSeconds, 3) + ',' + $p.WorkingSet64 + ',' + $p.PrivateMemorySize64)
        }
        Start-Sleep -Milliseconds 2000
    }
    $nodeProc.WaitForExit()
    $samples | Set-Content -Path (Join-Path $outDir 'cpu-mem.csv') -Encoding utf8
    Get-Content (Join-Path $outDir 't20.stdout.log') -Tail 40 | ForEach-Object { Write-Output ("  " + $_) }

    $report = $null
    if (Test-Path $jsonOut) {
        try { $report = Get-Content $jsonOut -Raw -Encoding UTF8 | ConvertFrom-Json } catch { }
    }
    if (-not $report) { throw "t20 : JSON absent ou illisible ($jsonOut)" }

    $cores = [Environment]::ProcessorCount
    $meta = [ordered]@{
        generatedAt = (Get-Date -Format o)
        hostname = $env:COMPUTERNAME
        processorCount = $cores
        port = $Port
        artifact = $jar
        artifactSha256 = (Get-FileHash $jar -Algorithm SHA256).Hash.ToLower()
        javaArgs = ($javaArgs -join ' ')
        java = (cmd /c "java -version 2>&1" | Select-Object -First 1)
        gitCommit = (git -C $repo rev-parse HEAD)
        reportFile = $jsonOut
        cpuMemCsv = (Join-Path $outDir 'cpu-mem.csv')
        command = 'java <flags production> -Djingembed.model.dir=<repo>\.models -Dquarkus.http.port=8858 -jar target/quarkus-app/quarkus-run.jar; node flash/scripts/t20-rerank.mjs --url http://127.0.0.1:8858 --out t20-rerank.json'
    }
    $meta | ConvertTo-Json -Depth 6 | Set-Content -Path (Join-Path $outDir 'meta.json') -Encoding utf8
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
