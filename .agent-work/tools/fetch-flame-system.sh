#!/usr/bin/env bash
#
# Download, verify and extract the published /system and /system_ext dumps
# for Xiaomi 14 (flame) OS3.0.304.0.WGUINXM.
#
# Usage:
#   GH_TOKEN=<token> ./fetch-flame-system.sh [DEST_DIR]
#
# DEST_DIR defaults to ./flame-os3.0.304.0.WGUINXM
#
set -euo pipefail

REPO="promikailamin/hyperos_haptic_ports"
TAG="flame-os3.0.304.0.WGUINXM-system"
DEST="${1:-flame-os3.0.304.0.WGUINXM}"

SYSTEM_SHA256="68cba862eaec52cf9919ddf73600b17d9a161950d43920abca5bafdc1ef53b55"
SYSTEM_EXT_SHA256="132ed237380e12134f2f0f03de2913c661f2601f4cd02b7b0ba454f3c8481460"

command -v gh >/dev/null || { echo "error: gh is required" >&2; exit 1; }
command -v zstd >/dev/null || { echo "error: zstd is required" >&2; exit 1; }
command -v tar >/dev/null || { echo "error: tar is required" >&2; exit 1; }

mkdir -p "$DEST"
cd "$DEST"

echo "==> Downloading release assets from $REPO@$TAG"
gh release download "$TAG" \
    --repo "$REPO" \
    --pattern 'system.tar.zst' \
    --pattern 'system_ext.tar.zst' \
    --pattern 'SHA256SUMS-binaries.txt' \
    --pattern 'system-SHA256SUMS.txt' \
    --pattern 'system_ext-SHA256SUMS.txt' \
    --clobber

echo "==> Verifying archives"
echo "$SYSTEM_SHA256  system.tar.zst" | sha256sum -c -
echo "$SYSTEM_EXT_SHA256  system_ext.tar.zst" | sha256sum -c -

echo "==> Extracting"
rm -rf system system_ext
mkdir -p system system_ext
tar -I zstd -xf system.tar.zst -C system
tar -I zstd -xf system_ext.tar.zst -C system_ext

echo "==> Verifying extracted trees"
(cd system && sha256sum -c "../system-SHA256SUMS.txt")
(cd system_ext && sha256sum -c "../system_ext-SHA256SUMS.txt")

echo "==> Done: $DEST/system and $DEST/system_ext"
du -sh system system_ext
