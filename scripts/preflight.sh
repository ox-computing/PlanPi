#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/common.sh"
assert_read_only_sources
issues=0
fail() { printf 'FAIL: %s\n' "$*" >&2; issues=$((issues + 1)); }
check() {
    local path=$1 expected=$2 actual
    actual=$(git -C "$path" rev-parse HEAD 2>/dev/null) || { fail "Missing checkout: $path"; return; }
    [[ $actual == "$expected"* ]] || fail "$path: expected $expected, found $actual"
    [[ -z $(git -C "$path" status --porcelain --untracked-files=no) ]] ||
        fail "$path: tracked changes require a reviewed snapshot"
}
for root in "$ARM_REMOTE_ROOT" "$IMAGE_REMOTE_ROOT"; do
    [[ $root =~ ^planpi-draft-[A-Za-z0-9][A-Za-z0-9_-]*$ ]] ||
        fail "Use a dedicated planpi-draft-* relative build root: $root"
done
check "$P4PI_SOURCE" 28c0b1abbc4b75358486108a772f04120ceff65b
check "$PLANTER_SOURCE" a9dcc33e9f858192ac56fa78d777ea1405eb72e2
check "$TOOL_ROOT/behavioral-model" 693e69e634fedf007964a069fdd69acc441a5f80
check "$TOOL_ROOT/p4c" 34b86e9bacb932c799aaf1b83495ce1e386ea047
check "$TOOL_ROOT/p4-dpdk-target" cd21157b1381cd827d6dc11460d805b70946a735
[[ -f $SSH_CONFIG ]] || fail 'Missing SSH configuration'
for model in DT RF; do
    b="$PLANTER_SOURCE/.local-results/backend-comparison-2026-08-12-all-o3-non-iris/cases/UNSW_5_tuple__${model}__EB__paper-small/bmv2"
    d="$PLANTER_SOURCE/.local-results/p4c-dpdk-paper-matrix/cases/UNSW_5_tuple__${model}__EB__paper-small/cases/${model}__EB"
    for f in "$b/s1-commands.txt" "$d/Test_Data.json" "$d/Tables/load_table.py"; do
        [[ -s $f ]] || fail "Missing example input: $f"
    done
    for dir in "$b" "$d"; do compgen -G "$dir/*.p4" >/dev/null || fail "Missing P4 source: $dir"; done
done
(( issues == 0 )) || { echo "Preflight blocked ($issues issues); no remote state changed." >&2; exit 1; }
echo 'Local preflight passed. Review snapshot hashes and APT origins before release.'
