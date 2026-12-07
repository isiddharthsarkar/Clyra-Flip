# Build Failures

Log of failed GitHub Actions runs for the Clyra-Flip kernel workflow
(`.github/workflows/build-kernel.yml`), with root causes and fixes.

> Format: oldest first (new entries appended at the bottom).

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

## Local build (`docs/build-diagnostics.txt`) — pre-v1.0.1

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

---

## Run 47827770654 - 2026-12-07 13:36 UTC (failure)

- Commit: `c8a838e7aa0e78e2f3766872ea67ec4a24e53ba7`
- Trigger: workflow_dispatch
- Run: https://github.com/isiddharthsarkar/Clyra-Flip/actions/runs/47827770654

### Failed jobs / errors

```
../drivers/input/touchscreen/xiaomi/xiaomi_pen.c:43:24: error: no member named 'touch_data' in 'struct xiaomi_touch'
../drivers/input/touchscreen/xiaomi/xiaomi_pen.c:43:46: error: no member named 'touch_data' in 'struct xiaomi_touch'
../drivers/input/touchscreen/xiaomi/xiaomi_pen.c:45:16: error: no member named 'touch_data' in 'struct xiaomi_touch'
../techpack/display/msm/sde/sde_rm.c:1347:51: error: variable 'pp_cfg' is uninitialized when used here [-Werror,-Wuninitialized]
clang-real: error: invalid value '' in 'mstack-protector-guard-offset='
make: *** [Makefile:252: __sub-make] Error 2
make[1]: *** [/home/runner/work/Clyra-Flip/Clyra-Flip/Makefile:252: __sub-make] Error 2
make[2]: *** [/home/runner/work/Clyra-Flip/Clyra-Flip/Makefile:1965: modpost] Error 2
make[2]: *** [/home/runner/work/Clyra-Flip/Clyra-Flip/Makefile:2013: .] Error 2
make[2]: *** [/home/runner/work/Clyra-Flip/Clyra-Flip/Makefile:2013: lib] Error 2
make[2]: *** [/home/runner/work/Clyra-Flip/Clyra-Flip/Makefile:2013: net] Error 2
make[3]: *** No rule to make target 'scripts/mod/modpost', needed by 'drivers/media/Module.symvers'.  Stop.
make[3]: *** [../scripts/Makefile.build:480: drivers] Error 2
make[3]: *** [../scripts/Makefile.build:480: lib/crypto] Error 2
make[3]: *** [../scripts/Makefile.build:480: lib/kunit] Error 2
make[3]: *** [../scripts/Makefile.build:480: net/core] Error 2
make[3]: *** [../scripts/Makefile.build:480: techpack] Error 2
make[4]: *** [../scripts/Makefile.build:243: lib/crypto/arc4.o] Error 1
make[4]: *** [../scripts/Makefile.build:243: lib/kunit/resource.o] Error 1
make[4]: *** [../scripts/Makefile.build:243: lib/kunit/test.o] Error 1
make[4]: *** [../scripts/Makefile.build:243: net/core/dev_addr_lists_test.o] Error 1
make[4]: *** [../scripts/Makefile.build:480: drivers/input] Error 2
make[4]: *** [../scripts/Makefile.build:480: techpack/display] Error 2
make[5]: *** [../scripts/Makefile.build:480: drivers/input/touchscreen] Error 2
make[5]: *** [../scripts/Makefile.build:480: techpack/display/msm] Error 2
make[6]: *** [../scripts/Makefile.build:243: techpack/display/msm/sde/sde_rm.o] Error 1
make[6]: *** [../scripts/Makefile.build:480: drivers/input/touchscreen/xiaomi] Error 2
make[7]: *** [../scripts/Makefile.build:243: drivers/input/touchscreen/xiaomi/xiaomi_pen.o] Error 1
```

---

## Run 47836740554 - 2026-12-07 14:18 UTC (failure)

- Commit: `cf1ce99c241105063a758b35d845cb3f560964ad`
- Trigger: workflow_dispatch
- Run: https://github.com/isiddharthsarkar/Clyra-Flip/actions/runs/47836740554

### Failed jobs / errors

