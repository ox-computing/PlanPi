#!/usr/bin/env bash

set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/common.sh"

assert_read_only_sources

log "Checking remote builders"
for host_alias in "${ARM_BUILDER}" "${IMAGE_BUILDER}"; do
    ssh_host "${host_alias}" 'set -eu; hostname; uname -m; df -h "$HOME"'
done

log "Creating isolated build roots"
ssh_host "${ARM_BUILDER}" "set -eu; umask 022; mkdir -p '${ARM_REMOTE_ROOT}'/{sources,packaging,packages,manifests,logs,smoke-tests,scripts,config}"
ssh_host "${IMAGE_BUILDER}" "set -eu; umask 022; mkdir -p '${IMAGE_REMOTE_ROOT}'/{pi-gen,packages,manifests,logs,image,scripts,config}"

log "Remote workspaces are ready"
