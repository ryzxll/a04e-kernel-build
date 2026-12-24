#!/bin/bash
set -euo pipefail

RDIR="$(pwd)"
export ARCH=arm64
export PLATFORM_VERSION=12
export ANDROID_MAJOR_VERSION=s
export KBUILD_BUILD_USER="@ravindu644"

# Make sure KernelSU-Next submodule is present (used via drivers/kernelsu symlink)
git submodule update --init --recursive

# Toolchain paths
export BUILD_CROSS_COMPILE="${RDIR}/toolchains/arm-gnu-toolchain-14.2.rel1-x86_64-aarch64-none-linux-gnu/bin/aarch64-none-linux-gnu-"
export BUILD_CC="${RDIR}/toolchains/clang-r383902/bin/clang"
export PATH="${RDIR}/toolchains/clang-r383902/bin:${RDIR}/toolchains/arm-gnu-toolchain-14.2.rel1-x86_64-aarch64-none-linux-gnu/bin:${PATH}"
export CLANG_TRIPLE=aarch64-linux-gnu-

# Output directories
mkdir -p "${RDIR}/out"
rm -rf "${RDIR}/build"
mkdir -p "${RDIR}/build"

ARGS=(
  -C "${RDIR}"
  "O=${RDIR}/out"
  "-j$(nproc)"
  ARCH=arm64
  "CROSS_COMPILE=${BUILD_CROSS_COMPILE}"
  "CC=${BUILD_CC}"
  "CLANG_TRIPLE=${CLANG_TRIPLE}"
  KCFLAGS=-w
  CONFIG_SECTION_MISMATCH_WARN_ONLY=y
)

build_kernel() {
  make "${ARGS[@]}" clean
  make "${ARGS[@]}" mrproper
  make "${ARGS[@]}" a04e_defconfig custom.config
  # Non-interactive replacement for menuconfig
  make "${ARGS[@]}" olddefconfig
  make "${ARGS[@]}"
}

build_boot() {
  rm -f "${RDIR}/AIK-Linux/split_img/boot.img-kernel" \
        "${RDIR}/AIK-Linux/boot.img" \
        "${RDIR}/AIK-Linux/image-new.img"
  cp "${RDIR}/out/arch/arm64/boot/Image.gz" "${RDIR}/AIK-Linux/split_img/boot.img-kernel"
  mkdir -p "${RDIR}/AIK-Linux/ramdisk/"{debug_ramdisk,dev,metadata,mnt,proc,second_stage_resources,sys}
  (cd "${RDIR}/AIK-Linux" && ./repackimg.sh --nosudo)
  cp "${RDIR}/AIK-Linux/image-new.img" "${RDIR}/build/boot.img"
}

build_tar() {
  (cd "${RDIR}/build" && tar -cvf "KernelSU-Next-SM-A042F.tar" boot.img)
}

build_kernel
build_boot
build_tar

echo -e "\n[i] Build Finished..!\n"
