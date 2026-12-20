# campagne-branche.ps1 — mission Champion C1-C3 (2026-12-19) : campagne sur le jar de la
# BRANCHE fix/rerank-serve-propre (buildée dans .work-rerank — le jar gelé v0.2.3 du dépôt
# principal n'est JAMAIS touché). Mêmes règles que campagne.ps1 : verrou .bench-lock
# try/finally, port 8858, kill de SON PID, libération même en échec. DEBUG activé pour
# io.jingembed.embedding.OnnxEmbeddingEngine (instrumentation C1/C2).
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
$frozenJar = Join-Path $repo 'target\quarkus-app\quarkus-run.jar'

$server = $null
$lockAcquired = $false
$status = 'NON-EXECUTEE'
$results = @()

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

function Invoke-Node([string]$name, [string[]]$nodeArgs, [string]$outPrefix) {
    $prev = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $stdout = Join-Path $dataDir ($outPrefix + '.stdout.log')
        $stderr = Join-Path $dataDir ($outPrefix + '.stderr.log')
        & node (Join-Path $scriptDir $name) @nodeArgs 1> $stdout 2> $stderr
        $code = $LASTEXITCODE
        Write-Output ("[" + $name + "] exit=" + $code)
        Get-Content $stdout -Encoding UTF8 -Tail 40 | ForEach-Object { Write-Output ("  " + $_) }
        if ($code -ne 0) {
            throw ("[" + $name + "] KO (exit=" + $code + ") : " + (((Get-Content $stderr -Encoding UTF8 -Tail 30 -ErrorAction SilentlyContinue) -join ' | ')))
        }
        return $code
    } finally {
        $ErrorActionPreference = $prev
    }
}

