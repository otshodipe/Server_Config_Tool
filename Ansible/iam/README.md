# IAM Lab With Keycloak

Keycloak is the identity server for this lab. It behaves like the user and role side of AWS IAM: it stores users, groups, roles, and application login clients.

In this version, Keycloak is active for identity and is integrated with the services that support OIDC cleanly in this lab:

- Grafana has a Keycloak login button.
- Vault has a Keycloak OIDC auth method.
- Jenkins has a Keycloak client and secret prepared, but Jenkins still needs an OIDC plugin before it can enforce Keycloak login.
- Services like Prometheus, Loki, PostgreSQL, Apache, and the load balancer do not enforce Keycloak by themselves. To protect those with Keycloak, put an auth gateway or reverse proxy in front of them.

The existing direct service ports are still open so you do not get locked out while learning.

The imported realm is `server-config-tool`.

Starter users:

- `lab-admin`
- `lab-developer`
- `lab-viewer`

Their passwords are not committed to Git. They are generated or read from the ignored `Ansible/.env` file by `scripts/bootstrap_vault.sh`, then applied to Keycloak by `scripts/configure_keycloak_integrations.sh`.

All starter users are currently in `lab-full-access-users`, so they all receive the `lab-full-access` role. Later, move users into stricter groups like `lab-deployers` or `lab-viewers`.

AWS IAM style mapping:

- AWS IAM user = Keycloak user
- AWS IAM group = Keycloak group
- AWS IAM role = Keycloak realm role or client role
- AWS IAM policy = role design plus app enforcement
- AWS resource = Jenkins, Grafana, Vault, PostgreSQL, website, containers

To create a user in the UI:

1. Open `http://localhost:8089`.
2. Log in with the Keycloak admin account from Vault.
3. Select the `server-config-tool` realm.
4. Go to `Users`.
5. Create the user.
6. Set a password under `Credentials`.
7. Add the user to a group under `Groups`.

To manage permissions:

1. Create a role such as `deploy-application`.
2. Put users in a group such as `lab-deployers`.
3. Assign the role to that group.
4. Connect an application like Grafana or Jenkins to Keycloak.
5. Configure that application to allow or deny actions based on the role.

The JSON files in `iam/policies` are AWS-style policy examples for learning. Keycloak does not enforce those JSON files directly. They describe the permissions we will later translate into app-specific rules or an OPA policy engine.

Active URLs:

- Keycloak admin: `http://localhost:8089`
- Grafana with Keycloak login: `http://localhost:3000/login`
- Vault with OIDC login option: `http://localhost:8200/ui/`

Current full-access rule:

- Any user in `lab-full-access-users` should be treated as an admin for the lab.
- Grafana maps Keycloak-authenticated users to Grafana Admin for now.
- Vault maps Keycloak-authenticated users to the `lab-full-access` Vault policy for now.
