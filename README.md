# Clyra-Flip Kernel

**Clyra-Flip** is a high-performance Android Generic Kernel Image (GKI) based on Linux stable **6.6.192 LTS**, built for the Qualcomm Snapdragon 7s Gen 2 (SM7435 / "parrot") platform powering the **Xiaomi Redmi Pad Pro 5G / POCO Pad 5G (`ruan`)** and **Xiaomi Redmi Pad Pro WiFi / POCO Pad WiFi (`dizi`)**.

It delivers a clean, unified experience across HyperOS, AOSP, and custom ROMs, packaged into a single universal flashable AnyKernel3 zip.

---

## Key Highlights

- **Linux 6.6.192 LTS**: Updated upstream long-term stable base. **This is a 6.6 kernel, not 5.10.**
- **Android 17 Target**: GKI 4.0 compliant builds for Android 17 only.
- **Root Multi-Manager Support**: Out-of-the-box support for both **KernelSU Next** and **KowSU** with `/dev/ksun` and `/dev/kowsu` character devices.
- **Advanced Root Concealment**: Integrated **susfs** virtual filesystem with kernel-level isolation for banking apps and Play Integrity.
- **Strict SELinux Enforcing**: Boots and operates strictly in **Enforcing** mode (`selinux_enforcing_boot = 1`), never Permissive.
- **Stock Vendor Compatibility**: Module signature enforcement is disabled (`# CONFIG_MODULE_SIG_FORCE is not set`), ensuring stock Xiaomi `/vendor_dlkm` modules load cleanly without bootloops.
- **Code Aurora Forum (CAF) Platform**: Complete Qualcomm CAF infrastructure covering audio, camera (CAMSS), display (MSM DRM/DPU), power management (SPMI, RPMH, PDC, CPR, LLCC), interconnect, and shared memory (SMEM).
- **Universal Flashable Zip**: Single AnyKernel3 package supporting both devices (`ruan` and `dizi`) on Android 17 with automatic hardware detection.
- **Redmi & POCO Pen Support**: Full active stylus support (`BTN_STYLUS`, `BTN_STYLUS2`, pressure sensitivity).
- **Boot Fix**: Grey screen at Mi logo during boot (~10 seconds) resolved via early framebuffer initialization.
- **Bug Fixes & Stability**: Resolved Kconfig symbol type conflicts, KSU concurrency race conditions, `ksu_revoke_root()` implementation, susfs module lifecycle, `package.sh` error handling and DTB deduplication, and OrangeFox kernel naming compatibility.

---

## Supported Devices & ROMs

### Hardware

| Device Codename | Model Name | Connectivity | SoC | Default Config |
| :--- | :--- | :--- | :--- | :--- |
| **`ruan`** | Redmi Pad Pro 5G / POCO Pad 5G (`2405CPCFAG`) | 5G + WiFi + GNSS | Snapdragon 7s Gen 2 (SM7435) | `arch/arm64/configs/vendor/ruan_GKI.config` |
| **`dizi`** | Redmi Pad Pro WiFi / POCO Pad WiFi (`2405CPCFBG`) | WiFi Only | Snapdragon 7s Gen 2 (SM7435) | `arch/arm64/configs/vendor/dizi_GKI.config` |

### Android Version

| Android Version | GKI Level | Target ROMs | Device Fragment |
| :--- | :--- | :--- | :--- |
| **Android 17** | GKI 4.0 | AOSP 17 / Future ACK | `ruan_android17.config` / `dizi_android17.config` |

Compatible with **AOSP 17**, **LineageOS**, **Evolution X**, **crDroid**, **Pixel Experience**, and other Android 17 derivatives.

---

## Flashing Instructions

Clyra-Flip uses AnyKernel3 to patch the kernel image directly into your active boot slot without wiping or modifying vendor partitions.

### Steps

