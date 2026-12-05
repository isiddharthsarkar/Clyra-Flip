# Clyra-Flip Changelog

## [v1.0.0] - 2026-11-22

### Kernel
- Updated to Linux **6.6.192 LTS** (was 6.6.162)
- **This is a 6.6 kernel, not 5.10** — all 5.10 references removed
- Android 17 (GKI 4.0) target only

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
- noble6 reference repositories documented
- Clyra-Vendor relationship documented

### Reference Repositories (noble6)
- Kernel: https://github.com/noble6/kernel_xiaomi_ruan-6.6
- Device Tree: https://github.com/noble6/device_xiaomi_ruan-6.6
- Kernel Device Tree: https://github.com/noble6/device_xiaomi_ruan-kernel-6.6
- Vendor: https://github.com/noble6/vendor_xiaomi_ruan-6.6
- Toffee Kernel: https://github.com/noble6/toffee_kernel_xiaomi_ruan