try {
    if (Test-Path $lock) { throw "verrou .bench-lock deja detenu : $(Get-Content $lock -Raw)" }
    Set-Content -Path $lock -Encoding utf8 -Value ("passe-qualite-hybride-branche pid=$PID " + (Get-Date -Format o))
    $lockAcquired = $true
    $busy = Get-NetTCPConnection -LocalPort $Port -ErrorAction SilentlyContinue
    if ($busy) { throw "port $Port deja occupe : $busy" }

    if (-not (Test-Path $jar)) { throw "jar de branche introuvable : $jar (mvn package dans .work-rerank d'abord)" }
    if (-not (Test-Path $frozenJar)) { throw "jar gele introuvable : $frozenJar" }

    $javaArgs = @(
        '-Xms256m', '-Xmx1g', '-XX:MaxDirectMemorySize=512m', '-XX:MaxMetaspaceSize=256m',
        '-XX:+ExitOnOutOfMemoryError', '-Djava.awt.headless=true', '--enable-native-access=ALL-UNNAMED',
        ('-Djingembed.model.dir=' + $repo + '\.models'),
        ('-Dquarkus.http.port=' + $Port),
        # DEBUG racine (pas la catégorie précise : les guillemets de la forme
        # -Dquarkus.log.category."io.jingembed...".level=DEBUG sont perdus par
        # Start-Process -ArgumentList sous PowerShell 5.1 — mesuré 2026-12-20).
        '-Dquarkus.log.level=DEBUG',
        '-jar', $jar
    )
    $server = Start-Process -FilePath 'java' -ArgumentList $javaArgs -WorkingDirectory $repo -PassThru `
        -RedirectStandardOutput (Join-Path $dataDir ($stamp + '-server.out.log')) `
        -RedirectStandardError (Join-Path $dataDir ($stamp + '-server.err.log'))
    Write-Output ("serveur branche pid=$($server.Id) demarre, attente readiness...")

    $ready = $false
    $t0 = Get-Date
    while (((Get-Date) - $t0).TotalSeconds -lt 300) {
        if (-not (Get-Process -Id $server.Id -ErrorAction SilentlyContinue)) {
            throw "serveur mort avant readiness : $((Get-Content (Join-Path $dataDir ($stamp + '-server.err.log')) -Tail 20 -ErrorAction SilentlyContinue) -join ' | ')"
        }
        $healthOut = Join-Path $dataDir ($stamp + '-health.json')
        $code = Invoke-Fetch "http://127.0.0.1:$Port/v1/health" $healthOut
        if ($code -eq 0 -and (Test-Path $healthOut) -and ((Get-Content $healthOut -Raw) -match '"status":"ok"')) {
            $ready = $true
            break
        }
        Start-Sleep -Seconds 2
    }
    if (-not $ready) { throw "serveur non pret apres 300 s" }
    Write-Output ("ready en " + [math]::Round(((Get-Date) - $t0).TotalSeconds, 1) + " s")

    # Sonde (capture usage.truncated + vecteur nul + troncature)
    $sondeJson = Join-Path $dataDir ($stamp + '-sonde.json')
    $null = Invoke-Node 'sonde-multivector.mjs' @('--url', "http://127.0.0.1:$Port", '--json', $sondeJson) ($stamp + '-sonde')
    $results += $sondeJson

    # Qualité inchangée attendue : banc-zh 26 (dense 23/26, RRF 26/26, rerank 22/26), v9-rag 5/5
    $bancZh = Join-Path $repo 'docs\passe-perfection-2026-12-08\data\banc-zh.json'
    $outZh = Join-Path $dataDir ($stamp + '-branche-banc-zh.json')
    $null = Invoke-Node 'eval-zh.mjs' @('--banc', $bancZh, '--src', 'banc-zh', '--url', "http://127.0.0.1:$Port", '--json', $outZh) ($stamp + '-branche-banc-zh')
    $results += $outZh

    $bancFr = Join-Path $repo 'scripts\eval\benchmark-v9.json'
    $outFr = Join-Path $dataDir ($stamp + '-branche-v9-rag.json')
    $null = Invoke-Node 'eval-zh.mjs' @('--banc', $bancFr, '--src', 'v9-rag', '--url', "http://127.0.0.1:$Port", '--json', $outFr) ($stamp + '-branche-v9-rag')
    $results += $outFr

    # C6 : banc solidifié 23 groupes (paires 14/16/24 retirées)
    $banc23 = Join-Path $dataDir 'banc-zh-23-groupes.json'
    $out23 = Join-Path $dataDir ($stamp + '-branche-banc-zh23.json')
    $null = Invoke-Node 'eval-zh.mjs' @('--banc', $banc23, '--src', 'banc-zh23', '--url', "http://127.0.0.1:$Port", '--json', $out23) ($stamp + '-branche-banc-zh23')
    $results += $out23

    $meta = [ordered]@{
        generatedAt = (Get-Date -Format o)
        hostname = $env:COMPUTERNAME
        port = $Port
        branchJar = $jar
        branchJarSha256 = (Get-FileHash $jar -Algorithm SHA256).Hash.ToLower()
        frozenJar = $frozenJar
        frozenJarSha256 = (Get-FileHash $frozenJar -Algorithm SHA256).Hash.ToLower()
        frozenJarAttendu = 'f82be2a4e2663979366d14f7dbb881298ec86276e3232e9de7cdc5f898ecc9f8'
        frozenJarIntact = ((Get-FileHash $frozenJar -Algorithm SHA256).Hash.ToLower() -eq 'f82be2a4e2663979366d14f7dbb881298ec86276e3232e9de7cdc5f898ecc9f8')
        javaArgs = ($javaArgs -join ' ')
        gitBranch = (git -C $repo branch --show-current)
        gitCommit = (git -C $repo rev-parse HEAD)
        results = $results
        command = "java <flags production + DEBUG OnnxEmbeddingEngine> -jar .work-rerank\target\quarkus-app\quarkus-run.jar ; node campagne/sonde-multivector.mjs ; node campagne/eval-zh.mjs --src banc-zh|v9-rag|banc-zh23"
    }
    $meta | ConvertTo-Json -Depth 6 | Set-Content -Path (Join-Path $dataDir ($stamp + '-meta.json')) -Encoding utf8
    $status = 'CAMPAGNE-BRANCHE-OK'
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

