#!/usr/bin/env bash

set -euo pipefail

package_arch() {
    dpkg --print-architecture
}

prepare_package_root() {
    local package_root="$1"
    rm -rf "${package_root}"
    mkdir -p "${package_root}/DEBIAN"
}

strip_package_elfs() {
    local package_root="$1"
    while IFS= read -r -d '' candidate; do
        if file -b "${candidate}" | grep -q '^ELF '; then
            strip --strip-unneeded "${candidate}" 2>/dev/null || true
        fi
    done < <(find "${package_root}" -type f -perm /111 -print0)
    while IFS= read -r -d '' candidate; do
        if file -b "${candidate}" | grep -q '^ELF '; then
            strip --strip-unneeded "${candidate}" 2>/dev/null || true
        fi
    done < <(find "${package_root}" -type f \( -name '*.so' -o -name '*.so.*' \) -print0)
}

write_prefix_runtime_config() {
    local package_root="$1"
    local prefix="$2"
    mkdir -p "${package_root}/etc/ld.so.conf.d" "${package_root}/etc/profile.d"
    printf '%s/lib\n%s/lib64\n%s/lib/aarch64-linux-gnu\n' "${prefix}" "${prefix}" "${prefix}" \
        > "${package_root}/etc/ld.so.conf.d/p4pi-toolchain.conf"
    cat > "${package_root}/etc/profile.d/p4pi-toolchain.sh" <<EOF
export P4PI_PREFIX="${prefix}"
export PATH="${prefix}/bin:\${PATH}"
export PKG_CONFIG_PATH="${prefix}/lib/pkgconfig:${prefix}/lib64/pkgconfig:${prefix}/lib/aarch64-linux-gnu/pkgconfig:\${PKG_CONFIG_PATH:-}"
EOF
}

write_control_file() {
    local package_root="$1"
    local package_name="$2"
    local version="$3"
    local description="$4"
    local depends="${5:-libc6, libstdc++6}"
    local installed_size
    installed_size="$(du -sk "${package_root}" | awk '{print $1}')"
    cat > "${package_root}/DEBIAN/control" <<EOF
Package: ${package_name}
Version: ${version}
Section: net
Priority: optional
Architecture: $(package_arch)
Maintainer: Local P4Pi Build <root@localhost>
Installed-Size: ${installed_size}
Depends: ${depends}
Description: ${description}
 Reproducible local ARM64 package for the P4Pi Planter image.
EOF
    cat > "${package_root}/DEBIAN/postinst" <<'EOF'
#!/bin/sh
set -e
if command -v ldconfig >/dev/null 2>&1; then ldconfig; fi
exit 0
EOF
    cat > "${package_root}/DEBIAN/postrm" <<'EOF'
#!/bin/sh
set -e
if command -v ldconfig >/dev/null 2>&1; then ldconfig; fi
exit 0
EOF
    chmod 0755 "${package_root}/DEBIAN/postinst" "${package_root}/DEBIAN/postrm"
}

build_deb() {
    local package_root="$1"
    local output_path="$2"
    mkdir -p "$(dirname "${output_path}")"
    fakeroot dpkg-deb --build --root-owner-group "${package_root}" "${output_path}"
    dpkg-deb --info "${output_path}"
    sha256sum "${output_path}" > "${output_path}.sha256"
}
