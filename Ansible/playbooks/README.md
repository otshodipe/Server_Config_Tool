# Ansible Playbooks

These playbooks target the `linux` group in:

```text
/Users/oladimejishodipe/Ansible/inventory.ini
```

## Playbooks

- `install_postgresql.yml`: installs PostgreSQL database packages.
- `install_nginx.yml`: installs Nginx and creates a simple index page.
- `install_apache.yml`: installs Apache and creates a simple index page.
- `install_docker.yml`: installs Docker packages and adds the `ansible` user to the `docker` group.
- `install_app_server.yml`: installs common app server tools, Java, Python tooling, Git, and creates `/opt/sample-app`.
- `install_minikube.yml`: installs Minikube and kubectl.
- `site.yml`: imports all playbooks.
- `install_all_services.yml`: one combined playbook with everything in a single file.
- `deploy_devops_site.yml`: deploys the DevOps tips website template to Apache.
- `devops_site.html.j2`: the HTML template used by `deploy_devops_site.yml`.

## Run examples

Do not run these unless you are ready to install the packages.

```zsh
cd /Users/oladimejishodipe/Ansible
ansible-playbook -i inventory.ini playbooks/install_nginx.yml
ansible-playbook -i inventory.ini playbooks/install_postgresql.yml
ansible-playbook -i inventory.ini playbooks/install_all_services.yml
ansible-playbook -i inventory.ini playbooks/site.yml
ansible-playbook -i inventory.ini playbooks/deploy_devops_site.yml
```

## Minikube note

The lab machines are Docker containers, not full virtual machines. Installing Minikube is fine, but starting a Kubernetes cluster inside these containers may require extra Docker privileges and Docker access that the current lab containers were not designed for.
