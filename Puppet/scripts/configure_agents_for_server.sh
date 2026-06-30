#!/usr/bin/env bash
set -euo pipefail

puppet_server="${PUPPET_SERVER:-puppet}"
environment="${PUPPET_ENVIRONMENT:-production}"

ssh_opts=(
  -o ConnectTimeout=10
  -o ConnectionAttempts=1
  -o ServerAliveInterval=5
  -o ServerAliveCountMax=2
)

if [ "$#" -gt 0 ]; then
  hosts=("$@")
else
  hosts=(linux1 linux2 linux3 linux4 linux5)
fi

wait_for_ssh() {
  local host="$1"

  for attempt in 1 2 3 4 5 6; do
    if ssh "${ssh_opts[@]}" "${host}" 'true' >/dev/null 2>&1; then
      return 0
    fi

    echo "    Waiting for SSH on ${host} (${attempt}/6)"
    sleep 5
  done

  echo "ERROR: Could not connect to ${host} over SSH." >&2
  return 1
}

for host in "${hosts[@]}"; do
  echo "==> Configuring ${host} as a Puppet agent for server '${puppet_server}'"
  wait_for_ssh "${host}"

  ssh "${ssh_opts[@]}" "${host}" "sudo mkdir -p /etc/puppetlabs/puppet"

  ssh "${ssh_opts[@]}" "${host}" "cat <<EOF | sudo tee /etc/puppetlabs/puppet/puppet.conf >/dev/null
[main]
server = ${puppet_server}
certname = ${host}
environment = ${environment}
runinterval = 30m

[agent]
report = true
pluginsync = true
EOF"

  ssh "${ssh_opts[@]}" "${host}" "sudo puppet config print server certname environment runinterval"
done
