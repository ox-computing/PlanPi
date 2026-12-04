#!/usr/bin/env bash

set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/common.sh"

require_command rsync
rsync_shell="$(rsync_ssh_command)"

rsync -a --delete -e "${rsync_shell}" \
    "${BUILD_ROOT}/scripts/" "${ARM_BUILDER}:${ARM_REMOTE_ROOT}/scripts/"
rsync -a -e "${rsync_shell}" \
    "${BUILD_ROOT}/packages/" "${ARM_BUILDER}:${ARM_REMOTE_ROOT}/recipes/"

ssh_host "${ARM_BUILDER}" "chmod 0755 '${ARM_REMOTE_ROOT}'/scripts/*.sh"
log "Build scripts synchronized to ARM builder"
