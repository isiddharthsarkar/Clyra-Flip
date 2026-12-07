# Clyra-Flip Kernel Build Guide — Ubuntu 26.04.1

Build the Linux 6.6.192 "Clyra-Flip" kernel and create a flashable AnyKernel3 zip on Ubuntu 26.04.1. The resulting zip auto-detects device (ruan/dizi) at flash time — just flash and reboot, no choices needed.

---

## What You'll Build

| Item | Value |
|------|-------|
| Kernel | Linux 6.6.192-Clyra-Flip |
| Kernel name | Clyra-Flip |
| Devices | ruan (Redmi Pad Pro 5G / POCO Pad 5G), dizi (Redmi Pad Pro WiFi / POCO Pad WiFi) |
| Android version | 17 (GKI 4.0) only |
| Build combinations | 2 (ruan × android17, dizi × android17) |
| Compiler | AOSP clang-r416183b |
| Cross toolchain | aarch64-linux-gnu-, arm-linux-gnueabi- |
| Output | Flashable zips: `clyra-flip-kernel-ruan-android17-6.6.192-Clyra-Flip.zip` and `clyra-flip-kernel-dizi-android17-6.6.192-Clyra-Flip.zip` |

---

## Step 1 — Update Ubuntu and Install Build Dependencies

```sh
# Update package lists
sudo apt-get update

# Install all required build tools and cross-compilers
sudo apt-get install -y \
    build-essential \
    git \
    curl \
    wget \
    bc \
    bison \
    flex \
    libssl-dev \
    libncurses5-dev \
    libncursesw5-dev \
    xz-utils \
    tar \
    gzip \
    unzip \
    zip \
    python3 \
    python3-pip \
    aarch64-linux-gnu-gcc \
    arm-linux-gnueabi-gcc \
    rsync \
    file \
    make \
    gcc \
    clang \
    llvm \
    lld
```

Verify the cross compilers are installed:

```sh
which aarch64-linux-gnu-gcc arm-linux-gnueabi-gcc
```

Expected output:

```
/usr/bin/aarch64-linux-gnu-gcc
/usr/bin/arm-linux-gnueabi-gcc
```

Also verify standard tools:

```sh
which make gcc clang zip unzip
```

---

## Step 2 — Clone the Clyra-Flip Repository

```sh
# Clone the repo (shallow clone — faster, avoids connection resets)
git clone --depth 1 --filter=blob:none https://github.com/isiddharthsarkar/Clyra-Flip.git
cd Clyra-Flip
```

---

## Step 3 — Download AOSP clang-r416183b

The kernel **must** be built with clang-r416183b for KMI compatibility (stock vendor modules require matching symbol CRCs). Ubuntu's `clang` package is a different version and won't work.

```sh
# Create a tools directory
mkdir -p ~/clyra-tools
cd ~/clyra-tools

# Download clang-r416183b from Google's Android CI
wget https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86/+archive/refs/tags/clang-r416183b.tar.gz

# Extract
tar -xzf clang-r416183b.tar.gz

# Verify clang works
~/clyra-tools/clang-r416183b/bin/clang --version
```

You should see output like:

```
clang version 14.0.6 (...)
```

If the direct archive URL is unavailable, clone the prebuilts repo instead:

```sh
git clone --depth 1 https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86 ~/clyra-tools/clang-prebuilts
cd ~/clyra-tools/clang-prebuilts
git checkout clang-r416183b
```

---

## Step 4 — Build Kernel for Each Device

Build each device for Android 17. Each build produces a separate output directory:

```sh
cd ~/Clyra-Flip
CLANG_DIR=~/clyra-tools/clang-r416183b

# Build for ruan (Redmi Pad Pro 5G / POCO Pad 5G)
./build.sh $CLANG_DIR ruan android17

# Build for dizi (Redmi Pad Pro WiFi / POCO Pad WiFi)
./build.sh $CLANG_DIR dizi android17
```

### Verify Build Output

```sh
# Check that Image files exist
ls -la out-ruan66.android17/arch/arm64/boot/Image
ls -la out-dizi66.android17/arch/arm64/boot/Image

# Check DTBs exist
ls -la out-ruan66.android17/arch/arm64/boot/dts/vendor/qcom/*.dtb
ls -la out-dizi66.android17/arch/arm64/boot/dts/vendor/qcom/*.dtb
```

Expected kernel release: `6.6.192-Clyra-Flip`

```sh
cat out-ruan66.android17/include/config/kernel.release
```

---

## Step 5 — Package the Flashable Zip

