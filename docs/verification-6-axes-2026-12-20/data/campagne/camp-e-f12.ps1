# camp-e-f12.ps1 — mission Champion 2026-12-20 (agent mesure) : sonde multivector int8 (E) +
# F1 (usage.truncated via API, float + multivector) + F2 (usage = vrais comptes de tokens ONNX)
# sur les DEUX binaires : GELE v0.2.3 puis jar main (.work-rerank). Deux legs dans UN appel pwsh.
# Verrou .bench-lock try/finally, un serveur a la fois, kill de SON pid, hygiene entre legs et en fin.
param([int]$Port = 8858)
$ErrorActionPreference = 'Stop'
$repo = 'C:\Users\thoma\Projets\DeepSeekHarness\AppliDeFolie'
$base = "$repo\docs\verification-6-axes-2026-12-20"
$scriptDir = "$base\data\campagne"
$stamp = (Get-Date).ToString('yyyy-MM-ddTHHmmss')
$outDir = "$base\data\e-f12-$stamp"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
$lock = Join-Path $repo '.bench-lock'
$frozenJar = Join-Path $repo 'target\quarkus-app\quarkus-run.jar'
$mainJar = Join-Path $repo '.work-rerank\target\quarkus-app\quarkus-run.jar'
$sondeScript = Join-Path $repo 'docs\passe-qualite-hybride-2026-12\campagne\sonde-multivector.mjs'
$started = Get-Date
$lockAcquired = $false
$status = 'NON-EXECUTEE'

function Log([string]$m) {
  $line = '[' + (Get-Date -Format o) + '] ' + $m
  Write-Output $line
  Add-Content -Path (Join-Path $outDir 'campagne.log') -Value $line -Encoding utf8
}

function Invoke-Fetch([string]$u, [string]$out) {
  $prev = $ErrorActionPreference
  $ErrorActionPreference = 'Continue'
  try {
    $null = & node (Join-Path $scriptDir 'fetch-helper.mjs') $u $out 2>&1
    return $LASTEXITCODE
  } finally { $ErrorActionPreference = $prev }
}

function Invoke-Node([string]$script, [string[]]$nodeArgs, [string]$outPrefix, [string]$legDir) {
  $stdout = Join-Path $legDir ($outPrefix + '.stdout.log')
  $stderr = Join-Path $legDir ($outPrefix + '.stderr.log')
  $null = & node $script @nodeArgs 1> $stdout 2> $stderr
  $code = $LASTEXITCODE
  Log ("[" + $outPrefix + "] exit=" + $code)
  if ($code -ne 0) {
    throw ("[" + $outPrefix + "] KO : " + (((Get-Content $stderr -Encoding UTF8 -Tail 20 -ErrorAction SilentlyContinue) -join ' | ')))
  }
  return $code
}

