# Clyra-Flip Kernel v1.0.1 — Log Analysis & Bug Audit

**Source logs:** `logcat (1).txt`, `logcat (2).txt`, `dmesg (1).txt`, `dmesg.txt`
**Boot mode:** recovery (crDroid recovery, `androidboot.init_fatal_reboot_target=recov`)
**Verdict:** Kernel boots successfully — **no panic, oops, or kernel crash detected.** All findings below are non-fatal driver / device-tree probe failures.

---

## High-severity / worth investigating

### 1. qnoc-parrot ICC provider registration storm — `drivers/interconnect/qcom/parrot.c`
**Log:** `qnoc-parrot <node>: failed to register ICC provider` (79× in dmesg (1).txt)
**Root cause:** `qnoc_probe()` (parrot.c:2435) calls `qcom_icc_rpmh_probe()` (icc-rpmh.c:430) for every matched DT node. Some nodes fail because a voter/clock/regmap lookup fails (`of_bcm_voter_get`, `qcom_icc_rpmh_map`, `devm_clk_bulk_get_all`), so the ICC provider is not registered for those NoC nodes.
**Impact:** Interconnect still functions via nodes that registered; power/perf may be suboptimal for the missing nodes.
**Fix:** Audit the parrot DT nodes vs. `qnoc_of_match` table; ensure each compatible has valid `qcom,icc-rpmh`/`clock`/`voter` phandles, or mark unsupported nodes `qcom,stub`. Needs hardware testing.

### 2. `bcl_soc: bcl_soc_probe ... TZ register failed. err:-19` (-ENODEV)
**Log:** `bcl_soc:bcl_soc_probe soc TZ register failed. err:-19`
**Root cause:** TrustZone (Secure World) register call returns ENODEV — the TZ side is not available or the SMC/SPMI path isn't ready at probe time.
**Impact:** Bandwidth-control / clock voting via TZ may not work.
**Fix:** Confirm TrustZone firmware is present and the probe ordering/dependencies are correct.

### 3. `cdsp-loader: rproc not found` (repeated ~40×)
**Log:** `cdsp-loader soc:qcom,msm-cdsp-loader: cdsp_loader_probe: rproc not found`
**Note:** v1.0.1 already added `CONFIG_REMOTEPROC_CDEV`, `CONFIG_MSM_CDSP_LOADER`, `CONFIG_QCOM_CDSP_RM`, `CONFIG_QCOM_RPROC_COMMON` (see CHANGELOG.md), yet the remoteproc device is still not found at probe time.
**Impact:** CDSP audio/offload may not initialize.
**Fix:** Likely a firmware-loading / remoteproc registration ordering issue, not a config issue. Investigate `drivers/remoteproc/` and CDSP firmware path.

---

## Low-severity / benign in recovery context

| # | Log message | Count | Why benign |
|---|-------------|-------|------------|
| 4 | `qcom-scm: scm_mem_protection_init_do: SCM call failed -5` | 1 | EIO on secure-memory SCM call; security feature, not boot-critical |
| 5 | `spmi spmi-0: pmic_arb_wait_for_done: transaction failed (0x3)` | several | SPMI PMIC bus retry; PMIC still functions |
| 6 | `qcom-spmi-gpio ... probe failed with error -5` | 1 | One pinctrl node aborted; other GPIO nodes OK |
| 7 | `sdhci_msm ... unable to acquire core_reset -EOPNOTSUPP` | 2 | MMC reset clock absent in recovery; storage still mounts |
| 8 | `sdhci_msm ... Failed to get bus_scale data` | 2 | Bus-scaling optional; storage still mounts |
| 9 | `parrot-pinctrl ... invalid function qdss_cti in map table` | 1 | Invalid pinctrl function name; cosmetic |
| 10 | `msm-dwc3 ... IRQ hs_phy_irq not found / Nominal values not found` | 2 | USB PHY IRQ/clock DT missing; USB still works |
| 11 | `qcom-memlat ev=16389 not found on cpu0-3` | 4 | Memory-latency event undefined per CPU; cosmetic |
| 12 | `msm-hang-detect / qcom_cpuss_sleep_stats probe failed -22` | 2 | Missing DT property `-EINVAL`; non-critical |
| 13 | Minidump log-buffer registration `ret -17` (ENOENT) | ~40 | Log buffers absent; minidump feature degraded only |
| 14 | `Warning: unable to open an initial console` | 1 | Early console unavailable in recovery; normal |

---

## Reference Comparison: noble6/toffee Sources

Compared against the working noble6 reference trees:

| Repo | Branch | Purpose |
|------|--------|---------|
| `noble6/kernel_xiaomi_ruan-6.6` | `axion` | Base 6.6 kernel for ruan (Linux 6.6.57-toffee) |
| `noble6/toffee_kernel_xiaomi_ruan` | `main` | Same base + KernelSU Next v3.4.2 + SUSFS (built-in) |
| `noble6/device_xiaomi_ruan-6.6` | `axion` | Device tree, BoardConfig, vendor blobs |
| `noble6/device_xiaomi_ruan-kernel-6.6` | — | Stock vendor_dlkm modules, prebuilt 6.6 Image/dtb |
| `noble6/vendor_xiaomi_ruan-6.6` | — | Vendor blobs (HyperOS OS3.0.303.0.WFSMIXM Global) |

