#!/bin/bash

set -uo pipefail
ERRORS=0

ok() {
    echo "  [OK]   $1"
}

fail() {
    echo "  [FAIL] $1"
    ERRORS=$((ERRORS+1))
}

echo "=== Verificación del stack de monitoreo ==="
echo ""

echo "--- Servicios ---"

for svc in notes-backend prometheus grafana node-exporter cadvisor; do
    ST=$(sudo docker inspect --format='{{.State.Status}}' "$svc" 2>/dev/null || echo "no encontrado")

    if [ "$ST" = "running" ]; then
        ok "$svc"
    else
        fail "$svc → $ST"
    fi
done

echo ""
echo "--- Endpoints ---"

for url in \
    "http://localhost:9090/-/healthy Prometheus" \
    "http://localhost:3000/api/health Grafana" \
    "http://localhost:5000/metrics Backend"; do

    TARGET=$(echo $url | awk '{print $1}')
    NAME=$(echo $url | awk '{print $2}')

    CODE=$(curl -s -o /dev/null -w "%{http_code}" --max-time 5 "$TARGET" 2>/dev/null || echo "000")

    if [ "$CODE" = "200" ]; then
        ok "$NAME → HTTP $CODE"
    else
        fail "$NAME → HTTP $CODE"
    fi
done

echo ""
echo "--- Targets en Prometheus ---"

curl -s http://localhost:9090/api/v1/targets | \
grep '"health":"up"' >/dev/null \
&& ok "Targets Prometheus OK" \
|| fail "Targets Prometheus con problemas"

echo ""

if [ "$ERRORS" -eq 0 ]; then
    echo "Todo el monitoreo funciona correctamente ✅"
else
    echo "$ERRORS servicios con problemas"
fi
