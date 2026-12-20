# homelab-bootstrap

This repository collects and documents tools for deploying my homelab, including
Terraform, Ansible, and autoinstall.

## Local secrets

Keep the plaintext `.env` file in the project root for local use. Git ignores
it, so do not commit it. The encrypted copy is `homelab.sops.env`; commit that
file instead. The tracked `.sops.yaml` contains the age public key used to
encrypt it. Keep the matching age private key outside the repository.

The private key path should be set in your shell:

```sh
export SOPS_AGE_KEY_FILE="$HOME/.secrets/age.key"
```

If you just added this to `~/.zshrc`, open a new terminal or run `source ~/.zshrc`.

### Update the encrypted copy

Edit `.env` with your local environment variables, then encrypt it:

```sh
sops encrypt .env > homelab.sops.env
```

Commit `homelab.sops.env`, not `.env`.

### Restore the local `.env`

Decrypt the encrypted copy when you need to recreate `.env`:

```sh
sops decrypt homelab.sops.env > .env
chmod 600 .env
```

### Run Ansible with encrypted secrets

SOPS can provide the variables to Ansible for one command without writing a
plaintext file:

```sh
cd ansible/playbooks
sops exec-env ../../homelab.sops.env 'ansible-playbook apt-update.yml --limit westgate --ask-become-pass'
```

For several commands, start a temporary shell with the secrets loaded:

```sh
sops exec-env ../../homelab.sops.env 'zsh'
```

Then run playbooks normally in that shell, for example:

```sh
ansible-playbook apt-update.yml --limit westgate --ask-become-pass
ansible-playbook apt-upgrade.yml --limit westgate --ask-become-pass
```

Run `exit` when finished. The secrets are available to commands started from
that shell until you exit it.

In a playbook, read only the needed variable with
`lookup('ansible.builtin.env', 'VARIABLE_NAME')`. Use `no_log: true` on tasks
that handle secrets.
