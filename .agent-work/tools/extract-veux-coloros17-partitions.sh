#!/usr/bin/env bash
#
# Download and extract /system, /system_ext, /product and /vendor for the
# OnePlus Nord CE 2 5G (veux, CPH2573) ColorOS 17 build CP2A.260605.016.
#
# Source is the public Google Drive flashable package
# "ColorOS17-v198-veux-integration-v8-FINAL" which contains images/super.img.
#
# Usage:
#   ./extract-veux-coloros17-partitions.sh [WORK_DIR] [OUT_DIR]
#
# Defaults:
#   WORK_DIR = .agent-work/tmp/veux-cp2a-full-work
#   OUT_DIR  = .agent-work/outputs/veux-CP2A.260605.016
#
# Requirements: curl, unzip, zstd, python3, erofs-utils (fsck.erofs).
#
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$HERE/../.." && pwd)"

WORK="${1:-$REPO_ROOT/.agent-work/tmp/veux-cp2a-full-work}"
OUT="${2:-$REPO_ROOT/.agent-work/outputs/veux-CP2A.260605.016}"

SUPER_SHA256="718648bd378197ce363472094c1d233e3e55fd4c21911dd699d41c6d9c495d83"
SUPER_BYTES="9126805504"
SYSTEM_SHA256="46f217842785d3d84407681c558c3be6e55d05ed68bcc22a41e7fc59fd5e4104"
SYSTEM_EXT_SHA256="50bd85110b1c288651b91e2ae5cb648097c695065919c9f44099937f64667051"

die() { echo "error: $*" >&2; exit 1; }

command -v curl >/dev/null || die "curl is required"
command -v unzip >/dev/null || die "unzip is required"
command -v zstd >/dev/null || die "zstd is required"
command -v fsck.erofs >/dev/null || die "erofs-utils (fsck.erofs) is required"

mkdir -p "$WORK" "$OUT"
cd "$WORK"

if [ ! -f source.zip ]; then
    echo "==> Downloading source ZIP"
    "$HERE/download-veux-coloros17.sh" "$WORK/source.zip"
else
    echo "==> Reusing existing source.zip"
fi

echo "==> Verifying source ZIP"
unzip -t source.zip >/dev/null

if [ ! -f super.img ]; then
    echo "==> Extracting images/super.img from source.zip"
    rm -rf unpacked
    unzip -o source.zip images/super.img -d unpacked
    mv unpacked/images/super.img super.img
    rm -rf unpacked
else
    echo "==> Reusing existing super.img"
fi

echo "==> Verifying super.img"
[ "$(stat -c %s super.img)" = "$SUPER_BYTES" ] || die "super.img size mismatch"
echo "$SUPER_SHA256  super.img" | sha256sum -c -

echo "==> Listing logical partitions"
python3 "$HERE/extract-super-partitions.py" --super super.img --list

echo "==> Dumping system/system_ext/product/vendor logical partitions"
mkdir -p images
python3 "$HERE/extract-super-partitions.py" \
    --super super.img --out images \
    --partitions system_a system_ext_a product_a vendor_a

echo "==> Verifying known system/system_ext images"
echo "$SYSTEM_SHA256  images/system.img" | sha256sum -c -
echo "$SYSTEM_EXT_SHA256  images/system_ext.img" | sha256sum -c -

echo "==> Extracting EROFS filesystems"
rm -rf trees
mkdir -p trees/system trees/system_ext trees/product trees/vendor
fsck.erofs --extract=trees/system images/system.img
fsck.erofs --extract=trees/system_ext images/system_ext.img
fsck.erofs --extract=trees/product images/product.img
fsck.erofs --extract=trees/vendor images/vendor.img

# system.img uses a system-as-root layout: the real /system tree lives in
# system/system, while the image root only adds init files and mount symlinks.
SYSTEM_DIR="trees/system/system"
[ -d "$SYSTEM_DIR" ] || die "expected system-as-root layout (system/system) not found"

write_tree() {
    local tree="$1" name="$2"
    echo "==> Writing $name file list and per-file SHA-256 manifest"
    (cd "$tree" && find . -printf '%y %m %s %p -> %l\n' | sort) > "$OUT/$name-filelist.txt"
    (cd "$tree" && find . -type f -print0 | sort -z | xargs -0 sha256sum) > "$OUT/$name-SHA256SUMS.txt"
}

write_tree "$SYSTEM_DIR" system
write_tree trees/system_ext system_ext
write_tree trees/product product
write_tree trees/vendor vendor

(cd trees/system && find . -path ./system -prune -o -printf '%y %m %s %p -> %l\n' | sort) \
    > "$OUT/system-root-extras-filelist.txt"

echo "==> Creating zstd tar archives"
rm -rf "$WORK/out"
mkdir -p "$WORK/out"
tar -C "$SYSTEM_DIR" -cf - . | zstd -T0 -3 -q -o "$WORK/out/system.tar.zst"
tar -C trees/system_ext -cf - . | zstd -T0 -3 -q -o "$WORK/out/system_ext.tar.zst"
tar -C trees/product -cf - . | zstd -T0 -3 -q -o "$WORK/out/product.tar.zst"
tar -C trees/vendor -cf - . | zstd -T0 -3 -q -o "$WORK/out/vendor.tar.zst"
tar -C trees/system --exclude=./system -cf - . | zstd -T0 -3 -q -o "$WORK/out/system-root-extras.tar.zst"

echo "==> Writing binary checksum manifest"
(
    cd "$WORK"
    sha256sum images/system.img images/system_ext.img images/product.img images/vendor.img \
        out/system.tar.zst out/system_ext.tar.zst out/product.tar.zst out/vendor.tar.zst \
        out/system-root-extras.tar.zst
) > "$OUT/SHA256SUMS-binaries.txt"

echo "==> Done"
{
    du -sh "$SYSTEM_DIR" trees/system_ext trees/product trees/vendor
    ls -lh "$WORK/out/"*.zst
} | sed 's/^/    /'
