# t17-metrics.ps1 — C-I1 : vérifier les doublons de familles dans /q/metrics.
# Campagne auto-contenue : verrou .bench-lock (try/finally), serveur hash port 8858,
# scrape, kill de SON PID, libération du verrou. Jamais de build ici.
param([int]$Port = 8858)
$ErrorActionPreference = 'Stop'

$repo = 'C:\Users\thoma\Projets\DeepSeekHarness\AppliDeFolie'
$outDir = Join-Path $repo 'docs\passe-code-2026-12-14\flash\data'
$lock = Join-Path $repo '.bench-lock'
$scriptDir = Join-Path $repo 'docs\passe-code-2026-12-14\flash\scripts'
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

$server = $null
$lockAcquired = $false
$status = 'NON-EXECUTEE'

# En PowerShell 5.1, stderr d'un natif avec ErrorActionPreference=Stop lève une erreur :
# on isole l'appel natif (node fetch) avec Continue et on ne regarde que $LASTEXITCODE.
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
    if (Test-Path $lock) {
        throw "verrou .bench-lock deja detenu : $(Get-Content $lock -Raw)"
    }
    Set-Content -Path $lock -Encoding utf8 -Value ("passe-code T17 metrics pid=$PID " + (Get-Date -Format o))
    $lockAcquired = $true
    $busy = Get-NetTCPConnection -LocalPort $Port -ErrorAction SilentlyContinue
    if ($busy) { throw "port $Port deja occupe : $busy" }

    $jar = Join-Path $repo 'target\quarkus-app\quarkus-run.jar'
    if (-not (Test-Path $jar)) { throw "artefact introuvable : $jar (build manquant)" }
    $javaArgs = @(
        '-Xms256m', '-Xmx1g', '-XX:MaxDirectMemorySize=512m', '-XX:MaxMetaspaceSize=256m',
        '-XX:+ExitOnOutOfMemoryError', '-Djava.awt.headless=true', '--enable-native-access=ALL-UNNAMED',
        '-Djingembed.engine=hash', ('-Dquarkus.http.port=' + $Port),
        '-jar', $jar
    )
    $serverOut = Join-Path $outDir 't17-server.out.log'
    $serverErr = Join-Path $outDir 't17-server.err.log'
    $server = Start-Process -FilePath 'java' -ArgumentList $javaArgs -WorkingDirectory $repo -PassThru `
        -RedirectStandardOutput $serverOut -RedirectStandardError $serverErr
    Write-Output "serveur hash pid=$($server.Id) demarre, attente readiness..."

    $ready = $false
    $t0 = Get-Date
    while (((Get-Date) - $t0).TotalSeconds -lt 90) {
        if (-not (Get-Process -Id $server.Id -ErrorAction SilentlyContinue)) {
            throw "serveur mort avant readiness : $(Get-Content $serverErr -Tail 20 -ErrorAction SilentlyContinue | Out-String)"
        }
        $code = Invoke-Fetch "http://127.0.0.1:$Port/v1/health" (Join-Path $outDir 't17-health.json')
        if ($code -eq 0 -and (Test-Path (Join-Path $outDir 't17-health.json')) -and ((Get-Content (Join-Path $outDir 't17-health.json') -Raw) -match '"status":"ok"')) {
            $ready = $true
            break
        }
        Start-Sleep -Milliseconds 500
    }
    if (-not $ready) { throw "serveur hash non pret apres 90 s" }
    Write-Output "ready en $([math]::Round(((Get-Date) - $t0).TotalSeconds,1)) s"

    $scrape = Join-Path $outDir 'metrics-scrape.txt'
    $scrapeCode = Invoke-Fetch "http://127.0.0.1:$Port/q/metrics" $scrape
    if ($scrapeCode -ne 0) { throw "scrape /q/metrics en echec (exit $scrapeCode)" }

    $meta = [ordered]@{
        generatedAt = (Get-Date -Format o)
        hostname = $env:COMPUTERNAME
        port = $Port
        engine = 'hash'
        artifact = $jar
        artifactSha256 = (Get-FileHash $jar -Algorithm SHA256).Hash.ToLower()
        javaArgs = ($javaArgs -join ' ')
        java = (cmd /c "java -version 2>&1" | Select-Object -First 1)
        gitCommit = (git -C $repo rev-parse HEAD)
        url = "http://127.0.0.1:$Port/q/metrics"
        scrapeFile = $scrape
        command = 'java <flags production> -Djingembed.engine=hash -Dquarkus.http.port=8858 -jar target/quarkus-app/quarkus-run.jar; fetch /q/metrics'
    }
    $meta | ConvertTo-Json -Depth 6 | Set-Content -Path (Join-Path $outDir 't17-meta.json') -Encoding utf8

    # Analyse : familles # TYPE dupliquées ?
    $typeLines = Select-String -Path $scrape -Pattern '^# TYPE ' | ForEach-Object { ($_.Line -replace '^# TYPE ', '').Split(' ')[0] }
    $dups = $typeLines | Group-Object | Where-Object { $_.Count -gt 1 }
    if ($dups) {
        Write-Output 'DOUBLONS:'
        $dups | ForEach-Object { Write-Output ("  " + $_.Name + " x" + $_.Count) }
    } else {
        Write-Output ("AUCUN DOUBLON (# TYPE distinctes: " + (($typeLines | Select-Object -Unique).Count) + ")")
    }
    $gc = Select-String -Path $scrape -Pattern '^# TYPE jvm_gc_pause_seconds' | ForEach-Object { $_.Line }
    Write-Output ("jvm_gc_pause_seconds # TYPE count=" + @($gc).Count)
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
