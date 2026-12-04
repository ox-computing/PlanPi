#!/usr/bin/env bash

set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/common.sh"

log "Hashing ARM64 packages and build logs"
ssh_host "${ARM_BUILDER}" "set -euo pipefail
    cd '${ARM_REMOTE_ROOT}'
    find packages -maxdepth 1 -name '*.deb' -type f -print0 | sort -z \
        | xargs -0 sha256sum > manifests/package_artifacts.sha256
    find logs -maxdepth 1 -name 'build-*.log' -type f -print0 | sort -z \
        | xargs -0 sha256sum > manifests/package_build_logs.sha256
"

log "Hashing exported image and image-build logs"
ssh_host "${IMAGE_BUILDER}" "set -euo pipefail
    cd '${IMAGE_REMOTE_ROOT}'
    deploy='pi-gen/upstream-arm64/deploy'
    find \"\${deploy}\" -maxdepth 1 -type f \
        \( -name '*.img' -o -name '*.zip' -o -name '*.xz' -o -name '*.info' \) \
        -print0 | sort -z | xargs -0 -r sha256sum > manifests/image_artifacts.sha256
    find logs -maxdepth 1 -name 'pi-gen-*.log' -type f -print0 | sort -z \
        | xargs -0 -r sha256sum > manifests/image_build_logs.sha256
"

log "Remote artifact manifests are ready"
