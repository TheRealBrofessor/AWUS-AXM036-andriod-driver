#!/bin/bash
# load-modules.sh — Load mt76/mt7921 modules on Android device (native shell, NOT proot)
# REQUEST AUTHORIZATION BEFORE FIRST RUN
# Depends on: DRIVER_ARCHITECTURE.md, PATCH_LOG.md

set -euo pipefail

MOD_DIR="${1:-/data/local/tmp/modules}"
FIRMWARE_DIR="${2:-/data/local/tmp/firmware/mediatek}"

echo "=== Pre-load checks ==="
echo "Kernel: $(uname -r)"
echo "UID: $(id -u)"

# Check module signing
if [ -f /proc/config.gz ]; then
    zcat /proc/config.gz | grep CONFIG_MODULE_SIG || echo "CONFIG_MODULE_SIG not in config"
fi

# Copy firmware if needed
if [ -d "$FIRMWARE_DIR" ]; then
    echo "Firmware directory: $FIRMWARE_DIR"
    ls -la "$FIRMWARE_DIR"
fi

echo "=== Loading modules (dependency order) ==="
insmod "$MOD_DIR/mt76.ko"
echo "mt76 loaded"
insmod "$MOD_DIR/mt76-usb.ko"
echo "mt76-usb loaded"
insmod "$MOD_DIR/mt792x-lib.ko"
echo "mt792x-lib loaded"
insmod "$MOD_DIR/mt76-connac-lib.ko"
echo "mt76-connac-lib loaded"
insmod "$MOD_DIR/mt792x-usb.ko"
echo "mt792x-usb loaded"
insmod "$MOD_DIR/mt7921-common.ko"
echo "mt7921-common loaded"
insmod "$MOD_DIR/mt7921u.ko"
echo "mt7921u loaded"

echo "=== Verification ==="
sleep 2
dmesg | tail -30
echo "---"
ip link show | grep -E "wlan|mt7" || echo "No wireless interface yet — check dmesg"
lsmod | grep mt7

echo "LOAD COMPLETE"
