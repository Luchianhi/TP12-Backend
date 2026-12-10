#!/usr/bin/env bash
# LAB12 - Réinitialise la table products (étapes 12 et 16).
# Vide la table, remet l'auto-incrément à 1 et réinsère les 3 produits de init.sql.
# Usage (depuis la racine lab12/) : ./scripts/reset_db.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONTAINER="${MYSQL_CONTAINER:-mysql_lab}"
DB_NAME="${DB_NAME:-products_db}"
DB_PASS="${DB_PASSWORD:-root}"

echo ">> Réinitialisation de ${DB_NAME}.products dans ${CONTAINER}"
docker exec -i "$CONTAINER" mysql -uroot -p"$DB_PASS" "$DB_NAME" -e "DROP TABLE IF EXISTS products;"
docker exec -i "$CONTAINER" mysql -uroot -p"$DB_PASS" "$DB_NAME" < "$SCRIPT_DIR/init.sql"
docker exec -i "$CONTAINER" mysql -uroot -p"$DB_PASS" "$DB_NAME" -e "SELECT COUNT(*) AS nb_produits FROM products;"
echo ">> Base réinitialisée."
