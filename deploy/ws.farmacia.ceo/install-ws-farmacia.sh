#!/usr/bin/env bash
set -euo pipefail

# Instalador endurecido en 1 paso para https://ws.farmacia.ceo
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$DIR"

if ! command -v docker >/dev/null 2>&1; then
  echo "Error: Docker no está instalado. Instálalo primero (https://docs.docker.com/engine/install/)." >&2
  exit 1
fi

if [ ! -f .env ]; then
  umask 077
  PG_PASS="$(openssl rand -hex 24)"
  cat > .env <<EOF
RUSTMAIL_DOMAIN=ws.farmacia.ceo
RUSTMAIL_BASE_URL=https://ws.farmacia.ceo
POSTGRES_PASSWORD=${PG_PASS}
EOF
  chmod 600 .env
  echo "[+] Archivo .env creado con contraseña segura de PostgreSQL (permisos 0600)."
else
  echo "[=] Usando .env existente."
fi

echo "[+] Compilando e iniciando RustMail endurecido para ws.farmacia.ceo..."
docker compose up -d --build

echo "[+] Esperando a que RustMail responda internamente..."
for i in $(seq 1 30); do
  if docker compose exec -T rustmail sh -c 'curl -fsS http://127.0.0.1:8080/healthz >/dev/null 2>&1' 2>/dev/null; then
    break
  fi
  sleep 2
done

echo ""
echo "=================================================================="
echo " RustMail endurecido listo para https://ws.farmacia.ceo"
echo "=================================================================="
echo "1) Asegúrate de tener el registro DNS A en Cloudflare:"
echo "   ws.farmacia.ceo -> IP pública de este VPS (Proxy desactivado/DNS-only si Caddy gestiona TLS)"
echo "2) Abre https://ws.farmacia.ceo/setup para crear tu usuario administrador."
echo "3) IMPORTANTE: guarda una copia fuera del servidor de la clave maestra:"
echo "   docker compose exec rustmail rustmail-cli keys status"
echo "4) Para backups cifrados diarios automáticos, ejecuta:"
echo "   (crontab -l 2>/dev/null; echo '30 3 * * * ${DIR}/backup-daily.sh') | crontab -"
echo "=================================================================="
