# campagne.ps1 -- campagne de mesure Jing-Embed (session FLASH, 2026-12-13).
# REGLE D'OR : auto-contenue en UN appel (verrou .bench-lock, serveur, mesures, kill de SON PID,
# liberation du verrou dans finally). Jamais de build ici, jamais Get-Process java | Stop-Process.
#
# Modes :
#   smoke  : smoke-v022.mjs (contrat API v0.2.2)                               ~2 min
#   dense  : matrice S1/S2/S3 x3 (scripts/bench.js v2 inchange) + RSS S2     ~15 min
#   heads  : latence + payloads sparse/colbert (bench-head.mjs) x3           ~15 min
#   memory : bornes memoire v0.3 sous charge (stress-memory.mjs) + RSS       ~12 min
#
# Usage :
#   powershell -ExecutionPolicy Bypass -File campagne.ps1 -Mode smoke -Artifact quarkus
#   ... -Mode dense -Artifact quarkus -Reps 3
#   ... -Mode heads -Artifact quarkus
#   ... -Mode memory -Artifact quarkus
#
param(
  [Parameter(Mandatory = $true)][ValidateSet('smoke', 'dense', 'heads', 'memory', 'memclean')][string]$Mode,
  [ValidateSet('quarkus', 'uberjar')][string]$Artifact = 'quarkus',
  [int]$Port = 8858,
  [int]$Reps = 3,
  # Decoupage des campagnes (les jobs longs sont suspendus entre deux tours : on garde
  # chaque appel sous ~7 min, serveur relance a chaque tranche).
  [string]$Scenarios = 's1,s2,s3',
  [string]$Heads = 'sparse,multivector',
  [string]$Texts = 'short,long',
  # Tete : open-loop 3 req/s par defaut ; -Sequential pour les textes longs dont le
  # cout par requete depasse la capacite (mesure du cout reel par document).
  [switch]$Sequential,
  [int]$HeadRequests = 120,
  [int]$HeadWarmup = 50
)
$ErrorActionPreference = 'Stop'

$repo = Split-Path (Split-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) -Parent) -Parent
$flash = Join-Path $repo 'docs\passe-nuit-excellence-2026-12-13\flash'
$lock = Join-Path $repo '.bench-lock'
$url = "http://127.0.0.1:$Port/v1/embeddings"
$healthUrl = "http://127.0.0.1:$Port/v1/health"

if ($Artifact -eq 'uberjar') {
  $artifactPath = Join-Path $repo 'target\jing-embed-0.2.0-SNAPSHOT-runner.jar'
  $artifactTag = 'uberjar'
} else {
  $artifactPath = Join-Path $repo 'target\quarkus-app\quarkus-run.jar'
  $artifactTag = 'quarkus-app'
}

