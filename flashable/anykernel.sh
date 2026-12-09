### AnyKernel3 Ramdisk Mod Script
## Clyra-Flip Kernel 6.6.192-Clyra-Flip - Universal for Xiaomi ruan & dizi (SM7435)
## Auto-detects device AND Android version - flash and reboot, no choices needed.

### AnyKernel setup
# global properties
properties() {
kernel.string=Clyra-Flip Kernel 6.6.192-Clyra-Flip - Universal ruan/dizi, Android 17
do.devicecheck=1
do.modules=0
do.systemless=1
do.cleanup=1
do.cleanuponabort=0
device.name1=ruan
device.name2=dizi
device.name3=ruan_dizi
device.name4=parrot
supported.versions=
supported.patchlevels=
supported.vendorpatchlevels=
} # end properties


### AnyKernel install

# --- Detect device ---------------------------------------------------------
# Check hardware devicetree first (case-insensitive) so cross-device recoveries
# or unified ROMs (e.g. ruan/garnet props on dizi hardware) still resolve accurately,
# then fall back to recovery/ROM properties.
DT_MODEL=$(cat /proc/device-tree/model 2>/dev/null | tr -d '\0' | tr '[:upper:]' '[:lower:]')
DT_COMPAT=$(cat /proc/device-tree/compatible 2>/dev/null | tr '\0' ' ' | tr '[:upper:]' '[:lower:]')
PROP_DEV=$( (getprop ro.product.device 2>/dev/null; getprop ro.build.product 2>/dev/null; getprop ro.product.name 2>/dev/null) | tr '\n' ' ' | tr '[:upper:]' '[:lower:]')

DEVICE=""
for src in "$DT_MODEL $DT_COMPAT" "$PROP_DEV"; do
  case "$src" in
    *ruan*|*2405cpcfag*)  DEVICE="ruan"; break ;;
    *dizi*|*poco*pad*|*2405cpcfbg*) DEVICE="dizi"; break ;;
  esac
done
[ -n "$DEVICE" ] || abort "Unsupported device (dt='$DT_MODEL', props='$PROP_DEV'). Aborting..."

ui_print " "
ui_print "Device detected: $DEVICE"
ui_print " "

# --- Detect Android version ------------------------------------------------
# Check mounted ROM partitions first, then recovery getprop.
ANDROID_VER=""
for prop in /system/build.prop /system_root/system/build.prop /system/system/build.prop /vendor/build.prop; do
  if [ -f "$prop" ]; then
    rom_ver=$(grep -m1 '^ro\.build\.version\.release=' "$prop" 2>/dev/null | cut -d= -f2 | tr -d ' \r\n')
    [ -n "$rom_ver" ] && { ANDROID_VER="$rom_ver"; break; }
  fi
done

[ -z "$ANDROID_VER" ] && ANDROID_VER=$(getprop ro.build.version.release 2>/dev/null)
[ -z "$ANDROID_VER" ] && ANDROID_VER=$(getprop ro.build.version.sdk 2>/dev/null)

case "$ANDROID_VER" in
  17|37) ANDROID_VER_LABEL="Android 17 (tested target)" ;;
  3[0-6]|1[0-6])
    # Older userspace: the kernel Image is userspace-version independent and
    # stock vendor modules are skipped (module.ignore_loads=1), so it can
    # still work - but only Android 17 has been tested.
    ANDROID_VER_LABEL="Android $ANDROID_VER (untested - built for Android 17)"
    ;;
  *)
    ANDROID_VER_LABEL="unknown (untested - built for Android 17)"
    ;;
esac

# Artifact naming is always android17: there is one unified kernel.
ui_print "ROM Android version: $ANDROID_VER_LABEL"
ui_print "Kernel: Clyra-Flip 6.6.192 (same Image for every userspace version)"
ui_print " "
ANDROID_VER="android17"

