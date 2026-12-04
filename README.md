# PlanPi image build

Build recipes for a Raspberry Pi 5 ARM64 image with Planter, BMv2 and
P4-DPDK/SWX. This repository is separate from upstream P4Pi and Planter.
It does not contain images, package binaries, lab credentials, or dataset
files. See [the source inventory](manifests/sources.md).

- `packages/`: ARM64 Debian package recipes and runtime dependencies.
- `pi-gen/`: draft Trixie configuration and PlanPi installation/test stage.
- `scripts/`: controller, native package builder and image builder workflow.

## Build workflow

Use a Debian Trixie ARM64 package builder and a separate Linux amd64 image
builder with Docker and working ARM64 emulation. The image build script
temporarily changes ARM64 binfmt registrations: use a dedicated builder.
Copy `config/build.env.example` outside the repository, set the source paths
and SSH aliases, and export `P4PI_BUILD_CONFIG` pointing to that file. Use fresh
remote work roots; sync scripts replace
generated contents in those roots.

The source export requires an authorized Planter checkout with
the original frozen DT-EB and RF-EB build outputs under its ignored
`.local-results/`, as well as the three toolchain checkouts. Those artifacts
are not in this repo. Verify the input versions and obtain the original
snapshots before building; do not substitute a newer dirty tree silently.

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

The read-only preflight rejects tracked source changes and version mismatches.
Use separate frozen inputs; do not change active checkouts to satisfy it.
This check does not reproduce the historical R2 working-tree changes or lock
APT dependencies.

## Reuse the archived R2 packages

If the historical source snapshot is not available, an authorized builder
can assemble a draft using the original five ARM64 packages instead. This
does not rebuild the packages or reproduce the R2 image bit for bit.

```bash
./scripts/prepare_pigen_builder.sh
R2_PACKAGES_ON_IMAGE_BUILDER="$R2_PACKAGE_ARCHIVE" ./scripts/sync_pigen_inputs.sh
./scripts/configure_pigen.sh
./scripts/build_image.sh
```

Set `R2_PACKAGE_ARCHIVE` in your shell to the archive's absolute path on the
image builder. The sync verifies the archive before copying and checks the staged copies
against [the pinned hashes](manifests/r2-packages.sha256). The archived BMv2
package predates the recipe dependency fix; the image stage still installs
its Python dependencies.

## Device acceptance

The draft enables cloud-init seeding, enables key-only SSH, and does not
embed a shared lab login. Provision user, Wi-Fi and SSH settings per device;
the draft first-boot provisioning path still needs clean-card validation.
Do not distribute this as a production image until that gate passes.

After boot and login, run:

```bash
planter --help
sudo /usr/local/sbin/p4pi-image-smoke-test
sudo /usr/local/sbin/p4pi-local-test bmv2
sudo /usr/local/sbin/p4pi-local-test p4-dpdk
```

For each local DT-EB test, require 45 sent, 45 received and 45 reference
prediction matches. These were measured on R2, not on a fresh build of this
repository. Review dependency versions, duplicate libraries, security fixes,
redistribution permissions and release integrity before publishing.

For a private bench image only, `configure_pigen.sh` accepts the optional
`PLANPI_TEST_PASSWORD` environment variable for a local console account.
The value is not part of the repository. SSH still requires a public key.
