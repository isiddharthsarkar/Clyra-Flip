# Clyra-Flip Kernel

**Clyra-Flip** is a Linux kernel for the Xiaomi Redmi Pad Pro and POCO Pad tablet family. Based on Linux stable **6.6.192 LTS**, it targets the Qualcomm Snapdragon 7s Gen 2 (SM7435) platform powering the **Redmi Pad Pro 5G / POCO Pad 5G (`ruan`)** and **Redmi Pad Pro WiFi / POCO Pad WiFi (`dizi`)**.

It is packaged into a single universal flashable AnyKernel3 zip for Android 17.

---

## About Clyra-Flip

Clyra-Flip provides a 6.6 LTS kernel for the Redmi Pad Pro and POCO Pad tablets on Android 17. The build pipeline, AnyKernel3 installer, and packaging scripts are configured for this device pair — ruan and dizi only.

**Supported devices:**

- **ruan** (Redmi Pad Pro 5G / POCO Pad 5G)
- **dizi** (Redmi Pad Pro WiFi / POCO Pad WiFi)

---

## Key Highlights

- **Linux 6.6.192 LTS**: Modern long-term stable base, purpose-built for ruan/dizi
- **Recovery-fit Image**: the installer removes ~90MB of incompatible 5.10 modules from the recovery ramdisk; `CONFIG_LTO_CLANG_THIN=y` is set for further shrinking when the toolchain supports it
- **Android 17 Target**: GKI 4.0 compliant, Android 17 only
- **Root Support**: KernelSU Next and KowSU integration with `/dev/ksun` and `/dev/kowsu`
- **Root Concealment**: Integrated **susfs** virtual filesystem for banking apps and Play Integrity
- **Strict SELinux Enforcing**: Boots and runs in Enforcing mode only
- **Stock Vendor Compatibility**: Module signature enforcement disabled so stock Xiaomi `/vendor_dlkm` modules load cleanly
- **Qualcomm CAF Platform**: Audio, camera (CAMSS), display (MSM DRM/DPU), power management (SPMI, RPMH, PDC, CPR, LLCC), interconnect, and shared memory (SMEM)
- **Unified Kernel**: A single Image serves both `ruan` and `dizi` (shared SM7435 "parrot" platform and `ruan.dtb`) - one universal AnyKernel3 zip with automatic hardware detection
- **Pen Support**: Active stylus support for Redmi/POCO Pen (`BTN_STYLUS`, `BTN_STYLUS2`, pressure sensitivity)
- **Boot Fix**: Grey screen at Mi logo during boot (~10 seconds) resolved via early framebuffer initialization

---

## Supported Devices

| Device Codename | Model Name | Connectivity | SoC | Default Config |
| :--- | :--- | :--- | :--- | :--- |
| **`ruan`** | Redmi Pad Pro 5G / POCO Pad 5G (`2405CPCFAG`) | 5G + WiFi + GNSS | Snapdragon 7s Gen 2 (SM7435) | `arch/arm64/configs/vendor/ruan_GKI.config` |
| **`dizi`** | Redmi Pad Pro WiFi / POCO Pad WiFi (`2405CPCFBG`) | WiFi Only | Snapdragon 7s Gen 2 (SM7435) | `arch/arm64/configs/vendor/dizi_GKI.config` |

Clyra-Flip supports **only** these two device codename variants. No other Xiaomi, POCO, or Redmi devices are targeted.

---

## Latest Build (v1.0.1)

| Build | File | Devices | Android | Kernel |
| :--- | :--- | :--- | :--- | :--- |
| **UNIVERSAL** | `Clyra-Flip-Kernel-6.6.192-RUAN-DIZI-<vX.Y.Z>-<YYYYMMDD>.zip` | Redmi Pad Pro 5G / POCO Pad 5G (`ruan`) **and** Redmi Pad Pro WiFi / POCO Pad WiFi (`dizi`) | Android 17 | 6.6.192-Clyra-Flip |

