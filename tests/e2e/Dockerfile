# E2E child image: proves the ONBUILD contract of mwaeckerlin/ubuntu-base —
# PACKAGES are installed, CONFIGURATION_COMMANDS run as root during the
# build, and the resulting image runs as the unprivileged user.
ARG BASE_IMAGE="mwaeckerlin/ubuntu-base"
ARG PACKAGES="curl"
ARG CONFIGURATION_COMMANDS="touch /etc/e2e-config-marker"
FROM ${BASE_IMAGE}