Run the packager from the repo root. It looks for `out-*` directories in the current directory.

```sh
cd ~/Clyra-Flip
./flashable/package.sh .
```

This creates device-specific zips:

```
clyra-flip-kernel-ruan-android17-6.6.192-Clyra-Flip-<timestamp>.zip
clyra-flip-kernel-dizi-android17-6.6.192-Clyra-Flip-<timestamp>.zip
```

Each zip contains:
- `Image.<device>.android17`
- `dtb/*.dtb`
- `anykernel.sh` — auto-detecting installer

Verify the zip contents:

```sh
unzip -l clyra-flip-kernel-ruan-android17-6.6.192-Clyra-Flip-*.zip | head -30
```

---

## Step 6 — Flash on Your Device

### Prerequisites

- Unlocked bootloader on your Xiaomi Redmi Pad Pro / POCO Pad
- TWRP or OrangeFox recovery installed
- Full backup of your current boot image (just in case)

### Flash

```sh
# Copy the zip to your tablet's internal storage
adb push clyra-flip-kernel-ruan-android17-6.6.192-Clyra-Flip-*.zip /sdcard/

# Reboot to recovery
adb reboot recovery
```

Then in TWRP/OrangeFox recovery:

1. **Install** → select the Clyra-Flip zip for your device
2. Swipe to flash
3. **Reboot** to system

### What Happens During Flash

`anykernel.sh` automatically:

1. Detects your device (`ro.product.device` → ruan or dizi)
2. Selects the matching `Image.<device>.android17`
3. Flashes to the active boot slot (detects A/B slot from `/proc/bootconfig`)
4. Preserves the original RAMDISK

**No choices needed — just flash and reboot.**

---

## One-Liner Summary

```sh
# Install deps
sudo apt-get update && sudo apt-get install -y build-essential git curl wget \
    bc bison flex libssl-dev libncurses5-dev libncursesw5-dev xz-utils \
    tar gzip unzip zip python3 python3-pip aarch64-linux-gnu-gcc \
    arm-linux-gnueabi-gcc rsync file make gcc clang llvm lld

# Download clang
mkdir -p ~/clyra-tools && cd ~/clyra-tools
wget https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86/+archive/refs/tags/clang-r416183b.tar.gz
tar -xzf clang-r416183b.tar.gz

# Clone repo (shallow clone — faster, avoids connection resets)
git clone --depth 1 --filter=blob:none https://github.com/isiddharthsarkar/Clyra-Flip.git
cd Clyra-Flip

# Build for ruan and dizi
CLANG_DIR=~/clyra-tools/clang-r416183b
./build.sh $CLANG_DIR ruan android17
./build.sh $CLANG_DIR dizi android17

# Package flashable zips
./flashable/package.sh .

# Flash
adb push clyra-flip-kernel-*-android17-6.6.192-Clyra-Flip-*.zip /sdcard/
adb reboot recovery
```

---

## Troubleshooting on Ubuntu 26.04.1

| Problem | Solution |
|---------|----------|
| `aarch64-linux-gnu-gcc: command not found` | Install: `sudo apt-get install aarch64-linux-gnu-gcc arm-linux-gnueabi-gcc` |
| `clang not found` or wrong version | Use clang-r416183b from `~/clyra-tools/clang-r416183b/bin/clang`, not Ubuntu's clang |
| `permission denied` on build | Make sure `build.sh` is executable: `chmod +x build.sh` |
| No output directories | Check that `build.sh` completed without errors for each device |
| Zip doesn't detect device | Ensure you're in TWRP/OrangeFox recovery; `getprop` must work |
| Bootloop after flash | Restore stock boot.img: `fastboot flash boot stock-boot.img` |
| `zip` command not found | Install: `sudo apt-get install zip` |

---

## Files Created on Ubuntu

| Path | Description |
|------|-------------|
| `~/clyra-tools/clang-r416183b/` | AOSP clang-r416183b compiler |
| `~/Clyra-Flip/` | Kernel source tree |
| `out-ruan66.android17/` | ruan build output |
| `out-dizi66.android17/` | dizi build output |
| `clyra-flip-kernel-ruan-android17-6.6.192-Clyra-Flip-*.zip` | ruan flashable zip |
| `clyra-flip-kernel-dizi-android17-6.6.192-Clyra-Flip-*.zip` | dizi flashable zip |

---

## Support

- Repository: https://github.com/isiddharthsarkar/Clyra-Flip
- Issues: https://github.com/isiddharthsarkar/Clyra-Flip/issues
