#!/usr/bin/env bash

set -euo pipefail

remote_root="${P4PI_REMOTE_ROOT:?Set P4PI_REMOTE_ROOT to the dedicated ARM build root}"
[[ "${remote_root}" == /* ]] || remote_root="${HOME}/${remote_root}"
source "$(dirname "${BASH_SOURCE[0]}")/package_helpers.sh"

source_dir="${remote_root}/sources/behavioral-model"
build_dir="${remote_root}/build/bmv2"
stage_dir="${remote_root}/packaging/p4pi-bmv2"
package_dir="${remote_root}/packages"
prefix="${PACKAGE_PREFIX:-/opt/p4pi}"
jobs="${BUILD_JOBS:-3}"
version="${BMV2_PACKAGE_VERSION:-1.15.5+693e69e6}"
log_file="${remote_root}/logs/build-bmv2-$(date -u +%Y%m%dT%H%M%SZ).log"

[[ "$(dpkg --print-architecture)" == arm64 ]] || {
    echo "BMv2 package must be built natively on ARM64" >&2
    exit 1
}
[[ -x "${source_dir}/configure" ]] || {
    echo "Missing BMv2 source snapshot: ${source_dir}" >&2
    exit 1
}

mkdir -p "${build_dir}" "${package_dir}" "$(dirname "${log_file}")"
prepare_package_root "${stage_dir}"

exec > >(tee -a "${log_file}") 2>&1
echo "Building BMv2 ${version} from ${source_dir}"

cd "${source_dir}"
./configure \
    --prefix="${prefix}" \
    --disable-static \
    --disable-logging-macros \
    --disable-elogger \
    CFLAGS="${BUILD_CFLAGS:--O3 -g}" \
    CXXFLAGS="${BUILD_CXXFLAGS:--O3 -g}"
make -j "${jobs}"
make DESTDIR="${stage_dir}" install

strip_package_elfs "${stage_dir}"
write_control_file \
    "${stage_dir}" \
    p4pi-bmv2 \
    "${version}" \
    "BMv2 simple_switch runtime built with O3 for P4Pi" \
    "p4pi-toolchain-common, libboost-program-options1.83.0, libc6, libgcc-s1, libgmp10, libjsoncpp26, libnanomsg5, libpcap0.8t64, libssl3t64, libstdc++6, libthrift-0.19.0t64, libxxhash0, python3, python3-six, python3-thrift"

output="${package_dir}/p4pi-bmv2_${version}_$(package_arch).deb"
build_deb "${stage_dir}" "${output}"

staged_prefix="${stage_dir}${prefix}"
LD_LIBRARY_PATH="${staged_prefix}/lib:${staged_prefix}/lib64:${LD_LIBRARY_PATH:-}" \
    "${staged_prefix}/bin/simple_switch" --version
grep -F -- '-O3' config.status >/dev/null
echo "BMv2 package ready: ${output}"
