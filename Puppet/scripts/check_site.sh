#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -gt 0 ]; then
  hosts=("$@")
else
  hosts=(linux1 linux2 linux3 linux4 linux5)
fi

for host in "${hosts[@]}"; do
  echo "==> ${host}"
  ssh "${host}" "hostname && curl -fsS http://localhost | sed -n '1,12p'"
done
