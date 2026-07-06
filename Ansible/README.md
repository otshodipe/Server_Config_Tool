# Ansible Docker Lab

This lab creates five Ubuntu Linux containers with SSH enabled for Ansible practice.

## Start the lab

```zsh
ssh-keygen -t ed25519 -f ansible_key -N ""
docker compose up -d --build
```

## Check the containers

```zsh
docker ps
```

## Test SSH manually

```zsh
ssh -i ansible_key ansible@127.0.0.1 -p 2221
```

## Test Ansible

If you installed Ansible with Homebrew:

```zsh
ansible -i inventory.ini linux -m ping
```

If Ansible asks about SSH host keys, type `yes`.

## Use the load balancer

The `load_balancer` service listens on your Mac at:

```zsh
http://localhost:8090
```

It sends traffic to Apache on `linux1`, `linux2`, `linux3`, `linux4`, and `linux5`.

Start or refresh it with:

```zsh
docker compose up -d load_balancer
```

You can see the round-robin behavior with:

```zsh
for i in 1 2 3 4 5 6 7 8 9 10; do
  curl -fsS http://localhost:8090 | grep 'Container hostname'
done
```

## Use the DNS service

The `dns` service runs CoreDNS for the lab.

Cloud comparison:

```text
AWS Route 53 / Azure DNS -> local CoreDNS container
```

The DNS server is available from your Mac on port `1053`:

```zsh
dig @127.0.0.1 -p 1053 app.lab
dig @127.0.0.1 -p 1053 linux1.lab
dig @127.0.0.1 -p 1053 puppet.lab
```

Inside the containers, the `.lab` names resolve directly:

```zsh
ssh linux1
getent hosts app.lab linux2.lab puppet.lab
curl http://app.lab
```

You can also open the lab site with the terminal browser:

```zsh
ssh linux1
w3m http://app.lab
```

Press `q` to quit `w3m`.

Current lab DNS names:

```text
dns.lab            -> DNS service
app.lab            -> load balancer
load-balancer.lab  -> load balancer
puppet.lab         -> Puppet Server
prometheus.lab     -> Prometheus
grafana.lab        -> Grafana
cadvisor.lab       -> cAdvisor
blackbox.lab       -> Blackbox Exporter
postgres.lab       -> PostgreSQL
pgadmin.lab        -> pgAdmin
mac1.lab           -> Mac1 host
mac1-app.lab       -> Mac1 app/load balancer
mac1-grafana.lab   -> Mac1 Grafana
mac1-postgres.lab  -> Mac1 PostgreSQL
mac1-prometheus.lab -> Mac1 Prometheus
mac1-pgadmin.lab   -> Mac1 pgAdmin
mac1-loki.lab      -> Mac1 Loki
mac2.lab           -> Mac2 host
mac2-app.lab       -> Mac2 app/load balancer
mac2-grafana.lab   -> Mac2 Grafana
mac2-postgres.lab  -> Mac2 PostgreSQL
linux1.lab         -> linux1
linux2.lab         -> linux2
linux3.lab         -> linux3
linux4.lab         -> linux4
linux5.lab         -> linux5
```

## Use the central load balancer

The Mac1 `load_balancer` service can send traffic to web containers on both Macs.

Cloud comparison:

```text
AWS Application Load Balancer / Azure Application Gateway -> local Nginx load_balancer container
```

Current backend pool:

```text
Mac1 linux1-linux5 -> linux1:80 through linux5:80
Mac2 linux1-linux5 -> 192.168.1.158:8081 through 192.168.1.158:8085
```

Open the central load balancer from Mac1:

```text
http://localhost:8090
```

Open it from Mac2:

```text
http://192.168.1.148:8090
```

Test round-robin behavior:

```zsh
for i in 1 2 3 4 5 6 7 8 9 10; do
  curl -fsS http://localhost:8090 | grep 'Container hostname'
done
```

## Use monitoring

The monitoring stack has four services:

```text
Prometheus        -> metrics collector and database
Grafana           -> dashboards
cAdvisor          -> Docker/container metrics
Blackbox Exporter -> HTTP health checks
```

Start the monitoring services with:

```zsh
docker compose up -d prometheus grafana cadvisor blackbox_exporter
```

Open Prometheus:

```text
http://localhost:9090
```

Check scrape targets:

```text
http://localhost:9090/targets
```

Open Grafana:

```text
http://localhost:3000
```

Grafana login:

```text
username: admin
password: from Ansible/.env or Vault path secret/server-config-tool/grafana
```

Open cAdvisor:

```text
http://localhost:8088
```

Prometheus checks the application URLs through Blackbox Exporter:

```text
http://app.lab
http://linux1.lab
http://linux2.lab
http://linux3.lab
http://linux4.lab
http://linux5.lab
```

Useful Prometheus queries:

```promql
up
probe_success
probe_duration_seconds
container_memory_usage_bytes{name!=""}
```

## Use shared logging

The logging stack has two services:

