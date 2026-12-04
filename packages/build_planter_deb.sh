#!/usr/bin/env bash

set -euo pipefail

remote_root="${P4PI_REMOTE_ROOT:?Set P4PI_REMOTE_ROOT to the dedicated ARM build root}"
[[ "${remote_root}" == /* ]] || remote_root="${HOME}/${remote_root}"
source "$(dirname "${BASH_SOURCE[0]}")/package_helpers.sh"

source_dir="${remote_root}/sources/Planter"
stage_dir="${remote_root}/packaging/p4pi-planter"
package_dir="${remote_root}/packages"
version="${PLANTER_PACKAGE_VERSION:-0.1.0+a9dcc33e.local1}"
template_dir="${stage_dir}/usr/share/p4pi/planter"
log_file="${remote_root}/logs/build-planter-$(date -u +%Y%m%dT%H%M%SZ).log"

[[ "$(dpkg --print-architecture)" == arm64 ]] || {
    echo "Planter package must be assembled on ARM64" >&2
    exit 1
}
[[ -f "${source_dir}/Planter.py" ]] || {
    echo "Missing Planter source snapshot: ${source_dir}" >&2
    exit 1
}

prepare_package_root "${stage_dir}"
mkdir -p "${template_dir}" "${stage_dir}/usr/local/bin" \
    "${stage_dir}/etc/profile.d" "${stage_dir}/usr/share/doc/p4pi-planter" \
    "${package_dir}" "$(dirname "${log_file}")"

exec > >(tee -a "${log_file}") 2>&1
echo "Assembling Planter ${version} from frozen source snapshot"

for entry in Planter.py src Data P4 Tables README.md RELEASE_NOTES.txt LICENSE; do
    if [[ -e "${source_dir}/${entry}" ]]; then
        cp -a "${source_dir}/${entry}" "${template_dir}/"
    fi
done

if [[ -d "${remote_root}/sources/examples" ]]; then
    mkdir -p "${stage_dir}/usr/share/p4pi/examples"
    cp -a "${remote_root}/sources/examples/." "${stage_dir}/usr/share/p4pi/examples/"
fi

find "${template_dir}" -type d -name __pycache__ -prune -exec rm -rf {} +
find "${template_dir}" -type f \( -name '*.pyc' -o -name '*.pyo' \) -delete

cat > "${stage_dir}/usr/local/bin/planter" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
template=/usr/share/p4pi/planter
workdir="${PLANTER_HOME:-${HOME}/Planter}"
if [[ ! -f "${workdir}/Planter.py" ]]; then
    mkdir -p "${workdir}"
    cp -a "${template}/." "${workdir}/"
fi
cd "${workdir}"
exec python3 Planter.py "$@"
EOF
chmod 0755 "${stage_dir}/usr/local/bin/planter"

cat > "${stage_dir}/etc/profile.d/p4pi-planter.sh" <<'EOF'
export PLANTER_TEMPLATE=/usr/share/p4pi/planter
export PLANTER_HOME="${PLANTER_HOME:-${HOME}/Planter}"
EOF

cat > "${stage_dir}/usr/share/doc/p4pi-planter/BUILD-SOURCE.txt" <<EOF
Planter source commit: a9dcc33e9f85
The source workspace was dirty when frozen.
Tracked diff SHA-256: 7bdc67138fb69342bc89c965cfe39eafdbb1e651d49ead8bc2632ff87ef079c7
Source snapshot file hashes are stored in the external build manifest.
EOF

write_control_file \
    "${stage_dir}" \
    p4pi-planter \
    "${version}" \
    "Planter source and UNSW/CICIDS DT-EB and RF-EB runtime dependencies" \
    "p4pi-bmv2, p4pi-p4c, p4pi-p4-dpdk, python3, python3-joblib, python3-matplotlib, python3-networkx, python3-numpy, python3-pandas, python3-psutil, python3-pydotplus, python3-scapy, python3-scipy, python3-seaborn, python3-sklearn, python3-tqdm, python3-wget"

output="${package_dir}/p4pi-planter_${version}_$(package_arch).deb"
build_deb "${stage_dir}" "${output}"

PYTHONPATH="${template_dir}" python3 -m py_compile "${template_dir}/Planter.py"
PYTHONPATH="${template_dir}" python3 "${template_dir}/Planter.py" --help >/dev/null
echo "Planter package ready: ${output}"
