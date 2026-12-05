# BUILD_INSTRUCTIONS.md — Phases Four & Five: Build Environment & Driver Implementation

**Project:** AWUS036AXM Native Android Driver (MT7921AUN / mt7921u)  
**Prepared by:** Kool Kat Moe D (for Professor)  
**Date:** 2026-12-05  
**Depends on:** DEVICE_AUDIT.md, COMPATIBILITY_REPORT.md

---

## 1. Build Environment Reality

| Factor | Status | Detail |
|--------|--------|--------|
| Execution context | Termux proot-distro Debian 13 | NOT the native Android shell |
| Visible kernel | Linux 6.17.0-PRoot-Distro | Proot-emulated, NOT the Android host kernel |
| Real Android kernel | Linux 5.10.240 GKI | From Motorola kernel-msm tag MMI-V1UBS35H.97-24-16 |
| Real root | No (fake proot root, uid=0, CapEff=0) | Cannot load modules into real kernel from proot |
| USB access | No (no USB passthrough in proot) | Cannot verify 0e8d:7961 physically from proot |
| apt | Broken (libapt-private.so.0.0 missing) | Cannot apt-install bc/dtc/etc. |
| Termux pkg | Blocked as root | `pkg install bc` refused |
| Native RAM | ~357 MB free | Tight for kernel builds |
| Swap | ~2.5 GB free | Available |
| Storage | ~124 GB available (/ and /sdcard) | Sufficient |

**Conclusion:** Native compilation on the device is possible but constrained. Cross-compilation from an external Linux ARM64 host is recommended for the kernel build; device-side compilation can work for smaller module builds if bc/dtc are obtained.

---

## 2. Toolchain

| Tool | Path | Purpose |
|------|------|---------|
| clang | /usr/bin/clang 19.1.7 | Primary GKI compiler (Android kernels use clang) |
| aarch64-linux-gnu-gcc-14 | /usr/bin/aarch64-linux-gnu-gcc-14 | Cross compiler for Linux aarch64 |
| aarch64-linux-android-gcc | /data/data/com.termux/files/usr/bin/aarch64-linux-android-gcc | Termux Android cross-compiler |
| gcc (Debian host) | /usr/bin/gcc 14.2.0 | Host tools (not for kernel target) |
| make | /usr/bin/make 4.4.1 | Build driver |
| openssl | OpenSSL 3.5.6 | Module signing keys (if needed) |
| bc | **MISSING** | Required by kernel build system |
| dtc | **MISSING** | Required for device tree (not needed for module-only build) |
| git | /usr/bin/git 2.47.3 | Source management (HTTPS broken — use wget tarballs) |
| wget | /data/data/com.termux/files/usr/bin/wget | Source download (HTTPS works) |
| curl | Broken (libcurl.so.4 missing) | Do not use |

**Cross-compilation variables for Android GKI 5.10.240 (arm64):**
```bash
export ARCH=arm64
export CROSS_COMPILE=aarch64-linux-gnu-    # or aarch64-linux-android-
export CC=clang
export CLANG_TRIPLE=aarch64-linux-gnu-
```

---

## 3. Source Layout

```
/root/hermes-agent/awus036axm-android/
├── src/
│   ├── kernel-msm-MMI-V1UBS35H.97-24-16/   # Motorola kernel 5.10.240 source
│   └── mt7921-main/                        # astsam/mt7921 backport source (mt76 framework)
├── patches/                                # Backport patches (5.18→5.10)
├── firmware/                               # MT7961 firmware binaries
├── configs/                                # Extracted kernel configs
├── scripts/                                # Build and test scripts
├── modules/                                # Compiled .ko files
├── magisk/                                 # Magisk module staging
├── tests/                                  # Test results
├── logs/                                   # Build/dmesg logs
├── docs/                                   # Documentation
└── artifacts/                              # Final packages (zip, checksums)
```

---

## 4. Kernel Configuration (Verified from Source)

The boston device uses GKI config assembled from:
- `arch/arm64/configs/gki_defconfig` (base)
- `arch/arm64/configs/vendor/parrot_GKI.config` (board fragment — `ro.board.platform: [parrot]`)
- `kernel/configs/android-base.config`
- `kernel/configs/android-recommended.config`
- `arch/arm64/configs/vendor/ext_config/moto-parrot-boston.config`

**Verified symbols:**
- CONFIG_MODULES=y, CONFIG_MODVERSIONS=y
- CONFIG_MODULE_SIG: NOT SET (no signing enforcement)
- CONFIG_MODULE_SIG_FORCE: NOT SET
- CONFIG_CFG80211=m, CONFIG_MAC80211=m
- CONFIG_USB_OTG=y, CONFIG_USB_XHCI_HCD=y
- CONFIG_WLAN_VENDOR_MEDIATEK: NOT SET (must be enabled for mt76)
- **No mt76/mt7921 source exists** in the 5.10.240 tree