# --- Select the kernel Image ----------------------------------------------
# Recovery device detection is unreliable on these tablets: an OrangeFox
# recovery built for dizi reports "dizi" even on ruan hardware. So the zip
# contents are authoritative: prefer the kernel for the detected device,
# otherwise use the single device kernel the zip contains (with a warning).
KERNEL_IMG=""
if [ -f "Image.${DEVICE}.${ANDROID_VER}" ]; then
  KERNEL_IMG="Image.${DEVICE}.${ANDROID_VER}"
else
  for cand in Image.*.${ANDROID_VER}; do
    [ -f "$cand" ] || continue
    if [ -z "$KERNEL_IMG" ]; then
      KERNEL_IMG="$cand"
    else
      KERNEL_IMG="MULTIPLE"
      break
    fi
  done
  case "$KERNEL_IMG" in
    MULTIPLE)
      ui_print " "
      ui_print "ERROR: multiple device kernels in zip but none for '$DEVICE'."
      ui_print "Available: $(ls Image.* 2>/dev/null | tr '\n' ' ')"
      abort "Aborting installation..."
      ;;
    "")
      if [ -f "Image" ]; then
        KERNEL_IMG="Image"
      fi
      ;;
    *)
      ui_print " "
      ui_print "WARNING: recovery reports '$DEVICE' but the zip contains $KERNEL_IMG"
      ui_print "         Using $KERNEL_IMG (recovery device detection is unreliable)."
      ;;
  esac
fi

if [ -z "$KERNEL_IMG" ] || [ ! -f "$KERNEL_IMG" ]; then
  available=$(ls Image.* 2>/dev/null | tr '\n' ' ')
  ui_print " "
  ui_print "--------------------------------------------------------"
  ui_print "ERROR: Kernel image for '$DEVICE' ($ANDROID_VER) not found!"
  [ -n "$available" ] && ui_print "Images available in this zip: $available"
  ui_print "Please flash the Clyra-Flip zip matching your Android release."
  ui_print "--------------------------------------------------------"
  abort "Aborting installation..."
fi

# Verify this is a Clyra-Flip 6.6.192 kernel, not caramel 5.10
KERNEL_CHECK=$(strings "$KERNEL_IMG" 2>/dev/null | grep -m1 "Clyra-Flip" || true)
if [ -z "$KERNEL_CHECK" ]; then
  ui_print " "
  ui_print "--------------------------------------------------------"
  ui_print "WARNING: $KERNEL_IMG does not appear to be a Clyra-Flip kernel!"
  ui_print "Expected: Clyra-Flip Kernel 6.6.192-Clyra-Flip"
  ui_print "This zip may contain a caramel 5.10 kernel instead."
  ui_print "Aborting to prevent booting the wrong kernel."
  ui_print "--------------------------------------------------------"
  abort "Aborting installation..."
fi
cp "$KERNEL_IMG" "Image"
ui_print "Using kernel: $KERNEL_IMG (Clyra-Flip 6.6.192 verified)"
ui_print " "


# --- Determine active boot slot ------------------------------------------
# ruan/dizi boot with header v4: the bootloader passes androidboot.slot_suffix
# in /proc/bootconfig. getprop in recovery only reads build.prop files.
slot=$(getprop ro.boot.slot_suffix 2>/dev/null);
[ "$slot" ] || slot=$(sed -n 's/^androidboot\.slot_suffix = "\(.*\)"$/\1/p' /proc/bootconfig 2>/dev/null);
[ "$slot" ] || slot=$(grep -o 'androidboot.slot_suffix=[^ ]*' /proc/cmdline | cut -d= -f2);
[ "$slot" ] || case $(bootctl get-current-slot 2>/dev/null) in
  0) slot=_a;;
  1) slot=_b;;
esac;
case $slot in
  _a|_b) ;;\
  a|b)   slot="_$slot" ;;\
  *)     abort "Unable to determine the active slot. Aborting...";;\
esac;
for byname in /dev/block/bootdevice/by-name /dev/block/by-name; do
  [ -e $byname/boot$slot ] && break;
done;
[ -e $byname/boot$slot ] || abort "boot$slot not found. Aborting...";
ui_print "Installing to boot$slot"

