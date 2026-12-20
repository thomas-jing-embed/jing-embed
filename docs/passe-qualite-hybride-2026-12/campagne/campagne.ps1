# campagne.ps1 — campagne qualité hybride Jing-Embed v0.2.3 (binaire GELÉ, tag 53b3d9c)
# Règles : verrou .bench-lock try/finally ; serveur int8 port 8858 (flags production) ;
# 1 exécution par banc (classement déterministe) ; kill de SON PID uniquement ; libération
# du verrou même en échec. Aucun build, aucun commit, aucun autre fichier modifié.
param(
    [int]$Port = 8858,
    [string]$Runs = 'banc-zh,v9-rag'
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

try {
    if (Test-Path $lock) { throw "verrou .bench-lock deja detenu : $(Get-Content $lock -Raw)" }
    Set-Content -Path $lock -Encoding utf8 -Value ("passe-qualite-hybride pid=$PID " + (Get-Date -Format o))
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

    foreach ($run in ($Runs -split ',')) {
        $run = $run.Trim()
        if ($run -eq 'banc-zh') {
            $banc = Join-Path $repo 'docs\passe-perfection-2026-12-08\data\banc-zh.json'
            $src = 'banc-zh'
        } elseif ($run -eq 'v9-rag') {
            $banc = Join-Path $repo 'scripts\eval\benchmark-v9.json'
            $src = 'v9-rag'
        } else {
            throw "run inconnu : $run"
        }
        $outJson = Join-Path $dataDir ($stamp + '-' + $src + '.json')
        $nodeOut = Join-Path $dataDir ($stamp + '-' + $src + '.stdout.log')
        $nodeErr = Join-Path $dataDir ($stamp + '-' + $src + '.stderr.log')
        $prev = $ErrorActionPreference
        $ErrorActionPreference = 'Continue'
        try {
            & node (Join-Path $scriptDir 'eval-zh.mjs') --banc $banc --src $src `
                --url "http://127.0.0.1:$Port" --json $outJson 1> $nodeOut 2> $nodeErr
            $nodeExit = $LASTEXITCODE
        } finally {
            $ErrorActionPreference = $prev
        }
        Write-Output ("[" + $src + "] exit=" + $nodeExit)
        Get-Content $nodeOut -Encoding UTF8 -Tail 40 | ForEach-Object { Write-Output ("  " + $_) }
        if ($nodeExit -ne 0) {
            throw ("[" + $src + "] eval KO (exit=" + $nodeExit + ") : " + (((Get-Content $nodeErr -Encoding UTF8 -Tail 30 -ErrorAction SilentlyContinue) -join ' | ')))
        }
        if (-not (Test-Path $outJson)) { throw "[" + $src + "] JSON absent : $outJson" }
        $results += $outJson
    }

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
        runs = $Runs
        results = $results
        determinisme = 'classement deterministe (memes vecteurs -> memes rangs) : 1 execution par banc'
        command = "java <flags production> -Djingembed.model.dir=<repo>\.models -Dquarkus.http.port=$Port -jar target\quarkus-app\quarkus-run.jar ; node campagne/eval-zh.mjs --banc ... --src ... --url http://127.0.0.1:$Port --json ..."
    }
    $meta | ConvertTo-Json -Depth 6 | Set-Content -Path (Join-Path $dataDir ($stamp + '-meta.json')) -Encoding utf8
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
