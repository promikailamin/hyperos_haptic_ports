#!/usr/bin/env bash
#
# Download, verify and extract the published /system, /system_ext, /product and
# /vendor dumps for the OnePlus Nord CE 2 5G (veux) ColorOS 17 build
# CP2A.260605.016.
#
# Usage:
#   GH_TOKEN=<token> ./fetch-veux-all-partitions.sh [DEST_DIR]
#
# DEST_DIR defaults to ./veux-CP2A.260605.016
#
set -euo pipefail

REPO="promikailamin/hyperos_haptic_ports"
TAG="veux-CP2A.260605.016-system"
DEST="${1:-veux-CP2A.260605.016}"

SYSTEM_SHA256="500e991bb97dee87c3882ccae9bd6eea9f20cd15dc9556c0eb20dbe944d92a8b"
SYSTEM_EXT_SHA256="7954df32813d2f82640abacc9b6e01ea190de2b88cf8780a67e2ca9d216e1c9d"
PRODUCT_SHA256="52e8f0db5aae08f9b468bab03eab6f88cce3e8df4f81c4aa5bad9dc2575fba27"
VENDOR_SHA256="12c9143e95b444a1827be24f9808c931034c9d70409c01c47efe9a50d4e3bd69"
ROOT_EXTRAS_SHA256="13d4824f31c4f48d03004347d0c06516d2fa388e77abe259c1e95454f7142b47"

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
    --pattern 'product.tar.zst' \
    --pattern 'vendor.tar.zst' \
    --pattern 'system-root-extras.tar.zst' \
    --pattern 'SHA256SUMS-binaries.txt' \
    --pattern 'system-SHA256SUMS.txt' \
    --pattern 'system_ext-SHA256SUMS.txt' \
    --pattern 'product-SHA256SUMS.txt' \
    --pattern 'vendor-SHA256SUMS.txt' \
    --clobber

echo "==> Verifying archives"
echo "$SYSTEM_SHA256  system.tar.zst" | sha256sum -c -
echo "$SYSTEM_EXT_SHA256  system_ext.tar.zst" | sha256sum -c -
echo "$PRODUCT_SHA256  product.tar.zst" | sha256sum -c -
echo "$VENDOR_SHA256  vendor.tar.zst" | sha256sum -c -
echo "$ROOT_EXTRAS_SHA256  system-root-extras.tar.zst" | sha256sum -c -

echo "==> Extracting"
rm -rf system system_ext product vendor system-root-extras
mkdir -p system system_ext product vendor system-root-extras
tar -I zstd -xf system.tar.zst -C system
tar -I zstd -xf system_ext.tar.zst -C system_ext
tar -I zstd -xf product.tar.zst -C product
tar -I zstd -xf vendor.tar.zst -C vendor
tar -I zstd -xf system-root-extras.tar.zst -C system-root-extras

echo "==> Verifying extracted trees"
(cd system && sha256sum -c "../system-SHA256SUMS.txt")
(cd system_ext && sha256sum -c "../system_ext-SHA256SUMS.txt")
(cd product && sha256sum -c "../product-SHA256SUMS.txt")
(cd vendor && sha256sum -c "../vendor-SHA256SUMS.txt")

echo "==> Done: $DEST/{system,system_ext,product,vendor,system-root-extras}"
du -sh system system_ext product vendor system-root-extras
