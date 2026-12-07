#!/bin/bash
# Clyra-Flip AnyKernel3 flashable zip packager for TWRP / OrangeFox
# Packages ruan and/or dizi kernels for Android 17 (6.6.192) into a zip.
# Auto-detects device at flash time.
# Automatically includes OrangeFox recovery image from flashable/ if present.
#
# Usage: ./package.sh [build-root]
#
#   [build-root]   Directory containing out-ruan66 and out-dizi66 subdirs
#                  (or individual out-<device>66.android17 dirs, default: .)
#
# Creates a flashable zip:
#   clyra-flip-kernel-<tag>-<release>-<timestamp>.zip
#
# The zip contains Image.<device>.android17 for packaged builds plus DTBs.
# anykernel.sh auto-detects device at flash time and flashes recovery.img
# with 6.6 Clyra-Flip kernel to the recovery partition.

set -euo pipefail

BUILD_ROOT="${1:-.}"

K=$(cd "$(dirname "$0")/.." && pwd)
FLASHABLE="$K/flashable"
ZIP_DIR="$K/flashable-zip"

# Detect kernel release from first available build dir
REL="6.6.192-Clyra-Flip"
for d in "$BUILD_ROOT"/out-ruan66* "$BUILD_ROOT"/out-dizi66*; do
  if [ -f "$d/include/config/kernel.release" ]; then
    REL=$(cat "$d/include/config/kernel.release")
    break
  fi
done

# Devices and Android versions to package - Android 17 only (6.6.192)
DEVICES="ruan dizi"
ANDROID_VERS="android17"

echo "=== Clyra-Flip AnyKernel3 Flashable Zip Packager ==="
echo "Build root:     $BUILD_ROOT"
echo "Kernel rel:     $REL"
echo "Android:        android17 (6.6.192 only)"

# Automatically include recovery.img from flashable/ if present
RECOVERY_INCLUDED=0
if [ -f "$FLASHABLE/recovery.img" ]; then
  echo "Recovery image: $FLASHABLE/recovery.img (auto-included)"
else
  echo "Recovery image: not found (place recovery.img in flashable/ to include)"
fi
echo ""

# Clean and prepare staging directory
rm -rf "$ZIP_DIR"
mkdir -p "$ZIP_DIR"

# Copy the entire flashable structure (minus README.md)
cp -a "$FLASHABLE/." "$ZIP_DIR/"

# Remove README from the zip (don't ship it)
rm -f "$ZIP_DIR/README.md"

# Copy OrangeFox recovery image if present in flashable/
RECOVERY_INCLUDED=0
if [ -f "$FLASHABLE/recovery.img" ]; then
  cp "$FLASHABLE/recovery.img" "$ZIP_DIR/recovery.img"
  RECOVERY_INCLUDED=1
  echo "Recovery image copied: recovery.img ($(stat -c%s "$FLASHABLE/recovery.img") bytes)"
fi

# Collect all kernel Images and DTBs
TOTAL_IMAGES=0
DTB_COUNT=0

