# smoke-v03.ps1 — smoke produit des 3 tetes v0.3 sur le MODELE REEL (int8 local).
# Auto-contenu : prepare le cache (copie locale), demarre le serveur, attend health,
# 3 appels (dense / sparse / multivector), kill du serveur par SON PID.
$ErrorActionPreference = 'Continue'
# TROIS niveaux au-dessus du script : tei -> passe-excellence -> docs -> racine.
$repo = Split-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) -Parent
Set-Location $repo
if (-not (Test-Path (Join-Path $repo 'target\quarkus-app\quarkus-run.jar'))) {
  throw "Assertion: quarkus-run.jar introuvable depuis $repo"
}
$src = "docs\passe-excellence-2026-12-10\data\introspection"
$modelDir = "docs\passe-excellence-2026-12-10\data\v03smoke"
$dst = Join-Path $modelDir "gpahal-bge-m3-onnx-int8"
New-Item -ItemType Directory -Force -Path $dst | Out-Null
Copy-Item "$src\model_quantized.onnx" $dst -Force
Copy-Item "$src\tokenizer.json" $dst -Force
Copy-Item "$src\sentencepiece.bpe.model" $dst -Force
$env:JINGEMBED_MODEL_DIR = (Resolve-Path $modelDir).Path
$env:QUARKUS_HTTP_PORT = '8858'
$p = Start-Process java -ArgumentList '-Xms256m','-Xmx1g','-XX:MaxDirectMemorySize=512m','-XX:MaxMetaspaceSize=256m','-jar','target\quarkus-app\quarkus-run.jar' -PassThru -WindowStyle Hidden
try {
  $ready = $false
  for ($i = 0; $i -lt 150; $i++) {
    try {
      $h = Invoke-WebRequest -Uri 'http://127.0.0.1:8858/v1/health' -UseBasicParsing -TimeoutSec 3
      if ($h.StatusCode -eq 200) { $ready = $true; break }
    } catch { }
    if ($p.HasExited) { Write-Output "SERVEUR MORT (exit $($p.ExitCode))"; break }
    Start-Sleep 2
  }
  if (-not $ready) { Write-Output "HEALTH-TIMEOUT"; exit 1 }

  $r1 = Invoke-WebRequest -Uri 'http://127.0.0.1:8858/v1/embeddings' -Method POST -ContentType 'application/json' `
    -Body '{"input":["Le modele bge-m3 calcule des embeddings."]}' -UseBasicParsing -TimeoutSec 180
  $j1 = $r1.Content | ConvertFrom-Json
  Write-Output "DENSE: status=$($r1.StatusCode) dim=$($j1.data[0].embedding.Count) tokens=$($j1.usage.prompt_tokens)"

  $r2 = Invoke-WebRequest -Uri 'http://127.0.0.1:8858/v1/embeddings' -Method POST -ContentType 'application/json' `
    -Body '{"input":["Le modele bge-m3 calcule des embeddings.","DeepSeek jingwei"],"encoding_format":"sparse"}' -UseBasicParsing -TimeoutSec 180
  $j2 = $r2.Content | ConvertFrom-Json
  $n0 = $j2.data[0].sparse.Count
  $croissant = $true
  for ($k = 1; $k -lt $n0; $k++) { if ($j2.data[0].sparse[$k].index -le $j2.data[0].sparse[$k-1].index) { $croissant = $false } }
  Write-Output "SPARSE: status=$($r2.StatusCode) entries0=$n0 croissant=$croissant first=index:$($j2.data[0].sparse[0].index) value:$($j2.data[0].sparse[0].value) entries1=$($j2.data[1].sparse.Count)"

  $r3 = Invoke-WebRequest -Uri 'http://127.0.0.1:8858/v1/embeddings' -Method POST -ContentType 'application/json' `
    -Body '{"input":["Le modele bge-m3 calcule des embeddings."],"encoding_format":"multivector"}' -UseBasicParsing -TimeoutSec 180
  $j3 = $r3.Content | ConvertFrom-Json
  Write-Output "MULTIVECTOR: status=$($r3.StatusCode) tokens=$($j3.data[0].tokens) vecs=$($j3.data[0].colbert.Count) dim=$($j3.data[0].colbert[0].Count)"

  Write-Output 'SMOKE-V03-OK'
}
finally {
  if (-not $p.HasExited) { Stop-Process -Id $p.Id -Force; Write-Output "serveur arrete (PID $($p.Id))" }
}
