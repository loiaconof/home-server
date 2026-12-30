# home-server

A self-hosted home server managed with Docker Compose and Bash over SSH.
Built for Raspberry Pi 4/5 first, and meant to work on Debian-based Linux in general.

> **Status:** stable for everyday use on a Raspberry Pi 4 with Raspberry Pi OS. Other Debian-based systems are not tested. Backups and rollback are not available yet: keep your own copy of `DATA_DIR`.

## Features

- [x] Connect to the server over SSH
- [x] Bootstrap a fresh server over SSH
- [x] Pi-hole + Unbound stack for ad blocking and recursive DNS resolution
- [x] Deploy the enabled stacks over SSH
- [ ] Use Pi-hole for the whole network: check whether the router can change the DNS server it hands out over DHCP, otherwise move DHCP to Pi-hole
- [x] Portainer for container status and logs
- [x] Jellyfin for films and series
- [x] qBittorrent, only through a VPN
- [x] Caddy as a reverse proxy, with HTTPS on a single hostname
- [ ] Back up before an update and roll back if it fails
- [ ] Optional update timer, disabled by default

## Layout

| Path | Content |
|---|---|
| `stacks/` | One folder per Docker Compose stack |
| `scripts/local/` | Scripts you run on your computer |
| `scripts/server/` | Scripts that run on the server |
| `scripts/lib/` | Shared shell functions |
| `systemd/` | Optional timer units |
| `docs/` | Documentation |

See [docs/architecture.md](docs/architecture.md) for the design and conventions.

## Configuration

```bash
cp .env.example .env
chmod 600 .env
```

Then edit `.env` with your own values. Git ignores it: never commit passwords, addresses, hostnames or SSH keys.

## Usage

```bash
scripts/local/connect.sh          # open a shell on the server
scripts/local/connect.sh uptime   # run a single command
scripts/local/bootstrap.sh        # set up SSH access, Docker, the repository and the USB media disk
scripts/local/deploy.sh           # copy .env and start the latest stacks release
scripts/local/deploy.sh my-branch # deploy a pushed branch, tag or commit instead
```

If you cannot log in with a key yet, `bootstrap.sh` offers to create a dedicated one, `~/.ssh/home_server`, and registers it on the server. You type the server password once, then the scripts use the key.

To reach the desktop of Raspberry Pi OS, set `ENABLE_VNC=true` in `.env` and run `bootstrap.sh`. Then connect a VNC client, such as TigerVNC, to `SERVER_HOST` with the server user and password. Remove the line and run it again to turn VNC off.

## Stacks

`ENABLED_STACKS` in `.env` lists the stacks to run. On each deploy, the stacks in the list are started and the others are stopped, keeping their data. Your local `.env` always replaces the one on the server.

When `dns` is enabled, the server itself also uses Pi-hole, with `9.9.9.9` as a fallback if Pi-hole does not answer. This needs NetworkManager, the default on Raspberry Pi OS.

To check or stop them, run on the server:

```bash
/opt/home-server/scripts/server/stacks.sh status
/opt/home-server/scripts/server/stacks.sh down dns
```

| Stack | Services | Web interface |
|---|---|---|
| `dns` | [Pi-hole](https://pi-hole.net), [Unbound](https://nlnetlabs.nl/projects/unbound/about/) | `https://<host>/pihole` |
| `portainer` | [Portainer](https://www.portainer.io) | `https://<host>/portainer`, user `admin` |
| `jellyfin` | [Jellyfin](https://jellyfin.org), needs a [media disk](docs/media-disk.md) | `http://<host>:8096` |
| `torrent` | [qBittorrent](https://www.qbittorrent.org) through a VPN with [Gluetun](https://github.com/qdm12/gluetun), see [the guide](docs/torrent.md) | `https://<host>/torrent`, user `admin` |
| `proxy` | [Caddy](https://caddyserver.com) | `https://<host>`, links to the others |

`<host>` is `SERVER_HOST` from `.env`. Pi-hole, Portainer and qBittorrent are only reachable through the `proxy` stack, so keep it enabled. Jellyfin has its own port, without HTTPS, because TV apps do not accept a self-signed certificate.

Browsers show a warning because Caddy signs its own certificate. To remove it, install `https://<host>/ca.crt` as a trusted authority on your device. Only do this on devices you control: whoever gets the authority's key from the server could impersonate any website to them.

## Development

Install [pre-commit](https://pre-commit.com) and enable the hooks, which include a secret scan:

```bash
pre-commit install
```

Commits follow [Conventional Commits](https://www.conventionalcommits.org). [release-please](https://github.com/googleapis/release-please) uses them to manage versions and the changelog.

## License

[MIT](LICENSE)
