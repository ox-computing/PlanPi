#!/usr/bin/env bash

set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/common.sh"

log "Installing native Trixie build dependencies on the dedicated ARM builder"
ssh_host "${ARM_BUILDER}" 'set -euo pipefail
    export DEBIAN_FRONTEND=noninteractive
    sudo -n apt-get update
    sudo -n apt-get install -y --no-install-recommends \
        autoconf automake bison build-essential ca-certificates ccache chrpath \
        cmake debhelper devscripts dpkg-dev fakeroot flex g++ gcc git \
        libboost-dev libboost-filesystem-dev libboost-graph-dev \
        libboost-iostreams-dev libboost-program-options-dev libboost-system-dev \
        libboost-test-dev libboost-thread-dev libbsd-dev libbz2-dev libcap-dev \
        libcurl4-openssl-dev libedit-dev libelf-dev libevent-dev libfdt-dev \
        libfl-dev libgc-dev libgmp-dev liblzma-dev libmd-dev \
        libgrpc++-dev libgrpc-dev libjsoncpp-dev libnanomsg-dev libnuma-dev \
        libpcap-dev libprotobuf-dev libprotoc-dev libreadline-dev libssl-dev \
        libthrift-dev libtool libunwind-dev libxxhash-dev libzstd-dev meson ninja-build patchelf \
        pkg-config protobuf-compiler protobuf-compiler-grpc python3 \
        python3-dev python3-joblib python3-matplotlib python3-networkx \
        python3-numpy python3-pandas python3-pip python3-ply python3-protobuf \
        python3-pyelftools \
        python3-psutil python3-pydotplus python3-scapy python3-scipy \
        python3-seaborn python3-setuptools python3-sklearn python3-thrift \
        python3-tqdm python3-venv python3-wget python3-wheel rsync zlib1g-dev \
        thrift-compiler
    sudo -n apt-get clean
'

log "ARM64 build dependencies installed"
