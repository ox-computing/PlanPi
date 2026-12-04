#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/common.sh"

config="${BUILD_ROOT}/pi-gen/configs/planpi-draft.conf"
{
    if [[ -n ${PLANPI_TEST_PASSWORD:-} ]]; then
        [[ $PLANPI_TEST_PASSWORD =~ ^[A-Za-z0-9_]+$ ]] || die "Invalid test password"
        sed '/^ENABLE_CLOUD_INIT=/d; /^DISABLE_FIRST_BOOT_USER_RENAME=/d' "$config"
        printf "FIRST_USER_NAME='pi'\nFIRST_USER_PASS='%s'\nENABLE_CLOUD_INIT=0\nDISABLE_FIRST_BOOT_USER_RENAME=1\n" "$PLANPI_TEST_PASSWORD"
    else
        cat "$config"
    fi
} | ssh_host "${IMAGE_BUILDER}" "umask 077; mkdir -p '${IMAGE_REMOTE_ROOT}/config'; install -m 0600 /dev/null '${IMAGE_REMOTE_ROOT}/config/p4pi-planter.config'; tee '${IMAGE_REMOTE_ROOT}/config/p4pi-planter.config' >/dev/null"
