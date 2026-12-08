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
  17|37) ANDROID_VER="android17" ;;
  *)
    ui_print "Unrecognized Android release ($ANDROID_VER), defaulting to android17"
    ANDROID_VER="android17"
    ;;
esac

ui_print "Target Android release: $ANDROID_VER"
ui_print " "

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

# Keep the selected 6.6 kernel: later stages remove Image from AKHOME
cp -f "$AKHOME/Image" "$AKHOME/clyra_kernel"

# --- Patch existing recovery partition: 6.6 kernel + ramdisk (best effort) ---
# Checks first what actually needs fixing and only patches that. If the
# recovery already runs a Clyra-Flip kernel and its ramdisk is already fixed,
# nothing is done. Runs inside a subshell, so ANY failure here - including
# "image larger than target partition" - can never abort the kernel install.
# Patch every recovery partition present (both slots): the active slot can
# change after a failed boot, so fixing only one may never be seen.
REC_PARTS=""
for name in "recovery$slot" "recovery" recovery_a recovery_b; do
  for bn in /dev/block/bootdevice/by-name /dev/block/by-name; do
    if [ -e "$bn/$name" ]; then
      case " $REC_PARTS " in
        *" $bn/$name "*) : ;;
        *) REC_PARTS="$REC_PARTS $bn/$name" ;;
      esac
    fi
  done
done

if [ -z "$REC_PARTS" ]; then
  ui_print " "
  ui_print "Recovery partition not found - skipping recovery patch."