### Config fixes applied (from noble6 ruan_defconfig)

1. **Removed `CONFIG_MODULE_SIG_ALL=y`** from `ruan_android17.config` and `dizi_android17.config`
   - noble6 explicitly does NOT set `CONFIG_MODULE_SIG_ALL` — it uses `module.ignore_loads=1` on the cmdline to skip incompatible ROM 5.10 vendor modules instead
   - Forcing all modules signed can break compatibility with stock vendor modules

2. **Added `CONFIG_PANIC_ON_OOPS=y` and `CONFIG_PANIC_TIMEOUT=-1`** to `ruan_GKI.config` and `dizi_GKI.config`
   - Matches noble6/toffee ruan_defconfig

### anykernel.sh comparison

Clyra-Flip's `flashable/anykernel.sh` already closely matches noble6/toffee's `toffee/anykernel.sh`:
- `do.modules=0` — same
- `getprop` → `/proc/bootconfig` → `/proc/cmdline` → `bootctl get-current-slot` fallback chain — same
- `patch_cmdline "module.ignore_loads" "module.ignore_loads=1"` — same
- Two-stage flashing (boot kernel + vendor_boot dtb/cmdline) — same

### Build approach comparison

- **noble6/toffee:** Simple `ruan/build66.sh` one-liner, external KSU module (`kernelsu.ko`), `KBUILD_BUILD_USER=noble6`, `KBUILD_BUILD_HOST=toffee`
- **Clyra-Flip:** Granular GitHub Actions pipeline, built-in KSU (`ksu.ko`/`susfs.o`)
- Both are valid; Clyra-Flip's built-in KSU required the Makefile/ksu.c fixes above

### Known issue (from noble6/toffee README)

"A short grey screen at the Mi logo during boot" — confirmed present in both noble6 and Clyra-Flip. Cosmetic only, harmless. Already addressed in Clyra-Flip v1.0.1 via early framebuffer init (`drm.debug`, `msm_drm.fbdev_con=1`, `video=msm_drm:fbcon`, `earlycon`, `clyra-flip-display.rc`).

---

## Stock ROM Build Components (from `about.html`)

The stock ROM on the test device uses these Qualcomm component versions. These explain several non-fatal dmesg probe failures — the kernel drivers expect certain firmware/TrustZone/CDSP versions that may not match the running ROM:

| Component | Build Label | Relevance to dmesg errors |
| :--- | :--- | :--- |
| Platform | Waipio.LA.2.0.1.R1 | SM7435 "Parrot" — matches ruan/dizi |
| Product Family | Snapdragon_Premium_High_2021.SPF.2.0.1 | OEM context |
| Kernel Platform | `KERNEL.PLATFORM.1.0.r1-17100-kernel.0-1` | Stock 6.6 kernel base |
| TrustZone Apps | `TZ.APPS.1.18-00332-SPF.WAIPIO-2` | Explains `bcl_soc TZ register failed err:-19` |
| TrustZone XF | `TZ.XF.5.18-00386-SPF.WAIPIO-3.64327.2` | Secure world firmware version |
| CDSP Hexagon Tools | `CDSP.HT.2.7-00997.2-WAIPIO-1` | Explains `cdsp-loader: rproc not found` |
| ADSP Hexagon Tools | `ADSP.HT.5.7-01268-WAIPIO-1.61253.2` | FastRPC / sensor DSP firmware |
| AOP Host | `AOP.HO.4.0-00571-WAIPIO_E-1*` | Audio/voice processor |
| Modem DE | `MPSS.DE.2.0-01139-WAIPIO_GEN_PACK-2` | Modem processor subsystem |

### Why this matters for the remaining issues

1. **`bcl_soc TZ register failed err:-19`** — The kernel's BCL (Bandwidth Control) driver tries to register with TrustZone, but the running TZ firmware (`TZ.APPS.1.18`) may not expose the expected interface at probe time. This is a firmware/kernel version mismatch, not a kernel bug. Non-fatal — BCL continues without TZ integration.

2. **`cdsp-loader: rproc not found`** — The CDSP remoteproc device isn't found because the CDSP firmware (`CDSP.HT.2.7`) may not be loaded or the remoteproc node doesn't match what the loader expects. v1.0.1 already added the required Kconfig options (`CONFIG_REMOTEPROC_CDEV`, `CONFIG_MSM_CDSP_LOADER`, `CONFIG_QCOM_CDSP_RM`, `CONFIG_QCOM_RPROC_COMMON`); the remaining gap is firmware loading / registration order, not config.

