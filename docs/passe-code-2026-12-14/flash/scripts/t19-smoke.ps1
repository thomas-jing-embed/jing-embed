# t19-smoke.ps1 — T19 : smoke réel serveur int8 (API v0.2.2 + C-C3) + MCP 14/14.
# Campagne auto-contenue : verrou .bench-lock (try/finally), serveur int8 port 8858
# (flags production), smoke-t19.mjs, JSON daté, kill de SON PID, libération du verrou.
param([int]$Port = 8858)
$ErrorActionPreference = 'Stop'

$repo = 'C:\Users\thoma\Projets\DeepSeekHarness\AppliDeFolie'
$flash = Join-Path $repo 'docs\passe-code-2026-12-14\flash'
$scriptDir = Join-Path $flash 'scripts'
$outDir = Join-Path $flash 'data\T19'
$lock = Join-Path $repo '.bench-lock'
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

try {
    if (Test-Path $lock) { throw "verrou .bench-lock deja detenu : $(Get-Content $lock -Raw)" }
    Set-Content -Path $lock -Encoding utf8 -Value ("passe-code T19 smoke pid=$PID " + (Get-Date -Format o))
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
    Write-Output ("serveur int8 pid=$($server.Id) demarre (T19), attente readiness...")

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

    $smokeOut = Join-Path $outDir 'smoke-t19.json'
    $nodeProc = Start-Process -FilePath 'node' -ArgumentList @((Join-Path $scriptDir 'smoke-t19.mjs'), '--url', "http://127.0.0.1:$Port", '--out', $smokeOut) `
        -WorkingDirectory $repo -PassThru `
        -RedirectStandardOutput (Join-Path $outDir 'smoke.stdout.log') -RedirectStandardError (Join-Path $outDir 'smoke.err.log')
    $nodeProc.WaitForExit()
    $smokeJson = $null
    if (Test-Path $smokeOut) {
        try { $smokeJson = Get-Content $smokeOut -Raw -Encoding UTF8 | ConvertFrom-Json } catch { }
    }
    if ($smokeJson) {
        Write-Output ("smoke pass=" + $smokeJson.pass + " failures=" + $smokeJson.failures + " api=" + $smokeJson.counts.api + " mcp=" + $smokeJson.counts.mcp)
    } else {
        throw "smoke : JSON absent ou illisible ($smokeOut)"
    }
    Get-Content (Join-Path $outDir 'smoke.stdout.log') -Tail 80 | ForEach-Object { Write-Output ("  " + $_) }

    $meta = [ordered]@{
        generatedAt = (Get-Date -Format o)
        hostname = $env:COMPUTERNAME
        port = $Port
        artifact = $jar
        artifactSha256 = (Get-FileHash $jar -Algorithm SHA256).Hash.ToLower()
        javaArgs = ($javaArgs -join ' ')
        java = (cmd /c "java -version 2>&1" | Select-Object -First 1)
        gitCommit = (git -C $repo rev-parse HEAD)
        smokeFile = $smokeOut
        pass = $smokeJson.pass
        failures = $smokeJson.failures
        counts = $smokeJson.counts
        command = 'java <flags production> -Djingembed.model.dir=<repo>\.models -Dquarkus.http.port=8858 -jar target/quarkus-app/quarkus-run.jar; node flash/scripts/smoke-t19.mjs --url http://127.0.0.1:8858 --out smoke-t19.json'
    }
    $meta | ConvertTo-Json -Depth 6 | Set-Content -Path (Join-Path $outDir 'meta.json') -Encoding utf8
    if (-not $smokeJson.pass) { throw "smoke KO (failures=" + $smokeJson.failures + ")" }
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
