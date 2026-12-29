# Architecture

This document describes the target design. Parts of it are not implemented yet.

## Principles

- **Git is the source of truth.** Stacks are changed in this repository, not in the Portainer UI.
- **The server runs `stacks` releases.** It checks out a `stacks-v<version>` tag, never an arbitrary commit.
- **Public code, private configuration.** Real values live only in `.env`.

## Server layout

| Path | Content |
|---|---|
| `/opt/home-server` | Clone of this repository, checked out at a `stacks-v<version>` tag |
| `/opt/home-server/.env` | Configuration copied from your computer, mode `600` |
| `/srv/home-server` | Persistent container data (`DATA_DIR`), one folder per stack |

Data lives outside the clone, so changing release does not touch it.

## Stacks

A stack is a group of containers that live and stop together, defined in `stacks/<name>/compose.yaml`.

To add one:

1. Create `stacks/<name>/compose.yaml`.
2. Pin every image to an exact version. Do not use `latest`.
3. Store persistent data under `${DATA_DIR}/<name>`.
4. Add its variables to `.env.example` with placeholder values.
5. Add its name to `ENABLED_STACKS`.

If it has a web interface, do not publish its port. Serve it through the `proxy` stack instead:

1. Attach the service to the external `proxy` network, which `stacks.sh` creates.
2. Add its path to `stacks/proxy/caddy/Caddyfile` and a link to `stacks/proxy/caddy/www/index.html`.
3. If needed, tell the service which path it is served under.

The `torrent` stack is the exception: it shares a separate `torrent` network with the proxy only, so that qBittorrent cannot reach the other stacks. Its subnet is fixed because the firewall rules refer to it.

## Scripts

- `scripts/local/` runs on your computer. It only connects over SSH and calls the server scripts.
- `scripts/server/` holds the actual logic, so SSH commands and the systemd timer share it.
- `scripts/lib/` holds the shared functions.

## Releases

The repository has one overall version, kept as a general history. `scripts/`, `stacks/` and `systemd/` also have their own version, which only changes when something in that folder does.

| Component | Tag | Changelog |
|---|---|---|
| Whole repository | `v<version>` | `CHANGELOG.md` |
| `scripts` | `scripts-v<version>` | `scripts/CHANGELOG.md` |
| `stacks` | `stacks-v<version>` | `stacks/CHANGELOG.md` |
| `systemd` | `systemd-v<version>` | `systemd/CHANGELOG.md` |

1. Changes land on `main` with Conventional Commits.
2. Every `feat` or `fix` commit bumps the overall version, plus the version of each component whose files it touches. Other types, such as `docs`, `ci` or `chore`, do not trigger a release on their own.
3. release-please opens one release pull request for everything that changed.
4. Merging it creates one tag and one GitHub release for each version that changed.

`.release-please-manifest.json` holds all the current versions.

The server only follows `stacks` releases. A tag is a snapshot of the whole repository, so changes to `scripts/` and `systemd/` reach the server with the next `stacks` release.

Renovate runs weekly as a GitHub Actions workflow and can also be started manually. It proposes image updates as `fix(deps)` commits, so they result in a new release of `stacks` and of the whole repository.

It needs a `RENOVATE_TOKEN` repository secret: a fine-grained personal access token limited to this repository, with read and write access to Contents, Pull requests, Issues, Commit statuses and Workflows.
