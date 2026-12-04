<p align="center">
  <img src="assets/PlanPi.png" alt="PlanPi project logo" width="480">
</p>

# PlanPi

PlanPi is a Raspberry Pi 5 system image for running machine learning inference in the network data plane.
It bundles [Planter](https://github.com/In-Network-Machine-Learning/Planter) with BMv2 and P4-DPDK so you can run the same examples on either backend.

**[PlanPi image downloads](https://github.com/ox-computing/PlanPi/releases)**

## Getting started

Use the prebuilt PlanPi image to get started. You do not need to build it yourself.

1. Download the Raspberry Pi 5 image ZIP from [Releases](https://github.com/ox-computing/PlanPi/releases) and verify it against the accompanying SHA-256 checksum.
2. Extract the `.img` and follow the [official Raspberry Pi Imager guide](https://www.raspberrypi.com/documentation/computers/imager.html#write-an-image) to write it to a microSD card. Select **Raspberry Pi 5** and **Use custom**.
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

## Customize and distribute an image

Start from a PlanPi image prepared for redistribution, without shared passwords,
SSH keys, or device-specific Wi-Fi settings. Add your own scripts, P4 examples,
or model assets to a copy of the image. Planter, BMv2, and P4-DPDK do not need
to be rebuilt for these file-only additions.

For example, save this as `my-feature.sh`:

```sh
#!/bin/sh
printf '%s\n' 'Hello from the custom PlanPi image.'
```

On a Linux machine with Python 3 and
[`guestfish`](https://www.libguestfs.org/guestfish.1.html), run this from the
PlanPi checkout with the base ZIP, its matching `.zip.sha256`, and your script:

```bash
python3 scripts/customize_image.py PlanPi-arm64.zip my-feature.sh
```

Use the actual ZIP filename and allow free space for up to two uncompressed
images. The command checks the base ZIP's SHA-256, installs the script as
`/usr/local/bin/my-feature`, and prints the paths to the new ZIP and checksum.
Use `--name` to choose another command name or `--output-dir` to use a separate
build disk.

Flash the new ZIP's `.img` to a test card. Run `my-feature` and the local
BMv2 and P4-DPDK checks before publishing the ZIP and its `.sha256` file
together. If your feature needs new system packages or runtime changes, build
and test those changes for ARM64 before creating the distributable image.

## Paper

[PlanPi: In-Network Machine Learning via p4c-dpdk](https://ora.ox.ac.uk/objects/uuid%3Af90dd9fe-d7b9-423f-b7b8-6624fcf594e4) (EuroP4 2026)
