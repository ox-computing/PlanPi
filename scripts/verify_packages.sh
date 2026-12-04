#!/usr/bin/env bash

set -euo pipefail

remote_root="${P4PI_REMOTE_ROOT:?Set P4PI_REMOTE_ROOT to the dedicated ARM build root}"
[[ "${remote_root}" == /* ]] || remote_root="${HOME}/${remote_root}"
package_dir="${remote_root}/packages"
verify_root="${remote_root}/smoke-tests/extracted-root"

shopt -s nullglob
packages=("${package_dir}"/*.deb)
(( ${#packages[@]} > 0 )) || {
    echo "No packages found in ${package_dir}" >&2
    exit 1
}

rm -rf "${verify_root}"
mkdir -p "${verify_root}"

declare -A owners=()
collision_count=0
for package_path in "${packages[@]}"; do
    echo "Verifying $(basename "${package_path}")"
    dpkg-deb --info "${package_path}" >/dev/null
    sha256sum -c "${package_path}.sha256"
    while IFS= read -r member; do
        [[ "${member}" == */ ]] && continue
        normalized="/${member#./}"
        if [[ -n "${owners[${normalized}]:-}" ]]; then
            echo "Package file collision: ${normalized}: ${owners[${normalized}]} and $(basename "${package_path}")" >&2
            collision_count=$((collision_count + 1))
        else
            owners[${normalized}]="$(basename "${package_path}")"
        fi
    done < <(dpkg-deb --fsys-tarfile "${package_path}" | tar -tf -)
    dpkg-deb --extract "${package_path}" "${verify_root}"
done

(( collision_count == 0 )) || exit 1

prefix="${verify_root}/opt/p4pi"
export PATH="${prefix}/bin:${verify_root}/usr/local/bin:${PATH}"
export LD_LIBRARY_PATH="${prefix}/lib:${prefix}/lib64:${prefix}/lib/aarch64-linux-gnu:${LD_LIBRARY_PATH:-}"

if [[ -x "${prefix}/bin/simple_switch" ]]; then
    "${prefix}/bin/simple_switch" --version
fi
if [[ -x "${prefix}/bin/p4c-bm2-ss" ]]; then
    "${prefix}/bin/p4c-bm2-ss" --version
fi
if [[ -x "${prefix}/bin/p4c-dpdk" ]]; then
    "${prefix}/bin/p4c-dpdk" --version
fi
if [[ -x "${prefix}/bin/bf_switchd" ]]; then
    "${prefix}/bin/bf_switchd" --version || true
fi
if [[ -f "${verify_root}/usr/share/p4pi/planter/Planter.py" ]]; then
    python3 -m py_compile "${verify_root}/usr/share/p4pi/planter/Planter.py"
fi

include_root="${prefix}/share/p4c/p4include"
example_root="${verify_root}/usr/share/p4pi/examples/UNSW_5_tuple"
compile_root="${remote_root}/smoke-tests/compiled-examples"
rm -rf "${compile_root}"
mkdir -p "${compile_root}"
for model in DT_EB RF_EB; do
    v1model_source="$(find "${example_root}/${model}/bmv2" -maxdepth 1 -name '*.p4' -type f -print -quit)"
    psa_source="$(find "${example_root}/${model}/p4_dpdk" -maxdepth 1 -name '*.p4' -type f -print -quit)"
    test -n "${v1model_source}"
    test -n "${psa_source}"
    "${prefix}/bin/p4c-bm2-ss" -I "${include_root}" --p4v 16 \
        -o "${compile_root}/${model}.bmv2.json" "${v1model_source}" \
        >"${compile_root}/${model}.bmv2.log" 2>&1
    "${prefix}/bin/p4c-dpdk" -I "${include_root}/dpdk" -I "${include_root}" \
        --target dpdk --arch psa \
        --p4runtime-files "${compile_root}/${model}.p4info.txtpb" \
        --bf-rt-schema "${compile_root}/${model}.bfrt.json" \
        --context "${compile_root}/${model}.context.json" \
        --tdi-builder-conf "${compile_root}/${model}.conf" \
        -o "${compile_root}/${model}.spec" "${psa_source}" \
        >"${compile_root}/${model}.dpdk.log" 2>&1
    test -s "${compile_root}/${model}.bmv2.json"
    test -s "${compile_root}/${model}.spec"
done

echo "Package extraction, checksums, collision check, versions, and DT/RF dual-backend compile smoke tests passed"