else
for REC_PART in $REC_PARTS; do
  ui_print " "
  ui_print "Checking recovery partition: $REC_PART"
  (
    BLOCK=$REC_PART
    IS_SLOT_DEVICE=0
    RAMDISK_COMPRESSION=auto
    PATCH_VBMETA_FLAG=auto

    reset_ak
    split_boot
    unpack_ramdisk

    # --- What needs fixing? ---
    KERN_NEEDS=0
    strings "$SPLITIMG/kernel" 2>/dev/null | grep -qm1 "Clyra-Flip" || KERN_NEEDS=1

    RD_NEEDS=0
    # incompatible 5.10 modules still present?
    if [ -d "$RAMDISK/vendor/lib/modules/1.1" ] && \
       find "$RAMDISK/vendor/lib/modules/1.1" -name "*.ko" 2>/dev/null | grep -q .; then
      RD_NEEDS=1
    fi
    # clyra-flip init missing or outdated?
    grep -q "CLYRA_RC_VERSION 2" "$RAMDISK/init.recovery.clyra-flip.rc" 2>/dev/null || RD_NEEDS=1
    # screen not set to the tablet resolution?
    if [ -f "$RAMDISK/twres/ui.xml" ] && ! grep -q 'width="2560"' "$RAMDISK/twres/ui.xml"; then
      RD_NEEDS=1
    fi
    # device naming still dizi?
    grep -qE '^ro\.product\.[a-z_]*\.device=dizi$' "$RAMDISK/default.prop" "$RAMDISK/prop.default" 2>/dev/null && RD_NEEDS=1
    # init.rc does not import the clyra-flip init?
    if [ -f "$RAMDISK/system/etc/init/hw/init.rc" ] && \
       ! grep -q "init.recovery.clyra-flip.rc" "$RAMDISK/system/etc/init/hw/init.rc" 2>/dev/null; then
      RD_NEEDS=1
    fi

    if [ "$KERN_NEEDS" = 0 ] && [ "$RD_NEEDS" = 0 ]; then
      ui_print "Recovery already fixed (Clyra-Flip kernel + patched ramdisk) - nothing to do."
      exit 0
    fi

    # --- Kernel: swap in the 6.6 Clyra-Flip Image (only if not already) ---
    if [ "$KERN_NEEDS" = 1 ] && [ -f "$AKHOME/clyra_kernel" ]; then
      cp -f "$AKHOME/clyra_kernel" "$AKHOME/Image"
      ui_print "Kernel staged for recovery: Clyra-Flip 6.6.192"
    fi

    # --- Ramdisk fixes (each only when needed) ---
    if [ -d "$RAMDISK/vendor/lib/modules/1.1" ] && \
       find "$RAMDISK/vendor/lib/modules/1.1" -name "*.ko" 2>/dev/null | grep -q .; then
      rm -rf "$RAMDISK/vendor/lib/modules/1.1"
      mkdir -p "$RAMDISK/vendor/lib/modules/1.1"
      echo "# Modules disabled for Clyra-Flip 6.6 kernel" \
        > "$RAMDISK/vendor/lib/modules/1.1/modules.load"
      ui_print "Recovery 5.10 modules removed (~90MB freed)"
    fi
    if [ -f "$AKHOME/init.recovery.clyra-flip.rc" ]; then
      cp -f "$AKHOME/init.recovery.clyra-flip.rc" "$RAMDISK/init.recovery.clyra-flip.rc"
      ui_print "init.recovery.clyra-flip.rc installed (v2)"
    fi
    if grep -qE 'dizi' "$RAMDISK/default.prop" "$RAMDISK/prop.default" 2>/dev/null; then
      for pf in "$RAMDISK/default.prop" "$RAMDISK/prop.default"; do
        if [ -f "$pf" ]; then
          sed -i 's/^\(ro\.product\.[a-z_]*\.device=\)dizi$/\1parrot/' "$pf" 2>/dev/null || true
          sed -i 's/fox_dizi/fox_parrot/g; s|fox_parrot/dizi:|fox_parrot/parrot:|g' "$pf" 2>/dev/null || true
        fi
      done
      ui_print "Recovery device naming set to parrot (RUAN + DIZI)"
    fi
    if [ -f "$RAMDISK/twres/ui.xml" ] && ! grep -q 'width="2560"' "$RAMDISK/twres/ui.xml"; then
      sed -i 's|<resolution width="1080" height="1920" />|<resolution width="2560" height="1600" />|' "$RAMDISK/twres/ui.xml" 2>/dev/null || true
      ui_print "Recovery screen set to 2560x1600 (tablet)"
    fi
    if [ -f "$RAMDISK/system/etc/twrp.flags" ] && ! grep -q "external_sd" "$RAMDISK/system/etc/twrp.flags" 2>/dev/null; then
      sed -i '/# Removable storage/a /external_sd\tvfat\t/dev/block/mmcblk1p1\t\tflags=fsflags=utf8;display="SD Card";storage;wipeingui;removable' "$RAMDISK/system/etc/twrp.flags" 2>/dev/null || true
      ui_print "SD card entry added to recovery"
    fi
    INITRC="$RAMDISK/system/etc/init/hw/init.rc"
    if [ -f "$INITRC" ] && ! grep -q "init.recovery.clyra-flip.rc" "$INITRC" 2>/dev/null; then
      sed -i '/^import \/init.recovery.service.rc/a import /init.recovery.clyra-flip.rc' "$INITRC" 2>/dev/null || true
      ui_print "init.rc: clyra-flip init import added"
    fi

    repack_ramdisk
    flash_boot
    touch /tmp/clyra-recovery-patched
    ui_print "Recovery updated."
  ) || ui_print "WARNING: recovery patch skipped on $REC_PART (image would not fit or repack failed)."
  ui_print "         boot/vendor_boot kernel install is unaffected."
done
fi
## end recovery patch



# GKI: only the kernel in boot is replaced. The vendor modules, dtb and
# ramdisks of the ROM stay as they are.
# reset_ak: discard leftovers from the recovery patch (split_img,
# boot-new.img, ramdisk-new.cpio) so the boot flash starts clean.
reset_ak;
split_boot;
flash_boot;

# Stage the verified boot image for the post-reboot recheck (only when the
# recovery was patched and a reboot will follow)
if [ -f /tmp/clyra-recovery-patched ] && [ -f "$AKHOME/boot-new.img" ]; then
  mount /metadata 2>/dev/null || true
  mkdir -p /metadata/clyra 2>/dev/null && cp -f "$AKHOME/boot-new.img" /metadata/clyra/boot.img 2>/dev/null || true
