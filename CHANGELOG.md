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

### 2026-12-07 Build Update

#### Build fixes
- Fixed KSU/susfs Makefile target (`susfs-y := susfs.o` made kbuild look for `susfs/susfs.o` in a subdirectory) and added the missing `ksu_susfs_register()` call in `ksu_init()`; fixed the `destroy_class` error path (`device_destroy` before `class_destroy`)
- vmlinux link fixes (undefined symbols): Gunyah proxy-sched/panic-notifier, coresight, hwid, xhci-sideband, icc-debug, pmu-lib; waipio machine driver built as module; IPA debugfs call guarded by `CONFIG_DEBUG_FS`
- Removed the `mi_display_pwrkey_callback_set()` call (function not present in this tree)
- Duplicate `msm_*` symbols resolved by keeping upstream `CONFIG_DRM_MSM` off (techpack/display provides the msm DRM implementation)

#### Config sync (noble6/toffee reference)
- `CONFIG_MODULE_SIG_ALL` not set — stock vendor modules stay compatible via `module.ignore_loads=1`
- Added `CONFIG_PANIC_ON_OOPS=y`, `CONFIG_PANIC_TIMEOUT=-1`
- Added recovery crypto/display: `DM_CRYPT`, `FS_ENCRYPTION`, `CRYPTO_AES/SHA256/HMAC`, `DRM_PANEL`, `DRM_MIPI_DSI`
- Added `USB-OTG`/SD/vibration support: `EXTCON`, `USB_ROLE_SWITCH`, `MMC_BLOCK`
- Enabled Redmi/POCO pen: `CONFIG_INPUT_XIAOMI_PEN=y`

#### Workflow
- Consolidated to one compile per device (7 jobs): `setup → ruan-build/dizi-build → package → release`
- Toolchain: AOSP Clang **r614150** (Android 17) with r563880 / r416183b fallbacks; Proton Clang has no prebuilt assets; Ubuntu clang removed entirely
- `KBUILD_LDFLAGS="--error-limit=0"` so one run lists every link error
- Independent per-device releases with auto-incrementing tags (`v1.0.1 → v1.0.2 → …`) and previous-build changelogs appended
- Automatic run logging into `logs/build-failed.md` / `logs/build-success.md`

#### Recovery (OrangeFox R11.3)
- Recovery is patched in place at flash time: 6.6 Clyra-Flip kernel replaces the 5.10 one, 5.10 modules disabled, `init.recovery.clyra-flip.rc` added
- Dual-device support (RUAN + DIZI) via the shared `parrot` platform with runtime detection
- Screen set to 2560x1600 (tablet), SD card entry added
- Boot logo fix: early framebuffer cmdline parameters (`drm.debug`, `msm_drm.fbdev_con`, `drm_kms_helper.fbdev_emulation`, `video=msm_drm:fbcon`, `earlycon`)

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
