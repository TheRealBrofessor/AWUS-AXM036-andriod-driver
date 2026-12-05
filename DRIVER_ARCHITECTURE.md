# DRIVER_ARCHITECTURE.md — Phase Five: Driver Architecture

**Project:** AWUS036AXM Native Android Driver (MT7921AUN / mt7921u)  
**Prepared by:** Kool Kat Moe D (for Professor)  
**Date:** 2026-12-05  
**Depends on:** DEVICE_AUDIT.md, COMPATIBILITY_REPORT.md, BUILD_INSTRUCTIONS.md

---

## 1. Driver Stack Architecture

The mt7921u driver is part of the mt76 driver family. Module loading order (bottom-up):

```
Layer 1: cfg80211       (kernel built-in or module, =m in boston GKI)
Layer 2: mac80211        (=m in boston GKI)
Layer 3: mt76 (core)     (mt76.ko)
Layer 4: mt76-usb        (mt76-usb.ko)
Layer 5: mt792x-lib      (mt792x-lib.ko)
Layer 6: mt76-connac-lib (mt76-connac-lib.ko)
Layer 7: mt792x-usb      (mt792x-usb.ko)
Layer 8: mt7921-common   (mt7921-common.ko)
Layer 9: mt7921u         (mt7921u.ko)  ← binds to 0e8d:7961
```

**Module dependencies (from modinfo on reference kernel 6.18.1):**
- mt7921u → mt76-usb, mt792x-usb, mt7921-common, mt76, mt76-connac-lib, mt792x-lib
- mt7921-common → mt76-connac-lib, mt76, mac80211, mt792x-lib, cfg80211
- mt792x-usb → mt792x-common, mt76-usb
- mt76-usb → mt76
- mt76 → mac80211, cfg80211

---

## 2. Source File Mapping (from astsam/mt7921 backport)

| Module | Source files | Backport path |
|--------|-------------|---------------|
| mt76 (core) | mt76.h, mmio.c, dma.c, mac80211.c, mcu.c, eeprom.c, debugfs.c, agg-rx.c | `mt7921-main/mt76/` |
| mt76-usb | usb.c, usb_trace.c | `mt7921-main/mt76/` |
| mt792x-lib | (part of mt76 core in backport) | `mt7921-main/mt76/` |
| mt76-connac-lib | mt76_connac.h, mt76_connac_mac.c, mt76_connac_mcu.c/h | `mt7921-main/mt76/` |
| mt7921-common | mac.c, mcu.c, main.c, init.c, debugfs.c, trace.c | `mt7921-main/mt76/mt7921/` |
| mt7921u | usb.c, usb_mac.c | `mt7921-main/mt76/mt7921/` |
| mt7921e (PCIe) | pci.c, pci_mac.c, pci_mcu.c | `mt7921-main/mt76/mt7921/` |
| mt7921s (SDIO) | sdio.c, sdio_mac.c, sdio_mcu.c | `mt7921-main/mt76/mt7921/` |

---

## 3. USB Device ID

| Field | Value |
|-------|-------|
| Vendor ID | 0x0e8d (MediaTek Inc. / ALFA) |
| Product ID | 0x7961 |
| Interface class | 0xff (Vendor Specific) |
| Interface subclass | 0xff |
| Interface protocol | 0xff |
| Source | `mt7921-main/mt76/mt7921/usb.c:16` |

Already present in upstream backport — no patch needed for device ID matching.

---

## 4. Firmware Requirements

| Firmware file | Size (reference) | Purpose | Load path |
|---------------|-----------------|---------|-----------|
| `WIFI_RAM_CODE_MT7961_1.bin` | ~800 KB | Wi-Fi RAM code (main device firmware) | `/lib/firmware/mediatek/` (Linux), Android path TBD |
| `WIFI_MT7961_patch_mcu_1_2_hdr.bin` | ~100 KB | MCU patch | `/lib/firmware/mediatek/` (Linux), Android path TBD |

