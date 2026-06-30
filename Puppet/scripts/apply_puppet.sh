#!/usr/bin/env bash
set -euo pipefail

project_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [ "$#" -gt 0 ]; then
  hosts=("$@")
else
  hosts=(linux1 linux2 linux3 linux4 linux5)
fi
remote_dir="/home/ansible/puppet_lab"

for host in "${hosts[@]}"; do
  echo "==> Copying Puppet project to ${host}"
  ssh "${host}" "rm -rf ${remote_dir} && mkdir -p ${remote_dir}"
  scp -r "${project_root}/manifests" "${project_root}/modules" "${host}:${remote_dir}/"

  echo "==> Applying Puppet on ${host}"
  ssh "${host}" "sudo puppet apply --modulepath=${remote_dir}/modules ${remote_dir}/manifests/site.pp"
done