```text
Loki     -> central log database
Promtail -> log collector that reads Docker logs and pushes them to Loki
```

Cloud comparison:

```text
AWS CloudWatch Logs / Azure Log Analytics -> local Loki + Promtail
```

Start logging on Mac1:

```zsh
docker compose up -d loki promtail
```

Open Grafana:

```text
http://localhost:3000
```

Go to:

```text
Explore -> Loki
```

Useful LogQL queries:

```logql
{site="mac1"}
{site="mac1", service="load_balancer"}
{site="mac1", service="postgres"}
{site="mac1", service="prometheus"}
{site="mac1", service="puppet"}
```

To make Mac2 push Docker logs into Mac1 Loki, run this from the Mac2 `Ansible` folder:

```zsh
LOKI_PUSH_URL=http://192.168.1.148:3100/loki/api/v1/push PROMTAIL_SITE=mac2 docker compose up -d promtail
```

Then use LogQL to view Mac2 logs:

```logql
{site="mac2"}
{site="mac2", service="load_balancer"}
{site="mac2", service="postgres"}
{site="mac2", service="prometheus"}
```

## Use PostgreSQL

The database stack has two services:

```text
PostgreSQL -> database server
pgAdmin    -> browser UI for viewing tables and running SQL
```

Start the database services with:

```zsh
docker compose up -d postgres pgadmin
```

Open pgAdmin from your Mac:

```text
http://localhost:5050
```

pgAdmin runs in simple desktop mode, so it should open directly. If it asks for login details, use the email from `.env` and the password from Vault:

```text
email: admin@example.com
password: from Ansible/.env or Vault path secret/server-config-tool/pgadmin
```

The PostgreSQL server is already registered in pgAdmin as:

```text
Server Config Tool PostgreSQL
```

Database connection details:

```text
host: postgres
port: 5432
database: lab_inventory
username: lab_admin
password: from Ansible/.env or Vault path secret/server-config-tool/postgres
```

The database starts with two tables:

```text
lab_nodes
service_endpoints
```

Example queries:

```sql
SELECT * FROM lab_nodes ORDER BY hostname;
SELECT * FROM service_endpoints ORDER BY service_name;
```

You can also test PostgreSQL from your Mac:

```zsh
docker exec -it postgres psql -U lab_admin -d lab_inventory
```

## Cross-Mac Lab

This lab can control and monitor a second Mac on the same network.

Current lab IPs:

```text
mac1: 192.168.1.148
mac2: 192.168.1.158
```

The Ansible inventory has two groups:

```text
mac1_containers
mac2_containers
```

Check Mac1 containers:

```zsh
ansible -i inventory.ini mac1_containers -m ping
```

Check Mac2 containers:

```zsh
ansible -i inventory.ini mac2_containers -m ping
```

Run the same playbook against both Macs:

```zsh
ansible-playbook -i inventory.ini playbooks/check_cross_mac.yml
```

Mac2 SSH ports must be reachable from Mac1:

```text
192.168.1.158:2221
192.168.1.158:2222
192.168.1.158:2223
192.168.1.158:2224
192.168.1.158:2225
```

Mac1 Prometheus also checks Mac2 services:

```text
http://mac2-app.lab:8090
http://mac2-grafana.lab:3000
http://mac2.lab:9090
mac2-postgres.lab:55434
```

## Ingress and Egress

Ingress means traffic coming into a service.

In this lab, Docker Compose creates ingress with `ports:` entries.

Examples:

```text
2221:22   -> Mac port 2221 enters linux1 SSH port 22
8090:80   -> Mac port 8090 enters the Nginx load balancer port 80
3000:3000 -> Mac port 3000 enters Grafana port 3000
5050:80   -> Mac port 5050 enters pgAdmin port 80
5432:5432 -> Mac port 5432 enters PostgreSQL port 5432
9090:9090 -> Mac port 9090 enters Prometheus port 9090
```

When Mac1 connects to a Mac2 container, it uses Mac2 ingress:

```text
Mac1 -> 192.168.1.158:2221 -> Mac2 Docker port forwarding -> Mac2 linux1:22
```

Egress means traffic leaving a service.

Containers use egress when they call another service.

Examples:

```text
linux1 -> app.lab
Prometheus -> cAdvisor
Prometheus -> PostgreSQL exporter
Blackbox Exporter -> app.lab
Mac2 PostgreSQL replica -> Mac1 PostgreSQL primary
```

When traffic starts inside a container and goes outside Docker, Docker Desktop uses outbound NAT.

That is why Mac1 PostgreSQL saw the Mac2 replica connection from Docker's internal NAT address:

```text
192.168.65.1
```

The replication traffic path is:

```text
Mac2 postgres container -> Mac2 Docker outbound NAT -> Mac1 192.168.1.148:5432 -> Mac1 postgres container
```

Cloud comparison:

```text
AWS/Azure ingress  -> load balancers, public IPs, security group inbound rules
AWS/Azure egress   -> NAT gateways, route tables, security group outbound rules
Docker ingress     -> ports: mappings and reverse proxies
Docker egress      -> Docker networking, DNS, and NAT
```

