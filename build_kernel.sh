#!/bin/bash
set -euo pipefail

RDIR="$(pwd)"
export ARCH=arm64
export PLATFORM_VERSION=12
export ANDROID_MAJOR_VERSION=s
export KBUILD_BUILD_USER="@ravindu644"

# Make sure KernelSU-Next submodule is present (used via drivers/kernelsu symlink)
git submodule update --init --recursive

# KernelSU-Next computes KSU_VERSION from `git rev-list --count HEAD`.
# A shallow submodule clone reports version 10199, so make sure the full
# history is available before building.
if [ -d KernelSU-Next/.git ] || [ -f KernelSU-Next/.git ]; then
  KSU_GITDIR="$(git -C KernelSU-Next rev-parse --git-dir 2>/dev/null || true)"
  if [ -n "$KSU_GITDIR" ] && [ -f "${KSU_GITDIR}/shallow" ]; then
    git -C KernelSU-Next fetch --unshallow --tags origin || true
  fi
  echo "[i] KernelSU-Next commits: $(git -C KernelSU-Next rev-list --count HEAD 2>/dev/null || echo unknown)"
fi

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
  echo "[i] Effective debug console config:"
  grep -E '^CONFIG_(PRINTK|PRINTK_TIME|TTY|VT|VT_CONSOLE|FB|FRAMEBUFFER_CONSOLE|MAGIC_SYSRQ)' "${RDIR}/out/.config" || true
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
