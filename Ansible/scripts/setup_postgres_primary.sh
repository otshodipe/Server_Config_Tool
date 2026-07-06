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

docker exec postgres psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" <<SQL
ALTER SYSTEM SET listen_addresses = '*';
ALTER SYSTEM SET wal_level = 'replica';
ALTER SYSTEM SET max_wal_senders = '10';
ALTER SYSTEM SET max_replication_slots = '10';

DO \$\$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = '${POSTGRES_REPLICATION_USER}') THEN
    CREATE ROLE ${POSTGRES_REPLICATION_USER} WITH REPLICATION LOGIN PASSWORD '${POSTGRES_REPLICATION_PASSWORD}';
  ELSE
    ALTER ROLE ${POSTGRES_REPLICATION_USER} WITH REPLICATION LOGIN PASSWORD '${POSTGRES_REPLICATION_PASSWORD}';
  END IF;
END
\$\$;
SQL

docker exec postgres sh -lc "grep -q 'host replication ${POSTGRES_REPLICATION_USER} 192.168.1.158/32' /var/lib/postgresql/data/pg_hba.conf || cat >> /var/lib/postgresql/data/pg_hba.conf <<'EOF'

# mac2 replication access
host replication ${POSTGRES_REPLICATION_USER} 192.168.1.158/32 scram-sha-256
EOF"

docker exec postgres sh -lc "grep -q 'host replication ${POSTGRES_REPLICATION_USER} 192.168.65.0/24' /var/lib/postgresql/data/pg_hba.conf || cat >> /var/lib/postgresql/data/pg_hba.conf <<'EOF'

# mac2 Docker Desktop NAT replication access
host replication ${POSTGRES_REPLICATION_USER} 192.168.65.0/24 scram-sha-256
EOF"

docker compose restart postgres

until docker exec postgres pg_isready -U "$POSTGRES_USER" -d "$POSTGRES_DB" >/dev/null 2>&1; do
  sleep 1
done

docker exec postgres psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -c "SELECT pg_create_physical_replication_slot('mac2_slot') WHERE NOT EXISTS (SELECT 1 FROM pg_replication_slots WHERE slot_name = 'mac2_slot');"

docker exec postgres psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -c "SELECT name, setting FROM pg_settings WHERE name IN ('listen_addresses', 'wal_level', 'max_wal_senders', 'max_replication_slots') ORDER BY name;"
docker exec postgres psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -c "SELECT slot_name, slot_type, active FROM pg_replication_slots ORDER BY slot_name;"
