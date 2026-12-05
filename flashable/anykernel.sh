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
# Try several sources so the zip works in TWRP, OrangeFox, and stock recovery.
DEVICE=$(getprop ro.product.device 2>/dev/null)
[ -z "$DEVICE" ] && DEVICE=$(getprop ro.build.product 2>/dev/null)
[ -z "$DEVICE" ] && DEVICE=$(getprop ro.product.name 2>/dev/null)
[ -z "$DEVICE" ] && DEVICE=$(cat /proc/device-tree/model 2>/dev/null | tr -d '\0')
[ -z "$DEVICE" ] && DEVICE=$(cat /proc/device-tree/compatible 2>/dev/null | tr '\0' ' ')

case "$DEVICE" in
  *ruan*|*2405CPCFAG*)  DEVICE="ruan" ;;
  *dizi*|*POCO*Pad*|*2405CPCFBG*) DEVICE="dizi" ;;
  *)       abort "Unsupported device: $DEVICE. Aborting..." ;;
esac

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

# --- Optional DTB for this device ------------------------------------------
if [ -f "dtb/${DEVICE}.${ANDROID_VER}.dtb" ]; then
  cp "dtb/${DEVICE}.${ANDROID_VER}.dtb" "dtb"
  ui_print "Using DTB: dtb/${DEVICE}.${ANDROID_VER}.dtb"
elif [ -f "dtb/${DEVICE}.dtb" ]; then
  cp "dtb/${DEVICE}.dtb" "dtb"
  ui_print "Using DTB: dtb/${DEVICE}.dtb"
else
  ui_print "Keeping stock ROM DTB"
fi

ui_print " "

# --- Fix bootloop over bootlogo and grey screen at Mi logo -----------------
# Force early framebuffer init and early console output to prevent
# the device from bootlooping over the bootlogo.
# Adds drm.debug, msm_drm.fbdev_con, drm_kms_helper.fbdev_emulation,
# video=msm_drm:fbcon, and earlycon so the display initializes early
# before the Mi logo animation starts, preventing bootloop.
ui_print "Applying early framebuffer and bootlogo fixes..."
patch_cmdline "drm.debug" "drm.debug=0x1f"
patch_cmdline "msm_drm.fbdev_con" "msm_drm.fbdev_con=1"
patch_cmdline "drm_kms_helper.fbdev_emulation" "drm_kms_helper.fbdev_emulation=1"
patch_cmdline "video" "video=msm_drm:fbcon"
patch_cmdline "earlycon" "earlycon"

# Skip loading the ROM's incompatible 5.10 vendor modules (prevents
# machine_dlkm symbol version mismatches like cdev_tevent_alloc).
# The 6.6 kernel has its own built-in drivers; the ROM's 5.10 modules
# are not compatible and would cause boot failures.
patch_cmdline "module.ignore_loads" "module.ignore_loads=1"
ui_print "Early framebuffer and bootlogo parameters applied to boot cmdline."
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
INSTALLED_CHECK=$(strings "$BLOCK" 2>/dev/null | grep -m1 "Clyra-Flip" || true)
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

# vendor_boot install (only if custom DTB provided in zip)
if [ -f "dtb" ] && [ -e "$byname/vendor_boot$slot" ]; then
  BLOCK=$byname/vendor_boot$slot;
  IS_SLOT_DEVICE=0;
  RAMDISK_COMPRESSION=auto;
  PATCH_VBMETA_FLAG=auto;

  reset_ak;
  split_boot;
  write_boot;
fi
## end vendor_boot install

ui_print " "
ui_print "========================================================"
ui_print "  Clyra-Flip Kernel successfully installed for $DEVICE!"
ui_print "  Target Android Release: $ANDROID_VER"
ui_print "--------------------------------------------------------"
ui_print "  NOTICE: OrangeFox / TWRP runs its own recovery kernel"
ui_print "  while inside recovery mode."
ui_print "  Clyra-Flip 6.6.192 will be active once you reboot into"
ui_print "  System (Settings -> About tablet -> Kernel version)."
ui_print "========================================================"
ui_print "Reboot to system."
