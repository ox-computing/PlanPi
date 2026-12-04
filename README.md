# PlanPi

PlanPi is a Raspberry Pi 5 system image for running machine learning inference in the network data plane.
It bundles [Planter](https://github.com/In-Network-Machine-Learning/Planter) with BMv2 and P4-DPDK so you can run the same examples on either backend.

<img src="assets/PlanPi.png" alt="PlanPi project logo" width="480">

**[PlanPi image downloads](https://github.com/ox-computing/PlanPi/releases)**

- `packages/`: ARM64 Debian package recipes and runtime dependencies.
- `pi-gen/`: Trixie configuration and PlanPi installation and test stage.
- `scripts/`: controller, native package builder and image builder workflow.

## Build workflow

Use a Debian Trixie ARM64 package builder and a dedicated Linux amd64 image
builder with Docker and ARM64 emulation. Copy `config/build.env.example`,
fill in the source paths, SSH aliases and fresh build directories, then set
`P4PI_BUILD_CONFIG` to that file.

Use the source versions listed in the [source inventory](manifests/sources.md).
The Planter checkout supplies the frozen DT-EB and RF-EB artifacts through
its `.local-results/` directory.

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

## First boot and tests

Configure the user, Wi-Fi and SSH public key for the device through cloud-init.
After boot and login, run:

```bash
planter --help
sudo /usr/local/sbin/p4pi-image-smoke-test
sudo /usr/local/sbin/p4pi-local-test bmv2
sudo /usr/local/sbin/p4pi-local-test p4-dpdk
```
