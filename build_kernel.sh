#!/bin/bash
set -euo pipefail

RDIR="$(pwd)"

# Export toolchain paths
export BUILD_CROSS_COMPILE="${RDIR}/toolchains/arm-gnu-toolchain-14.2.rel1-x86_64-aarch64-none-linux-gnu/bin/aarch64-none-linux-gnu-"
export BUILD_CC="${RDIR}/toolchains/clang-r383902/bin/clang"

# Export PATH so make can find the toolchains
export PATH="${RDIR}/toolchains/clang-r383902/bin:${RDIR}/toolchains/arm-gnu-toolchain-14.2.rel1-x86_64-aarch64-none-linux-gnu/bin:${PATH}"

export ARCH=arm64
export PLATFORM_VERSION=12
export ANDROID_MAJOR_VERSION=s

ARGS=(
  "CC=${BUILD_CC}"
  "CROSS_COMPILE=${BUILD_CROSS_COMPILE}"
  "CLANG_TRIPLE=aarch64-linux-gnu-"
  "ARCH=arm64"
)

mkdir -p out

make -C "$RDIR" O="$RDIR/out" "${ARGS[@]}" clean
make -C "$RDIR" O="$RDIR/out" "${ARGS[@]}" mrproper
make -C "$RDIR" O="$RDIR/out" "${ARGS[@]}" a04e_defconfig
make -C "$RDIR" O="$RDIR/out" "${ARGS[@]}" olddefconfig
make -C "$RDIR" O="$RDIR/out" "${ARGS[@]}" -j"$(nproc)"

mkdir -p modules
find . -name "*.ko" -exec cp {} modules/ \;