# Dossier de sortie : data/<mode>-<artifact>/
$outDir = Join-Path $flash ("data\" + $Mode + "-" + $artifactTag)
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

Set-Location $repo
if (-not (Test-Path (Join-Path $repo 'scripts\bench.js'))) { throw "ASSERTION: pas la racine du repo ($repo)" }
if (-not (Test-Path $artifactPath)) { throw "ASSERTION: artefact introuvable $artifactPath (build manquant)" }

function Log([string]$m) {
  $line = '[' + (Get-Date -Format o) + '] ' + $m
  Write-Output $line
  Add-Content -Path (Join-Path $outDir 'campagne.log') -Value $line -Encoding utf8
}

function Get-ServerProcess([int]$targetId) {
  return Get-Process -Id $targetId -ErrorAction SilentlyContinue
}

# Echantillonne le RSS du serveur pendant qu'un processus node tourne (pas de Start-Job :
# les runspaces/jobs utilisent des named pipes bloques sous sandbox). Retourne les sommets.
function Sample-ServerWhileNode([int]$serverId, [int]$nodeId, [string]$csvPath) {
  $rows = New-Object System.Collections.Generic.List[string]
  $rows.Add('timestamp,workingSetBytes,privateBytes,pagedBytes') | Out-Null
  while ($true) {
    $n = Get-Process -Id $nodeId -ErrorAction SilentlyContinue
    if (-not $n) { break }
    $s = Get-ServerProcess $serverId
    if ($s) {
      $rows.Add((Get-Date -Format o) + ',' + $s.WorkingSet64 + ',' + $s.PrivateMemorySize64 + ',' + $s.PagedMemorySize64) | Out-Null
    }
    Start-Sleep -Milliseconds 400
  }
  Set-Content -Path $csvPath -Value $rows -Encoding utf8
  $ws = @(); $pv = @()
  foreach ($r in $rows.GetRange(1, $rows.Count - 1)) {
    if (-not $r) { continue }
    $parts = $r.Split(',')
    if ($parts.Count -ge 3) {
      $ws += [int64]$parts[1]
      $pv += [int64]$parts[2]
    }
  }
  $peakWs = if ($ws.Count) { ($ws | Measure-Object -Maximum).Maximum } else { 0 }
  $peakPv = if ($pv.Count) { ($pv | Measure-Object -Maximum).Maximum } else { 0 }
  return [pscustomobject]@{ samples = $ws.Count; peakWorkingSet = $peakWs; peakPrivate = $peakPv }
}

function Read-JsonOutput([string]$outFile, [string]$errFile, [string]$label) {
  # PowerShell 5.1 : ExitCode d'un Start-Process avec redirections reste vide -> la preuve
  # de succes est le JSON de sortie (ecrit atomiquement en fin de script node).
  if (-not (Test-Path $outFile)) { throw "$label : JSON absent ($outFile)" }
  $raw = Get-Content $outFile -Raw -Encoding utf8
  if (-not $raw) { throw "$label : JSON vide ($outFile)" }
  try { return ($raw | ConvertFrom-Json) } catch {
    $errText = if (Test-Path $errFile) { (Get-Content $errFile -Raw) } else { '' }
    throw "$label : JSON invalide ($($_.Exception.Message)). stderr: $errText"
  }
}

function Invoke-BenchJson([string]$name, [string[]]$benchArgs) {
  # Lance scripts/bench.js (instrument v2, NON modifie) en process separe, echantillonne le RSS.
  $outFile = Join-Path $outDir ($name + '.json')
  $errFile = Join-Path $outDir ($name + '.err.log')
  $csvFile = Join-Path $outDir ($name + '-rss.csv')
  $argList = @('scripts/bench.js', '--url', $url) + $benchArgs + @('--json')
  $nodeProc = Start-Process -FilePath 'node' -ArgumentList $argList -WorkingDirectory $repo -PassThru `
    -RedirectStandardOutput $outFile -RedirectStandardError $errFile
  $rss = Sample-ServerWhileNode $global:serverPid $nodeProc.Id $csvFile
  $nodeProc.WaitForExit()
  $j = Read-JsonOutput $outFile $errFile "bench $name"
  if (-not $j.PSObject.Properties['measuredAll'] -or $j.measuredAll -lt 1) {
    throw "bench $name : aucune mesure (measuredAll=$($j.measuredAll))"
  }
  Add-Content -Path (Join-Path $outDir 'campagne.log') -Encoding utf8 -Value ('  RSS pic: WS=' + [math]::Round($rss.peakWorkingSet / 1MB, 1) + ' Mo, private=' + [math]::Round($rss.peakPrivate / 1MB, 1) + ' Mo (' + $rss.samples + ' echantillons)')
  return [pscustomobject]@{ json = $j; rss = $rss; outFile = $outFile }
}

function Invoke-HeadJson([string]$name, [string]$head, [string]$text, [int]$rate, [int]$requests, [int]$warmup, [bool]$sequential) {
  $outFile = Join-Path $outDir ($name + '.json')
  $errFile = Join-Path $outDir ($name + '.err.log')
  $csvFile = Join-Path $outDir ($name + '-rss.csv')
  $script = Join-Path $flash 'scripts\bench-head.mjs'
  $argList = @($script, '--url', $url, '--head', $head, '--text', $text, '--requests', $requests, '--warmup', $warmup, '--out', $outFile)
  if ($sequential) { $argList += '--sequential' } else { $argList += @('--rate', $rate) }
  $nodeProc = Start-Process -FilePath 'node' -ArgumentList $argList -WorkingDirectory $repo -PassThru `
    -RedirectStandardOutput (Join-Path $outDir ($name + '.stdout.log')) -RedirectStandardError $errFile
  $rss = Sample-ServerWhileNode $global:serverPid $nodeProc.Id $csvFile
  $nodeProc.WaitForExit()
  $j = Read-JsonOutput $outFile $errFile "heads $name"
  if (-not $j.PSObject.Properties['measuredAll'] -or $j.measuredAll -lt 1) {
    throw "heads $name : aucune mesure (measuredAll=$($j.measuredAll))"
  }
  Add-Content -Path (Join-Path $outDir 'campagne.log') -Encoding utf8 -Value ('  RSS pic: WS=' + [math]::Round($rss.peakWorkingSet / 1MB, 1) + ' Mo (' + $rss.samples + ' echantillons)')
  return [pscustomobject]@{ json = $j; rss = $rss; outFile = $outFile }
}

$server = $null
$lockAcquired = $false
$status = 'NON-EXECUTEE'
$started = Get-Date

try {
  if (Test-Path $lock) {
    $holder = Get-Content $lock -Raw
    $status = 'CAMPAGNE-FAILED: bench-lock detenu'
    throw "verrou .bench-lock deja detenu : $holder"
  }
  Set-Content -Path $lock -Encoding utf8 -Value ("campagne flash mode=$Mode artifact=$Artifact pid=$PID " + (Get-Date -Format o))
  $lockAcquired = $true
  Log "verrou acquis (pid=$PID) mode=$Mode artifact=$Artifact"

  $busy = Get-NetTCPConnection -LocalPort $Port -ErrorAction SilentlyContinue
  if ($busy) { throw "port $Port deja occupe : $busy" }

  # JVM flags = celles du launcher jpackage de production (release.yml).
  $javaArgs = @(
    '-Xms256m', '-Xmx1g', '-XX:MaxDirectMemorySize=512m', '-XX:MaxMetaspaceSize=256m',
    '-XX:+ExitOnOutOfMemoryError', '-Djava.awt.headless=true', '--enable-native-access=ALL-UNNAMED',
    ('-Djingembed.model.dir=' + $repo + '\.models'),
    ('-Dquarkus.http.port=' + $Port),
    '-jar', $artifactPath
  )
  $serverOut = Join-Path $outDir 'server.out.log'
  $serverErr = Join-Path $outDir 'server.err.log'
  $server = Start-Process -FilePath 'java' -ArgumentList $javaArgs -WorkingDirectory $repo -PassThru `
    -RedirectStandardOutput $serverOut -RedirectStandardError $serverErr
  $global:serverPid = $server.Id
  Log "serveur demarre pid=$($server.Id) ($artifactTag), attente du modele..."

  $ready = $false
  $t0 = Get-Date
  while (((Get-Date) - $t0).TotalSeconds -lt 300) {
    if (-not (Get-ServerProcess $server.Id)) {
      $tail = if (Test-Path $serverErr) { Get-Content $serverErr -Tail 30 | Out-String } else { '' }
      throw "serveur mort avant readiness. stderr: $tail"
    }
    try {
      $h = Invoke-RestMethod -Uri $healthUrl -TimeoutSec 4
      if ($h.status -eq 'ok') { $ready = $true; break }
    } catch { }
    Start-Sleep -Seconds 2
  }
  if (-not $ready) { throw "serveur non pret apres 300 s" }
  Log ("modele pret en " + [math]::Round(((Get-Date) - $t0).TotalSeconds, 1) + " s")

  $meta = [ordered]@{
    generatedAt = (Get-Date -Format o)
    mode = $Mode
    artifact = $artifactTag
    artifactPath = $artifactPath
    artifactSha256 = (Get-FileHash $artifactPath -Algorithm SHA256).Hash.ToLower()
    java = (cmd /c "java -version 2>&1" | Select-Object -First 1)
    javaArgs = ($javaArgs -join ' ')
    port = $Port
    url = $url
    gitCommit = (git rev-parse HEAD)
    hostname = $env:COMPUTERNAME
    repo = $repo
  }

  if ($Mode -eq 'smoke') {
    $smokeOut = Join-Path $outDir 'smoke-v022.json'
    $nodeProc = Start-Process -FilePath 'node' -ArgumentList @((Join-Path $flash 'scripts\smoke-v022.mjs'), '--url', ("http://127.0.0.1:$Port"), '--out', $smokeOut) -WorkingDirectory $repo -PassThru `
      -RedirectStandardOutput (Join-Path $outDir 'smoke.stdout.log') -RedirectStandardError (Join-Path $outDir 'smoke.err.log')
    $rss = Sample-ServerWhileNode $global:serverPid $nodeProc.Id (Join-Path $outDir 'smoke-rss.csv')
    $nodeProc.WaitForExit()
    $smokeJson = Read-JsonOutput $smokeOut (Join-Path $outDir 'smoke.err.log') 'smoke'
    Log ("smoke pass=" + $smokeJson.pass + " failures=" + $smokeJson.failures)
    Get-Content (Join-Path $outDir 'smoke.stdout.log') -Tail 40 | ForEach-Object { Log ("  " + $_) }
    if (-not $smokeJson.pass) { throw "smoke KO (failures=$($smokeJson.failures))" }
    $meta.rssPeakWorkingSet = $rss.peakWorkingSet
    $meta.rssPeakPrivate = $rss.peakPrivate
  }

  if ($Mode -eq 'dense') {
    # Pre-chauffe : un lot plein 16c x 64 (comme la campagne du 2026-12-09), sans mesure.
    $warm = Invoke-BenchJson 'prechauffe-16c64' @('--concurrency', '16', '--requests', '64', '--warmup', '0')
    Log "prechauffe OK (ok=$($warm.json.measuredOk)/$($warm.json.measuredAll))"
    Start-Sleep -Seconds 5

    $metaTag = ($Scenarios -replace ',', '-')
    $scenarioList = @(
      @{ id = 's1'; args = @('--open-loop', '--rate', '3', '--requests', '120') },
      @{ id = 's2'; args = @('--concurrency', '16', '--requests', '512') },
      @{ id = 's3'; args = @('--open-loop', '--rate', '6', '--requests', '180') }
    )
    $wanted = $Scenarios.Split(',') | ForEach-Object { $_.Trim() }
    $scenarioList = $scenarioList | Where-Object { $wanted -contains $_.id }
    if (-not $scenarioList) { throw "aucun scenario valide dans '$Scenarios'" }
    $meta.runs = @()
    foreach ($s in $scenarioList) {
      for ($rep = 1; $rep -le $Reps; $rep++) {
        $name = "jing-$artifactTag-$($s.id)-rep$rep"
        $attempt = 0
        $done = $false
        while (-not $done -and $attempt -lt 3) {
          $attempt++
          Log "matrice $($s.id) rep $rep/$Reps (tentative $attempt/3)..."
          $r = Invoke-BenchJson $name $s.args
          $j = $r.json
          if ($j.maxDriftMs -le 50 -or $s.id -eq 's2') {
            Log ("  ok=" + $j.measuredOk + "/" + $j.measuredAll + " p50=" + $j.latenciesOkMs.p50 + " ms p99=" + $j.latenciesOkMs.p99 + " ms drift=" + $j.maxDriftMs + " ms")
            $meta.runs += [ordered]@{
              scenario = $s.id; rep = $rep; attempt = $attempt; file = $r.outFile
              ok = $j.measuredOk; all = $j.measuredAll; p50 = $j.latenciesOkMs.p50; p99 = $j.latenciesOkMs.p99
              goodput = $j.goodputTextsS; drift = $j.maxDriftMs
              peakWorkingSet = $r.rss.peakWorkingSet; peakPrivate = $r.rss.peakPrivate
            }
            $done = $true
          } else {
            Log "  drift $($j.maxDriftMs) ms > 50 -> run rejete (archive $name.json)"
            Move-Item -Force $r.outFile (Join-Path $outDir ($name + '-drift' + $attempt + '.json'))
            Start-Sleep -Seconds 60
          }
        }
        if (-not $done) { throw "drift > 50 ms sur 3 tentatives ($($s.id) rep $rep)" }
      }
    }
  }

  if ($Mode -eq 'heads') {
    $warm = Invoke-BenchJson 'prechauffe-16c64' @('--concurrency', '16', '--requests', '64', '--warmup', '0')
    Log "prechauffe OK (ok=$($warm.json.measuredOk)/$($warm.json.measuredAll))"
    Start-Sleep -Seconds 5
    $meta.runs = @()
    $cells = @(
      @{ head = 'sparse'; text = 'short' },
      @{ head = 'multivector'; text = 'short' },
      @{ head = 'sparse'; text = 'long' },
      @{ head = 'multivector'; text = 'long' }
    )
    $wantedHeads = $Heads.Split(',') | ForEach-Object { $_.Trim() }
    $wantedTexts = $Texts.Split(',') | ForEach-Object { $_.Trim() }
    $cells = $cells | Where-Object { ($wantedHeads -contains $_.head) -and ($wantedTexts -contains $_.text) }
    if (-not $cells) { throw "aucune cellule valide dans Heads='$Heads' Texts='$Texts'" }
    $metaTag = (($Heads -replace ',', '-') + '_' + ($Texts -replace ',', '-'))
    foreach ($cell in $cells) {
      for ($rep = 1; $rep -le $Reps; $rep++) {
        $name = "head-$($cell.head)-$($cell.text)-rep$rep"
        $attempt = 0
        $done = $false
        while (-not $done -and $attempt -lt 3) {
          $attempt++
          Log "tete $($cell.head)/$($cell.text) rep $rep/$Reps (tentative $attempt/3)..."
          $r = Invoke-HeadJson $name $cell.head $cell.text 3 $HeadRequests $HeadWarmup ([bool]$Sequential)
          $j = $r.json
          if ($j.maxDriftMs -le 50) {
            Log ("  ok=" + $j.measuredOk + "/" + $j.measuredAll + " p50=" + $j.latenciesOkMs.p50 + " ms p99=" + $j.latenciesOkMs.p99 + " ms drift=" + $j.maxDriftMs + " payload p50=" + $j.payloadBytes.p50 + " o max=" + $j.payloadBytes.max + " o")
            $meta.runs += [ordered]@{
              head = $cell.head; text = $cell.text; rep = $rep; attempt = $attempt; file = $r.outFile
              ok = $j.measuredOk; all = $j.measuredAll; p50 = $j.latenciesOkMs.p50; p99 = $j.latenciesOkMs.p99
              drift = $j.maxDriftMs; payloadP50 = $j.payloadBytes.p50; payloadMax = $j.payloadBytes.max
              tokensP50 = $j.tokensSeen.p50; sparseEntriesP50 = $j.sparseEntries.p50
              peakWorkingSet = $r.rss.peakWorkingSet
            }
            $done = $true
          } else {
            Log "  drift $($j.maxDriftMs) ms > 50 -> run rejete (archive $name.json)"
            Move-Item -Force $r.outFile (Join-Path $outDir ($name + '-drift' + $attempt + '.json'))
            Start-Sleep -Seconds 60
          }
        }
        if (-not $done) { throw "drift > 50 ms sur 3 tentatives ($($cell.head)/$($cell.text) rep $rep)" }
      }
    }
  }

  if ($Mode -eq 'memory') {
    $warm = Invoke-BenchJson 'prechauffe-16c64' @('--concurrency', '16', '--requests', '64', '--warmup', '0')
    Log "prechauffe OK (ok=$($warm.json.measuredOk)/$($warm.json.measuredAll))"
    Start-Sleep -Seconds 5
    $stressOut = Join-Path $outDir 'stress-memory.json'
    $nodeProc = Start-Process -FilePath 'node' -ArgumentList @((Join-Path $flash 'scripts\stress-memory.mjs'), '--url', ("http://127.0.0.1:$Port"), '--out', $stressOut) -WorkingDirectory $repo -PassThru `
      -RedirectStandardOutput (Join-Path $outDir 'stress.stdout.log') -RedirectStandardError (Join-Path $outDir 'stress.err.log')
    $rss = Sample-ServerWhileNode $global:serverPid $nodeProc.Id (Join-Path $outDir 'stress-rss.csv')
    $nodeProc.WaitForExit()
    $stressJson = Read-JsonOutput $stressOut (Join-Path $outDir 'stress.err.log') 'stress'
    Log ("stress termine : " + ($stressJson.scenarios.PSObject.Properties.Name -join ', ') + " | pic WS=" + [math]::Round($rss.peakWorkingSet / 1MB, 1) + " Mo private=" + [math]::Round($rss.peakPrivate / 1MB, 1) + " Mo")
    Get-Content (Join-Path $outDir 'stress.stdout.log') -Tail 60 | ForEach-Object { Log ("  " + $_) }
    $meta.rssPeakWorkingSet = $rss.peakWorkingSet
    $meta.rssPeakPrivate = $rss.peakPrivate
  }

  if ($Mode -eq 'memclean') {
    $metaTag = 'clean'
    $warm = Invoke-BenchJson 'prechauffe-16c64' @('--concurrency', '16', '--requests', '64', '--warmup', '0')
    Log "prechauffe OK (ok=$($warm.json.measuredOk)/$($warm.json.measuredAll))"
    Start-Sleep -Seconds 6
    $idle = Get-ServerProcess $server.Id
    $idleWs = if ($idle) { $idle.WorkingSet64 } else { 0 }
    $idlePv = if ($idle) { $idle.PrivateMemorySize64 } else { 0 }
    Log ("idle (modele charge, file vide) WS=" + [math]::Round($idleWs / 1MB, 1) + " Mo private=" + [math]::Round($idlePv / 1MB, 1) + " Mo")
    $cleanOut = Join-Path $outDir 'memory-clean.json'
    $nodeProc = Start-Process -FilePath 'node' -ArgumentList @((Join-Path $flash 'scripts\memory-clean.mjs'), '--url', ("http://127.0.0.1:$Port"), '--out', $cleanOut) -WorkingDirectory $repo -PassThru `
      -RedirectStandardOutput (Join-Path $outDir 'memclean.stdout.log') -RedirectStandardError (Join-Path $outDir 'memclean.err.log')
    $rss = Sample-ServerWhileNode $global:serverPid $nodeProc.Id (Join-Path $outDir 'memclean-rss.csv')
    $nodeProc.WaitForExit()
    $cleanJson = Read-JsonOutput $cleanOut (Join-Path $outDir 'memclean.err.log') 'memclean'
    $after = Get-ServerProcess $server.Id
    $afterWs = if ($after) { $after.WorkingSet64 } else { 0 }
    Log ("memclean termine | idle WS=" + [math]::Round($idleWs / 1MB, 1) + " Mo | pic WS=" + [math]::Round($rss.peakWorkingSet / 1MB, 1) + " Mo | private pic=" + [math]::Round($rss.peakPrivate / 1MB, 1) + " Mo | apres WS=" + [math]::Round($afterWs / 1MB, 1) + " Mo")
    Get-Content (Join-Path $outDir 'memclean.stdout.log') -Tail 80 | ForEach-Object { Log ("  " + $_) }
    $meta.idleWorkingSetBytes = $idleWs
    $meta.idlePrivateBytes = $idlePv
    $meta.rssPeakWorkingSet = $rss.peakWorkingSet
    $meta.rssPeakPrivate = $rss.peakPrivate
    $meta.afterWorkingSetBytes = $afterWs
    $meta.steps = $cleanJson.steps
  }

  $meta.finishedAt = (Get-Date -Format o)
  $meta.durationSeconds = [math]::Round(((Get-Date) - $started).TotalSeconds, 1)
  if (-not $metaTag) { $metaTag = 'all' }
  $meta | ConvertTo-Json -Depth 8 | Set-Content -Path (Join-Path $outDir ('meta-' + $metaTag + '.json')) -Encoding utf8
  $status = 'CAMPAGNE-OK'
}
catch {
  $status = 'CAMPAGNE-FAILED: ' + $_.Exception.Message
  Log ("EXCEPTION: " + $_.Exception.Message)
}
finally {
  if ($server) {
    $p = Get-ServerProcess $server.Id
    if ($p -and $p.ProcessName -eq 'java') {
      Stop-Process -Id $server.Id -Force -ErrorAction SilentlyContinue
      Wait-Process -Id $server.Id -Timeout 15 -ErrorAction SilentlyContinue
      Log "serveur pid=$($server.Id) arrete (kill de SON pid uniquement)"
    }
  }
  if ($lockAcquired -and (Test-Path $lock)) { Remove-Item $lock -Force; Log 'verrou libere' }
  Add-Content -Path (Join-Path $outDir 'campagne.log') -Encoding utf8 -Value ('STATUT FINAL: ' + $status)
  Write-Output ('STATUT FINAL: ' + $status)
}
