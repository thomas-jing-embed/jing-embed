# t21-s1.ps1 — T21 : référence de performance S1 post-changements (garde-fou final).
# Protocole identique au 13/12 (flash/01-performance-flash.md, campagne.ps1) :
#   serveur int8 port 8858 (flags production, modèle en cache .models),
#   préchauffe 1 lot 16c×64, puis S1 open-loop 3 req/s × 120, 3 répétitions, warmup 0
#   (comme les JSON du 13/12), drift d'émission ≤ 50 ms (retry 3 tentatives, pause 60 s).
# Campagne auto-contenue : verrou .bench-lock (try/finally), kill de SON PID, libération.
# Écrit dans flash/data/T21 UNIQUEMENT (ne touche pas aux preuves du 13/12).
param(
  [int]$Port = 8858,
  [int]$Reps = 3,
  [string]$ArtifactPath = '',
  [string]$Tag = '',
  [string]$CommitLabel = ''
)
$ErrorActionPreference = 'Stop'

$repo = 'C:\Users\thoma\Projets\DeepSeekHarness\AppliDeFolie'
$flash = Join-Path $repo 'docs\passe-code-2026-12-14\flash'
$scriptDir = Join-Path $flash 'scripts'
if ($Tag) { $outDir = Join-Path $flash ("data\T21-" + $Tag) } else { $outDir = Join-Path $flash 'data\T21' }
$lock = Join-Path $repo '.bench-lock'
$url = "http://127.0.0.1:$Port/v1/embeddings"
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

function Run-Bench([string]$outFile, [string]$errFile, [string[]]$benchArgs) {
    $argList = @('scripts/bench.js', '--url', $url) + $benchArgs + @('--json')
    $p = Start-Process -FilePath 'node' -ArgumentList $argList -WorkingDirectory $repo -PassThru `
        -RedirectStandardOutput $outFile -RedirectStandardError $errFile
    $p.WaitForExit()
    if (-not (Test-Path $outFile)) { throw "bench : sortie absente ($outFile)" }
    $raw = Get-Content $outFile -Raw -Encoding UTF8
    if (-not $raw) { throw "bench : sortie vide ($outFile)" }
    return ($raw | ConvertFrom-Json)
}

try {
    if (Test-Path $lock) { throw "verrou .bench-lock deja detenu : $(Get-Content $lock -Raw)" }
    Set-Content -Path $lock -Encoding utf8 -Value ("passe-code T21 S1 pid=$PID " + (Get-Date -Format o))
    $lockAcquired = $true
    $busy = Get-NetTCPConnection -LocalPort $Port -ErrorAction SilentlyContinue
    if ($busy) { throw "port $Port deja occupe : $busy" }

    if ($ArtifactPath) { $jar = $ArtifactPath } else { $jar = Join-Path $repo 'target\quarkus-app\quarkus-run.jar' }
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
    Write-Output ("serveur int8 pid=$($server.Id) demarre (T21), attente readiness...")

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

    # Pré-chauffe identique au 13/12 : 1 lot 16c×64 (warmup 0).
    $warm = Run-Bench (Join-Path $outDir 'prechauffe-16c64.json') (Join-Path $outDir 'prechauffe.err.log') @('--concurrency', '16', '--requests', '64', '--warmup', '0')
    Write-Output ("prechauffe OK : ok=" + $warm.measuredOk + "/" + $warm.measuredAll + " p50=" + $warm.latenciesOkMs.p50 + " ms")
    Start-Sleep -Seconds 5

    $runs = @()
    for ($rep = 1; $rep -le $Reps; $rep++) {
        $attempt = 0
        $done = $false
        while (-not $done -and $attempt -lt 3) {
            $attempt++
            Write-Output ("S1 rep $rep/$Reps (tentative $attempt/3)...")
            $outFile = Join-Path $outDir ("s1-rep" + $rep + ".json")
            $j = Run-Bench $outFile (Join-Path $outDir ("s1-rep" + $rep + ".err.log")) @('--open-loop', '--rate', '3', '--requests', '120', '--warmup', '0')
            if ($j.maxDriftMs -le 50) {
                $mem = Get-Process -Id $server.Id -ErrorAction SilentlyContinue
                $run = [ordered]@{
                    rep = $rep; attempt = $attempt; file = $outFile
                    ok = $j.measuredOk; all = $j.measuredAll
                    p50 = $j.latenciesOkMs.p50; p99 = $j.latenciesOkMs.p99
                    goodput = $j.goodputRequestsS; drift = $j.maxDriftMs
                    warmup = $j.warmup
                    workingSetBytes = if ($mem) { $mem.WorkingSet64 } else { $null }
                    privateBytes = if ($mem) { $mem.PrivateMemorySize64 } else { $null }
                }
                $runs += $run
                Write-Output ("  ok=" + $j.measuredOk + "/" + $j.measuredAll + " p50=" + $j.latenciesOkMs.p50 + " ms p99=" + $j.latenciesOkMs.p99 + " ms drift=" + $j.maxDriftMs + " ms")
                $done = $true
            } else {
                Write-Output ("  drift " + $j.maxDriftMs + " ms > 50 -> run rejete")
                Move-Item -Force $outFile (Join-Path $outDir ("s1-rep" + $rep + "-drift" + $attempt + ".json"))
                Start-Sleep -Seconds 60
            }
        }
        if (-not $done) { throw "drift > 50 ms sur 3 tentatives (S1 rep $rep)" }
    }

    $cleanP50 = @($runs | ForEach-Object { [double]$_.p50 })
    $meta = [ordered]@{
        generatedAt = (Get-Date -Format o)
        hostname = $env:COMPUTERNAME
        processorCount = [Environment]::ProcessorCount
        port = $Port
        scenario = 'S1 open-loop 3 req/s x120, warmup 0 (protocole identique 13/12), 3 reps'
        artifact = $jar
        artifactSha256 = (Get-FileHash $jar -Algorithm SHA256).Hash.ToLower()
        javaArgs = ($javaArgs -join ' ')
        java = (cmd /c "java -version 2>&1" | Select-Object -First 1)
        gitCommit = if ($CommitLabel) { $CommitLabel } else { (git -C $repo rev-parse HEAD) }
        tag = $Tag
        prechauffe = [ordered]@{ ok = $warm.measuredOk; all = $warm.measuredAll; p50 = $warm.latenciesOkMs.p50 }
        runs = $runs
        p50Range = [ordered]@{ min = ($cleanP50 | Measure-Object -Minimum).Minimum; max = ($cleanP50 | Measure-Object -Maximum).Maximum }
        reference13decembre = [ordered]@{ p50Min = 133.69; p50Max = 153.87; note = 'flash/01-performance-flash.md du 2026-12-13 (meme machine, memes flags)' }
        command = 'java <flags production> -Djingembed.model.dir=<repo>\.models -Dquarkus.http.port=8858 -jar target/quarkus-app/quarkus-run.jar; prechauffe 16c x64; bench.js --open-loop --rate 3 --requests 120 --warmup 0 x3'
    }
    $meta | ConvertTo-Json -Depth 8 | Set-Content -Path (Join-Path $outDir 'meta.json') -Encoding utf8
    Write-Output ("S1 p50 range : " + [math]::Round($meta.p50Range.min, 2) + " - " + [math]::Round($meta.p50Range.max, 2) + " ms (13/12 : 133,69-153,87 ms)")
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
