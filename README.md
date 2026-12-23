# Ubuntu sandbox runtime

**Provide an Ubuntu userland for interactive containers.**

`mwaeckerlin/ubuntu-base` is a runtime base for containers that need a shell, `apt` and the Ubuntu tools, such as SSH sandboxes. Its build hooks install packages and run configuration commands before switching a child image to the unprivileged user `somebody`.

Its configuration helpers follow the pattern of [mwaeckerlin/very-base](https://github.com/mwaeckerlin/very-base).

## Image authors

Use this image for interactive environments such as [mwaeckerlin/hermes] and [mwaeckerlin/openclaw]. The shell, package manager and Ubuntu userland are part of that runtime contract. For a service that needs only its executable and libraries, the shell-free runtime bases [mwaeckerlin/nodejs], [mwaeckerlin/php-fpm] and [mwaeckerlin/nginx] limit the installed tools.

Child images built on top switch to the non-root user automatically via the `ONBUILD USER ${RUN_USER}` hook (see below); the base image itself is root with a shell by design, so it can install packages and run an SSH daemon.

[mwaeckerlin/hermes]: https://github.com/mwaeckerlin/hermes
[mwaeckerlin/openclaw]: https://github.com/mwaeckerlin/openclaw
[mwaeckerlin/nodejs]: https://github.com/mwaeckerlin/nodejs
[mwaeckerlin/php-fpm]: https://github.com/mwaeckerlin/php-fpm
[mwaeckerlin/nginx]: https://github.com/mwaeckerlin/nginx

### Included tools

- Ubuntu with all official repositories (main, restricted, universe, multiverse)
- Non-root user `somebody` (group `somebody`) with home `/home/somebody`
- Locale configured via build arg `lang` (default: `en_US.UTF-8`)
- Colored prompt with container name
- Minimal footprint: unnecessary packages removed during build
- ONBUILD support for child images

### Build hooks

Child images automatically get:

1. `apt-get update && apt-get dist-upgrade -y`
2. `$PKG_INSTALL ${PACKAGES}` — install packages defined via `ARG PACKAGES`
3. `bash -c "${CONFIGURATION_COMMANDS}"` — run commands defined via `ARG CONFIGURATION_COMMANDS`
4. `USER ${RUN_USER}` — switch to non-root user

List packages in `PACKAGES` and build commands that need root in `CONFIGURATION_COMMANDS`. The last hook switches subsequent child instructions to `somebody`.

#### Build privileges

`PACKAGES` and `CONFIGURATION_COMMANDS` are executed as shell during the child **build** (`$PKG_INSTALL ${PACKAGES}`, `bash -c "${CONFIGURATION_COMMANDS}"`). They are build-time, image-author-controlled inputs — treat them like source code: a typo becomes a build failure, and anything you put there runs with build privileges. Do not feed untrusted values into these args.

### Child image

```dockerfile
ARG PACKAGES="nginx curl"
ARG CONFIGURATION_COMMANDS="echo 'done'"
FROM mwaeckerlin/ubuntu-base
```

The `PACKAGES` and `CONFIGURATION_COMMANDS` args must be declared **before** `FROM`.

### Environment variables

| Variable | Default | Description |
|---|---|---|
| `CONTAINERNAME` | `base` | Shown in shell prompt |
| `RUN_USER` | `somebody` | Non-root runtime user |
| `RUN_GROUP` | `somebody` | Runtime user group |
| `RUN_HOME` | `/home/somebody` | Home directory |
| `PKG_INSTALL` | `apt-get install ...` | Install command helper |
| `PKG_REMOVE` | `apt-get autoremove ...` | Remove command helper |
| `PKG_CLEANUP` | remove + clean | Full cleanup command (`bash -c "$PKG_CLEANUP"`) |
| `ALLOW_USER` | `chown -R somebody:somebody` | Ownership fix helper |

### Release compatibility

| Tag | Branch | Content |
| --- | --- | --- |
| `latest`, `<version>` | `master` | the current Ubuntu release, with the ONBUILD contract above |
| `jammy`, `jammy-v<version>` | `jammy` | Ubuntu 22.04, supported until May 2027 |
| `noble`, `noble-v<version>` | `noble` | Ubuntu 24.04, supported until May 2029 |

`jammy` and `noble` keep the older ONBUILD contract their users build on: the ONBUILD instructions add the `start.sh` of the derived image and make it its command, and the image runs as root unless the derived image sets `USER`. Each branch has its own Dockerfile, README, tests and version, and is never regenerated from `master`. GitHub starts scheduled runs on the default branch only, so the hourly run of `master` starts `.github/workflows/docker.yml` on both branches, which rebuilds an image when its Ubuntu parent changed or the image is a week old. Every tag is published for amd64 and arm64, also with the day of the build (`noble-20261031`).

`create-branches.sh` regenerates the branch `latest` from `master`; it leaves `jammy` and `noble` alone, because a branch regenerated from `master` would carry the ONBUILD contract of `master`.

## Development

```bash
npm run build       # docker compose build
npm test            # docs, workflow, Dockerfile and config contract + ONBUILD e2e
```

`npm test` runs the docs contract (every feature in [FEATURES.md](FEATURES.md) has a test in [TESTS.md](TESTS.md), no skipped tests), the config contract (apt works, full repository set, runtime user, locale, lean apt defaults — plus negative checks that systemd, dbus and pebble are really gone) and an end to end test that builds a child image through the ONBUILD hooks and verifies packages, configuration commands and the unprivileged user. The workflow contract checks that the GitHub workflow builds every architecture and that its hourly run starts the release branches `jammy` and `noble`. The Dockerfile contract checks with `docker build --check` and with a build without the cache that the image builds without a warning, and the end to end test checks the same for the ONBUILD steps of the child.

All features are listed in [FEATURES.md](FEATURES.md), all tests in [TESTS.md](TESTS.md), and the architecture in [ARCHITECTURE.md](ARCHITECTURE.md).