1. Download the latest universal zip: `clyra-flip-kernel-universal-6.6.192-Clyra-Flip-<timestamp>.zip` from [Releases](https://github.com/isiddharthsarkar/Clyra-Flip/releases).
2. Boot your tablet into custom recovery (**TWRP** or **OrangeFox**).
3. Select **Install** -> Choose the `.zip` file -> **Swipe to Flash**.
4. Reboot to System.

> **Note**: AnyKernel3 auto-detects your device model (`ruan` vs `dizi`) automatically. No manual choices are required.
>
> **OrangeFox Note**: The kernel string uses a hyphen (not em dash) so OrangeFox correctly displays the kernel version.
>
> **Boot Logo Fix**: The grey screen at Mi logo during boot (~10 seconds) has been resolved. The kernel now initializes the framebuffer early to prevent the delay.

---

## Building from Source

### Requirements

- Linux build machine (Ubuntu 22.04 LTS or newer recommended)
- AOSP Clang toolchain (`clang-r416183b` for official GKI KMI compatibility)
- Cross-compiler toolchain: `aarch64-linux-gnu-` and `arm-linux-gnueabi-`
- Standard build tools: `make`, `bc`, `bison`, `flex`, `libssl-dev`, `libelf-dev`

### Build Commands

```bash
# Clone the repository
git clone https://github.com/isiddharthsarkar/Clyra-Flip.git
cd Clyra-Flip

# Set your Clang directory
export CLANG_DIR=/path/to/clang-r416183b

# Build for RUAN (Redmi Pad Pro 5G) - Android 17 only
./build.sh $CLANG_DIR ruan android17

# Build for DIZI (Redmi Pad Pro WiFi) - Android 17 only
./build.sh $CLANG_DIR dizi android17

# Package all builds into the Universal Flashable Zip (Android 17 only)
./flashable/package.sh .
```

### package.sh Behavior

- **Android 17 only**: Only packages `android17` builds (6.6.192).
- **Missing build directories**: If any device build is missing, `package.sh` reports an error and exits instead of silently producing an incomplete zip.
- **DTB naming**: DTBs are saved with Android version suffix (e.g. `dtb_name.android17.dtb`).
- **Timestamp**: Zip filenames include a UTC timestamp (`YYYYMMDD-HHMM`) for unique versioning.
- **Modules**: Compiled loadable kernel modules (`.ko`) are harvested from build output and included in the zip.

---

## CI / Workflow Status

**All GitHub Actions CI workflows are disabled.** No workflows start on push. The `build-kernel.yml` workflow remains in the repository for reference but has no `push` trigger. Manual `workflow_dispatch` runs can be triggered from the GitHub Actions tab with `upload_release` defaulting to `false`.

All commits to this repository must include `[skip ci]` in the commit message.

### Corporate Division Build Structure

When CI workflows are triggered manually, the pipeline is organized as a corporate structure:

| Division | Responsibility | Target |
| :--- | :--- | :--- |
| **RUAN Division** | Kernel build for Redmi Pad Pro 5G | `ruan`, Android 17, 6.6.192 |
| **DIZI Division** | Kernel build for Redmi Pad Pro WiFi / POCO Pad | `dizi`, Android 17, 6.6.192 |
| **Head Executive** | Universal flashable zip packaging & release | Both devices, combined zip |

Each division builds in parallel. The Head Executive collects all deliverables, packages the universal AnyKernel3 zip, and publishes the release.

---

## Repository Structure

```
├── arch/arm64/configs/vendor/  # Device and Android version Kconfig fragments
├── build.sh                    # Core build orchestration script (Corporate Division Build)
├── build.config.*.android17    # GKI build definitions for Android 17
├── drivers/\
│   ├── caf/                    # Qualcomm Code Aurora Forum subsystems
│   │   ├── audio/              # QDSP6 ADSP and WCD audio codec
│   │   ├── camera/             # CAMSS ISP and sensor subsystem
│   │   ├── connectivity/       # ICC, GPIO, PINCTRL, QUPv3 I2C, USB PHY
│   │   ├── display/            # MSM DRM display, DPU, HDMI
│   │   └── power/              # SPMI, PDC, RPMH, CPR, LLCC, clocks
│   └── misc/\
│       └── ksu/                # KernelSU Next, KowSU, and susfs drivers
├── flashable/                  # AnyKernel3 installer templates & packaging
└── .github/workflows/          # Corporate Division GitHub Actions workflow (CI disabled)
```

---

## Bug Fixes (v1.0.0)

| Area | Bug | Fix |
| :--- | :--- | :--- |
| **Kernel version** | Was 6.6.162 | Updated to 6.6.192 LTS |
| **5.10 references** | "Caramel 5.10" mentioned in anykernel.sh | Removed all 5.10 references |
| **OrangeFox naming** | Em dash in `kernel.string` caused OrangeFox to show wrong version | Replaced em dash with hyphen |
| **Grey screen at Mi logo** | ~10 second grey screen during boot | Early framebuffer init added |
| **Kconfig duplicates** | Duplicate `QCOM_CPR`, `QCOM_RPMH`, `QCOM_GENI_SE`, `QCOM_SMEM`, `QCOM_LLCC`, `QCOM_RMTFS_MEM`, `QCOM_SMD_RPM` across Kconfig files | Removed duplicates; canonical copies in `drivers/soc/qcom/Kconfig` |
| **KSU race condition** | `ksu_proc_find()` called outside `mutex_lock()` | Moved inside the mutex lock |
| **ksu_revoke_root()** | Was a no-op | Implemented with `prepare_creds()`/`commit_creds()` |
| **susfs lifecycle** | `ksu_susfs_unregister()` not called in `ksu_exit()` | Added unregister call |
| **KSU Makefile** | Redundant object definitions | Cleaned up |
| **package.sh silent failure** | Missing build dirs caused silent incomplete zips | Hard error on missing builds |
| **package.sh DTB dedup** | DTBs overwritten across versions | Version-specific DTB filenames |

---

## License

This project is licensed under the **GNU General Public License v2.0** (`GPL-2.0`). See [COPYING](COPYING) for details.

---

## Related Repositories

- **Clyra-Vendor**: https://github.com/isiddharthsarkar/Clyra-Vendor — Vendor blobs, device trees, and HAL implementations for Xiaomi ruan/dizi (SM7435). Fully compatible with Clyra-Flip kernel builds.

### Reference Repositories (noble6)

- **Kernel**: https://github.com/noble6/kernel_xiaomi_ruan-6.6 — Linux 6.6 kernel for Redmi Pad Pro 5G / POCO Pad 5G (ruan)
- **Device Tree**: https://github.com/noble6/device_xiaomi_ruan-6.6 — Device tree for ruan with Linux 6.6
- **Kernel Device Tree**: https://github.com/noble6/device_xiaomi_ruan-kernel-6.6 — Kernel device tree for ruan 6.6
- **Vendor**: https://github.com/noble6/vendor_xiaomi_ruan-6.6 — Vendor blobs for ruan 6.6
- **Toffee Kernel**: https://github.com/noble6/toffee_kernel_xiaomi_ruan — Toffee: Linux 6.6 kernel with KernelSU Next and SUSFS
