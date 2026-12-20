# campagne-fp32.ps1 — mission Champion 2026-12-19 : campagne QUALITÉ sur l'export fp32
# 3-têtes a-ivanovitch/bge-m3-onnx (révision 4a0a20c5…, HF), chargé par le binaire v0.2.3
# GELÉ (tag 53b3d9c) via les propriétés jingembed.model.* — AUCUN changement au binaire
# (mêmes jar, mêmes flags mémoire, même worker). Mêmes règles que campagne.ps1 : verrou
# .bench-lock try/finally, port 8858, kill de SON PID uniquement, libération du verrou même
# en échec. Aucun build, aucun commit, aucun push.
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
$fp32Dir = Join-Path $repo '.models\a-ivanovitch-bge-m3-onnx'
$int8Dir = Join-Path $repo '.models\gpahal-bge-m3-onnx-int8'
$jar = Join-Path $repo 'target\quarkus-app\quarkus-run.jar'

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
    Set-Content -Path $lock -Encoding utf8 -Value ("passe-qualite-hybride-fp32 pid=$PID " + (Get-Date -Format o))
    $lockAcquired = $true
    $busy = Get-NetTCPConnection -LocalPort $Port -ErrorAction SilentlyContinue
    if ($busy) { throw "port $Port deja occupe : $busy" }

    if (-not (Test-Path $jar)) { throw "artefact introuvable : $jar" }

    # Prérequis modèle fp32 : fichiers téléchargés (download-fp32.mjs) + tokenizer épinglé int8.
    $modelFile = 'model_fp32.renamed.onnx'
    $dataFile = 'model_fp32.onnx.data'
    if (-not (Test-Path (Join-Path $fp32Dir $modelFile))) { throw "absent : $fp32Dir\$modelFile (lancer d'abord node campagne\download-fp32.mjs)" }
    if (-not (Test-Path (Join-Path $fp32Dir $dataFile))) { throw "absent : $fp32Dir\$dataFile" }
    foreach ($f in @('tokenizer.json', 'sentencepiece.bpe.model')) {
        $src = Join-Path $int8Dir $f
        $dst = Join-Path $fp32Dir $f
        if (-not (Test-Path $src)) { throw "tokenizer int8 absent : $src" }
        if (-not (Test-Path $dst)) { Copy-Item $src $dst; Write-Output ("copie " + $f + " (tokenizer int8 épinglé -> répertoire fp32)") }
    }

    # Empreintes fp32 calculées MAINTENANT puis épinglées au lancement (règle anti empoisonnement :
    # jamais de modèle non épinglé ; jingembed.model.expected-sha256 est remplacé par -D).
    $sha = @{}
    foreach ($f in @($modelFile, $dataFile, 'tokenizer.json', 'sentencepiece.bpe.model')) {
        $sha[$f] = (Get-FileHash (Join-Path $fp32Dir $f) -Algorithm SHA256).Hash.ToLower()
        Write-Output ("SHA-256 $f = " + $sha[$f])
    }
    $pins = "$modelFile=$($sha[$modelFile]),$dataFile=$($sha[$dataFile]),tokenizer.json=$($sha['tokenizer.json']),sentencepiece.bpe.model=$($sha['sentencepiece.bpe.model'])"

    $javaArgs = @(
        '-Xms256m', '-Xmx1g', '-XX:MaxDirectMemorySize=512m', '-XX:MaxMetaspaceSize=256m',
        '-XX:+ExitOnOutOfMemoryError', '-Djava.awt.headless=true', '--enable-native-access=ALL-UNNAMED',
        ('-Djingembed.model.dir=' + $repo + '\.models'),
        '-Djingembed.model.repo=a-ivanovitch/bge-m3-onnx',
        ('-Djingembed.model.file=' + $modelFile),
        ('-Djingembed.model.extra-files=' + $dataFile + ',tokenizer.json,sentencepiece.bpe.model'),
        '-Djingembed.model.revision=4a0a20c57a639a00cc7e548bfac9e72ecb71db35',
        ('-Djingembed.model.expected-sha256=' + $pins),
        ('-Dquarkus.http.port=' + $Port),
        '-jar', $jar
    )
    $server = Start-Process -FilePath 'java' -ArgumentList $javaArgs -WorkingDirectory $repo -PassThru `
        -RedirectStandardOutput (Join-Path $dataDir ($stamp + '-server.out.log')) `
        -RedirectStandardError (Join-Path $dataDir ($stamp + '-server.err.log'))
    Write-Output ("serveur fp32 pid=$($server.Id) demarre, attente readiness...")

    $ready = $false
    $t0 = Get-Date
    while (((Get-Date) - $t0).TotalSeconds -lt 600) {
        if (-not (Get-Process -Id $server.Id -ErrorAction SilentlyContinue)) {
            throw "serveur mort avant readiness : $((Get-Content (Join-Path $dataDir ($stamp + '-server.err.log')) -Tail 20 -ErrorAction SilentlyContinue) -join ' | ')"
        }
        $healthOut = Join-Path $dataDir ($stamp + '-health.json')
        $code = Invoke-Fetch "http://127.0.0.1:$Port/v1/health" $healthOut
        if ($code -eq 0 -and (Test-Path $healthOut) -and ((Get-Content $healthOut -Raw) -match '"status":"ok"')) {
            $ready = $true
            break
        }
        Start-Sleep -Seconds 3
    }
    if (-not $ready) { throw "serveur fp32 non pret apres 600 s" }
    Write-Output ("ready en " + [math]::Round(((Get-Date) - $t0).TotalSeconds, 1) + " s")

    # 1) Sonde multivector fp32 (tête colbert présente ? normes ? vecteurs nuls ?)
    $sondeJson = Join-Path $dataDir ($stamp + '-sonde.json')
    $null = Invoke-Node 'sonde-multivector.mjs' @('--url', "http://127.0.0.1:$Port", '--json', $sondeJson) ($stamp + '-sonde')
    $results += $sondeJson

    # 2) Modes canoniques fp32 (dense / hybride / rerank) sur banc-zh puis v9-rag
    $bancZh = Join-Path $repo 'docs\passe-perfection-2026-12-08\data\banc-zh.json'
    $fp32Zh = Join-Path $dataDir ($stamp + '-fp32-banc-zh.json')
    $null = Invoke-Node 'eval-zh.mjs' @('--banc', $bancZh, '--src', 'banc-zh', '--url', "http://127.0.0.1:$Port", '--json', $fp32Zh) ($stamp + '-fp32-banc-zh')
    $results += $fp32Zh

    $bancFr = Join-Path $repo 'scripts\eval\benchmark-v9.json'
    $fp32Fr = Join-Path $dataDir ($stamp + '-fp32-v9-rag.json')
    $null = Invoke-Node 'eval-zh.mjs' @('--banc', $bancFr, '--src', 'v9-rag', '--url', "http://127.0.0.1:$Port", '--json', $fp32Fr) ($stamp + '-fp32-v9-rag')
    $results += $fp32Fr

    # 3) Variantes de scoring client sur fp32 (raw ≡ rerank, clsQDz, guard, etc.)
    $varZh = Join-Path $dataDir ($stamp + '-fp32-variantes-zh.json')
    $null = Invoke-Node 'eval-zh-variants.mjs' @('--banc', $bancZh, '--src', 'banc-zh', '--url', "http://127.0.0.1:$Port", '--json', $varZh) ($stamp + '-fp32-variantes-zh')
    $results += $varZh

    $varFr = Join-Path $dataDir ($stamp + '-fp32-variantes-fr.json')
    $null = Invoke-Node 'eval-zh-variants.mjs' @('--banc', $bancFr, '--src', 'v9-rag', '--url', "http://127.0.0.1:$Port", '--json', $varFr) ($stamp + '-fp32-variantes-fr')
    $results += $varFr

    $tagsV023 = ((git -C $repo tag -l 'v0.2.3*' 2>$null) -join ',')
    $meta = [ordered]@{
        generatedAt = (Get-Date -Format o)
        hostname = $env:COMPUTERNAME
        port = $Port
        artifact = $jar
        artifactSha256 = (Get-FileHash $jar -Algorithm SHA256).Hash.ToLower()
        appJarSha256 = (Get-FileHash (Join-Path $repo 'target\quarkus-app\app\jing-embed-0.2.0-SNAPSHOT.jar') -Algorithm SHA256).Hash.ToLower()
        modelId = 'a-ivanovitch/bge-m3-onnx'
        modelFile = $modelFile
        modelRevision = '4a0a20c57a639a00cc7e548bfac9e72ecb71db35'
        modelSha256 = $sha
        javaArgs = ($javaArgs -join ' ')
        java = (cmd /c "java -version 2>&1" | Select-Object -First 1)
        gitCommit = (git -C $repo rev-parse HEAD)
        gitTagV023 = $tagsV023
        tagCommit = (git -C $repo rev-parse '53b3d9c^{commit}' 2>$null)
        srcDiffTagToHead = ((git -C $repo diff --stat 53b3d9c HEAD -- src/ pom.xml) -join '; ')
        runs = 'sonde,fp32-banc-zh,fp32-v9-rag,fp32-variantes-zh,fp32-variantes-fr'
        results = $results
        command = "java <flags production + jingembed.model.* fp32> -jar target\quarkus-app\quarkus-run.jar ; node campagne/eval-zh.mjs ; node campagne/eval-zh-variants.mjs"
    }
    $meta | ConvertTo-Json -Depth 6 | Set-Content -Path (Join-Path $dataDir ($stamp + '-meta.json')) -Encoding utf8
    $status = 'CAMPAGNE-FP32-OK'
}
catch {
    $status = 'CAMPAGNE-FAILED: ' + $_.Exception.Message
    Write-Output ("EXCEPTION: " + $_.Exception.Message)
    # C4 (2026-12-19) : consigner la méta MÊME en échec (la phase 5 du 19/12 n'avait laissé aucune trace).
    try {
        $meta = [ordered]@{
            generatedAt = (Get-Date -Format o)
            hostname = $env:COMPUTERNAME
            port = $Port
            status = $status
            artifact = $jar
            artifactSha256 = if (Test-Path $jar) { (Get-FileHash $jar -Algorithm SHA256).Hash.ToLower() } else { 'ABSENT' }
            gitCommit = (git -C $repo rev-parse HEAD 2>$null)
            runs = 'interrompu'
            results = $results
            serverOutLog = (Join-Path $dataDir ($stamp + '-server.out.log'))
            serverErrLog = (Join-Path $dataDir ($stamp + '-server.err.log'))
        }
        $meta | ConvertTo-Json -Depth 4 | Set-Content -Path (Join-Path $dataDir ($stamp + '-meta.json')) -Encoding utf8
        Write-Output 'meta d''echec consignee'
    } catch {
        Write-Output ('meta d''echec impossible: ' + $_.Exception.Message)
    }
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

