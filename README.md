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

## Repack and distribute PlanPi

1. Download a PlanPi release, verify the ZIP checksum, and extract the `.img`.
2. Work on a copy of the image. Apply your changes to its root filesystem, including any ARM64 dependencies. Use a clean image without personal accounts, SSH keys, or Wi-Fi settings.
3. Unmount the modified image, then flash it to a test microSD card. Check that it boots, your changes work, and the bundled BMv2 and P4-DPDK examples still run.
4. Give the modified image a new filename. Compress it and generate a SHA-256 checksum for the ZIP:

```bash
zip PlanPi-custom-arm64.zip PlanPi-custom-arm64.img
sha256sum PlanPi-custom-arm64.zip > PlanPi-custom-arm64.zip.sha256
```

Publish the ZIP and its `.sha256` file together.

## Paper

[PlanPi: In-Network Machine Learning via p4c-dpdk](https://ora.ox.ac.uk/objects/uuid%3Af90dd9fe-d7b9-423f-b7b8-6624fcf594e4) (EuroP4 2026)