```
../include/uapi/linux/types.h:5:10: fatal error: 'asm/types.h' file not found
ld.lld: error: duplicate symbol: dumpstate
ld.lld: error: duplicate symbol: msm_atomic_check
ld.lld: error: duplicate symbol: msm_clk_bulk_get_clock
ld.lld: error: duplicate symbol: msm_clk_get
ld.lld: error: duplicate symbol: msm_gem_cpu_fini
ld.lld: error: duplicate symbol: msm_gem_cpu_prep
ld.lld: error: duplicate symbol: msm_gem_dumb_create
ld.lld: error: duplicate symbol: msm_gem_dumb_map_offset
ld.lld: error: duplicate symbol: msm_gem_get_iova
ld.lld: error: duplicate symbol: msm_gem_get_vaddr
ld.lld: error: duplicate symbol: msm_gem_import
ld.lld: error: duplicate symbol: msm_gem_madvise
ld.lld: error: duplicate symbol: msm_gem_mmap_offset
ld.lld: error: duplicate symbol: msm_gem_new
ld.lld: error: duplicate symbol: msm_gem_new_handle
ld.lld: error: duplicate symbol: msm_gem_object_set_name
ld.lld: error: duplicate symbol: msm_gem_prime_get_sg_table
ld.lld: error: duplicate symbol: msm_gem_prime_import_sg_table
ld.lld: error: duplicate symbol: msm_gem_prime_pin
ld.lld: error: duplicate symbol: msm_gem_prime_vmap
ld.lld: error: duplicate symbol: msm_gem_prime_vunmap
ld.lld: error: duplicate symbol: msm_gem_put_vaddr
ld.lld: error: duplicate symbol: msm_gem_unpin_iova
ld.lld: error: duplicate symbol: msm_gem_vunmap
ld.lld: error: duplicate symbol: msm_ioremap
ld.lld: error: too many errors emitted, stopping now (use --error-limit=0 to see all errors)
make: *** [Makefile:252: __sub-make] Error 2
make[1]: *** [/home/runner/work/Clyra-Flip/Clyra-Flip/Makefile:252: __sub-make] Error 2
make[2]: *** [/home/runner/work/Clyra-Flip/Clyra-Flip/Makefile:1254: vmlinux_o] Error 2
make[2]: *** [/home/runner/work/Clyra-Flip/Clyra-Flip/Makefile:1965: modpost] Error 2
make[2]: *** [/home/runner/work/Clyra-Flip/Clyra-Flip/Makefile:2013: lib] Error 2
make[2]: *** [/home/runner/work/Clyra-Flip/Clyra-Flip/Makefile:2013: net] Error 2
make[3]: *** No rule to make target 'scripts/mod/modpost', needed by 'drivers/media/Module.symvers'.  Stop.
make[3]: *** [../scripts/Makefile.build:480: lib/crypto] Error 2
make[3]: *** [../scripts/Makefile.build:480: lib/kunit] Error 2
make[3]: *** [../scripts/Makefile.build:480: net/8021q] Error 2
make[3]: *** [../scripts/Makefile.build:480: net/core] Error 2
make[3]: *** [../scripts/Makefile.build:480: net/vmw_vsock] Error 2
make[3]: *** [../scripts/Makefile.vmlinux_o:62: vmlinux.o] Error 1
```

---

## Run 47843031561 - 2026-12-07 14:33 UTC (cancelled)

- Commit: `a8822e2adc8dabb1352c030aaadd1ce0304993cb`
- Trigger: workflow_dispatch
- Run: https://github.com/isiddharthsarkar/Clyra-Flip/actions/runs/47843031561

### Failed jobs / errors

```
No error lines captured (run may have been cancelled before failing steps).
```

---

## Run 47843152180 - 2026-12-07 14:55 UTC (failure)

- Commit: `7186585233c838d776d1cdbb81ba93973360e17a`
- Trigger: workflow_dispatch
- Run: https://github.com/isiddharthsarkar/Clyra-Flip/actions/runs/47843152180

### Failed jobs / errors

```
ld.lld: error: too many errors emitted, stopping now (use --error-limit=0 to see all errors)
ld.lld: error: undefined symbol: audio_prm_set_lpass_clk_cfg
ld.lld: error: undefined symbol: digital_cdc_rsc_mgr_hw_vote_disable
ld.lld: error: undefined symbol: digital_cdc_rsc_mgr_hw_vote_enable
ld.lld: error: undefined symbol: ipa3_eth_debugfs_add_node
ld.lld: error: undefined symbol: lpass_cdc_info_create_codec_entry
ld.lld: error: undefined symbol: lpass_cdc_register_wake_irq
ld.lld: error: undefined symbol: lpass_cdc_set_port_map
ld.lld: error: undefined symbol: msm_cdc_pinctrl_select_active_state
ld.lld: error: undefined symbol: msm_cdc_pinctrl_select_sleep_state
ld.lld: error: undefined symbol: msm_cdc_pinctrl_set_wakeup_capable
ld.lld: error: undefined symbol: snd_event_master_deregister
ld.lld: error: undefined symbol: snd_event_master_register
ld.lld: error: undefined symbol: snd_event_mstr_add_client
ld.lld: error: undefined symbol: snd_event_notify
ld.lld: error: undefined symbol: wcd937x_mbhc_hs_detect
ld.lld: error: undefined symbol: wcd938x_mbhc_hs_detect
ld.lld: error: undefined symbol: wsa881x_codec_info_create_codec_entry
ld.lld: error: undefined symbol: wsa881x_set_channel_map
ld.lld: error: undefined symbol: wsa883x_codec_info_create_codec_entry
ld.lld: error: undefined symbol: wsa883x_set_channel_map
make: *** [Makefile:252: __sub-make] Error 2
make[1]: *** [/home/runner/work/Clyra-Flip/Clyra-Flip/Makefile:252: __sub-make] Error 2
make[2]: *** [/home/runner/work/Clyra-Flip/Clyra-Flip/Makefile:1273: vmlinux] Error 2
make[3]: *** [../scripts/Makefile.vmlinux:37: vmlinux] Error 1
```

