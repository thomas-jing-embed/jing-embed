# sonde-debug-branche.ps1 — mission rejeu phase 6A (2026-12-20) : capture COMPLEMENTAIRE des
# lignes DEBUG colbert du jar de BRANCHE (int8). Motif : le -D DEBUG de campagne-branche.ps1 a
# été rejeté par Quarkus ("Unrecognized configuration key" — prouvé par -XshowSettings:properties :
# les guillemets du nom de catégorie sont perdus au passage de la ligne de commande PowerShell).
# Ici l'activation passe par JAVA_TOOL_OPTIONS (variable d'environnement, transmise verbatim) :
#   -Dquarkus.log.category."io.jingembed.embedding.OnnxEmbeddingEngine".level=DEBUG
# Mêmes flags production que campagne-branche.ps1, même jar (.work-rerank), verrou .bench-lock
# try/finally, port 8858, kill de SON pid uniquement. Aucune écriture hors data/.
param(
    [int]$Port = 8858
)
$ErrorActionPreference = 'Stop'

$repo = 'C:\Users\thoma\Projets\DeepSeekHarness\AppliDeFolie'
$camp = Join-Path $repo 'docs\passe-qualite-hybride-2026-12'
$scriptDir = Join-Path $camp 'campagne'
$dataDir = Join-Path $camp 'data'
New-Item -ItemType Directory -Force -Path $dataDir | Out-Null
$stamp = (Get-Date).ToString('yyyy-MM-ddTHHmmss')
$lock = Join-Path $repo '.bench-lock'
$jar = Join-Path $repo '.work-rerank\target\quarkus-app\quarkus-run.jar'

$server = $null
$lockAcquired = $false
$status = 'NON-EXECUTEE'

function Invoke-Fetch([string]$url, [string]$out) {
    $prev = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $null = & node (Join-Path $scriptDir 'fetch-helper.mjs') $url $out 2>&1
        return $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $prev
    }
}

try {
    if (Test-Path $lock) { throw "verrou .bench-lock deja detenu : $(Get-Content $lock -Raw)" }
    Set-Content -Path $lock -Encoding utf8 -Value ("sonde-debug-branche pid=$PID " + (Get-Date -Format o))
    $lockAcquired = $true
    $busy = Get-NetTCPConnection -LocalPort $Port -ErrorAction SilentlyContinue
    if ($busy) { throw "port $Port deja occupe : $busy" }
    if (-not (Test-Path $jar)) { throw "jar de branche introuvable : $jar" }

    # Quarkus 3.40 rejette la clé de catégorie citée (WARN "Unrecognized configuration key", même
    # via JAVA_TOOL_OPTIONS verbatim) → activation du niveau racine DEBUG (clé reconnue, pas de
    # guillemets). Le flux est verbeux : on ne retient que les lignes colbert par grep.
    $env:JAVA_TOOL_OPTIONS = '-Dquarkus.log.level=DEBUG'

    $javaArgs = @(
        '-Xms256m', '-Xmx1g', '-XX:MaxDirectMemorySize=512m', '-XX:MaxMetaspaceSize=256m',
        '-XX:+ExitOnOutOfMemoryError', '-Djava.awt.headless=true', '--enable-native-access=ALL-UNNAMED',
        ('-Djingembed.model.dir=' + $repo + '\.models'),
        ('-Dquarkus.http.port=' + $Port),
        '-jar', $jar
    )
    $server = Start-Process -FilePath 'java' -ArgumentList $javaArgs -WorkingDirectory $repo -PassThru `
        -RedirectStandardOutput (Join-Path $dataDir ($stamp + '-debug-server.out.log')) `
        -RedirectStandardError (Join-Path $dataDir ($stamp + '-debug-server.err.log'))
    Write-Output ("serveur branche DEBUG pid=$($server.Id) demarre, attente readiness...")

    $ready = $false
    $t0 = Get-Date
    while (((Get-Date) - $t0).TotalSeconds -lt 300) {
        if (-not (Get-Process -Id $server.Id -ErrorAction SilentlyContinue)) {
            throw "serveur mort avant readiness : $((Get-Content (Join-Path $dataDir ($stamp + '-debug-server.err.log')) -Tail 20 -ErrorAction SilentlyContinue) -join ' | ')"
        }
        $healthOut = Join-Path $dataDir ($stamp + '-debug-health.json')
        $code = Invoke-Fetch "http://127.0.0.1:$Port/v1/health" $healthOut
        if ($code -eq 0 -and (Test-Path $healthOut) -and ((Get-Content $healthOut -Raw) -match '"status":"ok"')) {
            $ready = $true
            break
        }
        Start-Sleep -Seconds 2
    }
    if (-not $ready) { throw "serveur non pret apres 300 s" }
    Write-Output ("ready en " + [math]::Round(((Get-Date) - $t0).TotalSeconds, 1) + " s")

    # Sonde multivector (3 textes : court, requete, long 4500 car.) — déclenche les DEBUG colbert.
    $sondeJson = Join-Path $dataDir ($stamp + '-debug-sonde.json')
    $prev = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        & node (Join-Path $scriptDir 'sonde-multivector.mjs') --url "http://127.0.0.1:$Port" --json $sondeJson 1> (Join-Path $dataDir ($stamp + '-debug-sonde.stdout.log')) 2> (Join-Path $dataDir ($stamp + '-debug-sonde.stderr.log'))
        $sondeExit = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $prev
    }
    Write-Output ("[sonde] exit=" + $sondeExit)
    if ($sondeExit -ne 0) { throw "sonde KO (exit=$sondeExit)" }

    Write-Output '--- lignes DEBUG colbert capturées ---'
    Select-String -Path (Join-Path $dataDir ($stamp + '-debug-server.out.log')) -Pattern 'colbert chunk|colbert output|colbert zero vector served' | ForEach-Object { Write-Output $_.Line }
    $status = 'SONDE-DEBUG-OK'
}
catch {
    $status = 'SONDE-DEBUG-FAILED: ' + $_.Exception.Message
    Write-Output ("EXCEPTION: " + $_.Exception.Message)
}
finally {
    Remove-Item Env:\JAVA_TOOL_OPTIONS -ErrorAction SilentlyContinue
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