# boot shell variables
BLOCK=$byname/boot$slot;
IS_SLOT_DEVICE=0;
RAMDISK_COMPRESSION=auto;
PATCH_VBMETA_FLAG=auto;

# import functions/variables and setup patching - see for reference (DO NOT REMOVE)
. tools/ak3-core.sh;

# Directory for fastboot-flashable copies of the patched images
SAVE_DIR="/sdcard/Download/Clyra-Flip"
mkdir -p "$SAVE_DIR" 2>/dev/null || {
  SAVE_DIR="/data/media/0/Download/Clyra-Flip"
  mkdir -p "$SAVE_DIR" 2>/dev/null || SAVE_DIR=""
}
[ -n "$SAVE_DIR" ] && ui_print "Fastboot images will be saved to: $SAVE_DIR"

save_image() {
  # save_image <source> <name>
  [ -n "$SAVE_DIR" ] && [ -f "$1" ] || return 0
  cp -f "$1" "$SAVE_DIR/$2" 2>/dev/null && ui_print "Saved $2 to $SAVE_DIR"
}

# GKI: only the kernel in boot is replaced. The vendor modules, dtb and
# ramdisks of the ROM stay as they are.
split_boot;
flash_boot;

# Keep a fastboot-flashable copy of the patched boot image
save_image "$AKHOME/boot-new.img" "boot.img"


# --- Post-install verification: confirm Clyra-Flip 6.6.192, not caramel ---
ui_print " "
ui_print "Verifying installed kernel is Clyra-Flip 6.6.192 (not caramel 5.10)..."
INSTALLED_CHECK=""
if command -v strings >/dev/null 2>&1; then
  INSTALLED_CHECK=$(strings "$BLOCK" 2>/dev/null | grep -m1 "Clyra-Flip" || true)
else
  INSTALLED_CHECK=$(grep -ao "Clyra-Flip" "$BLOCK" 2>/dev/null | head -n1 || true)
fi
if [ -n "$INSTALLED_CHECK" ]; then
  ui_print "OK: Clyra-Flip 6.6.192 kernel confirmed installed on boot$slot"
else
  ui_print " "
  ui_print "--------------------------------------------------------"
  ui_print "WARNING: Installed kernel does not contain Clyra-Flip string!"
  ui_print "The device may boot with caramel 5.10 instead of Clyra-Flip 6.6.192."
  ui_print "Please ensure you are flashing the correct Clyra-Flip zip."
  ui_print "--------------------------------------------------------"
fi
## end boot install


