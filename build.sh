#!/bin/bash
# Clyra-Flip 6.6.192 kernel build for Xiaomi ruan & dizi (SM7435 / parrot)
# Corporate Division Build Script
#
# Usage: build.sh [clang-dir] [ruan|dizi] [android17] [make targets...]
#
# Without arguments, builds the default ruan config for Android 17.
#
# With a device and Android version argument, sources
# build.config.<device>.android17 and builds a GKI-compliant kernel.
#
# Build requirements:
#   - AOSP clang (tested with clang-r416183b, the compiler of the GKI builds).
#   - aarch64-linux-gnu- cross toolchain (CROSS_COMPILE)
#   - GNU make
#
#   ./build.sh ruan android17                           # Android 17 / GKI 4.0
#   ./build.sh dizi android17 Image                     # Android 17, Image only
#   ./build.sh ruan android17 modules dtbs              # Android 17, modules + DTBs
set -euo pipefail

K=$(cd "$(dirname "$0")" && pwd)

# --- Parse arguments -------------------------------------------------------
# First argument may be a clang directory.
CLANG_DIR_ARG=""
REMAINING_ARGS=()
for arg in "$@"; do
    if [ -z "$CLANG_DIR_ARG" ] && [ -d "$arg" ] && [ -x "$arg/bin/clang" ]; then
        CLANG_DIR_ARG="$arg"
    else
        REMAINING_ARGS+=("$arg")
    fi
done

# --- Clang setup -----------------------------------------------------------
CLANG_DIR="${CLANG_DIR:-${CLANG_DIR_ARG:-}}"
if [ -z "$CLANG_DIR" ]; then
    for candidate in \
        "$K/../clang-r416183b" \
        "$K/../clang-r563880c" \
        "$K/prebuilts/clang/kernel/linux-x86/clang-r416183b"; do
        if [ -d "$candidate" ] && [ -x "$candidate/bin/clang" ]; then
            CLANG_DIR="$candidate"
            break
        fi
    done
fi

if [ -z "$CLANG_DIR" ] || [ ! -x "$CLANG_DIR/bin/clang" ]; then
    echo "error: AOSP clang not found." >&2
    echo "       Set CLANG_DIR to a directory containing bin/clang" >&2
    echo "       (e.g. CLANG_DIR=/path/to/clang-r416183b)" >&2
    exit 1
fi

CLANG_VERSION=$("$CLANG_DIR/bin/clang" --version 2>/dev/null | head -1)
echo "Using clang: $CLANG_VERSION"
echo "Clang dir:   $CLANG_DIR"

export PATH="$CLANG_DIR/bin:$PATH"
export CROSS_COMPILE=aarch64-linux-gnu-
export CROSS_COMPILE_ARM32=arm-linux-gnueabi-
export HOSTCFLAGS=""
export HOSTLDFLAGS=""
if [ -d "/usr/include/openssl-3" ]; then
    export HOSTCFLAGS="-I/usr/include/openssl-3"
    export HOSTLDFLAGS="-L/usr/lib/openssl-3 -Wl,-rpath,/usr/lib/openssl-3"
fi

# Boot image parameters (must match the stock ROM for KMI/compatibility)
export BOOT_IMAGE_HEADER_VERSION=3
export BASE_ADDRESS=0x80000000
export PAGE_SIZE=4096

# --- Device and Android version --------------------------------------------
DEVICE=""
ANDROID_VER=""
TARGETS=()

for arg in "${REMAINING_ARGS[@]}"; do
    case "$arg" in
        ruan|dizi)
            DEVICE="$arg"
            ;;
        android17)
            ANDROID_VER="$arg"
            ;;
        *)
            TARGETS+=("$arg")
            ;;
    esac
done

# Default device is ruan.
[ -n "$DEVICE" ] || DEVICE=ruan

# Only Android 17 is supported for 6.6.192 builds
[ -n "$ANDROID_VER" ] || ANDROID_VER=android17
if [ "$ANDROID_VER" != "android17" ]; then
    echo "error: Only android17 is supported for Clyra-Flip 6.6.192 builds." >&2
    echo "       Use: ./build.sh <clang-dir> <ruan|dizi> android17" >&2
    exit 1
fi

O=${O:-$K/out-${DEVICE}66}
O="${O}.${ANDROID_VER}"

M=(make -C "$K" O="$O" ARCH=arm64 LLVM=1 LLVM_IAS=1 \
    CROSS_COMPILE="$CROSS_COMPILE" \
    CROSS_COMPILE_ARM32="$CROSS_COMPILE_ARM32" \
    HOSTCFLAGS="$HOSTCFLAGS" HOSTLDFLAGS="$HOSTLDFLAGS")

echo "========================================"
echo "  Clyra-Flip 6.6.192 Corporate Build"
echo "========================================"
echo "Device:      $DEVICE"
echo "Android:     $ANDROID_VER (GKI 4.0)"
echo "Output dir:  $O"
echo "Kernel:      6.6.192-Clyra-Flip"
echo ""

BC="$K/build.config.${DEVICE}.${ANDROID_VER}"
if [ ! -f "$BC" ]; then
    echo "error: build config not found: $BC" >&2
    exit 1
fi

# shellcheck source=/dev/null
. "$BC"
echo "Configs:     $CONFIG_FILES"
"${M[@]}" $CONFIG_FILES

if [ ${#TARGETS[@]} -gt 0 ]; then
    set -- "${TARGETS[@]}"
else
    set -- Image modules dtbs
fi
echo "Targets:     $*"
"${M[@]}" -j"$(nproc)" "$@"
