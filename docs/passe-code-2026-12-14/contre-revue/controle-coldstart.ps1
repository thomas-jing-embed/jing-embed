# Contre-revue finale 2026-12-14/15 : mesure de contrôle indépendante (cold start + premier appel + mémoire au repos)
# Règles : verrou .bench-lock try/finally ; kill de SON PID seulement ; jamais de build pendant le serveur.
$ErrorActionPreference = 'Continue'
$root = 'C:\Users\thoma\Projets\DeepSeekHarness\AppliDeFolie'
$outDir = Join-Path $root 'docs\passe-code-2026-12-14\contre-revue'
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
$lock = Join-Path $root '.bench-lock'
if (Test-Path $lock) { Write-Output 'LOCK-PRESENT'; exit 2 }
Set-Content -Path $lock -Value ('contre-revue ' + (Get-Date -Format o))

$flags = @('-Xms256m','-Xmx1g','-XX:MaxDirectMemorySize=512m','-XX:MaxMetaspaceSize=256m',
  '-XX:+ExitOnOutOfMemoryError','-Djava.awt.headless=true','--enable-native-access=ALL-UNNAMED',
  "-Djingembed.model.dir=$root\.models",'-Dquarkus.http.port=8858','-jar',"$root\target\quarkus-app\quarkus-run.jar")
$p = Start-Process -FilePath 'java' -ArgumentList $flags -PassThru -WindowStyle Hidden `
  -RedirectStandardOutput (Join-Path $outDir 'server.out.log') `
  -RedirectStandardError  (Join-Path $outDir 'server.err.log')
$started = Get-Date
$readyAt = $null
try {
  for ($i=0; $i -lt 180; $i++) {
    Start-Sleep -Milliseconds 500
    try {
      $h = Invoke-WebRequest -Uri 'http://127.0.0.1:8858/v1/healthz' -TimeoutSec 3 -UseBasicParsing
      if ($h.StatusCode -eq 200) { $readyAt = Get-Date; break }
    } catch {}
  }
  if ($null -eq $readyAt) { Write-Output 'SERVER-NOT-READY'; exit 3 }
  $coldMs = [math]::Round(($readyAt - $started).TotalMilliseconds)

  $proc = Get-Process -Id $p.Id
  $idleWS = $proc.WorkingSet64; $idlePrivate = $proc.PrivateMemorySize64

  $body = '{"input":"bonjour le monde","model":"bge-m3"}'
  $t0 = Get-Date
  try { $r1 = Invoke-WebRequest -Uri 'http://127.0.0.1:8858/v1/embeddings' -Method Post -ContentType 'application/json' -Body $body -TimeoutSec 30 -UseBasicParsing } catch { $r1 = $null }
  $ms1 = [math]::Round(((Get-Date) - $t0).TotalMilliseconds)
  Start-Sleep -Milliseconds 300
  $t0 = Get-Date
  try { $r2 = Invoke-WebRequest -Uri 'http://127.0.0.1:8858/v1/embeddings' -Method Post -ContentType 'application/json' -Body $body -TimeoutSec 30 -UseBasicParsing } catch { $r2 = $null }
  $ms2 = [math]::Round(((Get-Date) - $t0).TotalMilliseconds)

  $out = [ordered]@{
    generatedAt = (Get-Date -Format o)
    hostname = $env:COMPUTERNAME
    artifact = "$root\target\quarkus-app\quarkus-run.jar"
    gitHead = (git -C $root rev-parse HEAD)
    javaArgs = ($flags -join ' ')
    coldStartMs = $coldMs
    idleWorkingSetMB = [math]::Round($idleWS/1MB,1)
    idlePrivateMB = [math]::Round($idlePrivate/1MB,1)
    firstShortRequestMs = $ms1
    firstShortStatus = if ($r1) { $r1.StatusCode } else { 'ERROR' }
    secondShortRequestMs = $ms2
    secondShortStatus = if ($r2) { $r2.StatusCode } else { 'ERROR' }
  }
  $out | ConvertTo-Json | Set-Content -Path (Join-Path $outDir 'controle-coldstart.json') -Encoding UTF8
  Write-Output ("RESULT coldMs=" + $coldMs + " idleWS_MB=" + $out.idleWorkingSetMB + " idlePrivate_MB=" + $out.idlePrivateMB + " firstMs=" + $ms1 + " firstStatus=" + $out.firstShortStatus + " secondMs=" + $ms2 + " secondStatus=" + $out.secondShortStatus)
} finally {
  if ($p -and -not $p.HasExited) { Stop-Process -Id $p.Id -Force }
  Remove-Item -Path $lock -Force -ErrorAction SilentlyContinue
}
