# Ansible

Creates the homelab's Debian VMs on Proxmox and sets them up for Docker.

| File | Does |
| :--- | :--- |
| `make-template.sh` | Builds a Debian 13 cloud-init template on Proxmox. Run once |
| `create.yml` | Clones the template into each VM that does not exist yet |
| `configure.yml` | Sets up the VMs using the roles below. Safe to re-run |
| `roles/base` | Packages, users and groups, SSH key, DNS |
| `roles/nfs` | TrueNAS mounts |
| `roles/docker` | Docker, started only once the NFS mounts are up |
| `roles/tailscale` | Installs Tailscale; joining is by hand |
| `roles/dev` | Dev VM only: mise, compilers and paseo. Projects pick their own tools in `mise.toml` |
| `roles/hermes` | Hermes VM only: Hermes Agent as a systemd service, under its own `hermes` user |
| `group_vars/all.yml` | Settings shared by every VM |
| `inventory.example/` | Which machines exist, with made-up IPs. The real one is in a private submodule |

## Use

Needs [uv](https://docs.astral.sh/uv/), which installs the pinned Ansible version, and SSH access to Proxmox as root.

```sh
cd ansible
ssh root@<proxmox-ip> 'bash -s' < make-template.sh
uv run ansible-playbook create.yml --limit <hosts,>
uv run ansible-playbook configure.yml --limit <hosts,> --tags base   # one role
uv run ansible-playbook configure.yml --limit <hosts,>               # all of them
```

- Changing cores, memory or disk in the inventory does not affect a VM that already exists.
- If `create.yml` fails halfway, remove that VM in Proxmox before running it again.
- After recreating a VM, clear its old SSH host key: `ssh-keygen -R <ip>`.

### Paseo

Paseo stays on localhost until dev has joined Tailscale and has a password.

1. `uv run ansible-playbook create.yml --limit dev`, then `configure.yml --limit dev`.
2. On dev, join the tailnet: `sudo tailscale up --hostname=dev`.
3. On dev as `daniel`, set a password: `paseo daemon set-password`.
4. `uv run ansible-playbook configure.yml --limit dev --tags dev` to open paseo on the tailnet.

To upgrade, run on dev:
`sudo env PATH=/opt/paseo/bin:$PATH npm install -g @getpaseo/cli@latest && sudo systemctl restart paseo`.

### Hermes

Hermes runs as its own `hermes` user, which has no sudo. Run as `daniel`, `hermes ...` runs as that user.
Its Webapp stays on localhost until the VM has joined Tailscale.

1. `uv run ansible-playbook create.yml --limit hermes`, then `configure.yml --limit hermes`.
2. On hermes, join the tailnet: `sudo tailscale up --hostname=hermes`.
3. `uv run ansible-playbook configure.yml --limit hermes --tags hermes` to serve the Webapp at
   `https://hermes.<tailnet>.ts.net` through `tailscale serve`.
4. On hermes, sign in with Nous: `hermes auth add nous`.
5. Register the Webapp: `hermes webapp register --public-url https://hermes.<tailnet>.ts.net`.
6. `sudo systemctl restart hermes-gateway`, then open `https://hermes.<tailnet>.ts.net`.

To upgrade, run `hermes update` on hermes.
