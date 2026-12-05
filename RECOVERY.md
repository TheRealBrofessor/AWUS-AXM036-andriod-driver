# RECOVERY.md — Phase Seven / Phase Eight: Recovery & Rollback

**Project:** AWUS036AXM Native Android Driver (MT7921AUN / mt7921u)  
**Prepared by:** Kool Kat Moe D (for Professor)  
**Date:** 2026-12-05

---

## 1. Module Unload Sequence (Reverse Order)

```bash
rmmod mt7921u
rmmod mt7921-common
rmmod mt792x-usb
rmmod mt76-connac-lib
rmmod mt792x-lib
rmmod mt76-usb
rmmod mt76
```

If a module is "in use" (refuses to unload), unload dependent modules first:
- mt7921u must be unloaded before mt7921-common
- mt7921-common before mt792x-usb / mt76-connac-lib
- mt76-usb before mt76

---

## 2. If Driver Fails to Load

| Symptom | Likely Cause | Recovery |
|---------|-------------|----------|
| `insmod: exec format error` | Wrong architecture (not aarch64) | Rebuild with correct toolchain |
| `insmod: invalid module format` | Vermagic mismatch | Rebuild against exact kernel `uname -r` |
| `insmod: unknown symbol` | Unresolved symbols / missing dependency | Load dependencies in correct order |
| `insmod: operation not permitted` | SELinux or module signing | Check `getenforce`, CONFIG_MODULE_SIG |
| `dmesg: firmware load failed` | Firmware not at expected path | Copy firmware to correct Android firmware path |
| `dmesg: USB device not accepted` | USB power or port issue | Try different USB port, check dmesg |
| Module loads but no interface | Driver not binding to device | Verify USB ID 0e8d:7961 matches device |
| Kernel panic / reboot | Incompatible module | Reboot device, remove module from boot scripts |

---

## 3. If Device Boots into Boot Loop

**Do not panic.** The mt7921u modules are out-of-tree and NOT loaded at boot by default.

1. Reboot into recovery (if bootloader unlocked)
2. Or boot safe mode
3. Remove the Magisk module (if installed)
4. Or delete modules from `/data/local/tmp/modules/` or Magisk module path
5. Reboot normally

**Never enable automatic boot-time loading until manual testing succeeds.**

---

## 4. Firmware Removal

Firmware files in `/data/local/tmp/firmware/mediatek/` or Magisk module path can be safely deleted. They are not loaded until a module requests them.

---

## 5. Internal Wi-Fi Preservation

The mt7921u driver binds only to USB device 0e8d:7961. It does not touch the internal Qualcomm Wi-Fi (wlan0). If wlan0 stops working:
1. Unload mt7921u modules (reverse order above)
2. Restart wlan0 via `ifconfig wlan0 up` or Android Wi-Fi settings
3. Reboot if necessary

---

## 6. Emergency Contacts / Escalation

- If device becomes unbootable: use recovery mode, restore from backup
- If kernel panic occurs on module load: note exact dmesg output, remove module, do not reload
- All operations are reversible — no permanent system modifications made

---

Made with ❤️ by Kool Kat Moe D ![anarchy](https://cdn.discordapp.com/emojis/1557959819284054077.webp?size=32)
