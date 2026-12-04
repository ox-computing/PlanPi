#!/usr/bin/env bash

set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/common.sh"

ssh_host "${IMAGE_BUILDER}" "set -eu
    echo '[recorded image builds]'
    for pid_file in '${IMAGE_REMOTE_ROOT}'/logs/pi-gen-*.pid; do
        test -e \"\${pid_file}\" || continue
        pid=\$(cat \"\${pid_file}\" 2>/dev/null || true)
        if test -n \"\${pid}\" && kill -0 \"\${pid}\" 2>/dev/null; then
            ps -p \"\${pid}\" -o pid=,etime=,stat=,%cpu=,%mem=,cmd=
        else
            printf '%s pid=%s finished\n' \"\${pid_file}\" \"\${pid:-unknown}\"
        fi
    done
    latest_log=\$(find '${IMAGE_REMOTE_ROOT}/logs' -maxdepth 1 -name 'pi-gen-*.log' -type f -printf '%T@ %p\n' 2>/dev/null | sort -n | tail -n 1 | cut -d' ' -f2-)
    if test -n \"\${latest_log}\"; then
        echo '[latest log tail]'
        echo \"\${latest_log}\"
        tail -n 40 \"\${latest_log}\"
    fi
    echo '[deploy artifacts]'
    find '${IMAGE_REMOTE_ROOT}/pi-gen/upstream-arm64/deploy' -maxdepth 1 -type f \
        -printf '%TY-%Tm-%TdT%TH:%TM:%TSZ %s %p\n' 2>/dev/null | sort || true
"
