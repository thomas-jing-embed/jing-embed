# campagne-variantes.ps1 — mission Champion 2026-12-19 : sonde multivector + variantes de
# scoring client contre le binaire v0.2.3 GELÉ (tag 53b3d9c). Mêmes règles que campagne.ps1 :
# verrou .bench-lock try/finally ; serveur int8 port 8858 (flags production) ; kill de SON PID
# uniquement ; libération du verrou même en échec. Aucun build, aucun commit, aucun push.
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
        Get-Content $stdout -Encoding UTF8 -Tail 30 | ForEach-Object { Write-Output ("  " + $_) }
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
    Set-Content -Path $lock -Encoding utf8 -Value ("passe-qualite-hybride-variantes pid=$PID " + (Get-Date -Format o))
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
        -RedirectStandardOutput (Join-Path $dataDir ($stamp + '-server.out.log')) `
        -RedirectStandardError (Join-Path $dataDir ($stamp + '-server.err.log'))
    Write-Output ("serveur int8 pid=$($server.Id) demarre, attente readiness...")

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

    # Phase 2 — sonde des vecteurs colbert servis
    $sondeJson = Join-Path $dataDir ($stamp + '-sonde.json')
    $null = Invoke-Node 'sonde-multivector.mjs' @('--url', "http://127.0.0.1:$Port", '--json', $sondeJson) ($stamp + '-sonde')
    $results += $sondeJson

    # Phase 3a — variantes sur banc-zh
    $bancZh = Join-Path $repo 'docs\passe-perfection-2026-12-08\data\banc-zh.json'
    $varZh = Join-Path $dataDir ($stamp + '-variantes-zh.json')
    $null = Invoke-Node 'eval-zh-variants.mjs' @('--banc', $bancZh, '--src', 'banc-zh', '--url', "http://127.0.0.1:$Port", '--json', $varZh) ($stamp + '-variantes-zh')
    $results += $varZh

    # Phase 3b — variantes sur v9-rag
    $bancFr = Join-Path $repo 'scripts\eval\benchmark-v9.json'
    $varFr = Join-Path $dataDir ($stamp + '-variantes-fr.json')
    $null = Invoke-Node 'eval-zh-variants.mjs' @('--banc', $bancFr, '--src', 'v9-rag', '--url', "http://127.0.0.1:$Port", '--json', $varFr) ($stamp + '-variantes-fr')
    $results += $varFr

    $modelDir = Join-Path $repo '.models\gpahal-bge-m3-onnx-int8'
    $tagsV023 = ((git -C $repo tag -l 'v0.2.3*' 2>$null) -join ',')
    $meta = [ordered]@{
        generatedAt = (Get-Date -Format o)
        hostname = $env:COMPUTERNAME
        port = $Port
        artifact = $jar
        artifactSha256 = (Get-FileHash $jar -Algorithm SHA256).Hash.ToLower()
        appJarSha256 = (Get-FileHash (Join-Path $repo 'target\quarkus-app\app\jing-embed-0.2.0-SNAPSHOT.jar') -Algorithm SHA256).Hash.ToLower()
        modelSha256 = @{
            model_quantized_onnx = (Get-FileHash (Join-Path $modelDir 'model_quantized.onnx') -Algorithm SHA256).Hash.ToLower()
            tokenizer_json = (Get-FileHash (Join-Path $modelDir 'tokenizer.json') -Algorithm SHA256).Hash.ToLower()
            sentencepiece_bpe_model = (Get-FileHash (Join-Path $modelDir 'sentencepiece.bpe.model') -Algorithm SHA256).Hash.ToLower()
        }
        javaArgs = ($javaArgs -join ' ')
        java = (cmd /c "java -version 2>&1" | Select-Object -First 1)
        gitCommit = (git -C $repo rev-parse HEAD)
        gitTagV023 = $tagsV023
        tagCommit = (git -C $repo rev-parse '53b3d9c^{commit}' 2>$null)
        srcDiffTagToHead = ((git -C $repo diff --stat 53b3d9c HEAD -- src/ pom.xml) -join '; ')
        runs = 'sonde,variantes-zh,variantes-fr'
        results = $results
        determinisme = 'classement deterministe (memes vecteurs -> memes rangs) : 1 execution par banc'
        command = "java <flags production> -Djingembed.model.dir=<repo>\.models -Dquarkus.http.port=$Port -jar target\quarkus-app\quarkus-run.jar ; node campagne/sonde-multivector.mjs ; node campagne/eval-zh-variants.mjs --src banc-zh|v9-rag"
    }
    $meta | ConvertTo-Json -Depth 6 | Set-Content -Path (Join-Path $dataDir ($stamp + '-meta.json')) -Encoding utf8
    $status = 'CAMPAGNE-VARIANTES-OK'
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

