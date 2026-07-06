#!/usr/bin/env bash
set -euo pipefail

mkdir -p /var/jenkins_home/.ssh

for _ in {1..60}; do
  [[ -s /vault/secrets/jenkins-ansible-key && -s /vault/secrets/jenkins-admin-user && -s /vault/secrets/jenkins-admin-password && -s /vault/secrets/jenkins-oauth-client-secret ]] && break
  sleep 1
done

if [[ -s /vault/secrets/jenkins-ansible-key ]]; then
  cp /vault/secrets/jenkins-ansible-key /var/jenkins_home/.ssh/ansible_key
  chmod 600 /var/jenkins_home/.ssh/ansible_key
else
  echo "WARN: /vault/secrets/jenkins-ansible-key was not rendered; Jenkins SSH deploys may fail." >&2
fi

if [[ -s /vault/secrets/jenkins-admin-user && -s /vault/secrets/jenkins-admin-password ]]; then
  export JENKINS_ADMIN_ID="$(cat /vault/secrets/jenkins-admin-user)"
  export JENKINS_ADMIN_PASSWORD="$(cat /vault/secrets/jenkins-admin-password)"
  mkdir -p /var/jenkins_home/init.groovy.d
  cp /usr/share/jenkins/ref/init.groovy.d/basic-security.groovy /var/jenkins_home/init.groovy.d/basic-security.groovy
else
  echo "WARN: Jenkins admin credentials were not rendered by Vault Agent." >&2
fi

if [[ -s /vault/secrets/jenkins-oauth-client-secret ]]; then
  export JENKINS_OIDC_CLIENT_SECRET="$(cat /vault/secrets/jenkins-oauth-client-secret)"
  export JENKINS_KEYCLOAK_WELL_KNOWN_URL="${JENKINS_KEYCLOAK_WELL_KNOWN_URL:-http://192.168.1.148:8089/realms/server-config-tool/.well-known/openid-configuration}"
  export CASC_JENKINS_CONFIG="${CASC_JENKINS_CONFIG:-/usr/share/jenkins/ref/casc_configs/jenkins-keycloak.yaml}"
else
  echo "WARN: Jenkins OIDC client secret was not rendered by Vault Agent." >&2
fi

cat > /var/jenkins_home/.ssh/config <<'EOF'
Host *
  StrictHostKeyChecking no
  UserKnownHostsFile /dev/null
EOF
chmod 600 /var/jenkins_home/.ssh/config

exec /usr/bin/tini -- /usr/local/bin/jenkins.sh
