# LAB12 - Équivalent PowerShell de run_scenarios.sh (Windows)
# Usage (depuis la racine lab12\) :
#   .\scripts\run_scenarios.ps1                         # tout (environ 30 min)
#   .\scripts\run_scenarios.ps1 -Apis spring -Scenarios 010
param(
  [string[]]$Apis = @("spring", "express", "laravel"),
  [string[]]$Scenarios = @("010", "050", "100", "200"),
  [string]$JMeter = "jmeter.bat"   # nom de l'exécutable JMeter sous Windows
)
$ErrorActionPreference = "Stop"
Set-Location (Join-Path $PSScriptRoot "..")

$ports     = @{ spring = 8080; express = 3000; laravel = 8000 }
$durations = @{ "010" = 60; "050" = 120; "100" = 180; "200" = 240 }
$files     = @{
  "010" = "jmeter/scenarios/scenario_010_get_post.jmx"
  "050" = "jmeter/scenarios/scenario_050_put.jmx"
  "100" = "jmeter/scenarios/scenario_100_delete.jmx"
  "200" = "jmeter/scenarios/scenario_200_post.jmx"
}

New-Item -ItemType Directory -Force results, reports | Out-Null
if (-not (Test-Path results/stats.csv)) {
  "api;scenario;container;cpu;mem;net_io;block_io" | Out-File -Encoding utf8 results/stats.csv
}

foreach ($api in $Apis) {
  foreach ($scn in $Scenarios) {
    $port = $ports[$api]
    $jtl = "results/${api}_${scn}.jtl"
    $log = "results/${api}_${scn}.log"
    $report = "reports/${api}_${scn}"
    Write-Host "=== $api (port $port) - scénario $scn utilisateurs ==="

    # Vérification : l'API doit répondre, sinon JMeter ne mesurerait que des refus de connexion
    try {
      Invoke-WebRequest -UseBasicParsing -TimeoutSec 30 "http://localhost:$port/api/products" | Out-Null
    } catch {
      Write-Host "!! $api ne répond pas sur le port $port : scénario $scn ignoré." -ForegroundColor Red
      Write-Host "   Démarrer les API (docker compose up -d) puis relancer ce scénario." -ForegroundColor Red
      continue
    }

    & (Join-Path $PSScriptRoot "reset_db.ps1")
    Remove-Item -Recurse -Force $jtl, $report -ErrorAction SilentlyContinue

    $jm = Start-Process -FilePath $JMeter -NoNewWindow -PassThru `
      -ArgumentList "-n", "-t", $files[$scn], "-Jport=$port", "-l", $jtl, "-j", $log

    Start-Sleep -Seconds ($durations[$scn] / 2)
    docker stats --no-stream --format "{{.Container}};{{.CPUPerc}};{{.MemUsage}};{{.NetIO}};{{.BlockIO}}" `
      spring_app express_app laravel_app mysql_lab |
      ForEach-Object { "$api;$scn;$_" } | Out-File -Append -Encoding utf8 results/stats.csv

    $jm.WaitForExit()
    & $JMeter -g $jtl -o $report
    Write-Host ">> Rapport : $report/index.html"
  }
}
Write-Host ">> Terminé. Résultats dans results\ et reports\"
