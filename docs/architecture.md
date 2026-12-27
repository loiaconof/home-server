# Architecture

This document describes the target design. Parts of it are not implemented yet.

## Principles

- **Git is the source of truth.** Stacks are changed in this repository, not in the Portainer UI.
- **The server runs releases.** It checks out a release tag, never an arbitrary commit.
- **Public code, private configuration.** Real values live only in `.env`.

## Server layout

| Path | Content |
|---|---|
| `/opt/home-server` | Clone of this repository, checked out at a release tag |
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

## Scripts

- `scripts/local/` runs on your computer. It only connects over SSH and calls the server scripts.
- `scripts/server/` holds the actual logic, so SSH commands and the systemd timer share it.
- `scripts/lib/` holds the shared functions.

## Releases

`scripts/`, `stacks/` and `systemd/` are versioned separately, so a version only changes when something in that folder does.

| Component | Tag | Changelog |
|---|---|---|
| `scripts` | `scripts-v<version>` | `scripts/CHANGELOG.md` |
| `stacks` | `stacks-v<version>` | `stacks/CHANGELOG.md` |
| `systemd` | `systemd-v<version>` | `systemd/CHANGELOG.md` |

1. Changes land on `main` with Conventional Commits.
2. release-please assigns each commit to a component by the files it touches. Commits outside these folders, such as `docs/` or `.github/`, do not trigger a release.
3. release-please opens one release pull request for all the components that changed.
4. Merging it creates one tag and one GitHub release per component.

`.release-please-manifest.json` holds the current version of each component. `v0.1.0` predates this scheme and was the only release of the whole repository.

Renovate runs weekly as a GitHub Actions workflow and can also be started manually. It proposes image updates as `fix(deps)` commits, so they result in a new `stacks` release.

It needs a `RENOVATE_TOKEN` repository secret: a fine-grained personal access token limited to this repository, with read and write access to Contents, Pull requests, Issues, Commit statuses and Workflows.