## vendor_boot files attributes
vendor_boot_attributes() {
set_perm_recursive 0 0 755 644 $RAMDISK/*;
set_perm_recursive 0 0 750 750 $RAMDISK/init* $RAMDISK/sbin;
} # end attributes

# vendor_boot install: patch vendor_cmdline with module.ignore_loads=1 so
# older 5.10 / Android 12.1 vendor_dlkm module loading does not block init,
# and apply custom DTB if provided in zip.
if [ -e "$byname/vendor_boot$slot" ]; then
  rm -rf "$AKHOME/Image" "$AKHOME/Image."* "$AKHOME/dtb"
  if [ -f "$AKHOME/dtbs/${DEVICE}.${ANDROID_VER}.dtb" ]; then
    cp "$AKHOME/dtbs/${DEVICE}.${ANDROID_VER}.dtb" "$AKHOME/dtb"
    ui_print "Staging DTB for vendor_boot: dtbs/${DEVICE}.${ANDROID_VER}.dtb"
  elif [ -f "$AKHOME/dtbs/${DEVICE}.dtb" ]; then
    cp "$AKHOME/dtbs/${DEVICE}.dtb" "$AKHOME/dtb"
    ui_print "Staging DTB for vendor_boot: dtbs/${DEVICE}.dtb"
  else
    ui_print "Keeping stock ROM DTB in vendor_boot"
  fi
  BLOCK=$byname/vendor_boot$slot;
  IS_SLOT_DEVICE=0;
  RAMDISK_COMPRESSION=auto;
  PATCH_VBMETA_FLAG=auto;

  reset_ak;
  split_boot;
  ui_print "Patching vendor_boot cmdline for Android 12.1 / 5.10 vendor compatibility..."
  patch_cmdline "module.ignore_loads" "module.ignore_loads=1"
  # Add early framebuffer bootlogo fix parameters to vendor_boot cmdline
  patch_cmdline "drm.debug" "drm.debug=0x1f"
  patch_cmdline "msm_drm.fbdev_con" "msm_drm.fbdev_con=1"
  patch_cmdline "drm_kms_helper.fbdev_emulation" "drm_kms_helper.fbdev_emulation=1"
  patch_cmdline "video" "video=msm_drm:fbcon"
  patch_cmdline "earlycon" "earlycon"
  flash_boot;

  # Keep fastboot-flashable copies of the patched vendor_boot and dtbo
  save_image "$AKHOME/boot-new.img" "vendor_boot.img"
  if [ -n "$SAVE_DIR" ] && [ -e "$byname/dtbo$slot" ]; then
    dd if="$byname/dtbo$slot" of="$SAVE_DIR/dtbo.img" 2>/dev/null && \
      ui_print "Saved dtbo.img to $SAVE_DIR"
  fi
fi
## end vendor_boot install

ui_print " "
ui_print "========================================================"
ui_print "  Clyra-Flip Kernel successfully installed for $DEVICE!"
ui_print "  Target Android Release: $ANDROID_VER"
ui_print "--------------------------------------------------------"
ui_print "  Boot logo fix: Early framebuffer init enabled"
ui_print "    (drm.debug, msm_drm.fbdev_con, drm_kms_helper.fbdev_emulation,"
ui_print "     video=msm_drm:fbcon, earlycon)"
ui_print "  SELinux: Strict Enforcing"
ui_print "========================================================"

# --- Post-install: Speed-Up cleanup and reboot to system -------------------
# Applies the Speed-Up module (cache/dalvik cleanup) and reboots to system.
# Set CLYRA_NO_AUTO_REBOOT=1 to skip the automatic reboot.
if [ "${CLYRA_NO_AUTO_REBOOT:-0}" != "1" ]; then
  ui_print " "
  ui_print "Clearing cache and dalvik cache..."

  # Run the integrated Speed-Up cleanup (based on Speed-Up-Module by
  # Siddharth_Sarkar): clears dalvik/code/package/resource caches, Xiaomi
  # debug dirs, empty media dirs and trims old backups (keeps 3 newest,
  # disable with CLYRA_TRIM_BACKUPS=0).
  if [ -f "$AKHOME/cleanup.sh" ]; then
    chmod 0755 "$AKHOME/cleanup.sh" 2>/dev/null || true
    sh "$AKHOME/cleanup.sh" || ui_print "WARNING: cleanup.sh reported an issue - continuing."
    ui_print "Cache/dalvik cleanup complete."
  else
    # Fallback: minimal cache clear
    if [ -d /cache ]; then
      mount /cache 2>/dev/null || true
      rm -rf /cache/* 2>/dev/null || true
      ui_print "Cache cleared."
    else
      ui_print "No /cache partition (A/B device) - skipping."
    fi
    if [ -d /data/dalvik-cache ]; then
      rm -rf /data/dalvik-cache/* 2>/dev/null || true
      ui_print "Dalvik cache cleared."
    else
      ui_print "WARNING: /data not mounted (encrypted?) - dalvik cache not cleared."
      ui_print "         Wipe manually: Wipe -> Advanced -> Dalvik/ART Cache."
    fi
  fi
  sync


  ui_print " "
  ui_print "Rebooting to system..."
  ui_print " "
  sync
  # 5 second countdown before the reboot
  for i in 5 4 3 2 1; do
    ui_print "  Rebooting to system in $i..."
    sleep 1
  done
  sync
  reboot
else
  ui_print "Reboot to system."
fi
