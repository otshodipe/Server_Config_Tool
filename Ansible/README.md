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

## Stop the lab

```zsh
docker compose down
```
