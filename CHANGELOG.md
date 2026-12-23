- 2026-12-23 **1.0.13**
    - The image no longer contains `/usr/bin/pebble` and `/var/lib/pebble` of `ubuntu:latest`. Pebble belongs to no package, so no upgrade replaced its Go 1.27.3 runtime with its five HIGH findings, and no derived image starts it (mwaeckerlin/ubuntu-base#1).

- 2026-12-01 **1.0.12**
    - `npm test` no longer builds the product image before its checks, which build their own private test image; the extra build resolved the parent images again and could build the whole image a second time in the pipeline

- 2026-12-01 **1.0.11**
    - E2E cleanup now finishes despite further INT or TERM signals, retaining the original result and checkout lock until removal ends. Controlled runner and image-check cases cover both signals and reject cleanup that ends early.

- 2026-12-01 **1.0.10**
    - Image-check cleanup now finishes despite a second interruption, retaining its original status and checkout lock until removal completes.
    - A failed child-user check now fails even when it prints the expected user name. The test register describes the measured configuration marker, exact private image references, retained lock during cleanup and INT interruption checks.

- 2026-12-01 **1.0.9**
    - Interrupted image checks wait for their active command and clean up their private tags before releasing the checkout lock. Cleanup errors remain visible and the interruption status is retained.
    - Test cleanup also verifies ownership of idle volumes and networks. Resources without matching ownership are retained and make the test run fail.
    - Publication diagrams show the run-specific architecture tags and explain that these staging tags remain in the registry. Runtime tags keep their existing names.
    - Test runners use private image tags and ownership-checked stacks, preserve foreign resources and report cleanup failures. Helper-user checks reject root overrides while retaining the ONBUILD build and runtime user checks.

- 2026-12-01 **1.0.8**
    - A push never cancels a run that a person started by hand

- 2026-12-01 **1.0.7**
    - A push cancels the running pipeline of an earlier commit of the same branch

- 2026-12-01 **1.0.6**
    - Documentation groups sandbox image usage, build hooks, configuration and release compatibility by the reader's task

- 2026-11-30 **1.0.5**
    - The architecture of the image and of its ONBUILD contract is documented, with diagrams
    - Image build no longer emits warnings (modernized instruction format), and a test checks the Dockerfile for build warnings
    - No step of the build warns any more, and neither does the build of a derived image: the language is set only once its locale exists, the repository helpers and the systemd, dbus, polkit and python they pulled in are no longer installed (the Ubuntu image already enables all four components), and the Essential packages util-linux and sysvinit-utils stay, because every derived image installed them again anyway
    - `create-branches.sh` no longer resets `jammy` and `noble` to `master`; it regenerates only the branch `latest`, so the release branches keep their own Dockerfile and ONBUILD contract

- 2026-10-31 **1.0.4**
    - The images for Ubuntu 22.04 and 24.04, `ubuntu-base:jammy` and `ubuntu-base:noble`, are checked every hour as well and rebuilt when their Ubuntu parent changed or they are a week old, so the security fixes of both releases reach them

- 2026-09-26 **1.0.3**
    - The image is published for amd64 and arm64 under one tag, built and published automatically on every change and every week

- 2026-07-28 **1.0.2**
    - Builds again on the current Ubuntu release (26.04): the newer package manager refuses a removal set whose dependents stay installed, so the minimization list now names all dependents (systemd-sysv, libpam-systemd, polkitd, dbus, …); base-passwd stays because the package manager itself requires it
        - the image gets even slimmer: dbus, polkit, PackageKit and the python stack are removed as well (about 131 MB freed)
    - Test suite added: config contract (apt works, full repository set, runtime user, locale, lean apt defaults, prompt — plus negative checks that systemd and dbus are really gone) and an end to end test that builds a child image through the ONBUILD hooks and verifies packages, configuration commands and the unprivileged user
    - Feature and test registers added (FEATURES.md, TESTS.md) with an automatic guard: every feature must have a test, and no test may be skipped

- 2026-07-17 **1.0.1**
    - Fixed the build cleanup: the post-install cleanup (remove build helpers, clear the apt cache and temporary files) never actually ran because it referenced an undefined variable — deployed sandbox images kept the full apt cache and left-over temporary files. The same broken reference in the derived sandbox images (hermes, openclaw) is fixed by this change too.
    - README now states the role explicitly: this is a deployed runtime / sandbox base that deliberately ships a shell and package manager, unlike the minimal scratch-based runtime images
    - Documented the build-time security trade-off of the `PACKAGES` and `CONFIGURATION_COMMANDS` build arguments
    - Fixed typos in README and Dockerfile comments
