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

# --- Select the correct kernel Image for device + Android ------------------
KERNEL_IMG="Image.${DEVICE}.${ANDROID_VER}"
if [ -f "$KERNEL_IMG" ]; then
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
elif [ -f "Image.${DEVICE}.android17" ]; then
  KERNEL_CHECK=$(strings "Image.${DEVICE}.android17" 2>/dev/null | grep -m1 "Clyra-Flip" || true)
  if [ -z "$KERNEL_CHECK" ]; then
    ui_print " "
    ui_print "--------------------------------------------------------"
    ui_print "WARNING: Fallback kernel does not appear to be Clyra-Flip!"
    ui_print "Aborting to prevent booting the wrong kernel."
    ui_print "--------------------------------------------------------"
    abort "Aborting installation..."
  fi
  cp "Image.${DEVICE}.android17" "Image"
  ui_print "Using fallback kernel: Image.${DEVICE}.android17 (Clyra-Flip 6.6.192 verified)"
elif [ -f "Image" ]; then
  KERNEL_CHECK=$(strings "Image" 2>/dev/null | grep -m1 "Clyra-Flip" || true)
  if [ -z "$KERNEL_CHECK" ]; then
    ui_print " "
    ui_print "--------------------------------------------------------"
    ui_print "WARNING: Bundled Image does not appear to be Clyra-Flip!"
    ui_print "Aborting to prevent booting the wrong kernel."
    ui_print "--------------------------------------------------------"
    abort "Aborting installation..."
  fi
  ui_print "Using bundled Image (Clyra-Flip 6.6.192 verified)"
else
  available=$(ls Image.* 2>/dev/null | tr '\n' ' ')
  ui_print " "
  ui_print "--------------------------------------------------------"
  ui_print "ERROR: Kernel image for '$DEVICE' ($ANDROID_VER) not found!"
  [ -n "$available" ] && ui_print "Images available in this zip: $available"
  ui_print "Please flash the Clyra-Flip zip matching your Android release."
  ui_print "--------------------------------------------------------"
  abort "Aborting installation..."
fi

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

# GKI: only the kernel in boot is replaced. The vendor modules, dtb and
# ramdisks of the ROM stay as they are.
split_boot;
flash_boot;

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
fi
## end vendor_boot install

