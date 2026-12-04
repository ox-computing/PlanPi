#!/usr/bin/env bash

set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/common.sh"

run_stamp="$(timestamp)"
pid_name="pi-gen-${run_stamp}.pid"
log_name="pi-gen-${run_stamp}.log"
container_name="pigen_p4pi_planter_${run_stamp}"

ssh_host "${IMAGE_BUILDER}" "set -euo pipefail
    remote_root='${IMAGE_REMOTE_ROOT}'
    case \"\${remote_root}\" in
        /*) ;;
        *) remote_root=\"\${HOME}/\${remote_root}\" ;;
    esac
    remote_pi_gen=\"\${remote_root}/pi-gen/upstream-arm64\"
    package_inputs=\"\${remote_pi_gen}/stage-p4pi-planter/00-install-local-packages/files\"
    remote_config=\"\${remote_root}/config/p4pi-planter.config\"
    test -f \"\${remote_config}\"
    test \"\$(find \"\${remote_pi_gen}/stage-p4pi-planter/00-install-local-packages/files\" -maxdepth 1 -name '*.deb' -type f | wc -l)\" -ge 5
    sudo -n docker info >/dev/null
    mkdir -p \"\${remote_root}/bin\"
    cd \"\${remote_pi_gen}\"
    sudo -n docker build --build-arg BASE_IMAGE=debian:trixie -t pi-gen . \
        > \"\${remote_root}/logs/pi-gen-docker-preflight-${run_stamp}.log\" 2>&1
    package_mount=\"--volume=\${package_inputs}:/pi-gen/stage-p4pi-planter/00-install-local-packages/files:ro\"
    sudo -n docker run --rm --network none \"\${package_mount}\" \
        --workdir /pi-gen/stage-p4pi-planter/00-install-local-packages/files \
        pi-gen:latest sha256sum -c SHA256SUMS
    extract_container='pigen_qemu_extract_${run_stamp}'
    qemu_static=\"\${remote_root}/bin/qemu-aarch64-static\"
    qemu_temporary=\"\${qemu_static}.new\"
    sudo -n docker create --name \"\${extract_container}\" pi-gen:latest >/dev/null
    trap 'sudo -n docker rm -f \"\${extract_container}\" >/dev/null 2>&1 || true' EXIT
    sudo -n rm -f -- \"\${qemu_temporary}\"
    sudo -n docker cp \"\${extract_container}:/usr/bin/qemu-aarch64\" \"\${qemu_temporary}\"
    sudo -n chown \"\$(id -u):\$(id -g)\" \"\${qemu_temporary}\"
    chmod 0755 \"\${qemu_temporary}\"
    mv -f \"\${qemu_temporary}\" \"\${qemu_static}\"
    sudo -n docker rm \"\${extract_container}\" >/dev/null
    trap - EXIT
    if readelf -l \"\${qemu_static}\" | grep -q 'INTERP'; then
        echo 'Extracted qemu-aarch64 is not static' >&2
        exit 1
    fi
    ln -sfn \"\${qemu_static}\" \"\${remote_root}/bin/qemu-aarch64\"
    for binfmt_entry in /proc/sys/fs/binfmt_misc/qemu-aarch64 \
        /proc/sys/fs/binfmt_misc/qemu-aarch64-rpi; do
        if test -f \"\${binfmt_entry}\"; then
            printf '%s\\n' -1 | sudo -n tee \"\${binfmt_entry}\" >/dev/null
        fi
    done
    nohup env PATH=\"\${remote_root}/bin:\${PATH}\" \
        DOCKER='sudo -n docker' CONTAINER_NAME='${container_name}' \
        PIGEN_DOCKER_OPTS=\"\${package_mount}\" PRESERVE_CONTAINER=0 ./build-docker.sh -c \"\${remote_config}\" \
        > \"\${remote_root}/logs/${log_name}\" 2>&1 < /dev/null &
    echo \$! | tee \"\${remote_root}/logs/${pid_name}\"
"

cat <<EOF
Started isolated pi-gen build on ${IMAGE_BUILDER}.
PID file: ${IMAGE_REMOTE_ROOT}/logs/${pid_name}
Log: ${IMAGE_REMOTE_ROOT}/logs/${log_name}
EOF
