#!/usr/bin/env bash

set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/common.sh"

require_command rsync
if [[ -z ${R2_PACKAGES_ON_IMAGE_BUILDER:-} ]]; then require_command scp; fi
rsync_shell="$(rsync_ssh_command)"
remote_pi_gen="${IMAGE_REMOTE_ROOT}/pi-gen/upstream-arm64"
remote_stage="${remote_pi_gen}/stage-p4pi-planter"
if [[ -n ${R2_PACKAGES_ON_IMAGE_BUILDER:-} ]]; then
    [[ $IMAGE_REMOTE_ROOT =~ ^planpi-draft-[A-Za-z0-9][A-Za-z0-9_-]*$ ]] ||
        die "Package reuse requires a dedicated planpi-draft-* image root"
    [[ $R2_PACKAGES_ON_IMAGE_BUILDER =~ ^/[A-Za-z0-9_./-]+$ ]] ||
        die "Expected an absolute package archive path on the image builder"
    ssh_host "$IMAGE_BUILDER" "cd '$R2_PACKAGES_ON_IMAGE_BUILDER' && sha256sum -c -" \
        < "$BUILD_ROOT/manifests/r2-packages.sha256"
fi

log "Synchronizing the independent P4Pi Planter stage"
rsync -a --delete -e "${rsync_shell}" \
    "${BUILD_ROOT}/pi-gen/stage-planpi/" "${IMAGE_BUILDER}:${remote_stage}/"

ssh_host "${IMAGE_BUILDER}" "set -eu; mkdir -p '${remote_stage}/00-install-local-packages/files'; find '${remote_stage}/00-install-local-packages/files' -maxdepth 1 -type f \( -name '*.deb' -o -name '*.sha256' -o -name SHA256SUMS \) -delete"

if [[ -n ${R2_PACKAGES_ON_IMAGE_BUILDER:-} ]]; then
    log "Reusing verified R2 packages on the image builder"
    ssh_host "$IMAGE_BUILDER" "set -eu
        cd '${remote_stage}/00-install-local-packages/files'
        while read -r digest name; do
            cp -- '$R2_PACKAGES_ON_IMAGE_BUILDER'/\"\$name\" \"\$name\"
            printf '%s  %s\\n' \"\$digest\" \"\$name\"
        done > SHA256SUMS
        sha256sum -c SHA256SUMS" < "$BUILD_ROOT/manifests/r2-packages.sha256"
else
    log "Streaming ARM64 packages directly between builders through the controller"
    scp -3 "${SSH_OPTIONS[@]}" \
        "${ARM_BUILDER}:${ARM_REMOTE_ROOT}/packages/*.deb" \
        "${IMAGE_BUILDER}:${remote_stage}/00-install-local-packages/files/"
fi

ssh_host "${IMAGE_BUILDER}" "set -eu
    ( cd '${remote_stage}/00-install-local-packages/files'
      test \"\$(find . -maxdepth 1 -name '*.deb' -type f | wc -l)\" -ge 5
      if test -f SHA256SUMS; then sha256sum -c SHA256SUMS; else sha256sum ./*.deb > SHA256SUMS; fi )
    chmod 0755 '${remote_stage}/prerun.sh' \
        '${remote_stage}/00-install-local-packages/00-run.sh' \
        '${remote_stage}/01-smoke-tests/00-run.sh' \
        '${remote_stage}/01-smoke-tests/files/p4pi-image-smoke-test'
"

log "pi-gen inputs synchronized"
