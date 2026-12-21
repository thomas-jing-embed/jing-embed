# camp-f7c.ps1 — mission Champion 2026-12-20 (agent mesure) : F7c — exercer le cap 2048
# (jingembed.sparse.max-entries) avec 4000 mots DISTINCTS reels (corpus local 12-08), sur le
# binaire GELE + export fp32 RENOMME, -Djingembed.max-tokens=8192 -Djingembed.max-chars=65536.
# UN leg, UN appel pwsh. Verrou .bench-lock try/finally, kill de SON pid, hygiene.
param([int]$Port = 8858)
$ErrorActionPreference = 'Stop'
$repo = 'C:\Users\thoma\Projets\DeepSeekHarness\AppliDeFolie'
$base = "$repo\docs\verification-6-axes-2026-12-20"
$scriptDir = "$base\data\campagne"
$stamp = (Get-Date).ToString('yyyy-MM-ddTHHmmss')
$outDir = "$base\data\f7c-$stamp"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
$lock = Join-Path $repo '.bench-lock'
$jar = Join-Path $repo 'target\quarkus-app\quarkus-run.jar'
$fp32Dir = Join-Path $repo '.models\a-ivanovitch-bge-m3-onnx'
$corpus = Join-Path $repo 'docs\passe-jour-2026-12-08\data\jing-corpus.json'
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

