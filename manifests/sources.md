# R2 source baseline

| Component | Source | R2 identity |
|---|---|---|
| pi-gen | https://github.com/RPi-Distro/pi-gen | `ca8aeed0ae300c2a89f55ce9617d5f96a27e99e5` |
| Planter | Authorized private source snapshot | `a9dcc33e9f85` plus local changes; commit alone is not sufficient |
| BMv2 | https://github.com/p4lang/behavioral-model | `693e69e634fedf007964a069fdd69acc441a5f80` |
| p4c | https://github.com/p4lang/p4c | `34b86e9bacb932c799aaf1b83495ce1e386ea047` |
| P4-DPDK target | Local snapshot of p4lang/p4-dpdk-target and submodules | `cd21157b1381cd827d6dc11460d805b70946a735` |
| DPDK | Bundled in target snapshot, with compatibility patch | 23.11.7 |
| System libraries | Debian Trixie and Raspberry Pi APT sources configured by pi-gen | Archive snapshots not yet locked |

This is a provenance baseline, not a complete dependency lock. Collect the
actual APT package versions and origins, source snapshot hashes, patch hashes,
and runtime library resolution before releasing. DPDK is bundled under
`/opt/p4pi`; Debian runtime dependencies come from APT. Keep private
machine inventories in the ignored `manifests/local/` directory.
