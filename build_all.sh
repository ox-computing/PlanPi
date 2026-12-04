#!/usr/bin/env bash

set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

bash "${root}/scripts/preflight.sh"
"${root}/scripts/prepare_remote_workspaces.sh"
"${root}/scripts/collect_versions.sh"
"${root}/scripts/export_source_snapshots.sh"
"${root}/scripts/prepare_arm64_builder.sh"

echo "Bootstrap stage complete. Component package builds are separate resumable stages."
