# LAB12 - Test fonctionnel des 5 routes CRUD (GUIDE_TESTS.md, T09) - PowerShell 5.1 et 7
# Le produit créé par le POST est ensuite modifié (PUT) puis supprimé (DELETE) :
# la table retrouve ses 3 produits initiaux à la fin du test.
# Usage (depuis la racine lab12\) :
#   .\scripts\test_api.ps1                    # spring, express et laravel
#   .\scripts\test_api.ps1 -Apis express      # une seule API
param(
  [string[]]$Apis = @("spring", "express", "laravel"),
  [string]$HostName = "localhost"
)
$ports = @{ spring = 8080; express = 3000; laravel = 8000 }
$totalFail = 0

function Invoke-Lab12 {
  param([string]$Method, [string]$Url, [string]$Body)
  $params = @{
    Method          = $Method
    Uri             = $Url
    UseBasicParsing = $true
    Headers         = @{ Accept = "application/json" }
    TimeoutSec      = 30          # la JVM Spring (0.5 CPU) est lente sur la 1re exécution de chaque route
  }
  if ($Body) { $params.Body = $Body; $params.ContentType = "application/json" }
  try {
    $r = Invoke-WebRequest @params
    return @{ Code = [int]$r.StatusCode; Content = $r.Content }
  } catch {
    $resp = $_.Exception.Response
    if ($resp) { return @{ Code = [int]$resp.StatusCode; Content = "" } }
    # Aucune réponse HTTP (API arrêtée, connexion coupée, délai dépassé) : on affiche la cause
    Write-Host "    ! $Method $Url : $($_.Exception.Message)" -ForegroundColor Yellow
    return @{ Code = 0; Content = "" }
  }
}

function Test-Step {
  param([string]$Label, [int]$Expected, [int]$Actual)
  $ok = $Expected -eq $Actual
  $status = if ($ok) { "OK" } else { "ECHEC" }
  $color = if ($ok) { "Green" } else { "Red" }
  Write-Host ("  {0,-34} attendu {1}  obtenu {2}  " -f $Label, $Expected, $Actual) -NoNewline
  Write-Host $status -ForegroundColor $color
  if (-not $ok) { $script:fail++ }
}

foreach ($api in $Apis) {
  if (-not $ports.ContainsKey($api)) { Write-Host "API inconnue : $api (spring | express | laravel)"; exit 2 }
  $base = "http://${HostName}:$($ports[$api])/api/products"
  $script:fail = 0
  Write-Host "=== $api ($base) ===" -ForegroundColor Cyan

  $r = Invoke-Lab12 GET $base
  Test-Step "GET    /api/products" 200 $r.Code
  if ($r.Code -eq 200) {
    # Parenthèses : sous PowerShell 5.1, ConvertFrom-Json renvoie le tableau comme un seul objet
    $count = (($r.Content | ConvertFrom-Json) | Measure-Object).Count
    Write-Host "  -> $count produit(s) renvoyé(s)"
  }

  $r = Invoke-Lab12 GET "$base/1"
  Test-Step "GET    /api/products/1" 200 $r.Code

  $r = Invoke-Lab12 POST $base '{"name":"Test Prod","price":12.34}'
  Test-Step "POST   /api/products" 201 $r.Code
  $newId = if ($r.Code -eq 201) { ($r.Content | ConvertFrom-Json).id } else { 0 }
  Write-Host "  -> produit créé : id=$newId"

  $r = Invoke-Lab12 PUT "$base/$newId" '{"name":"Updated Prod","price":20.00}'
  Test-Step "PUT    /api/products/$newId" 200 $r.Code

  $r = Invoke-Lab12 DELETE "$base/$newId"
  Test-Step "DELETE /api/products/$newId" 204 $r.Code

  $r = Invoke-Lab12 GET "$base/999999"
  Test-Step "GET    /api/products/999999" 404 $r.Code

  if ($script:fail -eq 0) {
    Write-Host "  RESULTAT $api : 6/6 OK" -ForegroundColor Green
  } else {
    Write-Host "  RESULTAT $api : $($script:fail) échec(s)" -ForegroundColor Red
  }
  $totalFail += $script:fail
  Write-Host ""
}
exit $totalFail
