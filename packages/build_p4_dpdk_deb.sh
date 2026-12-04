#!/usr/bin/env bash

set -euo pipefail

remote_root="${P4PI_REMOTE_ROOT:?Set P4PI_REMOTE_ROOT to the dedicated ARM build root}"
[[ "${remote_root}" == /* ]] || remote_root="${HOME}/${remote_root}"
source "$(dirname "${BASH_SOURCE[0]}")/package_helpers.sh"

source_dir="${remote_root}/sources/p4-dpdk-target"
dpdk_source="${source_dir}/src/lld/dpdk/dpdk_src"
dpdk_build="${dpdk_source}/build"
dpdk_patch="${source_dir}/src/lld/dpdk/patch/0001-Copy-required-header-file-to-install-include-path.patch"
tdi_build="${source_dir}/third-party/tdi/build"
stage_dir="${remote_root}/packaging/p4pi-p4-dpdk"
package_dir="${remote_root}/packages"
prefix="${PACKAGE_PREFIX:-/opt/p4pi}"
jobs="${BUILD_JOBS:-3}"
version="${P4_DPDK_PACKAGE_VERSION:-23.11.7+cd21157b}"
log_file="${remote_root}/logs/build-p4-dpdk-$(date -u +%Y%m%dT%H%M%SZ).log"
marker="${prefix}/.p4pi-package-build-owned"

[[ "$(dpkg --print-architecture)" == arm64 ]] || {
    echo "P4-DPDK package must be built natively on ARM64" >&2
    exit 1
}
[[ "${prefix}" == /opt/p4pi ]] || {
    echo "Refusing temporary-prefix build outside the validated /opt/p4pi path" >&2
    exit 1
}
[[ -x "${source_dir}/configure" && -f "${dpdk_source}/VERSION" ]] || {
    echo "Missing P4-DPDK source snapshot: ${source_dir}" >&2
    exit 1
}
[[ -f "${dpdk_patch}" ]] || {
    echo "Missing frozen DPDK compatibility patch: ${dpdk_patch}" >&2
    exit 1
}
[[ "$(tr -d '[:space:]' < "${dpdk_source}/VERSION")" == 23.11.7 ]] || {
    echo "Frozen DPDK source is not version 23.11.7" >&2
    exit 1
}

cleanup_prefix() {
    if sudo -n test -f "${marker}"; then
        sudo -n rm -rf -- "${prefix}"
    fi
}
trap cleanup_prefix EXIT INT TERM HUP

if sudo -n test -e "${prefix}" && ! sudo -n test -f "${marker}"; then
    echo "Refusing to replace an unowned existing prefix: ${prefix}" >&2
    exit 1
fi
cleanup_prefix
sudo -n install -d -o "$(id -u)" -g "$(id -g)" "${prefix}"
touch "${marker}"

prepare_package_root "${stage_dir}"
mkdir -p "${package_dir}" "$(dirname "${log_file}")"
exec > >(tee -a "${log_file}") 2>&1

echo "Building p4-dpdk-target ${version} with DPDK $(cat "${dpdk_source}/VERSION")"
export CFLAGS="${BUILD_CFLAGS:--O3 -g}"
export CXXFLAGS="${BUILD_CXXFLAGS:--O3 -g}"
export PKG_CONFIG_PATH="${prefix}/lib/pkgconfig:${prefix}/lib/aarch64-linux-gnu/pkgconfig"
export LD_LIBRARY_PATH="${prefix}/lib:${prefix}/lib/aarch64-linux-gnu"

rm -rf "${dpdk_build}" "${tdi_build}" \
    "${source_dir}/third-party/tdi/third-party/googletest/build"

cd "${source_dir}/src/lld/dpdk"
if patch -d "${dpdk_source}" -p1 --dry-run < "${dpdk_patch}" >/dev/null; then
    patch -d "${dpdk_source}" -p1 < "${dpdk_patch}"
elif patch -d "${dpdk_source}" -p1 -R --dry-run < "${dpdk_patch}" >/dev/null; then
    echo "Frozen DPDK compatibility patch is already applied"
else
    echo "DPDK source does not match either the pristine or patched frozen state" >&2
    exit 1
fi

meson setup "${dpdk_build}" "${dpdk_source}" \
    -Dprefix="${prefix}" \
    -Dtests=false \
    -Ddefault_library=shared \
    -Dexamples= \
    -Denable_kmods=false \
    -Denable_docs=false \
    -Denable_driver_sdk=false \
    '-Ddisable_drivers=dma/*,raw/*,compress/*,crypto/*,event/*,baseband/*' \
    '-Denable_drivers=net/tap,net/af_packet,net/null,net/ring,net/pcap' \
    -Dbuildtype=release
ninja -C "${dpdk_build}" -j "${jobs}"
ninja -C "${dpdk_build}" install

cmake \
    -S "${source_dir}/third-party/tdi" \
    -B "${tdi_build}" \
    -DCMAKE_INSTALL_PREFIX="${prefix}" \
    -DCPYTHON=1 \
    -DSTANDALONE=ON \
    -DTARGET_CPLIB= \
    -DENABLE_PARALLEL_COMPILE=-j \
    '-DCMAKE_C_FLAGS=-O3 -g' \
    '-DCMAKE_CXX_FLAGS=-O3 -g' \
    '-DCMAKE_C_FLAGS_RELWITHDEBINFO=-O3 -g -DNDEBUG' \
    '-DCMAKE_CXX_FLAGS_RELWITHDEBINFO=-O3 -g -DNDEBUG'

cd "${source_dir}"
./configure \
    --prefix="${prefix}" \
    CFLAGS="${BUILD_CFLAGS:--O3 -g}" \
    CXXFLAGS="${BUILD_CXXFLAGS:--O3 -g}"
make -j "${jobs}"
make install

rm -f "${marker}"
mkdir -p "${stage_dir}${prefix}"
cp -a "${prefix}/." "${stage_dir}${prefix}/"
touch "${marker}"

strip_package_elfs "${stage_dir}"
write_control_file \
    "${stage_dir}" \
    p4pi-p4-dpdk \
    "${version}" \
    "p4-dpdk-target, bf_switchd, TDI and DPDK 23.11.7 SWX runtime" \
    "p4pi-toolchain-common, libbsd0, libc6, libcap2, libdbus-1-3, libedit2, libexpat1, libfdt1, libgcc-s1, libmd0, libnuma1, libpcap0.8t64, libstdc++6, libsystemd0, libtinfo6"

output="${package_dir}/p4pi-p4-dpdk_${version}_$(package_arch).deb"
build_deb "${stage_dir}" "${output}"

staged_prefix="${stage_dir}${prefix}"
LD_LIBRARY_PATH="${staged_prefix}/lib:${staged_prefix}/lib/aarch64-linux-gnu" \
    "${staged_prefix}/bin/bf_switchd" --version || true

python3 - "${dpdk_build}/compile_commands.json" <<'PY'
import json
import pathlib
import sys

commands = json.loads(pathlib.Path(sys.argv[1]).read_text())
bad = [row.get("file") for row in commands if " -O3" not in row.get("command", "")]
if not commands or bad:
    raise SystemExit(f"DPDK O3 verification failed: units={len(commands)} bad={len(bad)}")
print(f"verified {len(commands)} DPDK compilation units with -O3")
PY

grep -F -- '-O3' "${source_dir}/config.status" >/dev/null
echo "P4-DPDK package ready: ${output}"
