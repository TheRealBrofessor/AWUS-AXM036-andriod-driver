#!/bin/bash
# build-modules.sh — Build mt76/mt7921 out-of-tree modules against prepared kernel
# Run on external Linux host with flex/bison/bc/dtc available
# Depends on: BUILD_INSTRUCTIONS.md, COMPATIBILITY_REPORT.md

set -euo pipefail

KERNEL_DIR="${1:-/root/hermes-agent/awus036axm-android/src/kernel-msm-MMI-V1UBS35H.97-24-16}"
BACKPORT_DIR="${2:-/root/hermes-agent/awus036axm-android/src/mt7921-main}"
OUT_DIR="${3:-/root/hermes-agent/awus036axm-android/modules}"
ARCH=arm64
CROSS_COMPILE=aarch64-linux-gnu-
CC=clang

mkdir -p "$OUT_DIR"

echo "=== Step 1: Verify kernel source ==="
if [ ! -f "$KERNEL_DIR/Makefile" ]; then
    echo "ERROR: Kernel source not found at $KERNEL_DIR"
    exit 1
fi
KERNEL_VER=$(grep '^VERSION =' "$KERNEL_DIR/Makefile" | awk '{print $3}')
PATCHLEVEL=$(grep '^PATCHLEVEL =' "$KERNEL_DIR/Makefile" | awk '{print $3}')
SUBLEVEL=$(grep '^SUBLEVEL =' "$KERNEL_DIR/Makefile" | awk '{print $3}')
echo "Kernel version: $KERNEL_VER.$PATCHLEVEL.$SUBLEVEL"

echo "=== Step 2: Check required host tools ==="
for tool in flex bison bc dtc make clang; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "ERROR: Required host tool '$tool' not found"
        exit 1
    fi
done
echo "All host tools present"

echo "=== Step 3: Apply config fragment ==="
cp "$KERNEL_DIR/.config" "$KERNEL_DIR/.config.bak" 2>/dev/null || true
cat configs/boston-mt76.fragment >> "$KERNEL_DIR/.config" 2>/dev/null || \
    echo "WARNING: No .config yet — run make gki_defconfig first"

echo "=== Step 4: Prepare kernel (modules_prepare) ==="
make -C "$KERNEL_DIR" ARCH=$ARCH CROSS_COMPILE=$CROSS_COMPILE CC=$CC \
    olddefconfig modules_prepare

echo "=== Step 5: Verify Module.symvers ==="
if [ ! -f "$KERNEL_DIR/Module.symvers" ]; then
    echo "ERROR: Module.symvers not generated — MODVERSIONS builds will fail"
    exit 1
fi
echo "Module.symvers present"

echo "=== Step 6: Build mt76 backport modules ==="
make -C "$KERNEL_DIR" ARCH=$ARCH CROSS_COMPILE=$CROSS_COMPILE CC=$CC \
    M="$BACKPORT_DIR" modules

echo "=== Step 7: Copy built modules to output ==="
find "$BACKPORT_DIR" -name "*.ko" -exec cp {} "$OUT_DIR/" \;
ls -la "$OUT_DIR/"

echo "=== Step 8: Verify vermagic ==="
for ko in "$OUT_DIR"/*.ko; do
    echo "--- $(basename "$ko") ---"
    modinfo "$ko" 2>/dev/null | grep -E "vermagic|depends|firmware" || \
        readelf -h "$ko" | head -5
done

echo "BUILD COMPLETE — modules in $OUT_DIR"
