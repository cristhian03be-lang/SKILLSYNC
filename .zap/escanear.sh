#!/usr/bin/env bash
# DAST (análisis dinámico) con OWASP ZAP baseline.
# A diferencia del SAST, ZAP no lee el código: ataca la aplicación EN EJECUCIÓN por HTTP,
# como lo haría alguien de afuera, y revisa cabeceras, cookies, errores expuestos, etc.
#
# Uso:  .zap/escanear.sh <url> <nombre> [--solo-reporte]
#   <url>           dirección a escanear (local en el CI o la del entorno publicado)
#   <nombre>        nombre corto para los reportes (ej. web-ci, api-desarrollo)
#   --solo-reporte  no rompe el pipeline aunque haya alertas FAIL (se usa en producción)
#
# Las reglas que rompen el pipeline están en .zap/reglas.tsv (FAIL); el resto queda como aviso.
set -uo pipefail

URL="$1"
NOMBRE="$2"
MODO="${3:-}"
DIR="$(pwd)/zap-reportes"

mkdir -p "$DIR"
chmod 777 "$DIR"
cp "$(dirname "$0")/reglas.tsv" "$DIR/reglas.tsv"

docker run --rm --network host -v "$DIR:/zap/wrk:rw" ghcr.io/zaproxy/zaproxy:stable \
  zap-baseline.py -t "$URL" -c reglas.tsv -m 2 -I \
  -r "zap-$NOMBRE.html" -J "zap-$NOMBRE.json"
CODIGO=$?

# Resumen en la pestaña "Summary" de GitHub Actions
RESUMEN="${GITHUB_STEP_SUMMARY:-/dev/stdout}"
{
  echo "### DAST · OWASP ZAP · $NOMBRE"
  echo
  echo "Objetivo: \`$URL\`"
  echo
  if [ -f "$DIR/zap-$NOMBRE.json" ]; then
    echo "| Regla | Alerta | Riesgo |"
    echo "|---|---|---|"
    jq -r '.site[].alerts[] | "| \(.pluginid) | \(.name // .alert) | \(.riskdesc) |"' "$DIR/zap-$NOMBRE.json"
    echo
  fi
  case "$CODIGO" in
    0) echo "✅ Sin alertas bloqueantes." ;;
    1) echo "❌ ZAP encontró alertas marcadas como FAIL en .zap/reglas.tsv." ;;
    *) echo "⚠️ ZAP no pudo terminar el escaneo (código $CODIGO)." ;;
  esac
  echo
} >> "$RESUMEN"

if [ "$CODIGO" -ne 0 ]; then
  if [ "$MODO" = "--solo-reporte" ]; then
    echo "::warning::DAST en $NOMBRE con alertas (código $CODIGO). Revisa el reporte zap-$NOMBRE.html."
    exit 0
  fi
  echo "::error::DAST en $NOMBRE falló (código $CODIGO). Revisa el reporte zap-$NOMBRE.html."
  exit 1
fi
