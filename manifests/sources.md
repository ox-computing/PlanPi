# Release sources

| Component | Source |
|---|---|
| pi-gen | https://github.com/RPi-Distro/pi-gen |
| Planter | Authorized private source snapshot |
| BMv2 | https://github.com/p4lang/behavioral-model |
| p4c | https://github.com/p4lang/p4c |
| P4-DPDK target | Local snapshot of p4lang/p4-dpdk-target and submodules |
| DPDK | Bundled in target snapshot, with compatibility patch |
| System libraries | Debian Trixie and Raspberry Pi APT sources configured by pi-gen |

DPDK is bundled under `/opt/p4pi`. System dependencies are installed from
the configured APT repositories at build time.