for DEVICE in $DEVICES; do
  for ANDROID_VER in $ANDROID_VERS; do
    # Check if pre-named Image already exists in BUILD_ROOT
    if [ -f "$BUILD_ROOT/Image.${DEVICE}.${ANDROID_VER}" ]; then
      cp "$BUILD_ROOT/Image.${DEVICE}.${ANDROID_VER}" "$ZIP_DIR/Image.${DEVICE}.${ANDROID_VER}"
      TOTAL_IMAGES=$((TOTAL_IMAGES + 1))
      echo "Image copied:  Image.${DEVICE}.${ANDROID_VER}"
      continue
    fi

    # Find the build output directory for this device+android combo
    OUT_DIR=""
    for candidate in \
      "$BUILD_ROOT/out-${DEVICE}66.${ANDROID_VER}" \
      "$BUILD_ROOT/downloaded-artifacts/build-${DEVICE}-${ANDROID_VER}/out-${DEVICE}66.${ANDROID_VER}" \
      "$BUILD_ROOT/artifacts/build-${DEVICE}-${ANDROID_VER}/out-${DEVICE}66.${ANDROID_VER}" \
      "$BUILD_ROOT/out-${DEVICE}66" \
      "$BUILD_ROOT/${DEVICE}_${ANDROID_VER}" \
      "$BUILD_ROOT/out-${DEVICE}-${ANDROID_VER}"; do
      if [ -d "$candidate" ]; then
        OUT_DIR="$candidate"
        break
      fi
    done

    if [ -z "$OUT_DIR" ]; then
      echo "WARNING: no build dir found for $DEVICE $ANDROID_VER — skipping"
      continue
    fi

    # Find the kernel Image
    KERNEL_IMG=""
    for cand in "arch/arm64/boot/Image" "arch/arm64/boot/Image.gz-dtb" "arch/arm64/boot/Image-dtb"; do
      if [ -f "$OUT_DIR/$cand" ]; then
        KERNEL_IMG="$OUT_DIR/$cand"
        break
      fi
    done

    if [ -z "$KERNEL_IMG" ] || [ ! -f "$KERNEL_IMG" ]; then
      echo "WARNING: no kernel image found for $DEVICE $ANDROID_VER — skipping"
      continue
    fi

    # Copy as Image.<device>.android17
    cp "$KERNEL_IMG" "$ZIP_DIR/Image.${DEVICE}.${ANDROID_VER}"
    if [ ! -f "$ZIP_DIR/Image" ]; then
      cp "$KERNEL_IMG" "$ZIP_DIR/Image"
    fi
    TOTAL_IMAGES=$((TOTAL_IMAGES + 1))
    echo "Image copied:  Image.${DEVICE}.${ANDROID_VER}"

    # Harvest compiled loadable modules (.ko) if present
    if [ -d "$OUT_DIR" ]; then
      MODULES_DIR="$ZIP_DIR/modules/vendor/lib/modules"
      mkdir -p "$MODULES_DIR"
      find "$OUT_DIR" -name "*.ko" -exec cp -f {} "$MODULES_DIR/" \; 2>/dev/null || true
    fi

    # Copy DTBs from this build into dtbs/ (avoiding collision with AK3's dtb file target)
    mkdir -p "$ZIP_DIR/dtbs"
    RUAN_DTB="$OUT_DIR/arch/arm64/boot/dts/ruan/ruan.dtb"
    [ -f "$RUAN_DTB" ] || RUAN_DTB="$OUT_DIR/arch/arm64/boot/dts/vendor/qcom/ruan.dtb"
    if [ -f "$RUAN_DTB" ]; then
      cp "$RUAN_DTB" "$ZIP_DIR/dtbs/${DEVICE}.${ANDROID_VER}.dtb"
      DTB_COUNT=$((DTB_COUNT + 1))
      echo "DTB copied:      dtbs/${DEVICE}.${ANDROID_VER}.dtb"
    fi
    DTB_DIR="$OUT_DIR/arch/arm64/boot/dts/vendor/qcom"
    if [ -d "$DTB_DIR" ]; then
      for dtb in "$DTB_DIR"/*.dtb; do
        if [ -f "$dtb" ]; then
          dtb_name=$(basename "$dtb")
          [ "$dtb_name" = "ruan.dtb" ] && [ -f "$ZIP_DIR/dtbs/${DEVICE}.${ANDROID_VER}.dtb" ] && continue
          cp "$dtb" "$ZIP_DIR/dtbs/${dtb_name%.dtb}.${ANDROID_VER}.dtb"
          DTB_COUNT=$((DTB_COUNT + 1))
          echo "DTB copied:      dtbs/${dtb_name%.dtb}.${ANDROID_VER}.dtb"
        fi
      done
    fi
    rmdir "$ZIP_DIR/dtbs" 2>/dev/null || true
  done
done

if [ "$TOTAL_IMAGES" -eq 0 ]; then
  echo ""
  echo "ERROR: No kernel images found in $BUILD_ROOT!"
  echo "Build kernel first:"
  echo "  ./build.sh <clang-dir> <device> android17"
  exit 1
fi

echo ""
echo "Images packaged: $TOTAL_IMAGES"
echo "DTBs packaged:   $DTB_COUNT"
if [ "$RECOVERY_INCLUDED" -eq 1 ]; then
  echo "Recovery image:  included (recovery.img)"
else
  echo "Recovery image:  not included"
fi

# Clean up empty module or placeholder directories
rm -f "$ZIP_DIR/ramdisk/placeholder" "$ZIP_DIR/patch/placeholder" "$ZIP_DIR/modules/system/lib/modules/placeholder"
rmdir "$ZIP_DIR/ramdisk" "$ZIP_DIR/patch" "$ZIP_DIR/modules/system/lib/modules" 2>/dev/null || true
if [ -d "$ZIP_DIR/modules/vendor/lib/modules" ]; then
  MODULE_COUNT=$(find "$ZIP_DIR/modules/vendor/lib/modules" -name "*.ko" 2>/dev/null | wc -l)
  if [ "$MODULE_COUNT" -gt 0 ]; then
    echo "Modules packaged: $MODULE_COUNT"
  else
    rm -rf "$ZIP_DIR/modules"
  fi
fi

# Determine package tag
TAG="universal"
if [ "$TOTAL_IMAGES" -eq 1 ]; then
  for dev in $DEVICES; do
    for ver in $ANDROID_VERS; do
      if [ -f "$ZIP_DIR/Image.${dev}.${ver}" ]; then
        TAG="${dev}-${ver}"
        break 2
      fi
    done
  done
fi

TIMESTAMP=$(date +%Y%m%d-%H%M)
ZIP_NAME="clyra-flip-kernel-${TAG}-$(echo "$REL" | tr '/' '-')-${TIMESTAMP}.zip"
ZIP_PATH="$K/$ZIP_NAME"

cd "$ZIP_DIR"
zip -r9 "$ZIP_PATH" . -x '.git*' 'README.md' '*placeholder'
cd "$K"

# Clean up staging
rm -rf "$ZIP_DIR"

echo ""
echo "========================================"
echo "Flashable zip created: $ZIP_PATH"
echo "========================================"
echo ""
echo "Contents:"
echo "  Image.<device>.android17    - kernel for Android 17 (6.6.192)"
echo "  dtb/*.dtb                   - device tree blobs (if present)"
echo "  modules/vendor/lib/modules/ - loadable kernel modules (if present)"
echo "  anykernel.sh                - auto-detecting installer"
if [ "$RECOVERY_INCLUDED" -eq 1 ]; then
  echo "  recovery.img                - OrangeFox R11.3 recovery image"
fi
echo ""
echo "To flash via TWRP / OrangeFox:"
echo "  1. Copy $ZIP_PATH to your device"
echo "  2. Boot to TWRP / OrangeFox recovery"
echo "  3. Install -> select the zip -> swipe to flash"
echo "  4. Reboot to system"
if [ "$RECOVERY_INCLUDED" -eq 1 ]; then
  echo ""
  echo "NOTE: This zip also flashes OrangeFox R11.3 recovery image"
  echo "      alongside the kernel (both boot and vendor_boot partitions)."
  echo "      The recovery ramdisk is patched for 6.6 kernel compatibility:"
  echo "        - 5.10 modules disabled (module.ignore_loads=1)"
  echo "        - Kernel replaced with Clyra-Flip 6.6.192"
fi
