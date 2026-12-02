#!/usr/bin/env bash
# Dispara los deploy hooks de Render de un entorno: primero la API y luego la web.
# Las URLs de los hooks llegan por las variables HOOK_API y HOOK_WEB (secretos de GitHub);
# los nombres de los secretos solo se usan para los mensajes.
# Uso: desplegar.sh <entorno> <nombre_secreto_api> <nombre_secreto_web>
set -uo pipefail

ENTORNO="$1"
SECRETO_API="$2"
SECRETO_WEB="$3"
FALLO=0

if [ -z "${HOOK_API:-}" ]; then
  echo "::warning::Falta el secreto $SECRETO_API: no se desplegó la API de $ENTORNO."
else
  curl -fsS -X POST "$HOOK_API" > /dev/null && echo "API de $ENTORNO enviada a Render" || FALLO=1
fi

if [ -z "${HOOK_WEB:-}" ]; then
  echo "::warning::Falta el secreto $SECRETO_WEB: no se desplegó la web de $ENTORNO."
else
  curl -fsS -X POST "$HOOK_WEB" > /dev/null && echo "Web de $ENTORNO enviada a Render" || FALLO=1
fi

if [ "$FALLO" -ne 0 ]; then
  echo "::error::Render rechazó un deploy hook de $ENTORNO."
  exit 1
fi
