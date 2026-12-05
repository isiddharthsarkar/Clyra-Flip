# Clyra-Flip Kernel — Build & Flashable Zip Guide

Build the Linux 6.6.192 "Clyra-Flip" kernel on your own Linux machine and package it into a flashable AnyKernel3 zip for **ruan (Redmi Pad Pro 5G / POCO Pad 5G)** and **dizi (Redmi Pad Pro WiFi / POCO Pad WiFi)** on Android 17 — auto-detecting device at flash time. Just flash and reboot, no choices needed.

---

## Overview

| Item | Value |
|------|-------|
| Kernel | Linux 6.6.192-Clyra-Flip |
| Kernel name | Clyra-Flip |
| Devices | ruan (Redmi Pad Pro 5G / POCO Pad 5G), dizi (Redmi Pad Pro WiFi / POCO Pad WiFi) |
| Android version | 17 (GKI 4.0) only |
| Build combinations | 2 (ruan × android17, dizi × android17) |
| Compiler | AOSP clang-r416183b |
| Cross toolchain | aarch64-linux-gnu-, arm-linux-gnueabi- |
| Boot image header | v3 |
| Flash method | AnyKernel3 zip via TWRP / OrangeFox |
| Zip behavior | Auto-detects device at flash time |

---

## How the Flashable Zip Works

The zip contains 2 kernel images:

```
Image.ruan.android17
Image.dizi.android17
dtb/*.dtb
anykernel.sh
```

At flash time, `anykernel.sh`:
1. Detects the device (`ro.product.device`, `ro.build.product`, or device-tree)
2. Selects the matching `Image.<device>.android17`
3. Flashes it to the active boot slot

**User experience:** Copy zip → reboot to recovery → install → swipe → reboot. No choices.

---

## Step 1 — Install Build Dependencies

**Debian/Ubuntu:**
```sh
sudo apt-get update
sudo apt-get install -y build-essential git curl wget bc bison flex \
    libssl-dev libncurses5-dev libncursesw5-dev xz-utils tar gzip \
    unzip zip python3 python3-pip aarch64-linux-gnu-gcc \
    arm-linux-gnueabi-gcc rsync file
```

**Fedora/RHEL:**
```sh
sudo dnf install -y @development-tools git curl wget bc bison flex \
    openssl-devel ncurses-devel xz tar gzip unzip zip python3 \
    aarch64-linux-gnu-gcc arm-linux-gnueabi-gcc rsync file
```

Verify: `which aarch64-linux-gnu-gcc arm-linux-gnueabi-gcc`

---

## Step 2 — Clone the Repo

```sh
# Shallow clone — faster, avoids connection resets on large repos
git clone --depth 1 --filter=blob:none https://github.com/isiddharthsarkar/Clyra-Flip.git
cd Clyra-Flip
```

---

## Step 3 — Download AOSP clang-r416183b

Required for KMI compatibility (stock vendor modules need matching symbol CRCs).

```sh
cd ~
wget https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86/+archive/refs/tags/clang-r416183b.tar.gz
tar -xzf clang-r416183b.tar.gz
~/clang-r416183b/bin/clang --version
```

---

## Step 4 — Build Kernel for Each Device

Build each device for Android 17. Each build produces a separate output directory:

```sh
CLANG_DIR=~/clang-r416183b

# ruan (Redmi Pad Pro 5G / POCO Pad 5G)
./build.sh $CLANG_DIR ruan android17   # -> out-ruan66.android17

# dizi (Redmi Pad Pro WiFi / POCO Pad WiFi)
./build.sh $CLANG_DIR dizi android17   # -> out-dizi66.android17
```

Verify at least one build succeeded:

```sh
ls -la out-ruan66.android17/arch/arm64/boot/Image
ls -la out-ruan66.android17/arch/arm64/boot/dts/vendor/qcom/*.dtb
```

---

## Step 5 — Package the Flashable Zip

Run the packager from the repo root:

```sh
./flashable/package.sh .
```

This creates device-specific zips:

```
clyra-flip-kernel-ruan-android17-6.6.192-Clyra-Flip-<timestamp>.zip
clyra-flip-kernel-dizi-android17-6.6.192-Clyra-Flip-<timestamp>.zip
```

---

## Step 6 — Flash on Your Device

1. Copy the Clyra-Flip zip for your device to your tablet's internal storage
2. Reboot to TWRP/OrangeFox recovery: `adb reboot recovery`
3. **Install** → select the zip → swipe to flash
4. Reboot to system

`anykernel.sh` auto-detects:
- **Device**: ruan → flashes `Image.ruan.android17`
- **Device**: dizi → flashes `Image.dizi.android17`

No choices needed — just flash and reboot.

---

## Quick Reference

```sh
# Build for ruan
CLANG_DIR=~/clang-r416183b
./build.sh $CLANG_DIR ruan android17

# Build for dizi
./build.sh $CLANG_DIR dizi android17

# Package flashable zips
./flashable/package.sh .

# Result: clyra-flip-kernel-<device>-android17-6.6.192-Clyra-Flip-<timestamp>.zip
```

---

## Troubleshooting

| Problem | Solution |
|---------|----------|
| `clang not found` | Set `CLANG_DIR` to the clang-r416183b directory containing `bin/clang` |
| `aarch64-linux-gnu-gcc: command not found` | Install `aarch64-linux-gnu-gcc` package |
| No build dirs found by package.sh | Make sure you built for ruan and/or dizi; output dirs are `out-<dev>66.android17` |
| Zip doesn't detect device | Make sure you're in TWRP/OrangeFox recovery; `getprop` must work |
| Bootloop after flash | Restore stock boot.img via fastboot: `fastboot flash boot stock-boot.img` |

---

## Repository

- Repository: https://github.com/isiddharthsarkar/Clyra-Flip
- Issues: https://github.com/isiddharthsarkar/Clyra-Flip/issues
