#!/usr/bin/env bash

set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/common.sh"

assert_read_only_sources
require_command rsync

rsync_shell="$(rsync_ssh_command)"
remote_source_root="${ARM_BUILDER}:${ARM_REMOTE_ROOT}/sources"

common_excludes=(
    --exclude='.git'
    --exclude='.git/'
    --exclude='__pycache__/'
    --exclude='.pytest_cache/'
    --exclude='*.pyc'
    --exclude='*.pyo'
    --exclude='*.o'
    --exclude='*.lo'
    --exclude='*.a'
    --exclude='*.la'
    --exclude='**/.deps/'
    --exclude='**/.libs/'
    --exclude='autom4te.cache/'
)

log "Exporting p4c source snapshot"
rsync -a --delete -e "${rsync_shell}" \
    "${common_excludes[@]}" \
    --exclude='build/' \
    "${TOOL_ROOT}/p4c/" "${remote_source_root}/p4c/"

log "Exporting BMv2 source snapshot"
rsync -a --delete -e "${rsync_shell}" \
    "${common_excludes[@]}" \
    "${TOOL_ROOT}/behavioral-model/" "${remote_source_root}/behavioral-model/"

log "Exporting P4-DPDK target and populated submodule sources"
rsync -a --delete -e "${rsync_shell}" \
    "${common_excludes[@]}" \
    --exclude='src/lld/dpdk/dpdk_src/build/' \
    --exclude='third-party/tdi/build/' \
    "${TOOL_ROOT}/p4-dpdk-target/" "${remote_source_root}/p4-dpdk-target/"

log "Exporting Planter runtime source without experiments or environments"
rsync -a --delete -e "${rsync_shell}" \
    "${common_excludes[@]}" \
    --exclude='.local-results/' \
    --exclude='.local-config/' \
    --exclude='.venv/' \
    --exclude='Results/' \
    --exclude='Docs/' \
    --exclude='*.pcap' \
    --exclude='*.pcapng' \
    "${PLANTER_SOURCE}/" "${remote_source_root}/Planter/"

log "Exporting compact frozen UNSW DT-EB and RF-EB examples"
for model_name in DT RF; do
    bmv2_case="${PLANTER_SOURCE}/.local-results/backend-comparison-2026-08-12-all-o3-non-iris/cases/UNSW_5_tuple__${model_name}__EB__paper-small/bmv2"
    dpdk_case="${PLANTER_SOURCE}/.local-results/p4c-dpdk-paper-matrix/cases/UNSW_5_tuple__${model_name}__EB__paper-small/cases/${model_name}__EB"
    [[ -d "${bmv2_case}" && -d "${dpdk_case}" ]] || die "missing frozen ${model_name}-EB example"
    ssh_host "${ARM_BUILDER}" "mkdir -p '${ARM_REMOTE_ROOT}/sources/examples/UNSW_5_tuple/${model_name}_EB/bmv2' '${ARM_REMOTE_ROOT}/sources/examples/UNSW_5_tuple/${model_name}_EB/p4_dpdk'"
    rsync -a --delete -e "${rsync_shell}" \
        --include='*.p4' --include='*.json' --include='s1-commands.txt' --exclude='*' \
        "${bmv2_case}/" \
        "${ARM_BUILDER}:${ARM_REMOTE_ROOT}/sources/examples/UNSW_5_tuple/${model_name}_EB/bmv2/"
    rsync -a --delete -e "${rsync_shell}" \
        --include='*/' --include='*.p4' --include='*.json' --include='*.spec' \
        --include='*.conf' --include='*.txtpb' --include='*.py' --include='*.txt' \
        --exclude='runtime/' --exclude='*.log' --exclude='*' \
        "${dpdk_case}/" \
        "${ARM_BUILDER}:${ARM_REMOTE_ROOT}/sources/examples/UNSW_5_tuple/${model_name}_EB/p4_dpdk/"
done

log "Exporting the legacy P4Pi customization as read-only reference"
rsync -a --delete -e "${rsync_shell}" \
    --exclude='.git/' \
    --exclude='pi-gen/work/' \
    --exclude='pi-gen/deploy/' \
    "${P4PI_SOURCE}/" "${IMAGE_BUILDER}:${IMAGE_REMOTE_ROOT}/legacy-p4pi-reference/"

log "Hashing remote source snapshots"
ssh_host "${ARM_BUILDER}" "set -eu; cd '${ARM_REMOTE_ROOT}'; find sources -type f -print0 | sort -z | xargs -0 sha256sum > manifests/source_files.sha256; du -sh sources/* > manifests/source_sizes.txt"

log "Source snapshots exported without changing the original repositories"
