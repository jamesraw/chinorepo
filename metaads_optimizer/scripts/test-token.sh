#!/usr/bin/env bash
# Verifica un token de la Meta Marketing API listando las cuentas publicitarias.
# Uso:
#   META_ACCESS_TOKEN="EAAB..." ./scripts/test-token.sh
# Opcional:
#   META_GRAPH_VERSION=v23.0 (default) — usar la version vigente de la Graph API.
#
# Cierra el paso 2.6 del plan: "Probar manualmente un token contra
# GET /me/adaccounts".
set -euo pipefail

# Cargar .env si existe (sin pisar variables ya exportadas).
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
env_file="$script_dir/../.env"
if [[ -f "$env_file" ]]; then
  set -a
  # shellcheck disable=SC1090
  source "$env_file"
  set +a
fi

token="${META_ACCESS_TOKEN:-}"
version="${META_GRAPH_VERSION:-v23.0}"

if [[ -z "$token" ]]; then
  echo "Falta META_ACCESS_TOKEN. Pasalo asi:" >&2
  echo "  META_ACCESS_TOKEN=\"EAAB...\" ./scripts/test-token.sh" >&2
  exit 1
fi

url="https://graph.facebook.com/${version}/me/adaccounts"
fields="account_id,name,account_status,currency,timezone_name"

echo "GET ${url}?fields=${fields}"
echo "---"

response="$(curl -sS -G "$url" \
  --data-urlencode "fields=${fields}" \
  --data-urlencode "access_token=${token}")"

# Pretty-print con jq si esta disponible; si no, salida cruda.
if command -v jq >/dev/null 2>&1; then
  echo "$response" | jq .
else
  echo "$response"
fi

# Detectar error de la API.
if echo "$response" | grep -q '"error"'; then
  echo "---" >&2
  echo "La API devolvio un error. Revisa el token y los permisos." >&2
  exit 1
fi

echo "---"
echo "OK: token valido. Fase 2 verificada."
