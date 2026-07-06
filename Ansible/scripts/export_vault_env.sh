#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

init_file="secrets/vault-init.json"
env_file=".env"

if [[ ! -f "$init_file" ]]; then
  echo "Missing $init_file. Run ./scripts/bootstrap_vault.sh first."
  exit 1
fi

root_token="$(jq -r '.root_token' "$init_file")"

grafana_json="$(docker exec -e VAULT_TOKEN="$root_token" vault vault kv get -format=json secret/server-config-tool/grafana)"
postgres_json="$(docker exec -e VAULT_TOKEN="$root_token" vault vault kv get -format=json secret/server-config-tool/postgres)"
pgadmin_json="$(docker exec -e VAULT_TOKEN="$root_token" vault vault kv get -format=json secret/server-config-tool/pgadmin)"
replication_json="$(docker exec -e VAULT_TOKEN="$root_token" vault vault kv get -format=json secret/server-config-tool/postgres-replication)"

cat > "$env_file" <<EOF
VAULT_ADDR=http://127.0.0.1:8200
GRAFANA_ADMIN_USER=$(jq -r '.data.data.admin_user' <<<"$grafana_json")
GRAFANA_ADMIN_PASSWORD=$(jq -r '.data.data.admin_password' <<<"$grafana_json")
POSTGRES_USER=$(jq -r '.data.data.username' <<<"$postgres_json")
POSTGRES_PASSWORD=$(jq -r '.data.data.password' <<<"$postgres_json")
POSTGRES_DB=$(jq -r '.data.data.database' <<<"$postgres_json")
PGADMIN_DEFAULT_EMAIL=$(jq -r '.data.data.email' <<<"$pgadmin_json")
PGADMIN_DEFAULT_PASSWORD=$(jq -r '.data.data.password' <<<"$pgadmin_json")
POSTGRES_REPLICATION_USER=$(jq -r '.data.data.username' <<<"$replication_json")
POSTGRES_REPLICATION_PASSWORD=$(jq -r '.data.data.password' <<<"$replication_json")
EOF

chmod 600 "$env_file"
echo "Wrote $env_file from Vault."
