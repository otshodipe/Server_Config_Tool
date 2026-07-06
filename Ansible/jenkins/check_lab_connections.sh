#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

wait_for_url() {
  name="$1"
  url="$2"
  for _ in $(seq 1 30); do
    if curl -fsS "$url" >/dev/null 2>&1; then
      echo "$name is ready"
      return 0
    fi
    sleep 2
  done
  echo "$name did not become ready: $url" >&2
  return 1
}

echo "Checking local lab services..."
curl -fsS http://grafana.lab:3000/api/health | jq -r '.database'
wait_for_url "Prometheus" http://prometheus.lab:9090/-/ready
wait_for_url "Loki" http://loki.lab:3100/ready
curl -fsS http://vault:8300/v1/sys/health | jq -r '.initialized, .sealed'

echo "Checking Mac1 container SSH..."
for host in linux1 linux2 linux3 linux4 linux5; do
  ssh -i /var/jenkins_home/.ssh/ansible_key ansible@"$host" 'hostname'
done

echo "Checking Mac2 container SSH through Mac2 published ports..."
for port in 2221 2222 2223 2224 2225; do
  ssh -i /var/jenkins_home/.ssh/ansible_key -p "$port" ansible@192.168.1.158 'hostname'
done

echo "Checking load balancers..."
curl -fsSI http://load-balancer.lab | head -n 1
curl -fsSI http://192.168.1.158:8090 | head -n 1

echo "Jenkins can reach the lab resources."
