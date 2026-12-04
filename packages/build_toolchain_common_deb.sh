#!/usr/bin/env bash

set -euo pipefail

remote_root="${P4PI_REMOTE_ROOT:?Set P4PI_REMOTE_ROOT to the dedicated ARM build root}"
[[ "${remote_root}" == /* ]] || remote_root="${HOME}/${remote_root}"
source "$(dirname "${BASH_SOURCE[0]}")/package_helpers.sh"

stage_dir="${remote_root}/packaging/p4pi-toolchain-common"
package_dir="${remote_root}/packages"
prefix="${PACKAGE_PREFIX:-/opt/p4pi}"
version="${COMMON_PACKAGE_VERSION:-1.0.0}"

prepare_package_root "${stage_dir}"
mkdir -p "${package_dir}"
write_prefix_runtime_config "${stage_dir}" "${prefix}"
write_control_file \
    "${stage_dir}" \
    p4pi-toolchain-common \
    "${version}" \
    "Common environment configuration for the P4Pi toolchain" \
    "libc6"

output="${package_dir}/p4pi-toolchain-common_${version}_$(package_arch).deb"
build_deb "${stage_dir}" "${output}"
echo "Common toolchain package ready: ${output}"