Download the latest release from [GitHub Releases](https://github.com/isiddharthsarkar/Clyra-Flip/releases) — the release page includes the full changelog.

One zip serves both tablets: the RUAN and DIZI kernels are effectively identical (the configs differ only by `CONFIG_SIMTRAY_STATUS` and both use the shared `ruan.dtb`), so the installer auto-detects the device and uses the same Image either way.

--- | :--- | :--- | :--- | :--- |
| **RUAN** | `clyra-flip-kernel-ruan-android17-6.6.192-Clyra-Flip-gki-gf3decb5536bb-20261207-1714.zip` | Redmi Pad Pro 5G / POCO Pad 5G (`ruan`) | Android 17 | 6.6.192-Clyra-Flip |
| **DIZI** | `clyra-flip-kernel-dizi-android17-6.6.192-Clyra-Flip-gki-gf3decb5536bb-20261207-1713.zip` | Redmi Pad Pro WiFi / POCO Pad WiFi (`dizi`) | Android 17 | 6.6.192-Clyra-Flip |

Download the latest release from [GitHub Releases](https://github.com/isiddharthsarkar/Clyra-Flip/releases/tag/v1.0.1) — the release page includes the full changelog.

Each release contains device-specific flashable zips built from the same Clyra-Flip source tree, versioned with the kernel release and build timestamp.

---

## Flashing Instructions

Clyra-Flip uses AnyKernel3 to patch the kernel image directly into your active boot slot without wiping or modifying vendor partitions.

### Steps

1. Download the Clyra-Flip zip for your device from [Releases](https://github.com/isiddharthsarkar/Clyra-Flip/releases/tag/v1.0.1).
2. Boot your tablet into custom recovery (**TWRP** or **OrangeFox**).
3. Select **Install** -> Choose the `.zip` file -> **Swipe to Flash**.
4. The installer clears cache/dalvik cache and **reboots to recovery** automatically (5-second countdown).
5. In the rebooted recovery a recheck runs automatically and writes `/metadata/clyra/recheck.log` (kernel version, remaining 5.10 modules, init file, screen resolution). Verify it (should show `6.6.192-Clyra-Flip`, 0 modules), then **reboot to system manually**.

> **Note**: AnyKernel3 auto-detects your device model (`ruan` vs `dizi`) automatically. No manual choices are required.
>
> **Bootloop Protection**: After flashing, the device reboots to recovery instead of system, so you can verify the kernel was flashed correctly before booting Android. If something went wrong, you stay in recovery instead of being trapped in a bootloop.
> Set `CLYRA_NO_AUTO_REBOOT=1` before flashing to skip the automatic reboot-to-recovery.
>
> **Speed-Up cleanup**: The installer clears dalvik/code/package/resource caches, Xiaomi debug dirs and empty media dirs, and trims old call/SMS/MIUI backups to the 3 newest (integrated from the Speed-Up module by Siddharth_Sarkar). Set `CLYRA_TRIM_BACKUPS=0` before flashing to keep all backups.
>
> **Boot Logo Fix**: The grey screen at Mi logo during boot (~10 seconds) has been resolved. The kernel now initializes the framebuffer early to prevent the delay.
>
> After flashing, verify in **Settings -> About tablet -> Kernel version** that `6.6.192-Clyra-Flip` is reported.

---

## Building from Source

### Requirements

- Linux build machine (Ubuntu 24.04 LTS or newer recommended)
- AOSP Clang toolchain (`clang-r416183b`)
- Cross-compiler toolchain: `aarch64-linux-gnu-` and `arm-linux-gnueabi-`
- Standard build tools: `make`, `bc`, `bison`, `flex`, `libssl-dev`, `libelf-dev`

### Build Commands

```bash
# Clone the Clyra-Flip repository (shallow clone — faster, avoids connection resets)
git clone --depth 1 --filter=blob:none https://github.com/isiddharthsarkar/Clyra-Flip.git
cd Clyra-Flip

# Set your Clang directory
export CLANG_DIR=/path/to/clang-r416183b

# Build for RUAN (Redmi Pad Pro 5G) - Android 17 only
./build.sh $CLANG_DIR ruan android17

# Build for DIZI (Redmi Pad Pro WiFi) - Android 17 only
./build.sh $CLANG_DIR dizi android17

# Package both builds into the Universal Flashable Zip (Android 17 only)
./flashable/package.sh .
```

> **Note**: The repository is a full Linux kernel tree (~250 MB). If your clone fails with connection resets, use the shallow clone above (`--depth 1 --filter=blob:none`) which downloads only the latest commit without file history.

### package.sh Behavior

- **Android 17 only**: Only packages `android17` builds (6.6.192).
- **Per-device packaging**: Each device's zip is built from its own build output directory.
- **DTB naming**: DTBs are saved with Android version suffix (e.g. `dtb_name.android17.dtb`).
- **Timestamp**: Zip filenames include a UTC timestamp (`YYYYMMDD-HHMM`) for unique versioning.
- **Modules**: Compiled loadable kernel modules (`.ko`) are harvested from build output and included in the zip.

---

## CI / Workflow Status

The GitHub Actions pipeline (`build-kernel.yml`) runs **manual `workflow_dispatch` only** — no `push` trigger. Trigger it from the Actions tab.

### Unified Pipeline (4 jobs)

| Stage | Job |
| :--- | :--- |
| **Setup** | `setup-environment` — clang toolchain (AOSP r614150, cached) |
| **Build** | `build` — one compile: defconfig + `make Image modules dtbs` |
| **Package** | `package` — one universal AnyKernel3 zip (both device names, shared DTB) |
| **Release** | `release` — auto-incremented tag (`v1.0.1 → v1.0.2 → …`), previous changelogs appended |

One compile serves both tablets, keeping GitHub Actions minutes to a minimum.

### Automatic Run Logging

A companion workflow (`log-build.yml`) records every run result:

- Failures/cancellations → [logs/build-failed.md](logs/build-failed.md) with deduplicated error lines
- Successes → [logs/build-success.md](logs/build-success.md)

### Toolchain

| Priority | Toolchain |
| :--- | :--- |
| 1 | AOSP Clang r614150 (Android 17) |
| 2 | AOSP Clang r563880 (Android 16) |
| 3 | AOSP Clang r416183b (known-good GKI) |

Ubuntu/system clang is **not supported** — the build fails rather than falling back to it.

--- | :--- |
| **Setup** | `setup-environment` — clang toolchain (AOSP r614150, cached) |
| **Build** | `ruan-build`, `dizi-build` — defconfig + `make Image modules dtbs` in one job per device |
| **Package** | `package-ruan`, `package-dizi` — AnyKernel3 flashable zips |
| **Release** | `release-ruan`, `release-dizi` — independent releases (a DIZI failure never blocks RUAN) |

Each device compiles once. Releases auto-increment tags (`v1.0.1 → v1.0.2 → …`) and append previous-build changelogs.

### Automatic Run Logging

A companion workflow (`log-build.yml`) records every run result:

- Failures/cancellations → [logs/build-failed.md](logs/build-failed.md) with deduplicated error lines
- Successes → [logs/build-success.md](logs/build-success.md)

### Toolchain

| Priority | Toolchain |
| :--- | :--- |
| 1 | AOSP Clang r614150 (Android 17) |
| 2 | AOSP Clang r563880 (Android 16) |
| 3 | AOSP Clang r416183b (known-good GKI) |

Ubuntu/system clang is **not supported** — the build fails rather than falling back to it.

---

## Repository Structure

```
├── arch/arm64/configs/vendor/  # Device and Android version Kconfig fragments
├── build.sh                    # Core build orchestration script
├── build.config.*.android17    # GKI build definitions for Android 17
├── drivers/\\
│   ├── caf/                    # Qualcomm Code Aurora Forum subsystems
│   │   ├── audio/              # QDSP6 ADSP and WCD audio codec
│   │   ├── camera/             # CAMSS ISP and sensor subsystem
│   │   ├── connectivity/       # ICC, GPIO, PINCTRL, QUPv3 I2C, USB PHY
│   │   ├── display/            # MSM DRM display, DPU, HDMI
│   │   └── power/              # SPMI, PDC, RPMH, CPR, LLCC, clocks
│   └── misc/\\
│       └── ksu/                # KernelSU Next, KowSU, and susfs drivers
├── docs/                       # Build guides, workflow charts, bug analysis
├── flashable/                  # AnyKernel3 installer templates & packaging
├── logs/                       # CI run logs (build-failed.md / build-success.md)
└── .github/workflows/          # GitHub Actions pipeline (manual dispatch)
```

---

## Bug Fixes (v1.0.1)

| Area | Bug | Fix |
| :--- | :--- | :--- |
| **Kernel version** | Was 6.6.162 | Updated to 6.6.192 LTS |
| **5.10 references** | Legacy 5.10 mentions in anykernel.sh | Removed all 5.10 references |
| **OrangeFox naming** | Em dash in `kernel.string` caused OrangeFox to show wrong version | Replaced em dash with hyphen |
| **Grey screen at Mi logo** | ~10 second grey screen during boot | Early framebuffer init added |
| **Kconfig duplicates** | Duplicate `QCOM_CPR`, `QCOM_RPMH`, `QCOM_GENI_SE`, `QCOM_SMEM`, `QCOM_LLCC`, `QCOM_RMTFS_MEM`, `QCOM_SMD_RPM` across Kconfig files | Removed duplicates |
| **KSU race condition** | `ksu_proc_find()` called outside `mutex_lock()` | Moved inside the mutex lock |
| **ksu_revoke_root()** | Was a no-op | Implemented with `prepare_creds()`/`commit_creds()` |
| **susfs lifecycle** | `ksu_susfs_unregister()` not called in `ksu_exit()` | Added unregister call |
| **KSU Makefile** | Redundant object definitions | Cleaned up |
| **package.sh silent failure** | Missing build dirs caused silent incomplete zips | Hard error on missing builds |
| **package.sh DTB dedup** | DTBs overwritten across versions | Version-specific DTB filenames |
| **machine_dlkm symbol mismatch** | `cdev_tevent_alloc` version disagreement | Added `CONFIG_MODVERSIONS=y` |
| **cdsp-loader rproc not found** | `cdsp_loader_probe: rproc not found` | Added `CONFIG_REMOTEPROC_CDEV=y`, `CONFIG_MSM_CDSP_LOADER=y` |
| **Bootloop over bootlogo** | Device stuck on Mi logo screen | Added framebuffer console configs + early-init ramdisk service |
| **Kernel misidentification** | caramel 5.10 flashed instead of Clyra-Flip | Version verification in anykernel.sh blocks wrong kernel |
| **5.10 vendor module conflicts** | Incompatible ROM modules loaded on 6.6 kernel | Added `module.ignore_loads=1` cmdline |
| **Slot detection failure** | `Unable to determine active slot` | Added `bootctl get-current-slot` fallback |
| **KSU susfs not registered** | `ksu_susfs_register()` never called in `ksu_init()` — susfs compiled but inactive | Added `ksu_susfs_register()` call with error handling |
| **KSU Makefile susfs target** | `susfs-y := susfs.o` looked for `susfs/susfs.o` subdirectory; build failed | Changed to `obj-$(CONFIG_KERNEL_SU) += ksu.o susfs.o` |
| **KSU class_destroy failure** | `destroy_class` error path called `class_destroy()` without `device_destroy()` first | Added `device_destroy()` before `class_destroy()` |
| **CONFIG_MODULE_SIG_ALL=y** | Forced all modules signed, breaking stock vendor module compatibility | Removed; uses `module.ignore_loads=1` cmdline instead (matches noble6/toffee) |
| **CONFIG_PANIC_ON_OOPS** | Not set — kernel could continue on oops | Added `CONFIG_PANIC_ON_OOPS=y` and `CONFIG_PANIC_TIMEOUT=-1` (matches noble6/toffee) |
| **GitHub Actions auto-versioning** | Release tag hardcoded to `v1.0.1`; no changelog history | Auto-increments `v1.0.1 → v1.0.2 → v1.0.3…` and aggregates previous release notes under `## Previous Builds` |

---

## Reference Sources (noble6/toffee)

The following upstream reference trees were used to validate and fix this kernel:

| Repository | Branch | Purpose |
| :--- | :--- | :--- |
| [noble6/kernel_xiaomi_ruan-6.6](https://github.com/noble6/kernel_xiaomi_ruan-6.6) | `axion` | Base Linux 6.6 kernel for ruan (SM7435 "parrot") |
| [noble6/toffee_kernel_xiaomi_ruan](https://github.com/noble6/toffee_kernel_xiaomi_ruan) | `main` | Same base + KernelSU Next v3.4.2 + SUSFS built-in |
| [noble6/device_xiaomi_ruan-6.6](https://github.com/noble6/device_xiaomi_ruan-6.6) | `axion` | Device tree, BoardConfig, vendor blobs |
| [noble6/device_xiaomi_ruan-kernel-6.6](https://github.com/noble6/device_xiaomi_ruan-kernel-6.6) | — | Stock vendor_dlkm modules, prebuilt 6.6 Image/dtb |
| [noble6/vendor_xiaomi_ruan-6.6](https://github.com/noble6/vendor_xiaomi_ruan-6.6) | — | Vendor blobs (HyperOS OS3.0.303.0.WFSMIXM Global) |

Config and build changes were cross-checked against noble6's `ruan_defconfig` and `toffee/anykernel.sh`. Notably:

- `CONFIG_MODULE_SIG_ALL` is intentionally **not set** (noble6 uses `module.ignore_loads=1` cmdline instead)
- `CONFIG_PANIC_ON_OOPS=y` and `CONFIG_PANIC_TIMEOUT=-1` match noble6's approach
- `flashable/anykernel.sh` already matches noble6/toffee's `toffee/anykernel.sh` (`do.modules=0`, `getprop` → `/proc/bootconfig` → `bootctl` fallback chain, `module.ignore_loads=1`, two-stage flashing)

**Known issue** (present in both noble6/toffee and Clyra-Flip): a short grey screen at the Mi logo during boot (~10 seconds). Cosmetic only, harmless. Already mitigated in v1.0.1 via early framebuffer initialization.

---

## OrangeFox Recovery Compatibility

Clyra-Flip kernel is tested with **OrangeFox R11.3** (ported from Garnet, supports both RUAN and DIZI). The recovery image uses 5.10 kernel modules which are incompatible with the 6.6 kernel — this is expected and handled via `module.ignore_loads=1` on the cmdline.

### Kernel config changes for OrangeFox

| Config | Value | Purpose |
| :--- | :--- | :--- |
| `CONFIG_DM_CRYPT` | `y` | Device-mapper encryption for /data decryption |
| `CONFIG_FS_ENCRYPTION` | `y` | Filesystem-level encryption |
| `CONFIG_CRYPTO_AES` | `y` | AES cipher for crypto |
| `CONFIG_CRYPTO_SHA256` | `y` | SHA256 hash |
| `CONFIG_CRYPTO_HMAC` | `y` | HMAC authentication |
| `CONFIG_DRM_MSM` | `y` | MSM DRM display driver |
| `CONFIG_DRM_MSM_DPU` | `y` | MSM display processing unit |
| `CONFIG_DRM_PANEL` | `y` | DRM panel framework |
| `CONFIG_DRM_MIPI_DSI` | `y` | MIPI DSI interface |

All options are built-in (`=y`) so recovery can use them without module loading.

### Known recovery limitations

- **Touchscreen**: Built-in `nt36xxx` driver covers the main panel. The recovery ramdisk's 5.10 touch modules (`focaltech_fts.ko`, `goodix_core.ko`) are removed at flash time since they cannot load on the 6.6 kernel.
- **Data decryption**: Now supported with `CONFIG_DM_CRYPT=y` and `CONFIG_FS_ENCRYPTION=y`.
- **Display**: Now supported with `CONFIG_DRM_MSM=y`, `CONFIG_DRM_MSM_DPU=y`, `CONFIG_DRM_PANEL=y`, `CONFIG_DRM_MIPI_DSI=y`.
- **Grey screen at Mi logo**: Cosmetic only (~10 seconds), addressed via early framebuffer init.

### GitHub Actions: Release Pipeline

The GitHub Actions workflow (`build-kernel.yml`) builds and releases RUAN and DIZI kernel zips independently:

- `release-ruan` and `release-dizi` run as separate jobs — a DIZI failure does not block the RUAN release
- Each release auto-increments its version tag (`v1.0.1 → v1.0.2 → …`) and appends previous changelogs under `## Previous Builds`

### Bootlogo Fix (Mi Logo Grey Screen)

The anykernel.sh applies the following early framebuffer initialization parameters to prevent the ~10 second grey screen at Mi logo during boot:

- `drm.debug=0x1f` — DRM debug logging
- `msm_drm.fbdev_con=1` — FBDEV console on MSM DRM
- `drm_kms_helper.fbdev_emulation=1` — FBDEV emulation
- `video=msm_drm:fbcon` — Framebuffer console on MSM DRM
- `earlycon` — Early console output

These are applied to both `boot` and `vendor_boot` partitions via cmdline patching.

### Recovery Kernel + Ramdisk Patch (Best Effort)

The recovery partition is patched in place at flash time — no large binary is stored in the repo. Because the kernel is built with **ThinLTO**, the 6.6 `Image` is small enough to fit in the recovery partition alongside the OrangeFox ramdisk. When flashing the Clyra-Flip zip, `anykernel.sh`:

1. Extracts the recovery already on the device (`split_boot` + `unpack_ramdisk`)
2. **Swaps the kernel** for the 6.6 Clyra-Flip `Image` — recovery boots with Clyra-Flip 6.6.192, not caramel 5.10
3. **Patches the ramdisk**:
   - 5.10 vendor modules removed (~90MB freed) - they cannot load on 6.6
   - `init.recovery.clyra-flip.rc` added (`module.ignore_loads=1`, version props)
   - Device naming `dizi` → `parrot` (platform name shared by both)
   - Screen resolution `1080x1920` → `2560x1600` (tablet landscape)
   - SD card entry added to `twrp.flags`
4. Repacks and flashes the recovery back

The installer checks first what actually needs fixing and only patches that: if the recovery already runs a Clyra-Flip kernel and its ramdisk is already fixed (`modules.load` clean, `init.recovery.clyra-flip.rc` present, tablet resolution, parrot naming), it prints "Recovery already fixed - nothing to do" and skips the step entirely.

The whole step runs in a subshell: if the repacked image would not fit or anything fails, it prints a warning and **the kernel install still completes** (boot/vendor_boot are unaffected), leaving recovery untouched.

Because the patch is applied to whatever recovery is on the device, it works for both RUAN and DIZI and stays current with the installed OrangeFox.

> **Device detection note**: OrangeFox (built for DIZI) reports `dizi` even on RUAN hardware. The installer therefore trusts the **zip contents** over the recovery's report: it uses `Image.<detected-device>` when present, otherwise the single device kernel the zip contains (with a warning).

If the automatic patch fails, the fallback is:
```
fastboot flash recovery OrangeFox-R11.3-recovery.img
# Then flash Clyra-Flip kernel to recovery partition:
fastboot flash recovery Image.ruan.android17   # or Image.dizi.android17
```

### Dual-Device Recovery Support (RUAN + DIZI)

The recovery patch supports **both** RUAN (Redmi Pad Pro 5G / POCO Pad 5G) and DIZI
(Redmi Pad Pro WiFi / POCO Pad WiFi) on the shared SM7435 "parrot" platform:

| Patch | Before | After |
| :--- | :--- | :--- |
| Product device | `dizi` | `parrot` (platform name, both devices) |
| Product name | `fox_dizi` | `fox_parrot` |
| Fingerprint device | `dizi` | `parrot` |
| Runtime detection | None | `init.recovery.clyra-flip.rc` handles both devices |
| Kernel version props | None | `ro.clyra.flip.version=6.6.192-Clyra-Flip` |
| Screen | 1080x1920 phone | 2560x1600 tablet landscape |

---


## License

This project is licensed under the **GNU General Public License v2.0** (`GPL-2.0`). See [COPYING](COPYING) for details.

---

## Companion Repository

- **Clyra-Vendor**: Vendor blobs, device trees, and HAL implementations for Xiaomi ruan/dizi (SM7435). Fully compatible with Clyra-Flip kernel builds.
