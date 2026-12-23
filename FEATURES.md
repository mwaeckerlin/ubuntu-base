# Features

Numbered register of every end-user visible feature; a number is never reused. Every feature is covered by tests listed in [TESTS.md](TESTS.md); the guard `tests/docs-contract.sh` fails when a feature has no test.

- **F1 — Current Ubuntu with the complete repository set.** Rolling latest Ubuntu release with main, restricted, universe and multiverse enabled and a working `apt` — for sandboxes where Alpine is not enough. The image builds without a warning.
- **F2 — Ready for derived images (ONBUILD).** A child image only declares `ARG PACKAGES` and `ARG CONFIGURATION_COMMANDS` before its `FROM`: update/upgrade, package installation and the configuration commands run automatically during the child build, which then switches to the unprivileged user.
- **F3 — Unprivileged runtime user.** User `somebody` (uid 1000) with home directory exists; derived images run non-root by default.
- **F4 — Minimal footprint.** The init/desktop infrastructure (systemd, dbus, polkit, login machinery, python stack) and the service manager `pebble` of the parent image are removed while apt keeps working — a sandbox base, not a full distribution.
- **F5 — Sensible defaults.** Locale generated (`en_US.UTF-8`, overridable via build arg `lang`), lean apt behaviour (no recommends/suggests) and a colored prompt showing the container name.
- **F6 — Published for amd64 and arm64.** Every push builds the image natively for both architectures and publishes it under one tag on Docker Hub, with the reusable workflow of `mwaeckerlin/scratch`.
- **F7 — Supported older Ubuntu releases.** Ubuntu 22.04 and 24.04 stay available as `mwaeckerlin/ubuntu-base:jammy` and `:noble`, each built from its own branch with its own ONBUILD contract (`start.sh` as command) for amd64 and arm64. The hourly run of master starts the check on both branches, which rebuilds an image when its Ubuntu parent changed or the image is a week old. `create-branches.sh` never resets either branch to master.
