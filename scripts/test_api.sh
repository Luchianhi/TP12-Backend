#!/usr/bin/env bash
# LAB12 - Test fonctionnel des 5 routes CRUD sur une ou plusieurs API (GUIDE_TESTS.md, T09).
# Le produit créé par le POST est ensuite modifié (PUT) puis supprimé (DELETE) :
# la table retrouve ses 3 produits initiaux à la fin du test.
# Usage (depuis la racine lab12/) :
#   bash scripts/test_api.sh                 # spring, express et laravel
#   bash scripts/test_api.sh express         # une seule API
set -u

declare -A PORTS=( [spring]=8080 [express]=3000 [laravel]=8000 )
APIS=${*:-spring express laravel}
HOST=${HOST:-localhost}
TOTAL_FAIL=0
BODY=$(mktemp)
trap 'rm -f "$BODY"' EXIT

check() { # check <libellé> <code attendu> <code obtenu>
  if [ "$2" = "$3" ]; then
    printf "  %-34s attendu %s  obtenu %s  OK\n" "$1" "$2" "$3"
  else
    printf "  %-34s attendu %s  obtenu %s  ECHEC\n" "$1" "$2" "$3"
    FAIL=$((FAIL + 1))
  fi
}

for api in $APIS; do
  port=${PORTS[$api]:-}
  if [ -z "$port" ]; then echo "API inconnue : $api (spring | express | laravel)"; exit 2; fi
  base="http://${HOST}:${port}/api/products"
  FAIL=0
  echo "=== ${api} (${base}) ==="

  code=$(curl -s -m 30 -o "$BODY" -w '%{http_code}' "$base")
  check "GET    /api/products" 200 "$code"
  [ "$code" = 200 ] && echo "  -> $(grep -o '"id"' "$BODY" | wc -l | tr -d ' ') produit(s) renvoyé(s)"

  code=$(curl -s -m 30 -o /dev/null -w '%{http_code}' "$base/1")
  check "GET    /api/products/1" 200 "$code"

  code=$(curl -s -m 30 -o "$BODY" -w '%{http_code}' -X POST \
    -H 'Content-Type: application/json' -H 'Accept: application/json' \
    -d '{"name":"Test Prod","price":12.34}' "$base")
  check "POST   /api/products" 201 "$code"
  new_id=""
  [ "$code" = 201 ] && new_id=$(grep -o '"id":[0-9]*' "$BODY" | head -1 | cut -d: -f2)
  echo "  -> produit créé : id=${new_id:-?}"

  code=$(curl -s -m 30 -o /dev/null -w '%{http_code}' -X PUT \
    -H 'Content-Type: application/json' -H 'Accept: application/json' \
    -d '{"name":"Updated Prod","price":20.00}' "$base/${new_id:-0}")
  check "PUT    /api/products/${new_id:-?}" 200 "$code"

  code=$(curl -s -m 30 -o /dev/null -w '%{http_code}' -X DELETE -H 'Accept: application/json' "$base/${new_id:-0}")
  check "DELETE /api/products/${new_id:-?}" 204 "$code"

  code=$(curl -s -m 30 -o /dev/null -w '%{http_code}' -H 'Accept: application/json' "$base/999999")
  check "GET    /api/products/999999" 404 "$code"

  if [ "$FAIL" -eq 0 ]; then echo "  RESULTAT ${api} : 6/6 OK"; else echo "  RESULTAT ${api} : ${FAIL} échec(s)"; fi
  TOTAL_FAIL=$((TOTAL_FAIL + FAIL))
  echo
done

exit $TOTAL_FAIL
