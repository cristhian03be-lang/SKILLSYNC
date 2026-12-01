#!/usr/bin/env bash
# Espera a que /api/salud del entorno responda ok y, si Render informa la versión,
# que ya sea el commit recién desplegado (y no la versión anterior).
# Uso: esperar-version.sh <api_url> <commit_corto> <entorno>
set -uo pipefail

API_URL="$1"
COMMIT="$2"
ENTORNO="$3"

if [ -z "$API_URL" ]; then
  echo "::notice::Sin URL de la API de $ENTORNO: se omite la verificación."
  exit 0
fi

for i in $(seq 1 40); do
  R="$(curl -fsS "$API_URL/api/salud" 2>/dev/null || true)"
  if echo "$R" | grep -q '"ok":true'; then
    if ! echo "$R" | grep -q '"version"' || echo "$R" | grep -q "\"version\":\"$COMMIT\""; then
      echo "$ENTORNO en línea: $R"
      exit 0
    fi
    echo "Todavía corre la versión anterior: $R"
  fi
  sleep 15
done

echo "::error::$ENTORNO no respondió con el commit $COMMIT después del despliegue"
exit 1