3. **`qnoc-parrot ICC provider` failures** — Some NoC nodes fail ICC registration because their clock/voter/regmap DT phandles don't match what `qcom_icc_rpmh_probe()` expects. This is a DT/kernel integration issue specific to the Waipio/Parrot platform bring-up.

None of these prevent boot — the kernel reaches recovery, mounts filesystems, and USB/storage all work.

---

## OrangeFox R11.3 Recovery Analysis (from `recovery (1).img`)

The attached OrangeFox recovery image was analyzed:

| Property | Value |
| :--- | :--- |
| Format | Android boot image v4, lz4 compressed |
| Platform | parrot (SM7435 "waipio") |
| Device references | `dizi`, `parrot` |
| Kernel modules | 5.10 (`vendor/lib/modules/1.1/`) — **version mismatch with 6.6 kernel** |
| Touch drivers in ramdisk | `focaltech_fts.ko`, `goodix_core.ko`, `xiaomi_touch.ko` |
| Display in ramdisk | `nt36xxx-spi.ko`, `msm_drm.ko` |
| WiFi in ramdisk | `qca_cld3_qca6750.ko`, `icnss2.ko` |

### Known issues with OrangeFox on RUAN/DIZI

1. **Touchscreen in recovery** — Recovery ramdisk has 5.10 touch modules (`focaltech_fts.ko`, `goodix_core.ko`) that won't load on 6.6 kernel. Kernel has built-in `CONFIG_TOUCHSCREEN_NT36xxx_HOSTDL_SPI=y` and `CONFIG_TOUCHSCREEN_XIAOMI_TOUCHFEATURE=y` which cover the main panel.

2. **Display in recovery** — Previously missing `CONFIG_DRM_MSM`, `CONFIG_DRM_MSM_DPU`, `CONFIG_DRM_PANEL`, `CONFIG_DRM_MIPI_DSI`. Now added to both `ruan_GKI.config` and `dizi_GKI.config` (built-in, not modules).

3. **Data decryption in recovery** — Previously missing `CONFIG_DM_CRYPT`, `CONFIG_FS_ENCRYPTION`, `CONFIG_CRYPTO_AES`, `CONFIG_CRYPTO_SHA256`, `CONFIG_CRYPTO_HMAC`. Now added to both device configs.

4. **Module version mismatch** — Recovery has 5.10 modules, kernel is 6.6. `CONFIG_MODVERSIONS=y` helps but 5.10 modules won't match. Recovery uses `module.ignore_loads=1` and `do.modules=0` to skip incompatible modules.

5. **Grey screen at Mi logo** — Cosmetic only, already addressed in v1.0.1 via early framebuffer init.

---

## Changes made

### Source fixes (build blockers)

1. **`drivers/misc/ksu/Makefile`** — Fixed susfs build target
   - `susfs-y := susfs.o` was looking for `susfs/susfs.o` in a subdirectory, but `susfs.c` is directly in `drivers/misc/ksu/`. Changed to `obj-$(CONFIG_KERNEL_SU) += ksu.o susfs.o`.

2. **`drivers/misc/ksu/ksu.c`** — Added `ksu_susfs_register()` call + fixed error path
   - `ksu_init()` never called `ksu_susfs_register()` (susfs would compile but never register). Added the call with proper error handling.
   - Fixed `destroy_class` error label to call `device_destroy()` before `class_destroy()` — prevents failure when a device was registered but a later step failed.

### Workflow fixes (auto versioning + changelogs)

3. **`.github/workflows/build-kernel.yml`** — HEAD EXECUTIVE job
   - **Auto-incrementing release tags:** resolves the latest GitHub Release tag (`vX.Y.Z`, `sort -V`) and bumps the patch segment on every successful build: `v1.0.1 → v1.0.2 → v1.0.3 …`
   - **Previous-build changelogs aggregated:** each release description appends a `## Previous Builds` section with all earlier releases' notes (newest first)
   - **Create-or-update:** if the tag exists, re-uploads assets (`--clobber`) and refreshes notes; otherwise creates a new release

### Config fixes (from noble6/toffee reference)

4. **`arch/arm64/configs/vendor/ruan_android17.config`** and **`dizi_android17.config`** — Removed `CONFIG_MODULE_SIG_ALL=y`
   - noble6 explicitly does NOT set `CONFIG_MODULE_SIG_ALL`; uses `module.ignore_loads=1` on the cmdline instead

5. **`arch/arm64/configs/vendor/ruan_GKI.config`** and **`dizi_GKI.config`** — Added `CONFIG_PANIC_ON_OOPS=y` and `CONFIG_PANIC_TIMEOUT=-1`
   - Matches noble6/toffee ruan_defconfig

---

## Recommended next steps
1. Run the workflow once with `upload_release=true` — it will create release `v1.0.1` (default since none exists yet).
2. Run again — it will create `v1.0.2` whose description includes the `v1.0.1` changelog under `## Previous Builds`.
3. On a test device, address items 1–3 (ICC, TZ, CDSP) using the references above.

