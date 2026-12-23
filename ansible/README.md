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

Paseo stays on localhost until dev has joined Tailscale and has a password. To open it on the tailnet,
run `paseo daemon set-password` on dev as `daniel`, then `configure.yml --limit dev --tags dev` again.

Upgrade paseo on the dev VM with
`sudo env PATH=/opt/paseo/bin:$PATH npm install -g @getpaseo/cli@latest && sudo systemctl restart paseo`.

Hermes keeps its Webapp on localhost until the VM has joined Tailscale. Then run `configure.yml --limit
hermes --tags hermes` again to serve it at `https://hermes.<tailnet>.ts.net`, and on the VM as `daniel`:
`hermes auth add nous`, `hermes webapp register --public-url https://hermes.<tailnet>.ts.net`, then
`sudo systemctl restart hermes-gateway`. `hermes ...` run as `daniel` runs as the `hermes` user, which
has no sudo. Upgrade with `hermes update`.

- Changing cores, memory or disk in the inventory does not affect a VM that already exists.
- If `create.yml` fails halfway, remove that VM in Proxmox before running it again.
- After recreating a VM, clear its old SSH host key: `ssh-keygen -R <ip>`.
