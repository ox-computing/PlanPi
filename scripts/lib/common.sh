#!/usr/bin/env bash

set -euo pipefail

BUILD_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
CONFIG_FILE="${P4PI_BUILD_CONFIG:-${BUILD_ROOT}/config/build.env}"

if [[ ! -r "${CONFIG_FILE}" ]]; then
    echo "Missing build configuration: ${CONFIG_FILE}" >&2
    echo "Set P4PI_BUILD_CONFIG to your copy of config/build.env.example." >&2
    exit 2
fi

# shellcheck disable=SC1090
source "${CONFIG_FILE}"

: "${SSH_CONFIG:?SSH_CONFIG is required}"
: "${ARM_BUILDER:?ARM_BUILDER is required}"
: "${IMAGE_BUILDER:?IMAGE_BUILDER is required}"
: "${P4PI_SOURCE:?P4PI_SOURCE is required}"
: "${PLANTER_SOURCE:?PLANTER_SOURCE is required}"
: "${TOOL_ROOT:?TOOL_ROOT is required}"
: "${ARM_REMOTE_ROOT:?ARM_REMOTE_ROOT is required}"
: "${IMAGE_REMOTE_ROOT:?IMAGE_REMOTE_ROOT is required}"

SSH_OPTIONS=(
    -F "${SSH_CONFIG}"
    -o BatchMode=yes
    -o ConnectTimeout=8
    -o ConnectionAttempts=1
    -o ServerAliveInterval=15
    -o ServerAliveCountMax=3
)

timestamp() {
    date -u +%Y%m%dT%H%M%SZ
}

log() {
    printf '[%s] %s\n' "$(date -u +%H:%M:%S)" "$*"
}

die() {
    echo "ERROR: $*" >&2
    exit 1
}

require_command() {
    command -v "$1" >/dev/null 2>&1 || die "required command not found: $1"
}

ssh_host() {
    local host_alias="$1"
    shift
    ssh "${SSH_OPTIONS[@]}" "${host_alias}" "$@"
}

rsync_ssh_command() {
    printf 'ssh -F %q -o BatchMode=yes -o ConnectTimeout=8 -o ConnectionAttempts=1 -o ServerAliveInterval=15 -o ServerAliveCountMax=3' "${SSH_CONFIG}"
}

assert_read_only_sources() {
    [[ -d "${P4PI_SOURCE}/.git" ]] || die "P4Pi source is not a Git checkout: ${P4PI_SOURCE}"
    [[ -d "${PLANTER_SOURCE}/.git" ]] || die "Planter source is not a Git checkout: ${PLANTER_SOURCE}"
    [[ "${BUILD_ROOT}" != "${P4PI_SOURCE}"* ]] || die "build root must not be inside P4Pi source"
    [[ "${BUILD_ROOT}" != "${PLANTER_SOURCE}"* ]] || die "build root must not be inside Planter source"
}
