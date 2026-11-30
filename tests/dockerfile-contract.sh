#!/usr/bin/env bash
# Dockerfile contract: the build of the image emits no warning.
#
# `docker build --check` runs the build checks of BuildKit without building;
# a Dockerfile in the legacy form `ENV key value` warned on every build. A
# build without the cache then shows that no step of it warns.
#
# Usage: tests/dockerfile-contract.sh

set -uo pipefail
cd "$(dirname "$0")/.."

PASS=0
FAIL=0
declare -a FAILED_NAMES

_pass() { PASS=$((PASS + 1)); echo "  PASS  $1"; }
_fail() { FAIL=$((FAIL + 1)); FAILED_NAMES+=("$1"); echo "  FAIL  $1: $2"; }

echo "==> Dockerfile contract: no build warnings"

OUT=$(docker build --check . 2>&1)
RC=$?
if [[ ${RC} -eq 0 && "${OUT}" == *"no warnings found"* ]]; then
    _pass "build_without_warnings"
else
    _fail "build_without_warnings" "${OUT}"
fi

# every step of a build without the cache runs, and none of them may warn:
# not perl about a missing locale, not dpkg about an essential or protected
# package or a directory it leaves behind; the cache-only output keeps no
# image behind
BUILD=$(docker build --no-cache --progress=plain --output type=cacheonly . 2>&1)
RC=$?
WARNINGS=$(echo "${BUILD}" | grep -E -e '[Ww]arning:' -e '^#[0-9]+ [0-9.]+ W: ')
if [[ ${RC} -ne 0 ]]; then
    _fail "build_without_step_warnings" "the build failed: $(echo "${BUILD}" | tail -n 20)"
elif [[ -n "${WARNINGS}" ]]; then
    _fail "build_without_step_warnings" "${WARNINGS}"
else
    _pass "build_without_step_warnings"
fi

echo ""
echo "==> Dockerfile contract results: ${PASS} passed, ${FAIL} failed"
if [[ ${FAIL} -gt 0 ]]; then
    echo "==> Failed contracts: ${FAILED_NAMES[*]}"
    exit 1
fi
