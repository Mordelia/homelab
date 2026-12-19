# Homelab Infrastructure

<p align="center">
  <img src="https://img.shields.io/badge/Debian-CE0058?style=for-the-badge&logo=debian&logoColor=white" />
  <img src="https://img.shields.io/badge/Platform-OpenMediaVault-blue?style=for-the-badge&logo=openmediavault&logoColor=white"/>
  <img src="https://img.shields.io/badge/Docker-2496ED?style=for-the-badge&logo=docker&logoColor=white"/>
  <img src="https://img.shields.io/badge/Portainer-13BEF9?style=for-the-badge&logo=portainer&logoColor=white"/>
  <img src="https://img.shields.io/badge/Nextcloud-0082C9?style=for-the-badge&logo=nextcloud&logoColor=white"/>
  <img src="https://img.shields.io/badge/Nginx-009639?style=for-the-badge&logo=nginx&logoColor=white"/>
  <img src="https://img.shields.io/badge/Wiki.js-0066FF?style=for-the-badge&logo=wikidot&logoColor=white"/>
  <img src="https://img.shields.io/badge/License-MIT-green?style=for-the-badge"/>
</p>


This repository documents the configuration of my **personal homelab**, using **Docker** to orchestrate and maintain multiple self-hosted services.

> **Warning:** all sensitive values (IPs, exposed ports, passwords, tokens, keys) are replaced with `xxxx` / `example.local`. Never commit a real `.env`. 

## 🖥️ Main machine — NAS (Debian 12, OpenMediaVault)

