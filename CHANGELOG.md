# Clyra-Flip Changelog

## [v1.0.1] - 2026-11-22

### Kernel Config (from noble6 toffee_kernel comparison)
- Added `CONFIG_MODVERSIONS=y` — fixes `machine_dlkm` symbol version mismatches (`cdev_tevent_alloc`)
- Added `CONFIG_REMOTEPROC_CDEV=y`, `CONFIG_MSM_CDSP_LOADER=y`, `CONFIG_QCOM_CDSP_RM=y`, `CONFIG_QCOM_RPROC_COMMON=y` — fixes `cdsp-loader: rproc not found`
- Added `CONFIG_BOOT_CONFIG=y` — needed for `androidboot.slot_suffix` detection on ruan/dizi
- Added `CONFIG_MODULE_SIG_PROTECT=y` + `CONFIG_MODULE_SIG=y` — module signature protection
- Added framebuffer/console configs: `CONFIG_FB=y`, `CONFIG_VT=y`, `CONFIG_VT_CONSOLE=y`, `CONFIG_FRAMEBUFFER_CONSOLE=y`, `CONFIG_DRM_FBDEV_EMULATION=y`, `CONFIG_DUMMY_CONSOLE=y` — prevents bootloop over Mi logo boot screen

### Boot Fixes (`anykernel.sh`)
- Added `drm.debug=0x1f`, `msm_drm.fbdev_con=1`, `drm_kms_helper.fbdev_emulation=1`, `video=msm_drm:fbcon`, `earlycon` cmdline parameters — early framebuffer init before bootlogo
- Added `module.ignore_loads=1` — skips loading incompatible ROM 5.10 vendor modules on 6.6 kernel
- Added `bootctl get-current-slot` fallback — fixes "Unable to determine active slot" when getprop and bootconfig fail
- Added kernel version verification — blocks flashing if Image doesn't contain "Clyra-Flip" string (prevents caramel 5.10 being flashed instead of Clyra-Flip 6.6.192)
- Added post-install verification confirming Clyra-Flip 6.6.192 on boot partition
- Added early-init ramdisk service (`clyra-flip-display.rc` + init script) forcing display initialization before bootlogo animation

### Release
- Release v1.0.1 — Android 17 / 6.6.192 universal flashable zip for ruan & dizi

## [v1.0.0] - 2026-11-22

### Kernel
- Updated to Linux **6.6.192 LTS** (was 6.6.162)
- **This is a 6.6 kernel, not 5.10** — all 5.10 references removed
- Android 17 (GKI 4.0) target only
- Built exclusively for ruan (Redmi Pad Pro 5G / POCO Pad 5G) and dizi (Redmi Pad Pro WiFi / POCO Pad WiFi)

### Boot Fixes
- Resolved grey screen at Mi logo during boot (~10 second delay)
- Early framebuffer initialization added to AnyKernel3 installer

### Root Management
- KernelSU Next with `/dev/ksun` character device
- KowSU with `/dev/kowsu` character device
- susfs virtual filesystem for root concealment
- Fixed `ksu_proc_find()` TOCTOU race condition
- Implemented `ksu_revoke_root()` (was a no-op)
- Fixed susfs module init/exit lifecycle (missing `unregister_filesystem`)

### Kconfig
- Removed duplicate symbol definitions across `drivers/caf/Kconfig`, `drivers/caf/power/Kconfig`, and `drivers/soc/qcom/Kconfig`
- Canonical copies retained in `drivers/soc/qcom/Kconfig`

### Packaging (`package.sh`)
- Hard error on missing build directories (no silent incomplete zips)
- Android version-specific DTB filenames (prevents cross-version overwrites)
- UTC timestamp in zip filename (`YYYYMMDD-HHMM`)
- `.ko` module harvesting from build output

### Flashing (`anykernel.sh`)
- Em dash replaced with hyphen in `kernel.string` (OrangeFox compatibility)
- Removed "Caramel 5.10" references
- Android 17 target only

### CI / Workflows
- All GitHub Actions CI workflows disabled (no `push` trigger)
- Manual `workflow_dispatch` only, `upload_release` defaults to `false`
- All commits use `[skip ci]`
- Corporate division structure: RUAN Division, DIZI Division, Head Executive

### Documentation
- README updated with 6.6.192 specs, Android 17 target, corporate build structure
- Bug fix table added
- Clyra-Vendor relationship documented
