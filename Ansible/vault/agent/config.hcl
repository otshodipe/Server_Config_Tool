pid_file = "/tmp/vault-agent.pid"

vault {
  address = "http://vault:8300"
}

auto_auth {
  method "approle" {
    mount_path = "auth/approle"

    config = {
      role_id_file_path = "/vault/approle/role_id"
      secret_id_file_path = "/vault/approle/secret_id"
      remove_secret_id_file_after_reading = false
    }
  }

  sink "file" {
    config = {
      path = "/tmp/vault-agent-token"
    }
  }
}

template_config {
  static_secret_render_interval = "30s"
}

template {
  source = "/vault/agent/templates/grafana-admin-user.ctmpl"
  destination = "/vault/secrets/grafana-admin-user"
}

template {
  source = "/vault/agent/templates/grafana-admin-password.ctmpl"
  destination = "/vault/secrets/grafana-admin-password"
}

template {
  source = "/vault/agent/templates/postgres-user.ctmpl"
  destination = "/vault/secrets/postgres-user"
}

template {
  source = "/vault/agent/templates/postgres-password.ctmpl"
  destination = "/vault/secrets/postgres-password"
}

template {
  source = "/vault/agent/templates/postgres-db.ctmpl"
  destination = "/vault/secrets/postgres-db"
}

template {
  source = "/vault/agent/templates/postgres-exporter-dsn.ctmpl"
  destination = "/vault/secrets/postgres-exporter-dsn"
}

template {
  source = "/vault/agent/templates/pgadmin-email.ctmpl"
  destination = "/vault/secrets/pgadmin-email"
}

template {
  source = "/vault/agent/templates/pgadmin-password.ctmpl"
  destination = "/vault/secrets/pgadmin-password"
}

template {
  source = "/vault/agent/templates/postgres-replication-user.ctmpl"
  destination = "/vault/secrets/postgres-replication-user"
}

template {
  source = "/vault/agent/templates/postgres-replication-password.ctmpl"
  destination = "/vault/secrets/postgres-replication-password"
}

template {
  source = "/vault/agent/templates/jenkins-ansible-key.ctmpl"
  destination = "/vault/secrets/jenkins-ansible-key"
  perms = 0644
}

template {
  source = "/vault/agent/templates/jenkins-admin-user.ctmpl"
  destination = "/vault/secrets/jenkins-admin-user"
}

template {
  source = "/vault/agent/templates/jenkins-admin-password.ctmpl"
  destination = "/vault/secrets/jenkins-admin-password"
}

template {
  source = "/vault/agent/templates/keycloak-admin-user.ctmpl"
  destination = "/vault/secrets/keycloak-admin-user"
}

template {
  source = "/vault/agent/templates/keycloak-admin-password.ctmpl"
  destination = "/vault/secrets/keycloak-admin-password"
}

template {
  source = "/vault/agent/templates/grafana-oauth-client-secret.ctmpl"
  destination = "/vault/secrets/grafana-oauth-client-secret"
}

template {
  source = "/vault/agent/templates/jenkins-oauth-client-secret.ctmpl"
  destination = "/vault/secrets/jenkins-oauth-client-secret"
}

template {
  source = "/vault/agent/templates/vault-oauth-client-secret.ctmpl"
  destination = "/vault/secrets/vault-oauth-client-secret"
}