| Service | Observed state | In this repo |
|----------|---------------|-------------|
| **OpenMediaVault** | Base OS | — (infra) |
| **Portainer CE** | Running (launched via `docker run`, `portainer_data` volume) | Mention only, no compose |
| **Nginx Proxy Manager** | Running | `docker/nginx/` |
| **Nextcloud** | Running (2 containers, image pinned to major 35) | `docker/nextcloud/` |
| **Homer** | Running | `docker/homer/` |
| **Glance** | Running | `docker/glance/` (compose + `.env.example`, config not versioned) |
| **Diun** | Running | `docker/diun/` |
| **Portracker** | Running | `docker/portracker/` |
| **Posterizarr** | Running | `docker/posterizarr/` |
| **Speedtest Tracker** | Running | `docker/speedtest-tracker/` |
| **Wiki.js** | Running (2 containers) | `docker/wikijs/` |
| **Vert / Vertd** | Running | `docker/vert/` |
| **Monitoring** (Prometheus, Grafana, Alertmanager → Discord, cAdvisor, Node Exporter, Blackbox incl. Pi-hole DNS and TLS probes, smartctl-exporter, Pushgateway, Uptime Kuma) | Running (rules: base, SMART, backups, updates, certificates, vulnerabilities) | `docker/monitoring/` |
| **Dozzle** (live container logs of both machines) | Running | `docker/dozzle/` |
| **CrowdSec** (reads the proxy logs, bans scanners in Nginx Proxy Manager) | Running | `docker/crowdsec/` |
| **homelab-services** (one list of services feeding every tool) | Script, run on demand | `docker/homelab-services/` |
| **Backups** (restic REST server, append-only, receives the small machine's backups) | Running, nightly | `docker/backup/` |
| **NetAlertX** (LAN scan, Discord alert when an unknown device appears) | Running | `docker/netalertx/` |
| **Pterodactyl** (game server panel, runs the Terraria servers on demand) | Running (4 containers) | `docker/pterodactyl/` |
| **Scanopy** (map of the network, containers and services, daily scan) | Running (3 containers) | `docker/scanopy/` |
| **Plex** | Running natively (Debian package, not Docker) | Mention only |
| **WireGuard** | Running | Mention only (sensitive confs/keys, not versioned) |

## 📡 Small machine — Pi-hole + home automation (Debian 13)

| Service | Observed state | In this repo |
|----------|---------------|-------------|
| **Pi-hole + Unbound** (recursive resolver, DNSSEC, no Google upstream) | Running | `docker/pihole/` |
| **Home Assistant** | Running (`network_mode: host`) | `docker/homeassistant/` |
| **Whisper** (wyoming-whisper, FR voice for HA) | Running | `docker/whisper/` |
| **Portainer Agent** | Running (managed by the main Portainer) | Mention only |
| **Monitoring agents** (cAdvisor, smartctl-exporter, scraped by the NAS) | Running | `docker/monitoring-agent/` |
| **Portracker** (own instance, read by the Portracker of the NAS) | Running | `docker/portracker-small/` |
| **Dozzle agent** (read by the Dozzle of the NAS) | Running | `docker/dozzle-agent/` |
| **Diun** (own instance, same Discord webhook) | Running | `docker/diun-small/` |
| **Backups** (restic REST server, receives the NAS backups) | Running, nightly | `docker/backup/` |

## 📁 Repository Structure
```
homelab/
├── docker/
│ ├── backup/
│ │ └── scripts/
│ ├── crowdsec/
│ │ ├── acquis.d/
│ │ ├── nginx/
│ │ └── scripts/
│ ├── diun/
│ ├── diun-small/
│ ├── dozzle/
│ ├── dozzle-agent/
│ ├── glance/
│ ├── homeassistant/
│ ├── homer/
│ │ └── homer_data/
│ ├── homelab-services/
│ │ └── scripts/
│ ├── monitoring/
│ │ ├── blackbox/
│ │ ├── prometheus/
│ │ └── scripts/
│ ├── monitoring-agent/
│ ├── netalertx/
│ │ └── config/
│ ├── nextcloud/
│ ├── nginx/
│ ├── pihole/
│ ├── portracker/
│ ├── portracker-small/
│ ├── posterizarr/
│ ├── pterodactyl/
│ ├── scanopy/
│ ├── speedtest-tracker/
│ ├── vert/
│ ├── whisper/
│ └── wikijs/
├── .gitignore
└── README.md
```

## 🧾 Deployment
Each service can be deployed individually:
```bash
cd docker/<service_name>
docker compose up -d
```
First copy `.env.example` files to `.env` and fill in the real values locally (never committed).

## 🧩 Declaring services
`docker/homelab-services/services.yml` is the single list of services. `homelab-services` reads it and keeps **Nginx Proxy Manager** (always behind an access list), **Pi-hole** local DNS, **Homer**, **Glance**, **Uptime Kuma** and the **Prometheus** probes in line with it.

```bash
homelab-expose dozzle 192.168.x.x xxxx --homer Monitoring --glance Monitoring   # new service -> dozzle.lan
homelab-services plan      # what would change
homelab-services apply     # apply services.yml
homelab-services off vert  # withdraw a service everywhere, keep it in the list
```

The scripts go in `~/bin/` on the NAS (Python 3 + PyYAML), `homelab-services.example.json` in `~/.config/homelab-services.json`. Run `npm-credentials.sh` once: it creates a limited Nginx Proxy Manager account for the script.

## 🩺 Housekeeping
`docker/monitoring/scripts/homelab-status` runs from cron on each machine, without root:

| Job | When | Content |
|----------|---------------|-------------|
| `status` | Daily | Pending apt / Docker updates and reboots, sent to Pushgateway |
| `cleanup` | Sunday | Removes unused images a registry can give back (never containers or volumes) |
| `report` | Sunday (NAS only) | Weekly summary on Discord |

`docker/monitoring/scripts/homelab-trivy` looks for known vulnerabilities in the images in use (**Trivy**, pinned by digest, no access to the Docker socket). It shares the configuration file of `homelab-status`:

| Job | When | Content |
|----------|---------------|-------------|
| `scan` | Daily | Checks every image used by a container, sent to Pushgateway |
| `notify` | Daily (NAS only, after the scans) | Discord message for new actively exploited flaws (CISA list) |
| `report` | Sunday (NAS only) | Weekly summary on Discord |
| `list [name]` | On demand | Details for one service |

`docker/crowdsec/scripts/crowdsec-npm-sync` runs every minute and copies the CrowdSec bans into Nginx Proxy Manager (`docker/crowdsec/nginx/` goes in its `/data/nginx/custom/`).

## 💾 Backups
Each machine backs up to the other one every night with **restic**, through a REST server in **append-only** mode (a compromised client cannot delete its own backups).

| Job | When | Content |
|----------|---------------|-------------|
| NAS → small machine | 02:30 | DB dumps (Nextcloud, Wiki.js), Docker volumes, compose dirs, WireGuard config, Nextcloud data |
| Small machine → NAS | 03:00 | Home Assistant config (+ consistent SQLite copy), compose dirs, Pi-hole config |
| Retention (receiving side) | Sunday 05:00 | 7 daily, 4 weekly, 6 monthly + `restic check` |

Scripts are in `docker/backup/scripts/` (installed in `/usr/local/sbin/`), secrets live in `/root/.backup/` on each machine (never committed). Status is exported to node-exporter and alerts go to Discord (`docker/monitoring/prometheus/rules/backup.yml`).

## 🚀 Future Improvements
- Set up Jellyfin
- Set up Overleaf

## 🪪 License
This project is released under the MIT License.
It is intended for educational and self-hosting reference purposes.

---
