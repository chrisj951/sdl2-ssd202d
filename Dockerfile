FROM debian:buster

RUN sed -i 's|deb.debian.org|archive.debian.org|g' /etc/apt/sources.list && \
    apt-get -o Acquire::Check-Valid-Until=false update

# ==============================
# 1. Install dependencies
# ==============================
RUN apt-get update && apt-get install -y \
    build-essential \
    git \
    wget \
    cmake \
    pkg-config \
    libtool \
    automake \
    autoconf \
    unzip \
    python3 \
    python3-pip \
    cpio \
    rsync \
    bc \
    file \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# ==============================
# 2. Install ARM cross-compiler
# ==============================
RUN apt-get update && apt-get install -y gcc-arm-linux-gnueabihf g++-arm-linux-gnueabihf && rm -rf /var/lib/apt/lists/*

# ==============================
# 3. Setup build environment
# ==============================
ENV ARCH=arm
ENV CROSS_COMPILE=arm-linux-gnueabihf-
ENV SYSROOT=/opt/ssd202d-sysroot
ENV PATH=$PATH:/usr/bin

WORKDIR /build
