<p align="center">
  <img src="assets/PlanPi.png" alt="PlanPi project logo" width="480">
</p>

# PlanPi

PlanPi is a Raspberry Pi 5 system image for running machine learning inference in the network data plane.
It bundles [Planter](https://github.com/In-Network-Machine-Learning/Planter) with BMv2 and P4-DPDK so you can run the same examples on either backend.

**[PlanPi image downloads](https://github.com/ox-computing/PlanPi/releases)**

## Getting started

1. Download the Raspberry Pi 5 image ZIP from [Releases](https://github.com/ox-computing/PlanPi/releases) and verify it against the accompanying SHA-256 checksum.
2. Extract the `.img` and write it to a microSD card with [Raspberry Pi Imager](https://www.raspberrypi.com/documentation/computers/imager.html), using **Use custom**.
3. Configure the device's user, Wi-Fi and SSH public key through cloud-init, then boot and sign in.

### First boot and tests

The image smoke test compiles the DT-EB (decision tree) and RF-EB (random
forest) examples for UNSW-NB15 five-tuple data. The local packet tests run the
same DT-EB example on BMv2 and P4-DPDK.

```bash
planter --help
sudo /usr/local/sbin/p4pi-image-smoke-test
sudo /usr/local/sbin/p4pi-local-test bmv2
sudo /usr/local/sbin/p4pi-local-test p4-dpdk
```

## Build workflow

- `packages/`: ARM64 Debian package recipes and runtime dependencies.
- `pi-gen/`: Trixie configuration and PlanPi installation and test stage.
- `scripts/`: controller, native package builder and image builder workflow.

Use a Debian Trixie ARM64 package builder and a dedicated Linux amd64 image
builder with Docker and ARM64 emulation. Copy `config/build.env.example`,
fill in the source paths, SSH aliases and fresh build directories, then set
`P4PI_BUILD_CONFIG` to that file.

See the [source inventory](manifests/sources.md) for component sources.

```bash
bash scripts/preflight.sh

./build_all.sh
./scripts/install_arm64_build_dependencies.sh

# Start the first component. Wait for it to finish before starting bmv2,
# p4c, p4-dpdk, and planter, in that order.
./scripts/start_arm_component.sh common
./scripts/status_arm_builds.sh

# After all five packages have built and been verified on the ARM builder:
./scripts/prepare_pigen_builder.sh
./scripts/sync_pigen_inputs.sh
./scripts/configure_pigen.sh

./scripts/build_image.sh
./scripts/status_image_build.sh
```

## Paper

[PlanPi: In-Network Machine Learning via p4c-dpdk](https://ora.ox.ac.uk/objects/uuid%3Af90dd9fe-d7b9-423f-b7b8-6624fcf594e4) (EuroP4 2026)
