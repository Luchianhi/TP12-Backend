# LAB12 - Équivalent PowerShell de reset_db.sh (Windows sans Git Bash)
# Usage (depuis la racine lab12\) : .\scripts\reset_db.ps1
$ErrorActionPreference = "Stop"
$container = if ($env:MYSQL_CONTAINER) { $env:MYSQL_CONTAINER } else { "mysql_lab" }
$db        = if ($env:DB_NAME) { $env:DB_NAME } else { "products_db" }
$pass      = if ($env:DB_PASSWORD) { $env:DB_PASSWORD } else { "root" }
$initSql   = Join-Path $PSScriptRoot "init.sql"

Write-Host ">> Réinitialisation de $db.products dans $container"
docker exec -i $container mysql -uroot "-p$pass" $db -e "DROP TABLE IF EXISTS products;"
Get-Content $initSql -Raw | docker exec -i $container mysql -uroot "-p$pass" $db
docker exec -i $container mysql -uroot "-p$pass" $db -e "SELECT COUNT(*) AS nb_produits FROM products;"
Write-Host ">> Base réinitialisée."
