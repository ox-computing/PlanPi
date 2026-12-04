#!/usr/bin/env bash

set -euo pipefail

remote_root="${P4PI_REMOTE_ROOT:?Set P4PI_REMOTE_ROOT to the dedicated ARM build root}"
[[ "${remote_root}" == /* ]] || remote_root="${HOME}/${remote_root}"
source "$(dirname "${BASH_SOURCE[0]}")/package_helpers.sh"

source_dir="${remote_root}/sources/p4c"
build_dir="${remote_root}/build/p4c"
stage_dir="${remote_root}/packaging/p4pi-p4c"
package_dir="${remote_root}/packages"
prefix="${PACKAGE_PREFIX:-/opt/p4pi}"
jobs="${BUILD_JOBS:-3}"
version="${P4C_PACKAGE_VERSION:-1.2.5.16+34b86e9b}"
log_file="${remote_root}/logs/build-p4c-$(date -u +%Y%m%dT%H%M%SZ).log"

[[ "$(dpkg --print-architecture)" == arm64 ]] || {
    echo "p4c package must be built natively on ARM64" >&2
    exit 1
}
[[ -f "${source_dir}/CMakeLists.txt" ]] || {
    echo "Missing p4c source snapshot: ${source_dir}" >&2
    exit 1
}

rm -rf "${build_dir}"
mkdir -p "${build_dir}" "${package_dir}" "$(dirname "${log_file}")"
prepare_package_root "${stage_dir}"

exec > >(tee -a "${log_file}") 2>&1
echo "Building p4c ${version} from ${source_dir}"

export P4C_VERSION="${version}"
cmake -S "${source_dir}" -B "${build_dir}" -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX="${prefix}" \
    -DP4C_GIT_SHA=34b86e9b \
    '-DCMAKE_C_FLAGS_RELEASE=-O3 -DNDEBUG' \
    '-DCMAKE_CXX_FLAGS_RELEASE=-O3 -DNDEBUG' \
    -DENABLE_BMV2=ON \
    -DENABLE_DPDK=ON \
    -DENABLE_EBPF=OFF \
    -DENABLE_UBPF=OFF \
    -DENABLE_P4TC=OFF \
    -DENABLE_TOFINO=OFF \
    -DENABLE_TEST_TOOLS=OFF \
    -DENABLE_GTESTS=OFF \
    -DENABLE_P4TEST=OFF \
    -DENABLE_P4C_GRAPHS=OFF \
    -DENABLE_P4FMT=OFF \
    -DENABLE_DOCS=OFF \
    -DENABLE_CCACHE=ON \
    -DCMAKE_EXPORT_COMPILE_COMMANDS=ON

cmake --build "${build_dir}" --parallel "${jobs}"
DESTDIR="${stage_dir}" cmake --install "${build_dir}"

strip_package_elfs "${stage_dir}"
write_control_file \
    "${stage_dir}" \
    p4pi-p4c \
    "${version}" \
    "p4c compiler with BMv2 and DPDK backends for P4Pi" \
    "p4pi-toolchain-common, libboost-iostreams1.83.0, libbz2-1.0, libc6, libgcc-s1, liblzma5, libstdc++6, libzstd1, python3, zlib1g"

output="${package_dir}/p4pi-p4c_${version}_$(package_arch).deb"
build_deb "${stage_dir}" "${output}"

export LD_LIBRARY_PATH="${stage_dir}${prefix}/lib:${LD_LIBRARY_PATH:-}"
"${stage_dir}${prefix}/bin/p4c-dpdk" --version
"${stage_dir}${prefix}/bin/p4c-bm2-ss" --version

python3 - "${build_dir}/compile_commands.json" <<'PY'
import json
import pathlib
import sys

commands = json.loads(pathlib.Path(sys.argv[1]).read_text())
release = [row for row in commands if " -DNDEBUG" in row.get("command", "")]
bad = [row.get("file") for row in release if " -O3" not in row.get("command", "")]
if not release or bad:
    raise SystemExit(f"p4c O3 verification failed: release={len(release)} bad={len(bad)}")
print(f"verified {len(release)} release p4c compilation units with -O3")
PY

echo "p4c package ready: ${output}"
