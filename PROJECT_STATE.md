# PROJECT_STATE.md — Persistent Project State

**Project:** AWUS036AXM Native Android Driver (MT7921AUN / mt7921u)  
**Prepared by:** Kool Kat Moe D (for Professor)  
**Date:** 2026-12-05  
**Status:** PHASE ONE COMPLETE, PHASE TWO COMPLETE, PHASE THREE PARTIAL, PHASES FOUR-FIVE IN PROGRESS

---

## 1. Current Phase

**Phase Five (Driver Implementation)** — Source preparation complete, compilation blocked by missing host tools (flex, bison, bc) in proot environment. External cross-compilation host required.

---

## 2. Completed Work

| Phase | Item | Status | Location |
|-------|------|--------|----------|
| Phase One | Device audit | COMPLETE | DEVICE_AUDIT.md |
| Phase Two | Compatibility analysis | COMPLETE | COMPATIBILITY_REPORT.md |
| Phase Three | Kernel source acquired | COMPLETE | `src/kernel-msm-MMI-V1UBS35H.97-24-16/` |
| Phase Three | Backport source acquired | COMPLETE | `src/mt7921-main/` |
| Phase Three | Firmware acquired | COMPLETE | `firmware/mediatek/` |
| Phase Four | Build workspace | COMPLETE | `awus036axm-android/` |
| Phase Four | Build instructions | COMPLETE | BUILD_INSTRUCTIONS.md |
| Phase Five | Driver architecture | COMPLETE | DRIVER_ARCHITECTURE.md |
| Phase Five | Patch log | COMPLETE | PATCH_LOG.md |
| Phase Five | Build script | COMPLETE | scripts/build-modules.sh |
| Phase Five | Load script | COMPLETE | scripts/load-modules.sh |
| Phase Five | Config fragment | COMPLETE | configs/boston-mt76.fragment |
| Phase Seven | Test results template | COMPLETE | TEST_RESULTS.md |
| Phase Seven | Recovery plan | COMPLETE | RECOVERY.md |
| Firmware | SHA-256 checksums | COMPLETE | artifacts/firmware-sha256.txt |

---

## 3. Key Findings

| Fact | Value |
|------|-------|
| Device | Motorola moto g stylus 5G 2024 (boston, XT2419-1) |
| Android | 15, SDK 35, Build V1UBS35H.97-24-19 |
| SoC | Qualcomm Snapdragon 6 Gen 1 (SM6450) |
| Real kernel | Linux 5.10.240 GKI (Motorola tag MMI-V1UBS35H.97-24-16, commit 51dd932) |
| Proot kernel | Linux 6.17.0-PRoot-Distro (NOT the real kernel) |
| CONFIG_MODVERSIONS | y |
| CONFIG_MODULE_SIG | Not set |
| CFG80211/mac80211 | =m (available) |
| WLAN_VENDOR_MEDIATEK | Not set |
| mt7921u source in kernel | ABSENT (added in Linux 5.18) |
| USB ID 0e8d:7961 | Present in backport usb.c:16 |
| Firmware | WIFI_RAM_CODE_MT7961_1.bin + WIFI_MT7961_patch_mcu_1_2_hdr.bin |
| Required approach | Out-of-tree modules, backported from 5.18 to 5.10, cross-compiled externally |

---

## 4. Blockers

| Blocker | Impact | Resolution needed |
|---------|--------|-------------------|
| Missing host tools: flex, bison, bc, dtc | Cannot configure/build kernel on device | External Linux host with these tools |
| apt broken in proot | Cannot apt-install missing tools | Download .deb or use external host |
| Termux pkg blocked as root | Cannot pkg install bc | Alternative installation needed |
| No USB passthrough in proot | Cannot verify 0e8d:7961 physically | Test on native Android shell |
| Fake proot root | Cannot load modules into real kernel | Use native Termux / adb shell |
| Real kernel not visible from proot | Cannot verify running config | Use kernel source from Motorola |
| No Module.symvers | MODVERSIONS builds will fail | Generate via modules_prepare on external host |

---

## 5. Next Steps (Ordered)

1. **External host:** Set up Linux build environment with flex, bison, bc, dtc, clang, aarch64 cross-toolchain
2. **External host:** Configure kernel 5.10.240 with gki_defconfig + parrot_GKI.config + boston-mt76.fragment
3. **External host:** Run modules_prepare to generate Module.symvers
4. **External host:** Build mt76/mt7921 backport as out-of-tree modules
5. **Device:** Transfer .ko files + firmware to /data/local/tmp/
6. **Device:** Request authorization before first insmod
7. **Device:** Load modules, verify interface, test connectivity
8. **Device:** If successful, create Magisk module package
9. **All phases:** Write TEST_RESULTS.md with actual evidence

---

## 6. File Inventory

```
/root/hermes-agent/
├── DEVICE_AUDIT.md
├── COMPATIBILITY_REPORT.md
├── awus036axm-android/
│   ├── BUILD_INSTRUCTIONS.md
│   ├── DRIVER_ARCHITECTURE.md
│   ├── PATCH_LOG.md
│   ├── TEST_RESULTS.md
│   ├── RECOVERY.md
│   ├── PROJECT_STATE.md
│   ├── configs/
│   │   └── boston-mt76.fragment
│   ├── firmware/
│   │   └── mediatek/
│   │       ├── WIFI_RAM_CODE_MT7961_1.bin
│   │       └── WIFI_MT7961_patch_mcu_1_2_hdr.bin
│   ├── scripts/
│   │   ├── build-modules.sh
│   │   └── load-modules.sh
│   ├── artifacts/
│   │   └── firmware-sha256.txt
│   ├── src/
│   │   ├── kernel-msm-MMI-V1UBS35H.97-24-16/   (183 MB kernel source)
│   │   └── mt7921-main/                          (mt76 backport source)
│   ├── modules/                                   (compiled .ko — pending build)
│   ├── magisk/                                    (pending)
│   ├── tests/                                     (pending)
│   ├── logs/                                      (pending)
│   └── docs/                                      (pending)
```

---

## 7. Source Attribution

| Component | Source | License |
|-----------|--------|---------|
| Motorola kernel 5.10.240 | github.com/MotorolaMobilityLLC/kernel-msm (tag MMI-V1UBS35H.97-24-16, commit 51dd932) | GPL v2 |
| mt76/mt7921 backport | github.com/astsam/mt7921 | GPL v2 / ISC |
| Firmware WIFI_RAM_CODE_MT7961_1.bin | git.kernel.org linux-firmware.git | Proprietary (MediaTek) |
| Firmware WIFI_MT7961_patch_mcu_1_2_hdr.bin | git.kernel.org linux-firmware.git | Proprietary (MediaTek) |
| mt7921u driver (upstream) | torvalds/linux drivers/net/wireless/mediatek/mt76/mt7921/ | GPL v2 |

---

Made with ❤️ by Kool Kat Moe D ![anarchy](https://cdn.discordapp.com/emojis/1557959819284054077.webp?size=32)
