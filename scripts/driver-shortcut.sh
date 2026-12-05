#!/system/bin/sh
# Termux:Widget shortcut — AWUS036AXM (mt7921u) driver loader
# Taps: loads mt76/mt7921 modules in dependency order, then reports status
# Safe to run repeatedly — skips already-loaded modules

MOD_DIR="/data/local/tmp/modules"
FIRMWARE_DIR="/data/local/tmp/firmware/mediatek"

echo "=== AWUS036AXM Driver Shortcut ==="
echo "Kernel: $(uname -r 2>/dev/null)"
echo "UID: $(id -u 2>/dev/null)"
echo

# Check if modules exist
if [ ! -d "$MOD_DIR" ]; then
    echo "ERROR: Module directory not found: $MOD_DIR"
    echo "Build and transfer modules first (see BUILD_INSTRUCTIONS.md)"
    exit 1
fi

# Check firmware
if [ -d "$FIRMWARE_DIR" ]; then
    echo "Firmware: present"
    ls -1 "$FIRMWARE_DIR" 2>/dev/null
else
    echo "WARNING: Firmware directory not found: $FIRMWARE_DIR"
fi

echo
echo "=== Loading modules ==="

load_if_needed() {
    local mod="$1"
    local file="$MOD_DIR/$mod.ko"
    if lsmod 2>/dev/null | grep -q "^$mod "; then
        echo "SKIP: $mod already loaded"
    elif [ ! -f "$file" ]; then
        echo "MISSING: $file — skipping"
    else
        insmod "$file" 2>/dev/null && echo "OK: $mod loaded" || echo "FAIL: $mod — check dmesg"
    fi
}

load_if_needed mt76
load_if_needed mt76-usb
load_if_needed mt792x-lib
load_if_needed mt76-connac-lib
load_if_needed mt792x-usb
load_if_needed mt7921-common
load_if_needed mt7921u

echo
echo "=== Status ==="
echo "--- Loaded modules ---"
lsmod 2>/dev/null | grep mt7 || echo "No mt7 modules loaded"
echo
echo "--- Wireless interfaces ---"
ip link show 2>/dev/null | grep -E "wlan|mt7" || echo "No wireless interfaces found"
echo
echo "--- Recent kernel log ---"
dmesg 2>/dev/null | tail -15

echo
echo "Done."
