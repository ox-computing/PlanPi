#!/bin/bash -e

install -d "${ROOTFS_DIR}/opt/p4pi-packages"
install -m 0644 files/*.deb "${ROOTFS_DIR}/opt/p4pi-packages/"
install -m 0644 files/SHA256SUMS "${ROOTFS_DIR}/opt/p4pi-packages/"

on_chroot <<'EOF'
cd /opt/p4pi-packages
sha256sum -c SHA256SUMS
install_log="$(mktemp /tmp/planpi-install.XXXXXX)"
if apt-get install -y --no-install-recommends ./*.deb >"$install_log" 2>&1; then
    cat "$install_log"
else
    cat "$install_log"
    if ! grep -q 'qemu: uncaught target signal 11' "$install_log"; then
        exit 1
    fi
    echo 'QEMU target fault observed; retrying pending package configuration once.'
    dpkg --configure -a || true
    apt-get install -y --no-install-recommends ./*.deb
fi
audit="$(dpkg --audit)"
if [ -n "$audit" ]; then
    printf '%s\n' "$audit" >&2
    exit 1
fi
ldconfig
cd /
rm -rf /opt/p4pi-packages
EOF
