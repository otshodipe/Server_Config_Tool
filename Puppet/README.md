# Puppet Container Lab

This is a small Puppet project for the `linux1` through `linux5` containers.

It teaches the core Puppet idea: describe the desired state of a machine, then let Puppet make the machine match that state.

## What This Project Does

The `apache_site` module makes sure each container has:

- the `apache2` package installed
- `/var/www/html` present
- `/var/www/html/index.html` rendered from a Puppet template
- the `apache2` service running

## How This Works With Ansible

The lab now uses three layers:

```text
Docker image: persistent base tools inside every recreated container
Ansible: remote orchestration over SSH
Puppet: desired-state configuration from the Puppet Server
```

The Docker image should contain tools that must survive container recreation, such as:

- `python3` for Ansible
- `openssh-server` for SSH access
- `puppet` for Puppet agent runs
- `kubectl` and `minikube` for Kubernetes practice

Ansible can still install or update those tools, but anything installed only into a running container disappears when Compose recreates that container. Baking the baseline tools into the image prevents that.

Puppet now manages the Apache site through the Puppet Server. If Ansible and Puppet both manage `/var/www/html/index.html`, whichever tool runs last will set the page content. For learning, that is okay. In production, pick one owner for each file/service.

## Project Layout

```text
Puppet/
  manifests/
    site.pp
  modules/
    apache_site/
      manifests/
        init.pp
      templates/
        index.html.epp
  scripts/
    install_puppet.sh
    apply_puppet.sh
    check_site.sh
```

## Run It

From this folder:

```bash
cd /Users/oladimejishodipe/Documents/Server_Config_Tool/Puppet
```

Install Puppet inside all containers:

```bash
./scripts/install_puppet.sh
```

Apply the Puppet module to all containers:

```bash
./scripts/apply_puppet.sh
```

Check the managed Apache page:

```bash
./scripts/check_site.sh
```

Run against one container only:

```bash
./scripts/install_puppet.sh linux1
./scripts/apply_puppet.sh linux1
./scripts/check_site.sh linux1
```

## Important Puppet Concepts

- `manifests/site.pp`: entry point. It says which classes apply to a node.
- `class apache_site`: reusable configuration code.
- `package`: manages installed software.
- `file`: manages files and directories.
- `service`: manages running services.
- `epp`: Puppet's template format.

## Useful Manual Command

After the project is copied to a container, this is what the apply script runs:

```bash
sudo puppet apply --modulepath=/home/ansible/puppet_lab/modules /home/ansible/puppet_lab/manifests/site.pp
```
