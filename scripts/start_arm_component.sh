#!/usr/bin/env bash

set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/common.sh"

component="${1:-}"
case "${component}" in
    common) remote_script=build_toolchain_common_deb.sh ;;
    bmv2) remote_script=build_bmv2_deb.sh ;;
    p4c) remote_script=build_p4c_deb.sh ;;
    p4-dpdk) remote_script=build_p4_dpdk_deb.sh ;;
    planter) remote_script=build_planter_deb.sh ;;
    *) die "unsupported component: ${component:-<empty>}" ;;
esac

"${BUILD_ROOT}/scripts/sync_build_scripts.sh"
run_stamp="$(timestamp)"
pid_file="${ARM_REMOTE_ROOT}/logs/${component}-${run_stamp}.pid"
controller_log="${ARM_REMOTE_ROOT}/logs/${component}-${run_stamp}.controller.log"

ssh_host "${ARM_BUILDER}" "set -eu
    active_build=0
    for recorded_pid_file in '${ARM_REMOTE_ROOT}'/logs/*.pid; do
        test -e \"\${recorded_pid_file}\" || continue
        recorded_pid=\$(cat \"\${recorded_pid_file}\" 2>/dev/null || true)
        if test -n \"\${recorded_pid}\" && kill -0 \"\${recorded_pid}\" 2>/dev/null; then
            active_build=1
        fi
    done
    if test \"\${active_build}\" -eq 1; then
        echo 'Another recorded component build may still be active.' >&2
        exit 1
    fi
    nohup env \
        P4PI_REMOTE_ROOT='${ARM_REMOTE_ROOT}' \
        PACKAGE_PREFIX='${PACKAGE_PREFIX:-/opt/p4pi}' \
        BUILD_JOBS='${BUILD_JOBS:-3}' \
        BUILD_CFLAGS='${BUILD_CFLAGS:--O3 -g}' \
        BUILD_CXXFLAGS='${BUILD_CXXFLAGS:--O3 -g}' \
        '${ARM_REMOTE_ROOT}/recipes/${remote_script}' \
        > '${controller_log}' 2>&1 < /dev/null &
    echo \$! | tee '${pid_file}'
"

cat <<EOF
Started ${component} on ${ARM_BUILDER}.
PID file: ${pid_file}
Log: ${controller_log}
EOF
