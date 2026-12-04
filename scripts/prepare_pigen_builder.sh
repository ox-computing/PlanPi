#!/usr/bin/env bash

set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/common.sh"

log "Preparing an isolated current upstream pi-gen checkout on the x86 image builder"
ssh_host "${IMAGE_BUILDER}" "set -euo pipefail
    test \"\$(dpkg --print-architecture)\" = amd64
    command -v docker >/dev/null
    command -v qemu-aarch64-static >/dev/null
    sudo -n docker info >/dev/null
    if test -f /proc/sys/fs/binfmt_misc/qemu-aarch64; then
        grep '^flags:' /proc/sys/fs/binfmt_misc/qemu-aarch64
    fi
    mkdir -p '${IMAGE_REMOTE_ROOT}'/{pi-gen,packages,manifests,logs,image,scripts,config}
    if test ! -d '${IMAGE_REMOTE_ROOT}/pi-gen/upstream-arm64/.git'; then
        git init '${IMAGE_REMOTE_ROOT}/pi-gen/upstream-arm64'
        git -C '${IMAGE_REMOTE_ROOT}/pi-gen/upstream-arm64' remote add origin https://github.com/RPi-Distro/pi-gen.git
        git -C '${IMAGE_REMOTE_ROOT}/pi-gen/upstream-arm64' fetch --depth 1 origin ca8aeed0ae300c2a89f55ce9617d5f96a27e99e5
        git -C '${IMAGE_REMOTE_ROOT}/pi-gen/upstream-arm64' checkout --detach FETCH_HEAD
    fi
    test \"\$(git -C '${IMAGE_REMOTE_ROOT}/pi-gen/upstream-arm64' rev-parse HEAD)\" = ca8aeed0ae300c2a89f55ce9617d5f96a27e99e5
    git -C '${IMAGE_REMOTE_ROOT}/pi-gen/upstream-arm64' remote get-url origin
    git -C '${IMAGE_REMOTE_ROOT}/pi-gen/upstream-arm64' branch --show-current
    git -C '${IMAGE_REMOTE_ROOT}/pi-gen/upstream-arm64' rev-parse HEAD \
        | tee '${IMAGE_REMOTE_ROOT}/manifests/pi-gen-arm64.commit'
    git -C '${IMAGE_REMOTE_ROOT}/pi-gen/upstream-arm64' status --short
    qemu-aarch64-static --version | head -n 1
    file -L \"\$(command -v qemu-aarch64-static)\" | grep -q 'statically linked'
    df -h \"\$HOME\"
"

log "Current upstream pi-gen checkout is ready; no original repository was changed"
