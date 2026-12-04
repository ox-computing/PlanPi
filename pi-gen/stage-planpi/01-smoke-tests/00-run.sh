#!/bin/bash -e

install -m 0755 files/p4pi-image-smoke-test "${ROOTFS_DIR}/usr/local/sbin/"
install -m 0755 files/p4pi-local-test "${ROOTFS_DIR}/usr/local/sbin/"
install -D -m 0644 files/00-planpi-auth.conf "${ROOTFS_DIR}/etc/ssh/sshd_config.d/00-planpi-auth.conf"

on_chroot <<'EOF'
/usr/local/sbin/p4pi-image-smoke-test --build-time
/usr/bin/python3 -c 'from thrift.protocol import TBinaryProtocol; import six'
bash -n /usr/local/sbin/p4pi-local-test
EOF
