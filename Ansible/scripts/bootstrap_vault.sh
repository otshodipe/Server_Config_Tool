#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

mkdir -p secrets
chmod 700 secrets

env_file=".env"
init_file="secrets/vault-init.json"
approle_dir="secrets/approle"

write_env_file() {
  cat > "$env_file" <<EOF
VAULT_ADDR=http://127.0.0.1:8200
GRAFANA_ADMIN_USER=admin
GRAFANA_ADMIN_PASSWORD=
POSTGRES_USER=lab_admin
POSTGRES_PASSWORD=
POSTGRES_DB=lab_inventory
PGADMIN_DEFAULT_EMAIL=admin@example.com
PGADMIN_DEFAULT_PASSWORD=
JENKINS_ADMIN_USER=admin
JENKINS_ADMIN_PASSWORD=
KEYCLOAK_ADMIN_USER=admin
KEYCLOAK_ADMIN_PASSWORD=
KEYCLOAK_GRAFANA_CLIENT_SECRET=
KEYCLOAK_JENKINS_CLIENT_SECRET=
KEYCLOAK_VAULT_CLIENT_SECRET=
MAC1_LAN_IP=192.168.1.148
LAB_ADMIN_PASSWORD=
LAB_DEVELOPER_PASSWORD=
LAB_VIEWER_PASSWORD=
POSTGRES_REPLICATION_USER=replicator
POSTGRES_REPLICATION_PASSWORD=
MAC2_GRAFANA_ADMIN_USER=admin
MAC2_GRAFANA_ADMIN_PASSWORD=
MAC2_POSTGRES_USER=lab_admin
MAC2_POSTGRES_PASSWORD=
MAC2_POSTGRES_DB=lab_inventory
MAC2_PGADMIN_DEFAULT_EMAIL=admin@example.com
MAC2_PGADMIN_DEFAULT_PASSWORD=
MAC2_POSTGRES_REPLICATION_USER=replicator
MAC2_POSTGRES_REPLICATION_PASSWORD=
EOF
  chmod 600 "$env_file"
}

if [[ ! -f "$env_file" ]]; then
  write_env_file
fi

ensure_env_var() {
  local key="$1"
  local value="$2"

  if ! grep -q "^${key}=" "$env_file"; then
    printf '%s=%s\n' "$key" "$value" >> "$env_file"
  fi
}

ensure_env_var "JENKINS_ADMIN_USER" "admin"
random_secret() {
  openssl rand -base64 24 | tr -d '\n'
}

ensure_secret_env_var() {
  local key="$1"

  if ! grep -q "^${key}=.\+" "$env_file"; then
    if grep -q "^${key}=" "$env_file"; then
      tmp_file="$(mktemp)"
      awk -v key="$key" -v value="$(random_secret)" 'BEGIN{FS=OFS="="} $1 == key {$2=value} {print}' "$env_file" > "$tmp_file"
      mv "$tmp_file" "$env_file"
    else
      printf '%s=%s\n' "$key" "$(random_secret)" >> "$env_file"
    fi
  fi
}

ensure_secret_env_var "GRAFANA_ADMIN_PASSWORD"
ensure_secret_env_var "POSTGRES_PASSWORD"
ensure_secret_env_var "PGADMIN_DEFAULT_PASSWORD"
ensure_secret_env_var "JENKINS_ADMIN_PASSWORD"
ensure_env_var "KEYCLOAK_ADMIN_USER" "admin"
ensure_secret_env_var "KEYCLOAK_ADMIN_PASSWORD"
ensure_secret_env_var "KEYCLOAK_GRAFANA_CLIENT_SECRET"
ensure_secret_env_var "KEYCLOAK_JENKINS_CLIENT_SECRET"
ensure_secret_env_var "KEYCLOAK_VAULT_CLIENT_SECRET"
ensure_env_var "MAC1_LAN_IP" "192.168.1.148"
ensure_secret_env_var "LAB_ADMIN_PASSWORD"
ensure_secret_env_var "LAB_DEVELOPER_PASSWORD"
ensure_secret_env_var "LAB_VIEWER_PASSWORD"
ensure_secret_env_var "POSTGRES_REPLICATION_PASSWORD"
ensure_secret_env_var "MAC2_GRAFANA_ADMIN_PASSWORD"
ensure_secret_env_var "MAC2_POSTGRES_PASSWORD"
ensure_secret_env_var "MAC2_PGADMIN_DEFAULT_PASSWORD"
ensure_secret_env_var "MAC2_POSTGRES_REPLICATION_PASSWORD"
chmod 600 "$env_file"

