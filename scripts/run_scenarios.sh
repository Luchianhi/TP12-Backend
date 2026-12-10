#!/usr/bin/env bash
# LAB12 - Enchaîne les 4 scénarios JMeter sur les 3 API (étapes 11 à 20).
# Pour chaque couple (API, scénario) :
#   1. réinitialise la base (reset_db.sh)
#   2. lance JMeter en mode non graphique (-n) -> .jtl + .log
#   3. prend un instantané "docker stats" à mi-parcours -> results/stats.csv
#   4. génère le rapport HTML (jmeter -g ... -o ...)
# Usage (depuis la racine lab12/) :
#   ./scripts/run_scenarios.sh                 # tout (environ 30 min)
#   ./scripts/run_scenarios.sh spring 010      # une API, un scénario
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
JMETER="${JMETER:-jmeter}"

declare -A PORTS=( [spring]=8080 [express]=3000 [laravel]=8000 )
declare -A DURATIONS=( [010]=60 [050]=120 [100]=180 [200]=240 )
declare -A FILES=(
  [010]=jmeter/scenarios/scenario_010_get_post.jmx
  [050]=jmeter/scenarios/scenario_050_put.jmx
  [100]=jmeter/scenarios/scenario_100_delete.jmx
  [200]=jmeter/scenarios/scenario_200_post.jmx
)

APIS=("${1:-spring express laravel}")
SCENARIOS=("${2:-010 050 100 200}")

mkdir -p results reports
[ -f results/stats.csv ] || echo "api;scenario;container;cpu;mem;net_io;block_io" > results/stats.csv

for api in ${APIS[@]}; do
  for scn in ${SCENARIOS[@]}; do
    port=${PORTS[$api]}
    jtl="results/${api}_${scn}.jtl"
    log="results/${api}_${scn}.log"
    report="reports/${api}_${scn}"
    echo "=============================================="
    echo ">> ${api} (port ${port}) - scénario ${scn} utilisateurs"
    echo "=============================================="

    # Vérification : l'API doit répondre, sinon JMeter ne mesurerait que des refus de connexion
    code=$(curl -s -m 30 -o /dev/null -w '%{http_code}' "http://localhost:${port}/api/products" || true)
    if [ "$code" != "200" ]; then
      echo "!! ${api} ne répond pas sur le port ${port} (code ${code}) : scénario ${scn} ignoré."
      echo "   Démarrer les API (docker compose up -d) puis relancer ce scénario."
      continue
    fi

    bash ./scripts/reset_db.sh
    rm -rf "$jtl" "$report"

    "$JMETER" -n -t "${FILES[$scn]}" -Jport="$port" -l "$jtl" -j "$log" &
    jm_pid=$!

    sleep $(( ${DURATIONS[$scn]} / 2 ))
    docker stats --no-stream \
      --format "{{.Container}};{{.CPUPerc}};{{.MemUsage}};{{.NetIO}};{{.BlockIO}}" \
      spring_app express_app laravel_app mysql_lab \
      | sed "s/^/${api};${scn};/" >> results/stats.csv

    wait "$jm_pid"
    "$JMETER" -g "$jtl" -o "$report"
    echo ">> Rapport : ${report}/index.html"
  done
done

echo ">> Terminé. Résultats dans results/ et reports/"
