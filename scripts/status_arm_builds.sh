#!/usr/bin/env bash

set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/common.sh"

ssh_host "${ARM_BUILDER}" "set -eu
    echo '[recorded builds]'
    for pid_file in '${ARM_REMOTE_ROOT}'/logs/*.pid; do
        test -e \"\${pid_file}\" || continue
        pid=\$(cat \"\${pid_file}\")
        printf '%s pid=%s ' \"\${pid_file}\" \"\${pid}\"
        if ps -o etime=,stat=,pcpu=,pmem=,comm= -p \"\${pid}\"; then :; else echo finished; fi
    done
    echo '[packages]'
    find '${ARM_REMOTE_ROOT}/packages' -maxdepth 1 -type f -printf '%TY-%Tm-%TdT%TH:%TM:%TSZ %s %p\\n' | sort || true
    echo '[latest log tail]'
    latest=\$(find '${ARM_REMOTE_ROOT}/logs' -maxdepth 1 -name '*.controller.log' -type f -printf '%T@ %p\\n' | sort -n | tail -n1 | cut -d' ' -f2-)
    if test -n \"\${latest}\"; then echo \"\${latest}\"; tail -n 30 \"\${latest}\"; fi
"
