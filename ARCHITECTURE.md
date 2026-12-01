# Architecture of mwaeckerlin/ubuntu-base

- **Reader:** maintainers of this repository and authors of sandbox images built on it
- **Content:** the sandbox base image on glibc and its ONBUILD contract, as built

## 1. Introduction and Goals

### 1.1 Requirements Overview

A sandbox image author uses the [base distribution](#base-distribution) with a shell and `apt` for interactive work, commonly over SSH. The child declares `ARG PACKAGES` and `ARG CONFIGURATION_COMMANDS` before `FROM mwaeckerlin/ubuntu-base`. The inherited build instructions upgrade packages, install the requested tools, run configuration commands as root and switch to `somebody`. The image is published for amd64 and arm64 on the [image registry](#image-registry). [FEATURES.md](FEATURES.md) lists the supported behaviour.

### 1.2 Quality Goals

1. **Working package manager:** `apt` installs from main, restricted, universe and multiverse in every derived image.
2. **Unprivileged at run time:** a derived image runs as `somebody` without a line of its own.
3. **Small:** init and desktop infrastructure (systemd, dbus, polkit, the login tools) are removed.

### 1.3 Stakeholders

- **Image author:** builds a sandbox image on the ONBUILD contract.
- **Operator:** runs the sandbox and reaches it through its shell.

## 2. Architecture Constraints

### 2.1 Technical Constraints

- The image is a runtime base that ships a shell and `apt` on purpose; the headless rule of the family does not apply to it, and lean network services use the scratch-based runtime images instead.
- The parent is the image of the [base distribution](#base-distribution), unpinned (`ARG VERSION="latest"`).
- `apt` from version 3 refuses a removal set whose reverse dependencies stay installed, so the removal list names every dependent, and `base-passwd` stays because `apt` depends on it.

### 2.2 Organisational Constraints

- The image is built and published by the reusable workflow of `mwaeckerlin/scratch` on the [CI service](#ci-service).

## 3. Context and Scope

### 3.1 Business Context

Derived images select this base with `FROM` and rely on its ONBUILD instructions. Their application-specific configuration remains in their own repositories.

### 3.2 Technical Context

The build reads the image of the [base distribution](#base-distribution) and its package archive. Every derived build reads the package archive again for the upgrade and for `PACKAGES`.

## 4. Solution Strategy

- One stage `build` prepares the userland; the final stage `FROM build` adds only ONBUILD instructions, `WORKDIR ${RUN_HOME}` and no layer of its own.
- Variables (`PKG_INSTALL`, `PKG_REMOVE`, `PKG_CLEANUP`, `ALLOW_USER`, `RUN_USER`) name the commands and the user, so a child image never writes them out.
- `aptconf` sets `apt` to install neither recommends nor suggests.

## 5. Building Block View

### 5.1 Whitebox Overall System

![Building blocks](building-blocks.svg)

<details>
<summary>PlantUML source</summary>

```plantuml
@startuml building-blocks
left to right direction
package "mwaeckerlin" {
  package "Image mwaeckerlin/ubuntu-base" {
    [stage build] as build
    [ONBUILD contract] as onbuild
    [aptconf, bash.bashrc, profile] as files
  }
}
package "Base distribution" [[#base-distribution]] {
  [distribution image] as ubuntu
  [package archive] as archive
}
package "Image registry" [[#image-registry]] {
  [image tags] as tags
}
ubuntu --> build : FROM ubuntu:${VERSION}
files --> build : ADD
archive --> build : apt-get
build --> onbuild : FROM build
onbuild --> tags : published by the workflow
@enduml
```

</details>

### 5.2 Stage build

| Step | Effect |
| --- | --- |
| `ADD aptconf`, `bash.bashrc`, `profile` | lean `apt`, the prompt with the container name |
| `apt-get update`, `dist-upgrade` | every package current at build time |
| `$PKG_INSTALL $_PACKAGES` | `language-pack-en` and `apt-transport-https`; the parent image already enables main, restricted, universe and multiverse |
| `locale-gen`, `update-locale`, then `ENV LANG` | the locale of the build argument `lang`, generated before `LANG` names it, so no later package script warns about a missing locale |
| `$PKG_REMOVE $_TMP_PACKAGES $_REMOVE_PACKAGES`, `$PKG_CLEANUP` | init and desktop infrastructure, the `apt` cache and temporary files removed; the Essential packages `util-linux` and `sysvinit-utils` stay, because a forced removal warns and the upgrade of every derived image installs them again |
| `userdel ubuntu`, `useradd somebody` | the default user of the distribution gone, `somebody` with uid 1000 and home `/home/somebody` |

### 5.3 ONBUILD Contract

| Instruction | Effect in the derived build |
| --- | --- |
| `ARG PACKAGES`, `ARG CONFIGURATION_COMMANDS` | the two inputs, declared by the child before its `FROM` |
| `RUN apt-get update && apt-get dist-upgrade -y && $PKG_INSTALL ${PACKAGES}` | upgrade and installation |
| `ARG lang`, `ENV LANG=${lang:-${LANG}}` | the language of the child |
| `RUN bash -c "${CONFIGURATION_COMMANDS}"` | the configuration commands, as root |
| `USER ${RUN_USER}` | the child runs as `somebody` |

## 6. Runtime View

### 6.1 Build of a Derived Image

1. The child declares `ARG PACKAGES="nginx curl"` and `ARG CONFIGURATION_COMMANDS="…"` before `FROM mwaeckerlin/ubuntu-base`.
2. The ONBUILD instructions of section 5.3 run in their order.
3. The container of the child starts as `somebody` in `/home/somebody`, with a shell and `apt`.

## 7. Deployment View

### 7.1 Publishing Infrastructure

Architecture tags include the GitHub run ID: `latest-run<run-id>-amd64` and `latest-run<run-id>-arm64`. Other image variants use the same pattern. These staging tags remain in the registry after publication; the published runtime tags keep their existing names.

![Deployment](deployment.svg)

<details>
<summary>PlantUML source</summary>

```plantuml
@startuml deployment
left to right direction
node "CI service" [[#ci-service]] {
  node "runner ubuntu-24.04" as amd
  node "runner ubuntu-24.04-arm" as arm
  node "runner deploy" as join
}
node "Image registry" [[#image-registry]] {
  artifact "latest-run<run-id>-amd64" as ta
  artifact "latest-run<run-id>-arm64" as tr
  artifact "latest, YYYYMMDD, version" as all
}
amd --> ta : push
arm --> tr : push
join --> all : join architectures
@enduml
```

</details>

Each runner builds the image, runs `npm test` and pushes its architecture tag; the deploy job joins both under every tag once both are green. The caller `.github/workflows/docker.yml` builds the branches `master`, `jammy` and `noble` on every push, and its hourly run on `master` starts the check on `jammy` and `noble`.

## 8. Cross-cutting Concepts

### 8.1 Build-time Inputs as Code

`PACKAGES` and `CONFIGURATION_COMMANDS` run as shell code with build privileges. The image author controls these inputs and treats them as source code. The README's "Build privileges" section explains the trust requirement.

### 8.2 Language

`LANG` defaults to `en_US.UTF-8`; a child sets another one with the build argument `lang`.

## 9. Architecture Decisions

### 9.1 Distribution on glibc

Sandboxes need tools and libraries that exist for glibc and in the package archive of the [base distribution](#base-distribution); the image accepts the larger userland for that.

### 9.2 Removal List with every Dependent

Since `apt` 3 the removal fails unless every reverse dependency is listed, so `_REMOVE_PACKAGES` names them, and `apt+ libudev1+` keeps both installed.

## 10. Quality Requirements

### 10.1 Quality Scenarios

| Scenario | Measure |
| --- | --- |
| A child installs a package | `tests/run-e2e.sh`: `curl` from `PACKAGES` runs in the child |
| A child runs its configuration | `tests/run-e2e.sh`: the marker of `CONFIGURATION_COMMANDS` exists |
| A child starts | `tests/run-e2e.sh`: it runs as `somebody` |
| The minimisation removed too much | `tests/config-contract.sh`: `apt` works, multiverse is enabled, systemd and dbus are gone |
| The Dockerfile warns | `tests/dockerfile-contract.sh`: `docker build --check` finds no warning |
| A build step warns | `tests/dockerfile-contract.sh`: no step of a build without the cache prints a warning; `tests/run-e2e.sh`: no ONBUILD step of a child prints one |

## 11. Risks and Technical Debt

### 11.1 Version Branches

The branches `jammy` and `noble` carry an older Dockerfile with another ONBUILD contract (`ADD start.sh`, `CMD ["/start.sh"]`) that their users build on. Each is maintained in place with its own workflow and version, published for amd64 and arm64, and never regenerated from `master`: `create-branches.sh` regenerates only the branch `latest`. A change of `master` therefore reaches neither release branch, and a fix both need is made on each branch.

### 11.2 Parent Image

The family carries `mwaeckerlin/ubuntu-very-base` and `mwaeckerlin/ubuntu-scratch` with `somebody` at uid 100; this image builds on the [base distribution](#base-distribution) directly and gives `somebody` uid 1000. A move to the family parent changes the uid for every derived image.

## 12. Glossary

### 12.1 Terms

| Term | Definition |
| --- | --- |
| <a id="onbuild-contract"></a>ONBUILD contract | the instructions this image runs in the build of every image that names it in `FROM` |
| <a id="sandbox"></a>Sandbox | a container with a shell that a person or an agent works in |

### 12.2 External Functions

| Logical designation | Description | Company in the UK | Company in Switzerland |
| --- | --- | --- | --- |
| <a id="base-distribution"></a>Base distribution | Linux distribution on glibc whose image and package archive the image is built from, Ubuntu | Canonical Ltd. | Canonical Ltd. (UK) |
| <a id="image-registry"></a>Image registry | stores and serves the published images, Docker Hub | Docker, Inc. (USA) | Docker, Inc. (USA) |
| <a id="ci-service"></a>CI service | runs the workflow on native amd64 and arm64 runners, GitHub Actions | GitHub, Inc. (USA) | GitHub, Inc. (USA) |
