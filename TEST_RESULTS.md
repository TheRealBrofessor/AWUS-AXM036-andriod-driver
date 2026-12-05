# TEST_RESULTS.md — Phase Seven: Controlled Testing

**Project:** AWUS036AXM Native Android Driver (MT7921AUN / mt7921u)  
**Prepared by:** Kool Kat Moe D (for Professor)  
**Date:** 2026-12-05  
**Status:** NO TESTS PERFORMED YET — pre-loading authorization required

---

## 1. Pre-Load Verification Checklist

| Check | Status | Method |
|-------|--------|--------|
| ELF architecture = aarch64 | PENDING | `readelf -h module.ko` |
| vermagic matches real kernel `uname -r` | PENDING | `modinfo` vs `uname -r` |
| All symbols resolved | PENDING | Check against Module.symvers |
| Module dependencies correct | PENDING | `modinfo depends` |
| Signature requirements satisfied | PENDING | CONFIG_MODULE_SIG not set |
| Firmware files available | PENDING | Verify at Android firmware path |
| Rollback instructions prepared | PENDING | rmmod sequence documented |

**Authorization required before first insmod.**

---

## 2. Test Sequence (Ordered)

| # | Test | Status | Evidence |
|---|------|--------|----------|
| 1 | USB enumeration (0e8d:7961) | PENDING | `lsusb` on native Android shell |
| 2 | Driver binding (mt7921u probes device) | PENDING | `dmesg | grep mt7921u` |
| 3 | Firmware initialization | PENDING | `dmesg | grep -i firmware` |
| 4 | Wireless PHY registration | PENDING | `iw list` / `iw phy` |
| 5 | Network interface creation (wlan1) | PENDING | `ip link show` |
| 6 | Interface stability | PENDING | `ip link` over time |
| 7 | Network scanning | PENDING | `iw dev wlan1 scan` |
| 8 | Connection to authorized test network | PENDING | `wpa_supplicant` + `dhcpcd` |
| 9 | DHCP and IP connectivity | PENDING | `ping` / `curl` |
| 10 | Data transfer | PENDING | `iperf3` or large file transfer |
| 11 | Disconnect/reconnect behavior | PENDING | Cycle wpa_supplicant |
| 12 | USB power stability | PENDING | `dmesg` for USB resets |
| 13 | Compatibility with internal Wi-Fi (wlan0) | PENDING | Both interfaces up simultaneously |
| 14 | Accessibility from Termux | PENDING | `ip` / `iw` from Termux |
| 15 | Accessibility from Debian proot | PENDING | `ip` / `iw` from proot |
| 16 | Monitor mode (authorized lab only) | PENDING | `iw dev wlan1 interface add mon0 type monitor` |
| 17 | Packet injection (authorized lab only) | PENDING | `aireplay-ng --test` |
| 18 | 6 GHz functionality | PENDING | `iw list` bands / scan 6 GHz |

**Do NOT claim monitor mode, packet injection, or 6 GHz unless independently validated.**

---

## 3. Kernel Log Capture

Before each test:
```
dmesg -c > logs/before-test-N.log
```

After each test:
```
dmesg > logs/after-test-N.log
diff logs/before-test-N.log logs/after-test-N.log > logs/diff-test-N.log
```

---

## 4. Results (To Be Filled After Authorization)

No modules have been loaded into the real Android kernel yet. All test results are PENDING.

---

## 5. Monitor Mode / 6 GHz / Packet Injection

| Capability | Claimed? | Validated? | Evidence |
|------------|----------|------------|----------|
| Monitor mode | NO | NO | Not tested |
| Packet injection | NO | NO | Not tested |
| 6 GHz | NO | NO | Not tested |

Per project rules: do not claim these unless independently validated in an isolated authorized wireless lab.

---

Made with ❤️ by Kool Kat Moe D ![anarchy](https://cdn.discordapp.com/emojis/1557959819284054077.webp?size=32)
