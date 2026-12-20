# Ansible

These playbooks manage apt packages on your Linux servers. The playbooks and
Ansible configuration are safe to commit; your inventory contains your server's
address, username, and local SSH key path, so keep it out of Git.

## Set up your inventory

Create `ansible/playbooks/inventory.ini` on your machine with your own values:

```ini
[servers]
westgate ansible_host=SERVER_IP ansible_user=SSH_USERNAME ansible_ssh_private_key_file=/absolute/path/to/your/private_key
```

Replace the placeholders with the server's IP address, SSH username, and the
path to your private key on the computer running Ansible. Do not copy the
private key into this repository.

## Run a playbook

From the repository root, change into the playbooks directory:

```sh
cd ansible/playbooks
```

Check that Ansible can connect:

```sh
ansible westgate -m ping
```

Update the apt package cache:

```sh
ansible-playbook apt-update.yml --limit westgate --ask-become-pass
```

Upgrade installed packages:

```sh
ansible-playbook apt-upgrade.yml --limit westgate --ask-become-pass
```

`--ask-become-pass` prompts for the remote sudo password. Omit it if the
account has passwordless sudo.

## Use the official Debian apt mirror

If apt cannot resolve the DigitalOcean mirror, switch the host's Debian mirror
list to `deb.debian.org` and refresh the package cache:

```sh
ansible-playbook apt-use-debian-cdn.yml --limit westgate --ask-become-pass
```

This playbook updates `/etc/apt/mirrors/debian.list`. Run it before other
playbooks that need apt packages on hosts affected by the mirror resolution
failure.

## Work around Tailscale DNS routing and free port 53

If public DNS lookups fail while Tailscale DNS is enabled, or Pi-hole needs
host port 53, run:

```sh
ansible-playbook dns-workaround.yml --limit westgate --ask-become-pass
```

This disables systemd-resolved's stub listener and points `/etc/resolv.conf`
at its upstream DNS servers, freeing port 53 for Pi-hole. It keeps Tailscale
DNS enabled and configures systemd-resolved to route the tailnet suffix through
Tailscale while public DNS uses the network interfaces. Since `/etc/resolv.conf`
now points directly to the upstream list, applications using it may not honor
split-DNS routing; verify tailnet name lookups after applying. Tailscale may
reset the runtime DNS routing when it restarts; rerun the playbook if needed.
Restrict public inbound TCP/UDP 53 in the DigitalOcean firewall to avoid
exposing an open resolver.

## Install GitHub CLI and clone repositories

Install Git and GitHub CLI from Debian's apt repositories, authenticate the
SSH user with `GH_TOKEN` from the SOPS environment, and clone repositories
owned by that GitHub account into `~/code`:

```sh
sops exec-env ../../homelab.sops.env 'ansible-playbook github-repos.yml --limit westgate --ask-become-pass'
```

The playbook skips repository directories that already exist; it does not pull
or overwrite existing clones. GitHub CLI stores its authentication on the
managed host for the SSH user, so protect that account and its home directory.
`gh auth login --with-token` expects a classic personal access token; give it
the scopes required by GitHub CLI, including `repo` for private repositories.

## Install Oh My Zsh

Install `zsh` and `curl` if they are missing, then install Oh My Zsh for the
SSH user and set Zsh as that user's default shell:

```sh
ansible-playbook oh-my-zsh-install.yml --limit westgate --ask-become-pass
```

The installer is skipped if that user's `~/.oh-my-zsh` directory already
exists. Log out and reconnect after running the playbook for the default shell
change to take effect.

## Install Docker

Install Docker Engine and the Compose plugin from Docker's official apt
repository on Ubuntu or Debian. If the host already has conflicting Docker
packages from its distribution, review Docker's
[Ubuntu](https://docs.docker.com/engine/install/ubuntu/#uninstall-old-versions)
or [Debian](https://docs.docker.com/engine/install/debian/#uninstall-old-versions)
instructions before running this playbook; it does not remove existing packages.

```sh
ansible-playbook docker-install.yml --limit westgate --ask-become-pass
```

The playbook adds the SSH user to the `docker` group so Docker commands can run
without `sudo`. **Membership in this group grants root-equivalent access to the
host.** Log out and reconnect before using Docker, then verify the installation:

```sh
docker compose version
```

## Install Tailscale as a subnet router

This playbook is for Debian hosts. It advertises the host's default IPv4
subnet, enables IP forwarding, and disables subnet-route SNAT. It reads
`TS_AUTH_KEY` from the SOPS-provided environment and only uses the key if the
host is not already connected.

```sh
sops exec-env ../../homelab.sops.env 'ansible-playbook tailscale-subnet-router.yml --limit westgate --ask-become-pass'
```

Approve the advertised route in the Tailscale admin console and allow it in
your tailnet access policy. With SNAT disabled, your LAN also needs a return
route for Tailscale traffic through this host.