Use `.Todo_Testing` for one-line tests that confirm ingress and egress paths are working.

## PostgreSQL Replication

Mac1 is prepared to be the PostgreSQL primary.

Primary:

```text
mac1 PostgreSQL -> 192.168.1.148:5432
replication user -> replicator
replication slot -> mac2_slot
```

To reapply the primary setup on Mac1:

```zsh
./scripts/setup_postgres_primary.sh
```

To convert Mac2 PostgreSQL into a replica, copy or pull this repo on Mac2 and run this from the `Ansible` folder on Mac2:

```zsh
RUN_REPLICA_RESET=yes ./scripts/setup_postgres_replica_on_mac2.sh
```

That Mac2 command intentionally requires `RUN_REPLICA_RESET=yes` because it replaces Mac2's local PostgreSQL data volume with a base backup from Mac1.

After Mac2 is a replica, check replication on Mac1:

```zsh
docker exec postgres psql -U lab_admin -d lab_inventory -c "SELECT application_name, client_addr, state, sync_state FROM pg_stat_replication;"
```

## Secrets Management With Vault

Vault is now the lab's central secrets store.

Before this change, passwords were written directly in `docker-compose.yml`.

The production-style flow is now:

```text
Vault -> Vault Agent -> rendered secret files -> containers
```

Vault stores the secrets. Vault Agent authenticates to Vault with AppRole, reads only the secrets allowed by its policy, renders those secrets into files, and the containers read those files when they start.

The running services do not need the Vault root token, and the passwords are no longer placed directly in the Docker Compose environment.

The important files are:

```text
vault/config/vault.hcl                 -> Vault server config
vault/agent/config.hcl                 -> Vault Agent config
vault/agent/templates/*.ctmpl          -> Vault Agent secret templates
scripts/bootstrap_vault.sh             -> initializes Vault, writes lab secrets, creates AppRole
scripts/export_vault_env.sh            -> optional legacy helper for rebuilding Ansible/.env
secrets/vault-init.json                -> local Vault unseal key and root token
secrets/server-config-tool-read.hcl    -> Vault policy for limited secret reads
secrets/approle/role_id                -> Vault Agent AppRole role id
secrets/approle/secret_id              -> Vault Agent AppRole secret id
```

`Ansible/.env` and `Ansible/secrets/` are ignored by Git because they contain sensitive values.

Start or repair Vault secrets:

```zsh
./scripts/bootstrap_vault.sh
```

Start Vault Agent:

```zsh
docker compose up -d vault_agent
```

Check that Vault Agent rendered the secret files:

```zsh
docker logs --tail 40 vault-agent
```

The app containers consume these rendered files through a Docker volume:

```text
/vault/secrets/grafana-admin-user
/vault/secrets/grafana-admin-password
/vault/secrets/postgres-user
/vault/secrets/postgres-password
/vault/secrets/postgres-db
/vault/secrets/postgres-exporter-dsn
/vault/secrets/pgadmin-email
/vault/secrets/pgadmin-password
/vault/secrets/postgres-replication-user
/vault/secrets/postgres-replication-password
```

Open the Vault UI:

```zsh
open http://localhost:8200
```

Get the login token:

```zsh
jq -r '.root_token' secrets/vault-init.json
```

The lab secrets are stored under:

```text
secret/server-config-tool/grafana
secret/server-config-tool/postgres
secret/server-config-tool/pgadmin
secret/server-config-tool/postgres-replication
```

Mac1 Vault also stores Mac2 secrets under:

```text
secret/server-config-tool/mac2/grafana
secret/server-config-tool/mac2/postgres
secret/server-config-tool/mac2/pgadmin
secret/server-config-tool/mac2/postgres-replication
```

Mac2 uses a separate AppRole with a separate policy:

```text
secrets/server-config-tool-mac2-read.hcl
secrets/mac2-approle/role_id
secrets/mac2-approle/secret_id
```

The Mac2 policy can read `secret/server-config-tool/mac2/*`, but it cannot read the Mac1 paths.

To run Mac2 against the central Mac1 Vault, copy this repo plus the ignored `secrets/mac2-approle` folder to Mac2, then run this on Mac2:

```zsh
cd /Users/oladimejishodipe/Server_Config_Tool/Ansible
docker compose -f docker-compose.yml -f docker-compose.mac2-central-vault.yml up -d vault_agent grafana postgres postgres_exporter pgadmin
```

That override makes Mac2 `vault_agent` connect to Mac1 Vault at:

```text
http://192.168.1.148:8200
```

It also keeps the local Mac2 `vault` service behind the `mac1-only` profile so normal Mac2 startup uses Mac1 Vault as the central secret store.

To apply updated Vault secrets to running containers:

```zsh
docker compose up -d --force-recreate vault_agent grafana postgres postgres_exporter pgadmin
```

## Stop the lab

```zsh
docker compose down
```
