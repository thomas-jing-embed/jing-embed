# camp-mcp.ps1 — mission Champion 2026-12-20 (agent mesure) : sondes MCP (F9 DNS-rebinding +
# SECU MCP + F6 max-chars 16 K) sur le binaire GELE v0.2.3, config par defaut (loopback, sans
# jeton). UN leg dans UN appel pwsh. Verrou .bench-lock try/finally, kill de SON pid, hygiene.
param([int]$Port = 8858)
$ErrorActionPreference = 'Stop'
$repo = 'C:\Users\thoma\Projets\DeepSeekHarness\AppliDeFolie'
$base = "$repo\docs\verification-6-axes-2026-12-20"
$scriptDir = "$base\data\campagne"
$stamp = (Get-Date).ToString('yyyy-MM-ddTHHmmss')
$outDir = "$base\data\mcp-$stamp"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
$lock = Join-Path $repo '.bench-lock'
$jar = Join-Path $repo 'target\quarkus-app\quarkus-run.jar'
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
  Set-Content -Path $lock -Encoding utf8 -Value ("mesure MCP pid=$PID " + (Get-Date -Format o))
  $lockAcquired = $true
  $busy = Get-NetTCPConnection -LocalPort $Port -ErrorAction SilentlyContinue
  if ($busy) { throw "port $Port deja occupe : $busy" }
  if (-not (Test-Path $jar)) { throw "jar gele introuvable : $jar" }

  $javaArgs = @(
    '-Xms256m', '-Xmx1g', '-XX:MaxDirectMemorySize=512m', '-XX:MaxMetaspaceSize=256m',
    '-XX:+ExitOnOutOfMemoryError', '-Djava.awt.headless=true', '--enable-native-access=ALL-UNNAMED',
    ('-Djingembed.model.dir=' + $repo + '\.models'),
    ('-Dquarkus.http.port=' + $Port),
    '-jar', $jar
  )
  $serverOut = Join-Path $outDir 'server.out.log'
  $serverErr = Join-Path $outDir 'server.err.log'
  $server = Start-Process -FilePath 'java' -ArgumentList $javaArgs -WorkingDirectory $repo -PassThru `
    -RedirectStandardOutput $serverOut -RedirectStandardError $serverErr
  Log "serveur pid=$($server.Id), attente readiness..."

  $ready = $false
  $t0 = Get-Date
  while (((Get-Date) - $t0).TotalSeconds -lt 300) {
    if (-not (Get-Process -Id $server.Id -ErrorAction SilentlyContinue)) {
      throw "serveur mort avant readiness : $((Get-Content $serverErr -Tail 20 -ErrorAction SilentlyContinue) -join ' | ')"
    }
    $ho = Join-Path $outDir 'health.json'
    $code = Invoke-Fetch "http://127.0.0.1:$Port/v1/health" $ho
    if ($code -eq 0 -and (Test-Path $ho) -and ((Get-Content $ho -Raw) -match '"status":"ok"')) { $ready = $true; break }
    Start-Sleep -Seconds 2
  }
  if (-not $ready) { throw "serveur non pret apres 300 s" }
  $readyS = [math]::Round(((Get-Date) - $t0).TotalSeconds, 1)
  Log "ready en $readyS s"

  $probeJson = Join-Path $outDir 'probes-mcp.json'
  $probeStdout = Join-Path $outDir 'probes-mcp.stdout.log'
  $probeStderr = Join-Path $outDir 'probes-mcp.stderr.log'
  $null = & node (Join-Path $scriptDir 'probes-mcp.mjs') '--url', "http://127.0.0.1:$Port", '--json', $probeJson 1> $probeStdout 2> $probeStderr
  $code = $LASTEXITCODE
  Log ("[probes-mcp] exit=" + $code)
  if ($code -ne 0) { throw ("probes-mcp KO : " + (((Get-Content $probeStderr -Encoding UTF8 -Tail 20 -ErrorAction SilentlyContinue) -join ' | '))) }
  $probe = Get-Content $probeJson -Raw -Encoding UTF8 | ConvertFrom-Json

  $meta = [ordered]@{
    generatedAt = (Get-Date -Format o)
    startedAt = $started.ToString('o')
    hostname = $env:COMPUTERNAME
    machine = 'Ryzen 5 7520U / 16 Go / JDK 25 / Windows 10 / CPU only'
    port = $Port
    protocol = 'probes-mcp.mjs (initialize evil/localhost/sans Origin + tools/call embed 16385 chars + temoin court) - binaire GELE, config par defaut (loopback, sans jeton)'
    artifact = $jar
    artifactSha256 = (Get-FileHash $jar -Algorithm SHA256).Hash.ToLower()
    appJarSha256 = (Get-FileHash (Join-Path $repo 'target\quarkus-app\app\jing-embed-0.2.0-SNAPSHOT.jar') -Algorithm SHA256).Hash.ToLower()
    gitCommit = (git -C $repo rev-parse HEAD)
    readyS = $readyS
    probe = $probe
  }
  $meta | ConvertTo-Json -Depth 8 | Set-Content -Path (Join-Path $outDir 'meta.json') -Encoding utf8
  $status = 'CAMPAGNE-MCP-OK'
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