$server = $null
try {
  if (Test-Path $lock) { throw "verrou .bench-lock deja detenu : $(Get-Content $lock -Raw)" }
  Set-Content -Path $lock -Encoding utf8 -Value ("mesure F7c pid=$PID " + (Get-Date -Format o))
  $lockAcquired = $true
  $busy = Get-NetTCPConnection -LocalPort $Port -ErrorAction SilentlyContinue
  if ($busy) { throw "port $Port deja occupe : $busy" }
  if (-not (Test-Path $jar)) { throw "jar gele introuvable : $jar" }
  if (-not (Test-Path $corpus)) { throw "corpus introuvable : $corpus" }

  $mfile = 'model_fp32.renamed.onnx'
  $sha = @{}
  foreach ($f in @($mfile, 'model_fp32.onnx.data', 'tokenizer.json', 'sentencepiece.bpe.model')) {
    $sha[$f] = (Get-FileHash (Join-Path $fp32Dir $f) -Algorithm SHA256).Hash.ToLower()
  }
  $pins = "$mfile=$($sha[$mfile]),model_fp32.onnx.data=$($sha['model_fp32.onnx.data']),tokenizer.json=$($sha['tokenizer.json']),sentencepiece.bpe.model=$($sha['sentencepiece.bpe.model'])"

  $javaArgs = @(
    '-Xms256m', '-Xmx1g', '-XX:MaxDirectMemorySize=512m', '-XX:MaxMetaspaceSize=256m',
    '-XX:+ExitOnOutOfMemoryError', '-Djava.awt.headless=true', '--enable-native-access=ALL-UNNAMED',
    ('-Djingembed.model.dir=' + $repo + '\.models'),
    '-Djingembed.model.repo=a-ivanovitch/bge-m3-onnx',
    ('-Djingembed.model.file=' + $mfile),
    '-Djingembed.model.extra-files=model_fp32.onnx.data,tokenizer.json,sentencepiece.bpe.model',
    '-Djingembed.model.revision=4a0a20c57a639a00cc7e548bfac9e72ecb71db35',
    ('-Djingembed.model.expected-sha256=' + $pins),
    '-Djingembed.max-tokens=8192',
    '-Djingembed.max-chars=65536',
    ('-Dquarkus.http.port=' + $Port),
    '-jar', $jar
  )
  $serverOut = Join-Path $outDir 'server.out.log'
  $serverErr = Join-Path $outDir 'server.err.log'
  $server = Start-Process -FilePath 'java' -ArgumentList $javaArgs -WorkingDirectory $repo -PassThru `
    -RedirectStandardOutput $serverOut -RedirectStandardError $serverErr
  Log "serveur pid=$($server.Id), attente readiness (fp32 8192)..."

  $ready = $false
  $t0 = Get-Date
  while (((Get-Date) - $t0).TotalSeconds -lt 600) {
    if (-not (Get-Process -Id $server.Id -ErrorAction SilentlyContinue)) {
      throw "serveur mort avant readiness : $((Get-Content $serverErr -Tail 25 -ErrorAction SilentlyContinue) -join ' | ')"
    }
    $ho = Join-Path $outDir 'health.json'
    $code = Invoke-Fetch "http://127.0.0.1:$Port/v1/health" $ho
    if ($code -eq 0 -and (Test-Path $ho) -and ((Get-Content $ho -Raw) -match '"status":"ok"')) { $ready = $true; break }
    Start-Sleep -Seconds 3
  }
  if (-not $ready) { throw "serveur non pret apres 600 s" }
  $readyS = [math]::Round(((Get-Date) - $t0).TotalSeconds, 1)
  Log "ready en $readyS s"

  $probeJson = Join-Path $outDir 'probe-sparse-cap.json'
  $probeStdout = Join-Path $outDir 'probe.stdout.log'
  $probeStderr = Join-Path $outDir 'probe.stderr.log'
  $null = & node (Join-Path $scriptDir 'probe-sparse-cap.mjs') '--url', "http://127.0.0.1:$Port", '--json', $probeJson, '--label', 'f7c', '--corpus', $corpus, '--words', '4000' 1> $probeStdout 2> $probeStderr
  $code = $LASTEXITCODE
  Log ("[probe-sparse-cap] exit=" + $code)
  if ($code -ne 0) { throw ("probe KO : " + (((Get-Content $probeStderr -Encoding UTF8 -Tail 20 -ErrorAction SilentlyContinue) -join ' | '))) }
  $probe = Get-Content $probeJson -Raw -Encoding UTF8 | ConvertFrom-Json

  $meta = [ordered]@{
    generatedAt = (Get-Date -Format o)
    startedAt = $started.ToString('o')
    hostname = $env:COMPUTERNAME
    machine = 'Ryzen 5 7520U / 16 Go / JDK 25 / Windows 10 / CPU only'
    port = $Port
    protocol = 'F7c : cap 2048 exercable - 4000 mots distincts reels (jing-corpus.json 12-08), fp32 renomme, max-tokens 8192, max-chars 65536'
    artifact = $jar
    artifactSha256 = (Get-FileHash $jar -Algorithm SHA256).Hash.ToLower()
    appJarSha256 = (Get-FileHash (Join-Path $repo 'target\quarkus-app\app\jing-embed-0.2.0-SNAPSHOT.jar') -Algorithm SHA256).Hash.ToLower()
    gitCommit = (git -C $repo rev-parse HEAD)
    readyS = $readyS
    probe = $probe
  }
  $meta | ConvertTo-Json -Depth 8 | Set-Content -Path (Join-Path $outDir 'meta.json') -Encoding utf8
  $status = 'CAMPAGNE-F7C-OK'
}
catch {
  $status = 'CAMPAGNE-FAILED: ' + $_.Exception.Message
  Log ("EXCEPTION: " + $_.Exception.Message)
}
finally {
  if ($server) {
    $p = Get-Process -Id $server.Id -ErrorAction SilentlyContinue
    if ($p -and $p.ProcessName -eq 'java') {
      Stop-Process -Id $server.Id -Force -ErrorAction SilentlyContinue
      Wait-Process -Id $server.Id -Timeout 15 -ErrorAction SilentlyContinue
      Log "serveur pid=$($server.Id) arrete (kill de SON pid uniquement)"
    }
  }
  if ($lockAcquired -and (Test-Path $lock)) { Remove-Item $lock -Force; Log 'verrou libere' }
  Start-Sleep -Seconds 2
  $portFree = -not (Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue)
  $javaCount = (Get-Process java -ErrorAction SilentlyContinue | Measure-Object).Count
  $lockGone = -not (Test-Path $lock)
  Log "hygiene finale: port $Port libre=$portFree java=$javaCount verrou absent=$lockGone"
  Add-Content -Path (Join-Path $outDir 'campagne.log') -Encoding utf8 -Value ('STATUT FINAL: ' + $status)
  Write-Output ('STATUT FINAL: ' + $status)
}
