#!/usr/bin/env bash

set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/common.sh"

assert_read_only_sources
require_command git
require_command sha256sum
require_command python3

manifest_dir="${BUILD_ROOT}/manifests/local"
mkdir -p "${manifest_dir}"
stamp="$(timestamp)"

python3 - "${manifest_dir}/source_repositories.json" \
    "${P4PI_SOURCE}" "${PLANTER_SOURCE}" \
    "${TOOL_ROOT}/p4c" "${TOOL_ROOT}/behavioral-model" \
    "${TOOL_ROOT}/p4-dpdk-target" <<'PY'
import datetime
import hashlib
import json
import pathlib
import subprocess
import sys

output = pathlib.Path(sys.argv[1])
repos = []

def run(repo, *args, check=True):
    proc = subprocess.run(
        ["git", "-C", str(repo), *args],
        text=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        check=check,
    )
    return proc.stdout.rstrip("\n")

for value in sys.argv[2:]:
    repo = pathlib.Path(value).resolve()
    status = run(repo, "status", "--short")
    diff = subprocess.run(
        ["git", "-C", str(repo), "diff", "--binary", "HEAD"],
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        check=True,
    ).stdout
    repos.append({
        "path": str(repo),
        "branch": run(repo, "branch", "--show-current"),
        "commit": run(repo, "rev-parse", "HEAD"),
        "commit_date": run(repo, "show", "-s", "--format=%cI", "HEAD"),
        "dirty": bool(status),
        "status_short": status.splitlines(),
        "tracked_diff_sha256": hashlib.sha256(diff).hexdigest(),
        "submodules": run(repo, "submodule", "status", "--recursive", check=False).splitlines(),
    })

payload = {
    "schema_version": 1,
    "generated_at": datetime.datetime.now(datetime.timezone.utc).isoformat(),
    "repositories": repos,
}
output.write_text(json.dumps(payload, indent=2) + "\n")
PY

{
    echo "generated_at=${stamp}"
    echo "controller_hostname=$(hostname)"
    echo "controller_arch=$(uname -m)"
    echo "controller_kernel=$(uname -r)"
    echo "controller_os=$(sed -n 's/^PRETTY_NAME=//p' /etc/os-release | tr -d '\"')"
    echo
    for executable in \
        "${TOOL_ROOT}/install/bin/p4c" \
        "${TOOL_ROOT}/install/bin/p4c-dpdk" \
        "${TOOL_ROOT}/install/bin/p4c-bm2-ss" \
        "${TOOL_ROOT}/install/bin/simple_switch" \
        "${TOOL_ROOT}/p4-dpdk-sde/install/bin/bf_switchd"; do
        if [[ -f "${executable}" ]]; then
            sha256sum "${executable}"
        else
            echo "MISSING ${executable}"
        fi
    done
} > "${manifest_dir}/installed_binaries.txt"

{
    echo "# Controller"
    uname -a
    echo
    echo "# ARM builder"
    ssh_host "${ARM_BUILDER}" 'set -eu; uname -a; . /etc/os-release; echo "$PRETTY_NAME"; getconf _NPROCESSORS_ONLN; grep -E "^(MemTotal|MemAvailable):" /proc/meminfo; df -h "$HOME"'
    echo
    echo "# Image builder"
    ssh_host "${IMAGE_BUILDER}" 'set -eu; uname -a; . /etc/os-release; echo "$PRETTY_NAME"; getconf _NPROCESSORS_ONLN; grep -E "^(MemTotal|MemAvailable):" /proc/meminfo; df -h "$HOME"; docker --version 2>/dev/null || true'
} > "${manifest_dir}/build_hosts.txt"

find "${manifest_dir}" -maxdepth 1 -type f ! -name SHA256SUMS -print0 \
    | sort -z \
    | xargs -0 sha256sum > "${manifest_dir}/SHA256SUMS"

log "Version manifests written to ${manifest_dir}"