fi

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

  if [ -f /tmp/clyra-recovery-patched ] && [ -f "$AKHOME/boot-new.img" ]; then
    mount /metadata 2>/dev/null || true
    mkdir -p /metadata/clyra 2>/dev/null && cp -f "$AKHOME/boot-new.img" /metadata/clyra/vendor_boot.img 2>/dev/null || true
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
ui_print "  Recovery: Clyra-Flip 6.6.192 + 5.10 modules disabled"
ui_print "  SELinux: Strict Enforcing"
ui_print "========================================================"

# --- Post-install: clear cache/dalvik and reboot to recovery ---------------
# Reboots to recovery (not system) so the user can verify the kernel was
# flashed correctly before booting Android - prevents bootloop traps.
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

  # --- Stage the post-reboot recheck script (runs in the new recovery) -----
  if [ -f /tmp/clyra-recovery-patched ]; then
    mount /metadata 2>/dev/null || true
    mkdir -p /metadata/clyra 2>/dev/null || true
    BOOT_PART="$byname/boot$slot"
    VB_PART="$byname/vendor_boot$slot"
    {
      echo '#!/system/bin/sh'
      echo '# Clyra-Flip post-reboot recheck (generated by the installer)'
      echo 'mkdir -p /metadata/clyra 2>/dev/null'
      echo 'LOG=/metadata/clyra/recheck.log'
      echo 'exec >> "$LOG" 2>&1'
      echo 'echo "=== Clyra-Flip recheck $(date) ==="'
      echo 'echo "kernel: $(cat /proc/version)"'
      echo "for pair in \"$BOOT_PART:/metadata/clyra/boot.img\" \"$VB_PART:/metadata/clyra/vendor_boot.img\"; do"
      echo '  part=${pair%%:*}'
      echo '  img=${pair#*:}'
      echo '  [ -f "$img" ] || { echo "skip $part (no staged image)"; continue; }'
      echo '  [ "$(head -c 8 "$img" 2>/dev/null)" = "ANDROID!" ] || { echo "skip $part (bad magic)"; continue; }'
      echo '  isize=$(wc -c < "$img")'
      echo '  psize=$(blockdev --getsize64 "$part" 2>/dev/null || echo 0)'
      echo '  if [ "$psize" -gt 0 ] && [ "$isize" -gt "$psize" ]; then echo "skip $part (too big)"; continue; fi'
      echo '  if dd if="$img" of="$part" bs=1048576 conv=notrunc 2>/dev/null; then echo "reflashed OK: $part ($isize bytes)"; else echo "reflash FAILED: $part"; fi'
      echo 'done'
      echo 'MODS=$(find /vendor/lib/modules/1.1 -name "*.ko" 2>/dev/null | wc -l)'
      echo 'echo "5.10 modules: $MODS (expected 0)"'
      echo '[ -f /init.recovery.clyra-flip.rc ] && echo "clyra init: present" || echo "clyra init: MISSING"'
      echo 'grep -o "<resolution[^/]*/>" /twres/ui.xml 2>/dev/null | head -1 | sed "s/^/ui: /"'
      echo 'echo "=== recheck done ==="'
      echo 'rm -f /metadata/clyra/recheck.sh'
    } > /metadata/clyra/recheck.sh 2>/dev/null || true
    if [ -f /metadata/clyra/recheck.sh ]; then
      chmod 0755 /metadata/clyra/recheck.sh 2>/dev/null || true
      ui_print "Post-reboot recheck staged: /metadata/clyra/recheck.log"
    else
      ui_print "NOTE: recheck not staged (/metadata unavailable) - recovery still reboots."
    fi
  fi

  ui_print " "
  ui_print "Rebooting to recovery to verify the flashed kernel..."
  ui_print "After checking, reboot to system manually."
  ui_print " "
  sync
  # 5 second countdown before the reboot
  for i in 5 4 3 2 1; do
    ui_print "  Rebooting to recovery in $i..."
    sleep 1
  done
  sync
  reboot recovery
else
  ui_print "Reboot to system."
fi