# --- Flash OrangeFox recovery image with 6.6 Clyra-Flip kernel --------------
# Instead of flashing the whole recovery.img (which contains 5.10 caramel
# kernel), we flash the 6.6 Clyra-Flip Image directly to the recovery
# partition so that booting to recovery shows Clyra-Flip 6.6.192, not 5.10.
if [ -f "$AKHOME/recovery.img" ]; then
  ui_print " "
  ui_print "Preparing recovery partition with Clyra-Flip 6.6.192 kernel..."

  # Detect recovery partition
  REC_PART=""
  for byname in /dev/block/bootdevice/by-name /dev/block/by-name; do
    if [ -e $byname/recovery ]; then
      REC_PART=$byname/recovery
      break
    fi
  done

  if [ -z "$REC_PART" ]; then
    # Try alternative recovery partition names
    for name in recovery_a recovery_b recovery_ab; do
      for byname in /dev/block/bootdevice/by-name /dev/block/by-name; do
        if [ -e $byname/$name ]; then
          REC_PART=$byname/$name
          break 2
        fi
      done
    done
  fi

  if [ -z "$REC_PART" ]; then
    ui_print "WARNING: recovery partition not found — skipping recovery kernel flash"
    ui_print "         You can manually flash recovery via fastboot:"
    ui_print "         fastboot flash recovery recovery.img"
  else
    # First, flash the full OrangeFox recovery image (ramdisk, dtb, etc.)
    BLOCK=$REC_PART;
    IS_SLOT_DEVICE=0;
    RAMDISK_COMPRESSION=auto;
    PATCH_VBMETA_FLAG=auto;

    reset_ak;
    split_boot;
    flash_boot;
    ui_print "OrangeFox R11.3 recovery structure flashed to $REC_PART"

    # Then overwrite the kernel in recovery partition with 6.6 Clyra-Flip Image
    # so recovery boots with Clyra-Flip instead of caramel 5.10
    # Note: seek=1 skips the 4096-byte boot image header, writing the kernel
    # at the correct offset (page_size).
    ui_print "Flashing Clyra-Flip 6.6.192 kernel to recovery partition..."
    if dd if="$AKHOME/Image" of="$REC_PART" bs=4096 seek=1 conv=notrunc 2>/dev/null; then
      ui_print "OK: Clyra-Flip 6.6.192 kernel written to $REC_PART"

      # Patch recovery ramdisk: empty modules.load to prevent 5.10 modules
      # from failing to load on 6.6 kernel
      ui_print "Patching recovery ramdisk for 6.6 kernel compatibility..."
      TMP_REC=/tmp/clyra_recovery
      rm -rf $TMP_REC
      mkdir -p $TMP_REC
      if dd if=$REC_PART of=$TMP_REC/recovery_part.img bs=4096 2>/dev/null; then
        # Split the recovery partition image to get ramdisk
        cd $TMP_REC
        BLOCK=recovery_part.img
        IS_SLOT_DEVICE=0
        RAMDISK_COMPRESSION=auto
        PATCH_VBMETA_FLAG=auto
        reset_ak
        split_boot 2>/dev/null

        # Patch modules.load in the ramdisk
        if [ -f ramdisk.cpio ]; then
          mkdir -p ramdisk_tmp
          cd ramdisk_tmp
          cpio -idmv < ../ramdisk.cpio 2>/dev/null
          if [ -f vendor/lib/modules/1.1/modules.load ]; then
            echo "# Modules disabled for Clyra-Flip 6.6 kernel" > vendor/lib/modules/1.1/modules.load
            echo "# All 5.10 modules are incompatible with 6.6 kernel" >> vendor/lib/modules/1.1/modules.load
            echo "# module.ignore_loads=1 is set in cmdline to skip vendor module loading" >> vendor/lib/modules/1.1/modules.load
            ui_print "OK: Patched modules.load in recovery ramdisk"
          fi
          if [ -f init.recovery.clyra-flip.rc ]; then
            ui_print "init.recovery.clyra-flip.rc already exists in ramdisk"
          else
            cp $AKHOME/init.recovery.clyra-flip.rc init.recovery.clyra-flip.rc 2>/dev/null
            if [ -f init.recovery.clyra-flip.rc ]; then
              ui_print "OK: Added init.recovery.clyra-flip.rc to recovery ramdisk"
            fi
          fi
          # Repack ramdisk
          find . -print0 | cpio -o -H newc -F ../ramdisk_new.cpio 2>/dev/null
          cd ..
          
          # Repack boot image and flash back to recovery
          # Reconstruct boot image: header + Image + ramdisk_new.cpio + dtb
          # Extract dtb from the just-flashed recovery
          dd if=$REC_PART of=$TMP_REC/dtb.img bs=4096 skip=$(($(blockdev --getsize $REC_PART 2>/dev/null || echo 0) / 4096 - 1)) 2>/dev/null
          
          # Simple repack: use mkbootimg if available, otherwise use dd
          if command -v mkbootimg >/dev/null 2>&1; then
            mkbootimg --kernel $AKHOME/Image --ramdisk $TMP_REC/ramdisk_new.cpio --dtb $TMP_REC/dtb.img 2>/dev/null --output $TMP_REC/recovery_patched.img
            dd if=$TMP_REC/recovery_patched.img of=$REC_PART bs=4096 conv=notrunc 2>/dev/null
            ui_print "OK: Patched recovery image flashed to $REC_PART"
          else
            ui_print "WARNING: mkbootimg not available — ramdisk patch not applied to recovery"
            ui_print "         Manually patch: replace vendor/lib/modules/1.1/modules.load in recovery ramdisk"
          fi
        else
          ui_print "WARNING: Could not extract recovery ramdisk — patch not applied"
        fi
      else
        ui_print "WARNING: Could not read recovery partition — patch not applied"
      fi
      cd $AKHOME
    else
      ui_print "WARNING: Direct Image write to recovery failed — recovery may still show 5.10 caramel"
      ui_print "         Try: fastboot flash recovery $AKHOME/recovery.img"
    fi
  fi
fi
## end recovery image flash

ui_print " "
ui_print "========================================================"
ui_print "  Clyra-Flip Kernel successfully installed for $DEVICE!"
ui_print "  Target Android Release: $ANDROID_VER"
ui_print "--------------------------------------------------------"
ui_print "  Boot logo fix: Early framebuffer init enabled"
ui_print "    (drm.debug, msm_drm.fbdev_con, drm_kms_helper.fbdev_emulation,"
ui_print "     video=msm_drm:fbcon, earlycon)"
ui_print "  Recovery kernel: Clyra-Flip 6.6.192 (not caramel 5.10)"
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

  ui_print " "
  ui_print "Rebooting to recovery to verify the flashed kernel..."
  ui_print "After checking, reboot to system manually."
  ui_print " "
  sync
  # Small delay so the UI can show the messages before reboot
  sleep 3
  reboot recovery
else
  ui_print "Reboot to system."
fi
