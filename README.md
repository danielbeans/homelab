# 🏠 Homelab
[![Proxmox](https://img.shields.io/badge/Hypervisor-Proxmox-E57000?style=flat-square&logo=proxmox&logoColor=white)](https://www.proxmox.com/)
[![TrueNAS](https://img.shields.io/badge/Storage-TrueNAS-0095D5?style=flat-square&logo=truenas&logoColor=white)](https://www.truenas.com/)
[![Docker](https://img.shields.io/badge/Docker-24.0+-blue.svg?style=flat-square&logo=docker)](https://www.docker.com/)
[![Komodo](https://img.shields.io/badge/Stacks-Komodo-134e4a?style=flat-square&logo=docker&logoColor=white)](https://github.com/moghtech/komodo)
[![Ansible](https://img.shields.io/badge/Provisioning-Ansible-EE0000?style=flat-square&logo=ansible&logoColor=white)](https://www.ansible.com/)
[![Nginx Proxy Manager](https://img.shields.io/badge/Proxy-NPM-00C7B7?style=flat-square&logo=nginx&logoColor=white)](https://nginxproxymanager.com/)
[![Cloudflare](https://img.shields.io/badge/Network-Cloudflare-F38020?style=flat-square&logo=cloudflare&logoColor=white)](https://www.cloudflare.com/)
[![Tailscale](https://img.shields.io/badge/VPN-Tailscale-496495?style=flat-square&logo=tailscale&logoColor=white)](https://tailscale.com/)

---

## Tech Stack

| Category | Service |
| :--- | :--- |
| **Hypervisor** | [Proxmox VE](https://www.proxmox.com/) |
| **Storage** | [TrueNAS](https://www.truenas.com/truenas-scale/) VM with the HBA passed through, sharing ZFS datasets over NFS |
| **Containers** | [Docker Compose](https://docs.docker.com/compose/), deployed by [Komodo](https://github.com/moghtech/komodo) |
| **Provisioning** | [Ansible](https://www.ansible.com/) (`ansible/`): Debian 13 VMs from a cloud-init template |
| **Networking** | [Nginx Proxy Manager](https://nginxproxymanager.com/), [Cloudflare Tunnel](https://www.cloudflare.com/), [Pi-hole](https://pi-hole.net/) |
| **VPN** | [Tailscale](https://tailscale.com/), [ProtonVPN](https://protonvpn.com/) via gluetun |

## Layout

| Path | Contents |
| :--- | :--- |
| `stacks/` | Compose files. Values come from Komodo; only `$VAR` references live here |
| `ansible/` | Creates and configures the Proxmox VMs (see its README) |
| `scripts/` | One-off helpers |
| `homelab-config/` | Private submodule: Komodo sync, real inventory, secrets inventory |

## Network Diagram

```mermaid
flowchart TB
  User(("🌐 Internet")) -- Domain Name --> Router["🏠 Home Router"]
  Router -- Port 80/443 --> NPM
  CF(("☁️ Cloudflare")) -- Tunnel --> Cloudflared

  subgraph Proxmox["🖥️ Proxmox host"]
    subgraph TrueNAS["TrueNAS VM"]
      Storage[("💾 ZFS pool")]
    end
    subgraph Stacks["stacks VM"]
      Komodo["🐳 Komodo"]
      NPM["🛡️ Nginx Proxy Manager"]
      Cloudflared["cloudflared"]
      Apps["Apps"]
    end
    Dev["dev VM"]
    Plex["plex LXC (GPU)"]
  end

  NPM & Cloudflared -- Proxy Pass --> Apps
  Komodo -- Deploys --> Apps
  Apps -. NFS .-> Storage
  Plex -. NFS .-> Storage
```

## Todo
- [ ] Finish migration-checklist validation steps
- [ ] Turn on MediaFlow Proxy when upload speeds are faster (or figure out alternative)
- [ ] Set up router tailscale subnet