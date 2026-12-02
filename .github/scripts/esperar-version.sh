#!/usr/bin/env bash
# Espera a que una URL que responde {"ok":true,"version":"..."} confirme el commit recién desplegado
# (y no la versión anterior). Sirve para la API (/api/salud) y para la web (/version.json).
# Uso: esperar-version.sh <url_completa> <commit_corto> <nombre>
set -uo pipefail

URL="$1"
COMMIT="$2"
NOMBRE="$3"

if [ -z "$URL" ] || [[ "$URL" == /* ]]; then
  echo "::notice::Sin URL para $NOMBRE: se omite la verificación."
  exit 0
fi

for i in $(seq 1 40); do
  R="$(curl -fsS "$URL" 2>/dev/null || true)"
  if echo "$R" | grep -q '"ok":true'; then
    if ! echo "$R" | grep -q '"version"' || echo "$R" | grep -q "\"version\":\"$COMMIT\""; then
      echo "$NOMBRE en línea: $R"
      exit 0
    fi
    echo "Todavía corre la versión anterior: $R"
  fi
  sleep 15
done

echo "::error::$NOMBRE no respondió con el commit $COMMIT después del despliegue"
exit 1