set -a
# shellcheck disable=SC1090
source "$env_file"
set +a

docker compose up -d vault

until status_json="$(docker exec vault vault status -format=json 2>/dev/null || true)" && jq -e '.initialized != null' >/dev/null <<<"$status_json"; do
  sleep 1
done

if jq -e '.initialized == false' >/dev/null <<<"$status_json"; then
  docker exec vault vault operator init -key-shares=1 -key-threshold=1 -format=json > "$init_file"
  chmod 600 "$init_file"
fi

unseal_key="$(jq -r '.unseal_keys_b64[0]' "$init_file")"
root_token="$(jq -r '.root_token' "$init_file")"

status_json="$(docker exec vault vault status -format=json 2>/dev/null || true)"
if jq -e '.sealed == true' >/dev/null <<<"$status_json"; then
  docker exec vault vault operator unseal "$unseal_key" >/dev/null
fi

docker exec -e VAULT_TOKEN="$root_token" vault vault secrets enable -path=secret kv-v2 >/dev/null 2>&1 || true

docker exec -e VAULT_TOKEN="$root_token" vault vault kv put secret/server-config-tool/grafana \
  admin_user="$GRAFANA_ADMIN_USER" \
  admin_password="$GRAFANA_ADMIN_PASSWORD" >/dev/null

docker exec -e VAULT_TOKEN="$root_token" vault vault kv put secret/server-config-tool/postgres \
  username="$POSTGRES_USER" \
  password="$POSTGRES_PASSWORD" \
  database="$POSTGRES_DB" >/dev/null

docker exec -e VAULT_TOKEN="$root_token" vault vault kv put secret/server-config-tool/pgadmin \
  email="$PGADMIN_DEFAULT_EMAIL" \
  password="$PGADMIN_DEFAULT_PASSWORD" >/dev/null

docker exec -e VAULT_TOKEN="$root_token" vault vault kv put secret/server-config-tool/postgres-replication \
  username="$POSTGRES_REPLICATION_USER" \
  password="$POSTGRES_REPLICATION_PASSWORD" >/dev/null

docker exec -e VAULT_TOKEN="$root_token" vault vault kv put secret/server-config-tool/mac2/grafana \
  admin_user="${MAC2_GRAFANA_ADMIN_USER:-$GRAFANA_ADMIN_USER}" \
  admin_password="${MAC2_GRAFANA_ADMIN_PASSWORD:-$GRAFANA_ADMIN_PASSWORD}" >/dev/null

docker exec -e VAULT_TOKEN="$root_token" vault vault kv put secret/server-config-tool/mac2/postgres \
  username="${MAC2_POSTGRES_USER:-$POSTGRES_USER}" \
  password="${MAC2_POSTGRES_PASSWORD:-$POSTGRES_PASSWORD}" \
  database="${MAC2_POSTGRES_DB:-$POSTGRES_DB}" >/dev/null

docker exec -e VAULT_TOKEN="$root_token" vault vault kv put secret/server-config-tool/mac2/pgadmin \
  email="${MAC2_PGADMIN_DEFAULT_EMAIL:-$PGADMIN_DEFAULT_EMAIL}" \
  password="${MAC2_PGADMIN_DEFAULT_PASSWORD:-$PGADMIN_DEFAULT_PASSWORD}" >/dev/null

docker exec -e VAULT_TOKEN="$root_token" vault vault kv put secret/server-config-tool/mac2/postgres-replication \
  username="${MAC2_POSTGRES_REPLICATION_USER:-$POSTGRES_REPLICATION_USER}" \
  password="${MAC2_POSTGRES_REPLICATION_PASSWORD:-$POSTGRES_REPLICATION_PASSWORD}" >/dev/null