**Required new symbols (added via backport):**
- CONFIG_MT76_CORE=m, CONFIG_MT76_USB=m
- CONFIG_MT76_CONNAC_LIB=m, CONFIG_MT7921_COMMON=m
- CONFIG_MT7921U=m, CONFIG_MT792x_LIB=m

---

## 5. Backport Requirement

mt7921u USB support was added to mainline Linux in **5.18**. The device kernel is **5.10.240**. The mt76/mt7921 driver must be backported from the `astsam/mt7921` repository (5.18.19 backported to 5.15/5.16) and further adapted to 5.10.

**Backport source:** `src/mt7921-main/` (downloaded from https://github.com/astsam/mt7921)
**USB ID confirmed:** `0x0e8d, 0x7961` in `mt76/mt7921/usb.c:16`
**Firmware:** `mediatek/WIFI_RAM_CODE_MT7961_1.bin`, `mediatek/WIFI_MT7961_patch_mcu_1_2_hdr.bin`

**Modules to build (dependency order):**
1. mt76 (core)
2. mt76-usb
3. mt792x-lib
4. mt76-connac-lib
5. mt792x-usb
6. mt7921-common
7. mt7921u

---

## 6. Build Steps

### 6.1 Prerequisites (must be resolved before build)
- Install `bc` (kernel build arithmetic) — apt blocked, pkg blocked as root; obtain via alternative
- Install `dtc` if device tree compilation needed
- Extract full kernel config (`.config`) from the 5.10.240 source
- Generate `Module.symvers` (required by CONFIG_MODVERSIONS=y)

### 6.2 Configure kernel
```bash
cd src/kernel-msm-MMI-V1UBS35H.97-24-16
make ARCH=arm64 gki_defconfig
# Merge parrot_GKI.config + android-base.config + android-recommended.config
# Enable: CONFIG_MT76_CORE, CONFIG_MT76_USB, CONFIG_MT76_CONNAC_LIB,
#         CONFIG_MT7921_COMMON, CONFIG_MT7921U, CONFIG_WLAN_VENDOR_MEDIATEK
make ARCH=arm64 olddefconfig
```

### 6.3 Prepare kernel for module builds
```bash
make ARCH=arm64 modules_prepare
```
This generates headers and Module.symvers needed for out-of-tree module builds.

### 6.4 Copy backport source into kernel tree
```bash
# Copy mt76 backport into drivers/net/wireless/mediatek/mt76/
# Adapt Kconfig and Makefiles for 5.10 build system
# Apply patches from patches/ directory
```

### 6.5 Build modules
```bash
make ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- CC=clang \
     M=drivers/net/wireless/mediatek/mt76 modules
```

### 6.6 Output
Compiled `.ko` files go to `modules/` directory. Firmware goes to `firmware/`.

---

## 7. Known Build Blockers (Documented)

| Blocker | Impact | Workaround |
|---------|--------|------------|
| bc missing | Kernel build system arithmetic fails | Install via alternative or cross-compile externally |
| dtc missing | Device tree compilation fails | Not needed for module-only build |
| apt broken | Cannot apt-install missing deps | Download .deb directly or use external host |
| Proot kernel ≠ Android kernel | Cannot test modules in proot | Build here, test on real Android device |
| No USB in proot | Cannot verify 0e8d:7961 physically | Test on real device with adapter plugged in |
| Fake root | Cannot insmod into real kernel from proot | Transfer modules to native Android shell for loading |

---

## 8. Cross-Compilation on External Host (Recommended)

If device-side compilation proves infeasible, use an external Linux x86_64 or ARM64 host:

```bash
# Install toolchain (Android NDK or Google kernel build tools)
# Clone kernel source
# Configure with gki_defconfig + parrot_GKI.config + MediaTek symbols
# make ARCH=arm64 CROSS_COMPILE=aarch64-linux-android- CC=clang modules_prepare
# Copy mt76 backport into kernel tree
# make ARCH=arm64 CROSS_COMPILE=aarch64-linux-android- CC=clang M=... modules
# Transfer .ko files + firmware to device via /sdcard or adb
```

---

## 9. Verification Checklist (Pre-Load)

Before loading any module on the real device:
- [ ] ELF architecture is aarch64 (`readelf -h module.ko`)
- [ ] vermagic matches `uname -r` of real Android kernel
- [ ] All symbols resolved (check against Module.symvers)
- [ ] Module dependencies in correct order
- [ ] Firmware files present at Android firmware path
- [ ] Signature requirements satisfied (or not enforced)
- [ ] Rollback instructions prepared (rmmod sequence)

**Authorization required before first insmod** (per safety restrictions).

---

Made with ❤️ by Kool Kat Moe D ![anarchy](https://cdn.discordapp.com/emojis/1557959819284054077.webp?size=32)
