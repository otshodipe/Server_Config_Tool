# Puppet Server And Agent Guide

## Important Idea

Puppet agents do not normally listen for the Puppet Server.

The normal flow is:

```text
Puppet agent on linux1
  -> connects to Puppet Server on port 8140
  -> requests a catalog
  -> applies the catalog locally
```

So the Puppet Server listens. The Puppet agents connect to it.

## What The Agent Needs

Each container needs:

- Puppet agent installed
- `/etc/puppetlabs/puppet/puppet.conf`
- a server name, usually `puppet`
- a unique cert name, such as `linux1`
- network access to Puppet Server port `8140`

Example agent config:

```ini
[main]
server = puppet
certname = linux1
environment = production
runinterval = 30m

[agent]
report = true
pluginsync = true
```

## Configure The Containers As Agents

From this folder:

```bash
cd /Users/oladimejishodipe/Documents/Server_Config_Tool/Puppet
```

Install Puppet in the containers:

```bash
./scripts/install_puppet.sh
```

Configure all containers to use a Puppet Server named `puppet`:

```bash
./scripts/configure_agents_for_server.sh
```

Configure one container only:

```bash
./scripts/configure_agents_for_server.sh linux1
```

Use a different Puppet Server hostname:

```bash
PUPPET_SERVER=puppet.example.test ./scripts/configure_agents_for_server.sh
```

## First Agent Run

From a container:

```bash
ssh linux1
sudo puppet agent --test
```

On the first run, the agent creates a certificate request and sends it to the Puppet Server.

It may stop with a message saying the certificate is not signed yet. That is normal.

## Sign Certificates On The Puppet Server

On the Puppet Server, list pending certificates:

```bash
sudo /opt/puppetlabs/bin/puppetserver ca list
```

Sign one:

```bash
sudo /opt/puppetlabs/bin/puppetserver ca sign --certname linux1
```

Sign all pending certificates in a lab:

```bash
sudo /opt/puppetlabs/bin/puppetserver ca sign --all
```

Then rerun on the agent:

```bash
sudo puppet agent --test
```

## Difference From `puppet apply`

`puppet apply`:

```text
local manifest -> local machine
```

It does not need a Puppet Server.

`puppet agent --test`:

```text
agent container -> Puppet Server -> catalog -> agent container
```

It requires a Puppet Server and signed certificates.
