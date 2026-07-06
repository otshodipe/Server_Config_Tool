#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

read_vault_secret() {
  docker exec vault-agent cat "/vault/secrets/$1"
}

POSTGRES_USER="$(read_vault_secret postgres-user)"
POSTGRES_DB="$(read_vault_secret postgres-db)"
POSTGRES_REPLICATION_USER="$(read_vault_secret postgres-replication-user)"
POSTGRES_REPLICATION_PASSWORD="$(read_vault_secret postgres-replication-password)"

if [[ "${RUN_REPLICA_RESET:-}" != "yes" ]]; then
  echo "This will erase Mac2's local postgres_data volume and rebuild it as a replica."
  echo "Run it on Mac2 with: RUN_REPLICA_RESET=yes ./scripts/setup_postgres_replica_on_mac2.sh"
  exit 1
fi

services=(postgres pgadmin)
if docker compose config --services | grep -qx postgres_exporter; then
  services+=(postgres_exporter)
fi

docker compose stop "${services[@]}" || true
docker compose rm -sf postgres
docker volume rm ansible_postgres_data || true

docker run --rm \
  -e PGPASSWORD="$POSTGRES_REPLICATION_PASSWORD" \
  -v ansible_postgres_data:/var/lib/postgresql/data \
  postgres:16-alpine \
  sh -lc "rm -rf /var/lib/postgresql/data/* && pg_basebackup -h 192.168.1.148 -p 5432 -U $POSTGRES_REPLICATION_USER -D /var/lib/postgresql/data -Fp -Xs -P -R -S mac2_slot"

docker compose up -d "${services[@]}"

until docker exec postgres pg_isready -U "$POSTGRES_USER" -d "$POSTGRES_DB" >/dev/null 2>&1; do
  sleep 1
done

docker exec postgres psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -c "SELECT pg_is_in_recovery() AS is_replica;"