function Invoke-Leg([string]$label, [string]$jar) {
  $legDir = Join-Path $outDir $label
  New-Item -ItemType Directory -Force -Path $legDir | Out-Null
  Log "=== leg $label : $jar ==="
  $server = $null
  try {
    $javaArgs = @(
      '-Xms256m', '-Xmx1g', '-XX:MaxDirectMemorySize=512m', '-XX:MaxMetaspaceSize=256m',
      '-XX:+ExitOnOutOfMemoryError', '-Djava.awt.headless=true', '--enable-native-access=ALL-UNNAMED',
      ('-Djingembed.model.dir=' + $repo + '\.models'),
      ('-Dquarkus.http.port=' + $Port),
      '-jar', $jar
    )
    $server = Start-Process -FilePath 'java' -ArgumentList $javaArgs -WorkingDirectory $repo -PassThru `
      -RedirectStandardOutput (Join-Path $legDir 'server.out.log') -RedirectStandardError (Join-Path $legDir 'server.err.log')
    Log "leg $label serveur pid=$($server.Id), attente readiness..."

    $ready = $false
    $t0 = Get-Date
    while (((Get-Date) - $t0).TotalSeconds -lt 300) {
      if (-not (Get-Process -Id $server.Id -ErrorAction SilentlyContinue)) {
        throw "leg $label : serveur mort avant readiness : $((Get-Content (Join-Path $legDir 'server.err.log') -Tail 20 -ErrorAction SilentlyContinue) -join ' | ')"
      }
      $ho = Join-Path $legDir 'health.json'
      $code = Invoke-Fetch "http://127.0.0.1:$Port/v1/health" $ho
      if ($code -eq 0 -and (Test-Path $ho) -and ((Get-Content $ho -Raw) -match '"status":"ok"')) { $ready = $true; break }
      Start-Sleep -Seconds 2
    }
    if (-not $ready) { throw "leg $label : serveur non pret apres 300 s" }
    $readyS = [math]::Round(((Get-Date) - $t0).TotalSeconds, 1)
    Log "leg $label ready en $readyS s"

    $sondeJson = Join-Path $legDir 'sonde-multivector.json'
    Invoke-Node $sondeScript @('--url', "http://127.0.0.1:$Port", '--json', $sondeJson) 'sonde' $legDir | Out-Null

    $probeJson = Join-Path $legDir 'probe-trunc-tokens.json'
    Invoke-Node (Join-Path $scriptDir 'probe-trunc-tokens.mjs') @('--url', "http://127.0.0.1:$Port", '--json', $probeJson, '--label', $label) 'probe-trunc-tokens' $legDir | Out-Null

    $sonde = Get-Content $sondeJson -Raw -Encoding UTF8 | ConvertFrom-Json
    $probe = Get-Content $probeJson -Raw -Encoding UTF8 | ConvertFrom-Json
    $script:legResult = [ordered]@{
      label = $label
      jar = $jar
      jarSha256 = (Get-FileHash $jar -Algorithm SHA256).Hash.ToLower()
      readyS = $readyS
      sonde = [ordered]@{
        httpStatus = $sonde.httpStatus
        truncatedFlag = $sonde.truncatedFlag
        items = @($sonde.items | ForEach-Object { [ordered]@{ index = $_.index; tokensField = $_.tokensField; colbertLen = $_.colbertLen; zeroVectors = $_.zeroVectors; truncated = $_.truncated } })
      }
      f1_float = $probe.f1_float
      f1_multivector = $probe.f1_multivector
      f2 = $probe.f2
      checks = $probe.checks
    }
  }
  finally {
    if ($server) {
      $p = Get-Process -Id $server.Id -ErrorAction SilentlyContinue
      if ($p -and $p.ProcessName -eq 'java') {
        Stop-Process -Id $server.Id -Force -ErrorAction SilentlyContinue
        Wait-Process -Id $server.Id -Timeout 15 -ErrorAction SilentlyContinue
        Log "leg $label serveur pid=$($server.Id) arrete (kill de SON pid uniquement)"
      }
    }
    Start-Sleep -Seconds 3
    $portFree = -not (Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue)
    $javaCount = (Get-Process java -ErrorAction SilentlyContinue | Measure-Object).Count
    Log "leg $label hygiene: port libre=$portFree java=$javaCount"
    if (-not $portFree -or $javaCount -gt 0) { throw "leg $label : hygiene KO (port libre=$portFree, java=$javaCount)" }
  }
}

try {
  if (Test-Path $lock) { throw "verrou .bench-lock deja detenu : $(Get-Content $lock -Raw)" }
  Set-Content -Path $lock -Encoding utf8 -Value ("mesure E+F1+F2 pid=$PID " + (Get-Date -Format o))
  $lockAcquired = $true
  $busy = Get-NetTCPConnection -LocalPort $Port -ErrorAction SilentlyContinue
  if ($busy) { throw "port $Port deja occupe : $busy" }
  if (-not (Test-Path $frozenJar)) { throw "jar gele introuvable : $frozenJar" }
  if (-not (Test-Path $mainJar)) { throw "jar main introuvable : $mainJar" }
  if (-not (Test-Path $sondeScript)) { throw "sonde introuvable : $sondeScript" }

  # Preuve tokenizer (meme lib DJL + meme tokenizer.json que le serveur), une fois par campagne.
  $tokJar = "$repo\.m2repo\ai\djl\huggingface\tokenizers\0.40.0\tokenizers-0.40.0.jar"
  $apiJar = "$repo\.m2repo\ai\djl\api\0.40.0\api-0.40.0.jar"
  $slf4j = Get-ChildItem "$repo\.m2repo\org\slf4j\slf4j-api" -Recurse -Filter 'slf4j-api-*.jar' -ErrorAction SilentlyContinue | Select-Object -First 1
  $cp = "$scriptDir;$tokJar;$apiJar"
  if ($slf4j) { $cp += ";" + $slf4j.FullName }
  $tkJson = "$repo\.models\gpahal-bge-m3-onnx-int8\tokenizer.json"
  $tkOutFile = Join-Path $outDir 'tokencounts.out.log'
  $tkErrFile = Join-Path $outDir 'tokencounts.err.log'
  $tkProc = Start-Process -FilePath 'java' -ArgumentList @('-cp', $cp, 'TokenCounts', $tkJson, 'a', 'a:29', 'a:512', 'pneumonoultramicroscopicsilicovolcanoconiosis', 'F1') -WorkingDirectory $repo -PassThru -RedirectStandardOutput $tkOutFile -RedirectStandardError $tkErrFile
  $tkProc.WaitForExit()
  $tkLines = @(Get-Content $tkOutFile -Encoding UTF8 | Select-String -Pattern '^SPEC' | ForEach-Object { $_.Line })
  Log ("TokenCounts OK (" + $tkLines.Count + " lignes)")

  $shaFrozenBefore = (Get-FileHash $frozenJar -Algorithm SHA256).Hash.ToLower()
  $shaAppBefore = (Get-FileHash (Join-Path $repo 'target\quarkus-app\app\jing-embed-0.2.0-SNAPSHOT.jar') -Algorithm SHA256).Hash.ToLower()
  $shaMainBefore = (Get-FileHash $mainJar -Algorithm SHA256).Hash.ToLower()

  $legs = @()
  $script:legResult = $null
  Invoke-Leg 'frozen' $frozenJar
  $legs += $script:legResult
  Start-Sleep -Seconds 5
  Invoke-Leg 'main' $mainJar
  $legs += $script:legResult

  $shaFrozenAfter = (Get-FileHash $frozenJar -Algorithm SHA256).Hash.ToLower()
  $shaAppAfter = (Get-FileHash (Join-Path $repo 'target\quarkus-app\app\jing-embed-0.2.0-SNAPSHOT.jar') -Algorithm SHA256).Hash.ToLower()
  $shaMainAfter = (Get-FileHash $mainJar -Algorithm SHA256).Hash.ToLower()

  $meta = [ordered]@{
    generatedAt = (Get-Date -Format o)
    startedAt = $started.ToString('o')
    hostname = $env:COMPUTERNAME
    machine = 'Ryzen 5 7520U / 16 Go / JDK 25 / Windows 10 / CPU only'
    port = $Port
    protocol = 'E (sonde-multivector.mjs int8) + F1 (texte 644 tokens : float + multivector) + F2 (4 textes, comptes tokenizer DJL locaux) - frozen puis main'
    tokenizerProof = $tkLines
    frozenJarSha256Before = $shaFrozenBefore
    frozenAppJarSha256Before = $shaAppBefore
    frozenJarIntact = ($shaFrozenBefore -eq 'f82be2a4e2663979366d14f7dbb881298ec86276e3232e9de7cdc5f898ecc9f8' -and $shaFrozenAfter -eq 'f82be2a4e2663979366d14f7dbb881298ec86276e3232e9de7cdc5f898ecc9f8' -and $shaAppBefore -eq '05f4fd3e75d239a31132edea23c1f3dccc279291c5757513e96e86f9306171e8' -and $shaAppAfter -eq '05f4fd3e75d239a31132edea23c1f3dccc279291c5757513e96e86f9306171e8')
    mainJarSha256Before = $shaMainBefore
    mainJarSha256After = $shaMainAfter
    mainJarExpected = '1e7b1ee07b5add3dd02dcdad511f836ae5130ca016fd64e9bc8ca0e8e13c6ff0'
    mainJarMatch = ($shaMainBefore -eq '1e7b1ee07b5add3dd02dcdad511f836ae5130ca016fd64e9bc8ca0e8e13c6ff0')
    gitCommit = (git -C $repo rev-parse HEAD)
    workRerankCommit = (git -C "$repo\.work-rerank" rev-parse HEAD)
    legs = $legs
  }
  $meta | ConvertTo-Json -Depth 10 | Set-Content -Path (Join-Path $outDir 'meta.json') -Encoding utf8
  $status = 'CAMPAGNE-EF12-OK'
}
catch {
  $status = 'CAMPAGNE-FAILED: ' + $_.Exception.Message
  Log ("EXCEPTION: " + $_.Exception.Message)
}
finally {
  if ($lockAcquired -and (Test-Path $lock)) { Remove-Item $lock -Force; Log 'verrou libere' }
  Start-Sleep -Seconds 2
  $portFree = -not (Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue)
  $javaCount = (Get-Process java -ErrorAction SilentlyContinue | Measure-Object).Count
  $lockGone = -not (Test-Path $lock)
  Log "hygiene finale: port $Port libre=$portFree java=$javaCount verrou absent=$lockGone"
  Add-Content -Path (Join-Path $outDir 'campagne.log') -Encoding utf8 -Value ('STATUT FINAL: ' + $status)
  Write-Output ('STATUT FINAL: ' + $status)
}