---

## Run 47850884314 - 2026-12-07 15:36 UTC (failure)

- Commit: `b6dc12cdc9da0e47b544f21f7c0cd72eb689e9c4`
- Trigger: workflow_dispatch
- Run: https://github.com/isiddharthsarkar/Clyra-Flip/actions/runs/47850884314

### Failed jobs / errors

```
ld.lld: error: too many errors emitted, stopping now (use --error-limit=0 to see all errors)
ld.lld: error: undefined symbol: coresight_get_platform_data
ld.lld: error: undefined symbol: coresight_register
ld.lld: error: undefined symbol: coresight_unregister
ld.lld: error: undefined symbol: get_hw_country_version
ld.lld: error: undefined symbol: gh_panic_notifier_register
ld.lld: error: undefined symbol: gh_register_vm_notifier
ld.lld: error: undefined symbol: gh_unregister_vm_notifier
ld.lld: error: undefined symbol: mi_display_pwrkey_callback_set
ld.lld: error: undefined symbol: qcom_icc_debug_register
ld.lld: error: undefined symbol: qcom_icc_debug_unregister
ld.lld: error: undefined symbol: qcom_pmu_event_supported
ld.lld: error: undefined symbol: qcom_pmu_read
ld.lld: error: undefined symbol: xhci_sideband_add_endpoint
ld.lld: error: undefined symbol: xhci_sideband_create_interrupter
ld.lld: error: undefined symbol: xhci_sideband_get_endpoint_buffer
ld.lld: error: undefined symbol: xhci_sideband_get_event_buffer
ld.lld: error: undefined symbol: xhci_sideband_register
ld.lld: error: undefined symbol: xhci_sideband_remove_endpoint
ld.lld: error: undefined symbol: xhci_sideband_remove_interrupter
ld.lld: error: undefined symbol: xhci_sideband_stop_endpoint
ld.lld: error: undefined symbol: xhci_sideband_unregister
make: *** [Makefile:252: __sub-make] Error 2
make[1]: *** [/home/runner/work/Clyra-Flip/Clyra-Flip/Makefile:252: __sub-make] Error 2
make[2]: *** [/home/runner/work/Clyra-Flip/Clyra-Flip/Makefile:1273: vmlinux] Error 2
make[3]: *** [../scripts/Makefile.vmlinux:37: vmlinux] Error 1
```

---

## Run 47857614272 - 2026-12-07 16:16 UTC (failure)

- Commit: `cb5df17ed0035afac85ae5941ed12e35472c29aa`
- Trigger: workflow_dispatch
- Run: https://github.com/isiddharthsarkar/Clyra-Flip/actions/runs/47857614272

### Failed jobs / errors

```
ld.lld: error: undefined symbol: gh_get_nr_vcpus
ld.lld: error: undefined symbol: gh_poll_vcpu_run
ld.lld: error: undefined symbol: gh_proxy_sched_exit
ld.lld: error: undefined symbol: gh_proxy_sched_init
ld.lld: error: undefined symbol: gh_vcpu_create_wq
ld.lld: error: undefined symbol: gh_vcpu_run
ld.lld: error: undefined symbol: gh_vm_supports_proxy_sched
ld.lld: error: undefined symbol: gh_wakeup_all_vcpus
make: *** [Makefile:252: __sub-make] Error 2
make[1]: *** [/home/runner/work/Clyra-Flip/Clyra-Flip/Makefile:252: __sub-make] Error 2
make[2]: *** [/home/runner/work/Clyra-Flip/Clyra-Flip/Makefile:1273: vmlinux] Error 2
make[3]: *** [../scripts/Makefile.vmlinux:37: vmlinux] Error 1
```

---

## Run 47864804748 - 2026-12-07 16:49 UTC (cancelled)

- Commit: `ebc006a7faddfa5523f32de054c3de7724051c51`
- Trigger: workflow_dispatch
- Run: https://github.com/isiddharthsarkar/Clyra-Flip/actions/runs/47864804748

### Failed jobs / errors

```
No error lines captured (run may have been cancelled before failing steps).
```
