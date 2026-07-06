#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

set -a
# shellcheck disable=SC1091
source .env
set +a

realm="server-config-tool"
keycloak_url="http://localhost:8080"
keycloak_browser_url="${KEYCLOAK_BROWSER_URL:-http://${MAC1_LAN_IP:-192.168.1.148}:8089}"
vault_redirect_uris="[\"http://localhost:8200/ui/vault/auth/oidc/oidc/callback\",\"http://127.0.0.1:8200/ui/vault/auth/oidc/oidc/callback\",\"http://${MAC1_LAN_IP:-192.168.1.148}:8200/ui/vault/auth/oidc/oidc/callback\"]"
vault_web_origins="[\"http://localhost:8200\",\"http://127.0.0.1:8200\",\"http://${MAC1_LAN_IP:-192.168.1.148}:8200\"]"

docker exec keycloak /opt/keycloak/bin/kcadm.sh config credentials \
  --server "$keycloak_url" \
  --realm master \
  --user "$KEYCLOAK_ADMIN_USER" \
  --password "$KEYCLOAK_ADMIN_PASSWORD" >/dev/null

upsert_client() {
  local client_id="$1"
  local secret="$2"
  local redirect_uris="$3"
  local web_origins="$4"

  local id
  id="$(docker exec keycloak /opt/keycloak/bin/kcadm.sh get clients -r "$realm" -q clientId="$client_id" --fields id --format csv --noquotes | tail -n 1)"

  if [[ -z "$id" ]]; then
    docker exec keycloak /opt/keycloak/bin/kcadm.sh create clients -r "$realm" \
      -s clientId="$client_id" \
      -s enabled=true \
      -s protocol=openid-connect \
      -s publicClient=false \
      -s standardFlowEnabled=true \
      -s directAccessGrantsEnabled=true >/dev/null

    id="$(docker exec keycloak /opt/keycloak/bin/kcadm.sh get clients -r "$realm" -q clientId="$client_id" --fields id --format csv --noquotes | tail -n 1)"
  fi

  docker exec keycloak /opt/keycloak/bin/kcadm.sh update "clients/$id" -r "$realm" \
    -s publicClient=false \
    -s standardFlowEnabled=true \
    -s directAccessGrantsEnabled=true \
    -s "secret=$secret" \
    -s "redirectUris=$redirect_uris" \
    -s "webOrigins=$web_origins" >/dev/null
}

upsert_client "grafana" "$KEYCLOAK_GRAFANA_CLIENT_SECRET" '["http://localhost:3000/login/generic_oauth","http://grafana.lab:3000/login/generic_oauth"]' '["http://localhost:3000","http://grafana.lab:3000"]'
upsert_client "jenkins" "$KEYCLOAK_JENKINS_CLIENT_SECRET" '["http://localhost:8086/*","http://localhost:8086/securityRealm/finishLogin","http://localhost:8086/OicLogout","http://jenkins.lab:8080/*","http://jenkins.lab:8080/securityRealm/finishLogin","http://jenkins.lab:8080/OicLogout"]' '["http://localhost:8086","http://jenkins.lab:8080"]'
upsert_client "vault" "$KEYCLOAK_VAULT_CLIENT_SECRET" "$vault_redirect_uris" "$vault_web_origins"

docker exec keycloak /opt/keycloak/bin/kcadm.sh update "realms/$realm" -s sslRequired=none >/dev/null
docker exec keycloak /opt/keycloak/bin/kcadm.sh update "realms/master" -s sslRequired=none >/dev/null

set_user_password() {
  local username="$1"
  local password="$2"

  if [[ -n "$password" ]]; then
    docker exec keycloak /opt/keycloak/bin/kcadm.sh set-password -r "$realm" \
      --username "$username" \
      --new-password "$password" >/dev/null
  fi
}

set_user_password "lab-admin" "${LAB_ADMIN_PASSWORD:-}"
set_user_password "lab-developer" "${LAB_DEVELOPER_PASSWORD:-}"
set_user_password "lab-viewer" "${LAB_VIEWER_PASSWORD:-}"

root_token="$(jq -r '.root_token' secrets/vault-init.json)"
docker exec -e VAULT_TOKEN="$root_token" vault vault auth enable oidc >/dev/null 2>&1 || true
docker exec -e VAULT_TOKEN="$root_token" vault vault write auth/oidc/config \
  oidc_discovery_url="$keycloak_browser_url/realms/$realm" \
  oidc_client_id="vault" \
  oidc_client_secret="$KEYCLOAK_VAULT_CLIENT_SECRET" \
  default_role="lab-full-access" >/dev/null

docker exec -i -e VAULT_TOKEN="$root_token" vault vault policy write lab-full-access - <<'EOF' >/dev/null
path "*" {
  capabilities = ["create", "read", "update", "delete", "list", "sudo"]
}
EOF

docker exec -e VAULT_TOKEN="$root_token" vault vault write auth/oidc/role/lab-full-access \
  user_claim="preferred_username" \
  allowed_redirect_uris="http://localhost:8200/ui/vault/auth/oidc/oidc/callback,http://127.0.0.1:8200/ui/vault/auth/oidc/oidc/callback,http://${MAC1_LAN_IP:-192.168.1.148}:8200/ui/vault/auth/oidc/oidc/callback" \
  policies="lab-full-access" \
  ttl="1h" >/dev/null

echo "Keycloak integrations configured."
echo "Grafana login: http://localhost:3000/login"
echo "Vault OIDC login: http://localhost:8200/ui/"
