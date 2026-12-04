#!/usr/bin/env bash

set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/common.sh"

log "Validating ARM64/Trixie builder"
ssh_host "${ARM_BUILDER}" "set -eu
    test \"\$(dpkg --print-architecture)\" = arm64
    . /etc/os-release
    test \"\${VERSION_CODENAME:-}\" = trixie
    test \"\$(df --output=avail -B1 \"\$HOME\" | tail -n1)\" -ge 42949672960
    sudo -n true
    printf 'builder=%s arch=%s release=%s free_bytes=%s\\n' \
        \"\$(hostname)\" \"\$(dpkg --print-architecture)\" \"\${VERSION_CODENAME}\" \
        \"\$(df --output=avail -B1 \"\$HOME\" | tail -n1)\"
"

cat <<'EOF'
ARM64 builder validation passed.

The dependency installation command is intentionally a separate execution
step. It will use only sudo -n and will install build dependencies on the
dedicated ARM builder, not on the DUT/controller.
EOF
