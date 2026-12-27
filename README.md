# home-server

A self-hosted home server managed with Docker Compose and Bash over SSH.
Built for Raspberry Pi 4/5 first, and meant to work on Debian-based Linux in general.

> **Status:** early development. The repository layout is in place; scripts and stacks are not available yet.

## Planned features

- [ ] Bootstrap a fresh server over SSH
- [ ] Pi-hole + Unbound for network-wide ad blocking and local DNS resolution
- [ ] Portainer for container status and logs
- [ ] Update to a tagged release over SSH, with health checks and rollback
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

## Development

Install [pre-commit](https://pre-commit.com) and enable the hooks, which include a secret scan:

```bash
pre-commit install
```

Commits follow [Conventional Commits](https://www.conventionalcommits.org). [release-please](https://github.com/googleapis/release-please) uses them to manage versions and the changelog.

## License

[MIT](LICENSE)
