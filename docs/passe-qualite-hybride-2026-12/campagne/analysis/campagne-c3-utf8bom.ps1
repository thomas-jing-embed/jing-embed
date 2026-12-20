# campagne-c3.ps1 — mission Champion C3 (2026-12-19) : preuve du nouveau message 400.
# Lance le jar de la BRANCHE sur l'export a-ivanovitch NON renommé (sorties dense/sparse/colbert
# → le binaire ne reconnaît que DENSE) puis vérifie que le 400 « tête absente » liste les
# sorties réelles du graphe (c3-probe.mjs). Binaire gelé v0.2.3 du dépôt principal INTACT
# (le jar lancé est celui de .work-rerank). Verrou .bench-lock try/finally, kill de SON PID.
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
$fp32Dir = Join-Path $repo '.models\a-ivanovitch-bge-m3-onnx'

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
    Set-Content -Path $lock -Encoding utf8 -Value ("passe-qualite-hybride-c3 pid=$PID " + (Get-Date -Format o))
    $lockAcquired = $true
    $busy = Get-NetTCPConnection -LocalPort $Port -ErrorAction SilentlyContinue
    if ($busy) { throw "port $Port deja occupe : $busy" }

    if (-not (Test-Path $jar)) { throw "jar de branche introuvable : $jar" }
    $modelFile = 'model_fp32.onnx'
    if (-not (Test-Path (Join-Path $fp32Dir $modelFile))) { throw "absent : $fp32Dir\$modelFile" }
    $pins = 'model_fp32.onnx=89b13c33b566603572de3a04cfe41bcbb7cc40cf4c14580793468a6f93ecbcfa,model_fp32.onnx.data=a762ad876b8ce48e77e087a0de34ed0da964dc90a3880b74bd2c86169192e28d,tokenizer.json=249df0778f236f6ece390de0de746838ef25b9d6954b68c2ee71249e0a9d8fd4,sentencepiece.bpe.model=cfc8146abe2a0488e9e2a0c56de7952f7c11ab059eca145a0a727afce0db2865'

    $javaArgs = @(
        '-Xms256m', '-Xmx1g', '-XX:MaxDirectMemorySize=512m', '-XX:MaxMetaspaceSize=256m',
        '-XX:+ExitOnOutOfMemoryError', '-Djava.awt.headless=true', '--enable-native-access=ALL-UNNAMED',
        ('-Djingembed.model.dir=' + $repo + '\.models'),
        '-Djingembed.model.repo=a-ivanovitch/bge-m3-onnx',
        ('-Djingembed.model.file=' + $modelFile),
        '-Djingembed.model.extra-files=model_fp32.onnx.data,tokenizer.json,sentencepiece.bpe.model',
        '-Djingembed.model.revision=4a0a20c57a639a00cc7e548bfac9e72ecb71db35',
        ('-Djingembed.model.expected-sha256=' + $pins),
        ('-Dquarkus.http.port=' + $Port),
        '-jar', $jar
    )
    $server = Start-Process -FilePath 'java' -ArgumentList $javaArgs -WorkingDirectory $repo -PassThru `
        -RedirectStandardOutput (Join-Path $dataDir ($stamp + '-c3-server.out.log')) `
        -RedirectStandardError (Join-Path $dataDir ($stamp + '-c3-server.err.log'))
    Write-Output ("serveur branche fp32-non-renomme pid=$($server.Id) demarre, attente readiness...")

    $ready = $false
    $t0 = Get-Date
    while (((Get-Date) - $t0).TotalSeconds -lt 600) {
        if (-not (Get-Process -Id $server.Id -ErrorAction SilentlyContinue)) {
            throw "serveur mort avant readiness : $((Get-Content (Join-Path $dataDir ($stamp + '-c3-server.err.log')) -Tail 20 -ErrorAction SilentlyContinue) -join ' | ')"
        }
        $healthOut = Join-Path $dataDir ($stamp + '-c3-health.json')
        $code = Invoke-Fetch "http://127.0.0.1:$Port/v1/health" $healthOut
        if ($code -eq 0 -and (Test-Path $healthOut) -and ((Get-Content $healthOut -Raw) -match '"status":"ok"')) {
            $ready = $true
            break
        }
        Start-Sleep -Seconds 3
    }
    if (-not $ready) { throw "serveur non pret apres 600 s" }
    Write-Output ("ready en " + [math]::Round(((Get-Date) - $t0).TotalSeconds, 1) + " s")

    # Sanité dense : le fp32 non renommé doit servir le DENSE (200).
    $denseOut = Join-Path $dataDir ($stamp + '-c3-dense.json')
    $prev = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        & node (Join-Path $scriptDir 'c3-dense.mjs') "http://127.0.0.1:$Port" $denseOut 1> (Join-Path $dataDir ($stamp + '-c3-dense.stdout.log')) 2> (Join-Path $dataDir ($stamp + '-c3-dense.stderr.log'))
        $denseExit = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $prev
    }
    Write-Output ("[c3-dense] exit=" + $denseExit)
    if ($denseExit -ne 0) { throw "dense fp32 KO (exit=$denseExit) — voir c3-dense.stderr.log" }

    # Preuve C3 : sparse + multivector → 400 avec « model outputs » listant les vraies sorties.
    $prev = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        & node (Join-Path $scriptDir 'c3-probe.mjs') --url "http://127.0.0.1:$Port" 1> (Join-Path $dataDir ($stamp + '-c3-probe.stdout.log')) 2> (Join-Path $dataDir ($stamp + '-c3-probe.stderr.log'))
        $probeExit = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $prev
    }
    Write-Output ("[c3-probe] exit=" + $probeExit)
    Get-Content (Join-Path $dataDir ($stamp + '-c3-probe.stdout.log')) -Encoding UTF8 | ForEach-Object { Write-Output ("  " + $_) }
    if ($probeExit -ne 0) { throw "c3-probe KO (exit=$probeExit)" }

    $meta = [ordered]@{
        generatedAt = (Get-Date -Format o)
        hostname = $env:COMPUTERNAME
        port = $Port
        branchJarSha256 = (Get-FileHash $jar -Algorithm SHA256).Hash.ToLower()
        modelId = 'a-ivanovitch/bge-m3-onnx'
        modelFile = $modelFile
        gitCommit = (git -C $repo rev-parse HEAD)
        c3ProbeExit = $probeExit
        command = "java <flags production + jingembed.model.* fp32 non renomme> -jar .work-rerank\target\quarkus-app\quarkus-run.jar ; node campagne/c3-dense.mjs ; node campagne/c3-probe.mjs"
    }
    $meta | ConvertTo-Json -Depth 5 | Set-Content -Path (Join-Path $dataDir ($stamp + '-c3-meta.json')) -Encoding utf8
    $status = 'CAMPAGNE-C3-OK'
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