if [[ -f ansible_key ]]; then
  jenkins_ansible_public_key="$(cat ansible_key.pub 2>/dev/null || true)"
  docker exec \
    -e VAULT_TOKEN="$root_token" \
    -e JENKINS_ANSIBLE_PUBLIC_KEY="$jenkins_ansible_public_key" \
    -i vault sh -c 'vault kv put secret/server-config-tool/jenkins ansible_private_key=- ansible_public_key="$JENKINS_ANSIBLE_PUBLIC_KEY"' < ansible_key >/dev/null
fi

docker exec -e VAULT_TOKEN="$root_token" vault vault kv patch secret/server-config-tool/jenkins \
  admin_user="$JENKINS_ADMIN_USER" \
  admin_password="$JENKINS_ADMIN_PASSWORD" >/dev/null

docker exec -e VAULT_TOKEN="$root_token" vault vault kv put secret/server-config-tool/keycloak \
  admin_user="$KEYCLOAK_ADMIN_USER" \
  admin_password="$KEYCLOAK_ADMIN_PASSWORD" \
  grafana_client_secret="$KEYCLOAK_GRAFANA_CLIENT_SECRET" \
  jenkins_client_secret="$KEYCLOAK_JENKINS_CLIENT_SECRET" \
  vault_client_secret="$KEYCLOAK_VAULT_CLIENT_SECRET" >/dev/null

cat > secrets/server-config-tool-read.hcl <<'EOF'
path "secret/data/server-config-tool/*" {
  capabilities = ["read"]
}
EOF
chmod 600 secrets/server-config-tool-read.hcl

cat > secrets/server-config-tool-mac2-read.hcl <<'EOF'
path "secret/data/server-config-tool/mac2/*" {
  capabilities = ["read"]
}
EOF
chmod 600 secrets/server-config-tool-mac2-read.hcl

docker cp secrets/server-config-tool-read.hcl vault:/tmp/server-config-tool-read.hcl
docker exec -e VAULT_TOKEN="$root_token" vault vault policy write server-config-tool-read /tmp/server-config-tool-read.hcl >/dev/null
docker cp secrets/server-config-tool-mac2-read.hcl vault:/tmp/server-config-tool-mac2-read.hcl
docker exec -e VAULT_TOKEN="$root_token" vault vault policy write server-config-tool-mac2-read /tmp/server-config-tool-mac2-read.hcl >/dev/null
docker exec -e VAULT_TOKEN="$root_token" vault vault auth enable approle >/dev/null 2>&1 || true
docker exec -e VAULT_TOKEN="$root_token" vault vault write auth/approle/role/server-config-tool-agent \
  token_policies=server-config-tool-read \
  token_ttl=1h \
  token_max_ttl=4h \
  secret_id_ttl=0 >/dev/null

mkdir -p "$approle_dir"
chmod 700 "$approle_dir"
docker exec -e VAULT_TOKEN="$root_token" vault vault read -field=role_id auth/approle/role/server-config-tool-agent/role-id > "$approle_dir/role_id"
docker exec -e VAULT_TOKEN="$root_token" vault vault write -field=secret_id -f auth/approle/role/server-config-tool-agent/secret-id > "$approle_dir/secret_id"
chmod 600 "$approle_dir/role_id" "$approle_dir/secret_id"

mac2_approle_dir="secrets/mac2-approle"
docker exec -e VAULT_TOKEN="$root_token" vault vault write auth/approle/role/server-config-tool-mac2-agent \
  token_policies=server-config-tool-mac2-read \
  token_ttl=1h \
  token_max_ttl=4h \
  secret_id_ttl=0 >/dev/null

mkdir -p "$mac2_approle_dir"
chmod 700 "$mac2_approle_dir"
docker exec -e VAULT_TOKEN="$root_token" vault vault read -field=role_id auth/approle/role/server-config-tool-mac2-agent/role-id > "$mac2_approle_dir/role_id"
docker exec -e VAULT_TOKEN="$root_token" vault vault write -field=secret_id -f auth/approle/role/server-config-tool-mac2-agent/secret-id > "$mac2_approle_dir/secret_id"
chmod 600 "$mac2_approle_dir/role_id" "$mac2_approle_dir/secret_id"

echo "Vault is ready."
echo "Vault UI: http://localhost:8200"
echo "Root token file: $init_file"
echo "Compose env file: $env_file"
echo "Vault Agent AppRole files: $approle_dir"
echo "Mac2 Vault Agent AppRole files: $mac2_approle_dir"
