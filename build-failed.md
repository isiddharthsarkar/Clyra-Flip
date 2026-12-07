# Build Failures

Log of failed GitHub Actions runs for the Clyra-Flip kernel workflow
(`.github/workflows/build-kernel.yml`), with root causes and fixes.

> Format: newest first. Each entry: run ID, date, duration, failed jobs, error, fix.

---

## Run 47825773615 — 2026-12-07 (54s)

**Failed jobs:** `Setup: Environment & Dependencies`

**Error:**
```
Trying Proton Clang: https://github.com/kdrag0n/proton-clang/releases/download/20240624/proton-clang-20240624.tar.gz
curl: (22) The requested URL returned error: 404
Trying AOSP Clang: https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86/+archive/refs/tags/android-14.0.0_r1/clang-r563880c.tar.gz
curl: (22) The requested URL returned error: 400
ERROR: Neither Proton Clang nor AOSP Clang r563880c could be downloaded!
```

**Root cause:**
- `kdrag0n/proton-clang` publishes **no prebuilt toolchain assets** (source only) → 404
- `clang-r563880c` does not exist under the `android-14.0.0_r1` tag → 400

**Fix:** commit `b90205149` then `c8a838e7a` — use verified AOSP archive URLs:
- Primary: `android-17.0.0_r2/clang-r614150.tar.gz` (HTTP 200)
- Fallback 1: `android-16.0.0_r3/clang-r563880.tar.gz` (HTTP 200)
- Fallback 2: `android-12.1.0_r27/clang-r416183b.tar.gz` (HTTP 200)

---

## Run 47627274233 — 2026-12-06 (21m 8s)

**Failed jobs:** `RUAN: Image`, `RUAN: Modules`, `DIZI: Image`, `DIZI: Modules`

**Error:**
```
drivers/char/adsprpc.c:103:10: fatal error: 'trace/events/fastrpc.h' file not found
make[5]: *** [scripts/Makefile.build:243: drivers/char/adsprpc.o] Error 1
make[4]: *** [scripts/Makefile.build:480: drivers/char] Error 2
make[3]: *** [scripts/Makefile.build:480: drivers] Error 2
make[2]: *** [Makefile:2013: .] Error 2
```

**Root cause:** `drivers/char/adsprpc.c` includes `trace/events/fastrpc.h`, but the
header was missing from the tree.

**Fix:** commit `3e5312d65` — added the missing `trace/events/fastrpc.h` header
for the FastRPC driver.

---

## Run 47625948275 — 2026-12-06 (13m 20s)

**Failed jobs:** `RUAN: Image`, `RUAN: Modules`, `DIZI: Image`, `DIZI: Modules`

**Error:**
```
techpack/display/msm/sde/sde_connector.c:442:30: error: use of undeclared identifier 'DRM_PANEL_EVENT_HBM_ON'
techpack/display/msm/sde/sde_connector.c:451:30: error: use of undeclared identifier 'DRM_PANEL_EVENT_HBM_OFF'
make[6]: *** [scripts/Makefile.build:243: techpack/display/msm/sde/sde_connector.o] Error 1

drivers/char/hw_random/msm_rng.c:18:10: fatal error: 'linux/qrng.h' file not found
make[6]: *** [scripts/Makefile.build:243: drivers/char/hw_random/msm_rng.o] Error 1
```

**Root cause:**
1. `DRM_PANEL_EVENT_HBM_ON` / `DRM_PANEL_EVENT_HBM_OFF` notifier enums were missing
   from the DRM panel event header.
2. `linux/qrng.h` UAPI header was missing (used by `msm_rng.c`).

**Fix:** commit `1081fc399` — added the missing `qrng.h` UAPI header and the
`DRM_PANEL_EVENT_HBM_*` notifier enums.

---

## Local build (`build-diagnostics.txt`) — pre-v1.0.1

**Errors:**
```
make[6]: *** No rule to make target 'drivers/misc/ksu/susfs/susfs.o', needed by 'drivers/misc/ksu/built-in.a'. Stop.
../drivers/misc/ksu/ksu.c:358:40: error: too many arguments to function call, expected single argument 'name', have 2 arguments
  358 |  ksu_class = class_create(THIS_MODULE, "ksu");
```

**Root cause:**
1. `susfs-y := susfs.o` in `drivers/misc/ksu/Makefile` made kbuild look for
   `susfs/susfs.o` in a subdirectory, but `susfs.c` lives directly in that dir.
2. Kernel 6.6 `class_create()` takes one argument (name), not two.

**Fix:** commit `65d143bd9`
- Makefile: `obj-$(CONFIG_KERNEL_SU) += ksu.o susfs.o`
- ksu.c: `class_create("ksu")`, added missing `ksu_susfs_register()` call,
  fixed the `destroy_class` error path.