**Android firmware loader:** Kernel `request_firmware()` searches Android-specific paths. Exact path for boston is UNKNOWN — candidates:
- `/vendor/firmware/mediatek/`
- `/etc/firmware/mediatek/`
- `/firmware/mediatek/`
- `/system/etc/firmware/mediatek/`

Must be verified on the real device before first insmod.

---

## 5. Android Integration Points

| Component | Integration method |
|-----------|-------------------|
| Wireless interface | `wlan1` (expected; internal Wi-Fi is `wlan0`) |
| cfg80211 | Already present (=m) in boston GKI |
| mac80211 | Already present (=m) in boston GKI |
| USB host | Already present (CONFIG_USB_OTG=y, CONFIG_USB_XHCI_HCD=y) |
| Firmware loader | `request_firmware()` — Android-specific paths |
| Module loading | `insmod` from root shell (Termux native, not proot) |
| Network config | `ip` / `iw` / `wpa_supplicant` from Termux or Android system |

---

## 6. Bluetooth (Secondary Objective)

MT7921 chips integrate Bluetooth. The backport's firmware directory includes `BT_RAM_CODE_MT7961_1_2_hdr.bin`. Bluetooth support would require:
- `btmtk` or similar Bluetooth driver (not in mt76 backport)
- HCI UART/USB binding
- Android Bluetooth stack integration

**Status:** Not implemented in this phase. Wi-Fi is the primary objective.

---

## 7. Build Outputs

| Output | Path | Description |
|--------|------|-------------|
| mt76.ko | `modules/mt76.ko` | Core mt76 module |
| mt76-usb.ko | `modules/mt76-usb.ko` | USB helper |
| mt792x-lib.ko | `modules/mt792x-lib.ko` | MT792x common library |
| mt76-connac-lib.ko | `modules/mt76-connac-lib.ko` | Connac2 library |
| mt792x-usb.ko | `modules/mt792x-usb.ko` | MT792x USB code |
| mt7921-common.ko | `modules/mt7921-common.ko` | MT7921 common |
| mt7921u.ko | `modules/mt7921u.ko` | MT7921U USB driver (binds to hardware) |
| WIFI_RAM_CODE_MT7961_1.bin | `firmware/mediatek/` | Wi-Fi firmware |
| WIFI_MT7961_patch_mcu_1_2_hdr.bin | `firmware/mediatek/` | MCU patch |

---

## 8. Loading Script (Dependency-Aware)

```bash
#!/system/bin/sh
# Load order: bottom-up
insmod /data/local/tmp/modules/mt76.ko
insmod /data/local/tmp/modules/mt76-usb.ko
insmod /data/local/tmp/modules/mt792x-lib.ko
insmod /data/local/tmp/modules/mt76-connac-lib.ko
insmod /data/local/tmp/modules/mt792x-usb.ko
insmod /data/local/tmp/modules/mt7921-common.ko
insmod /data/local/tmp/modules/mt7921u.ko
# Verify: dmesg | tail -20 ; ip link show
```

Unloading is reverse order (mt7921u first, mt76 last).

---

## 9. No-Kernel-Modification Guarantee

- Android kernel source tree is NOT modified
- All modules built out-of-tree
- No existing vendor wireless drivers overwritten
- No boot partitions touched
- No SELinux changes
- Reversible: `rmmod` in reverse order removes all modules

---

## 10. Known Risks

| Risk | Mitigation |
|------|------------|
| 5.10 API incompatibilities with backport (targets 5.15+) | Apply PATCH-004 based on actual build errors |
| Module vermagic mismatch | Build against exact 5.10.240 kernel build |
| SELinux blocking module load | Verify on real device; may require policy adjustment (authorization needed) |
| Firmware path not found | Test all candidate paths on real device |
| USB power management issues | Monitor dmesg for USB disconnect/reset |

---

Made with ❤️ by Kool Kat Moe D ![anarchy](https://cdn.discordapp.com/emojis/1557959819284054077.webp?size=32)
