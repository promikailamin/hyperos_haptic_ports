#!/usr/bin/env bash
#
# Reproduce the /system and /system_ext extraction for the OnePlus Nord CE 2
# 5G (veux, CPH2573) ColorOS 17 build CP2A.260605.016 / 1793246579074.
#
# The source is a Google Drive flashable ZIP that contains images/super.img.
# This script downloads it, verifies it, unpacks super.img, dumps the system
# and system_ext logical partitions, extracts both EROFS filesystems, and
# writes file lists, per-file SHA-256 manifests and zstd tar archives.
#
# Usage:
#   ./extract-veux-coloros17-system.sh [WORK_DIR] [OUT_DIR]
#
# Defaults:
#   WORK_DIR = .agent-work/tmp/veux-coloros17-work
#   OUT_DIR  = .agent-work/outputs/veux-CP2A.260605.016
#
# Requirements: curl, unzip, zstd, python3, gdown, erofs-utils (fsck.erofs).
#
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$HERE/../.." && pwd)"

DRIVE_ID="1OOwHlaSLPjzzRNiIhqatfx96ORr5ugOY"
DRIVE_SHA256="67008d496a9cad2c79204a7cbc1d72783f621ac3f3d5e07e51fd14576690fef0"
DRIVE_BYTES="5544277400"
SUPER_SHA256="718648bd378197ce363472094c1d233e3e55fd4c21911dd699d41c6d9c495d83"
SUPER_BYTES="9126805504"
SYSTEM_SHA256="46f217842785d3d84407681c558c3be6e55d05ed68bcc22a41e7fc59fd5e4104"
SYSTEM_EXT_SHA256="50bd85110b1c288651b91e2ae5cb648097c695065919c9f44099937f64667051"

WORK="${1:-$REPO_ROOT/.agent-work/tmp/veux-coloros17-work}"
OUT="${2:-$REPO_ROOT/.agent-work/outputs/veux-CP2A.260605.016}"
ENTRY="images/super.img"

die() { echo "error: $*" >&2; exit 1; }

command -v curl >/dev/null || die "curl is required"
command -v unzip >/dev/null || die "unzip is required"
command -v zstd >/dev/null || die "zstd is required"
command -v fsck.erofs >/dev/null || die "erofs-utils (fsck.erofs) is required"

mkdir -p "$WORK" "$OUT"

if ! command -v gdown >/dev/null; then
    echo "==> Installing gdown (user site)"
    python3 -m pip install --user --quiet gdown \
        || python3 -m pip install --user --quiet --break-system-packages gdown \
        || die "could not install gdown"
    export PATH="$HOME/.local/bin:$PATH"
fi

cd "$WORK"

if [ ! -f source.zip ]; then
    echo "==> Downloading Google Drive file $DRIVE_ID ($DRIVE_BYTES bytes)"
    rm -f source.zip
    gdown "https://drive.google.com/file/d/$DRIVE_ID/view" -O source.zip
else
    echo "==> Reusing existing source.zip"
fi

echo "==> Verifying source ZIP"
[ "$(stat -c %s source.zip)" = "$DRIVE_BYTES" ] || die "source.zip size mismatch"
echo "$DRIVE_SHA256  source.zip" | sha256sum -c -
unzip -t source.zip >/dev/null

if [ ! -f super.img ]; then
    echo "==> Extracting $ENTRY from source.zip"
    unzip -o source.zip "$ENTRY" -d unpacked
    mv "unpacked/$ENTRY" super.img
    rm -rf unpacked
else
    echo "==> Reusing existing super.img"
fi

echo "==> Verifying super.img"
[ "$(stat -c %s super.img)" = "$SUPER_BYTES" ] || die "super.img size mismatch"
echo "$SUPER_SHA256  super.img" | sha256sum -c -

echo "==> Dumping system and system_ext logical partitions"
mkdir -p images
python3 "$HERE/extract-super-partitions.py" \
    --super super.img --out images \
    --partitions system_a system_ext_a

echo "==> Verifying dumped partition images"
echo "$SYSTEM_SHA256  images/system.img" | sha256sum -c -
echo "$SYSTEM_EXT_SHA256  images/system_ext.img" | sha256sum -c -

echo "==> Extracting EROFS filesystems"
rm -rf trees
mkdir -p trees/system trees/system_ext
fsck.erofs --extract=trees/system images/system.img
fsck.erofs --extract=trees/system_ext images/system_ext.img

# The system image uses a system-as-root layout: the real /system tree lives
# in system/system, while the image root only adds a handful of init files and
# mount-point symlinks. Publish the real /system tree as system.tar.zst and the
# wrapper extras as system-root-extras.tar.zst so nothing is lost.
SYSTEM_DIR="trees/system/system"
[ -d "$SYSTEM_DIR" ] || die "expected system-as-root layout (system/system) not found"

echo "==> Writing file lists"
(cd "$SYSTEM_DIR" && find . -printf '%y %m %s %p -> %l\n' | sort) > "$OUT/system-filelist.txt"
(cd trees/system_ext && find . -printf '%y %m %s %p -> %l\n' | sort) > "$OUT/system_ext-filelist.txt"
(cd trees/system && find . -path ./system -prune -o -printf '%y %m %s %p -> %l\n' | sort) \
    > "$OUT/system-root-extras-filelist.txt"

echo "==> Writing per-file SHA-256 manifests"
(cd "$SYSTEM_DIR" && find . -type f -print0 | sort -z | xargs -0 sha256sum) > "$OUT/system-SHA256SUMS.txt"
(cd trees/system_ext && find . -type f -print0 | sort -z | xargs -0 sha256sum) > "$OUT/system_ext-SHA256SUMS.txt"

echo "==> Creating zstd tar archives"
mkdir -p "$WORK/out"
tar -C "$SYSTEM_DIR" -cf - . | zstd -T0 -3 -q -o "$WORK/out/system.tar.zst"
tar -C trees/system_ext -cf - . | zstd -T0 -3 -q -o "$WORK/out/system_ext.tar.zst"
tar -C trees/system --exclude=./system -cf - . | zstd -T0 -3 -q -o "$WORK/out/system-root-extras.tar.zst"
cp "$WORK/out/"*.zst "$OUT/"

echo "==> Writing binary checksum manifest"
(
    cd "$WORK"
    sha256sum images/system.img images/system_ext.img \
        out/system.tar.zst out/system_ext.tar.zst out/system-root-extras.tar.zst
) > "$OUT/SHA256SUMS-binaries.txt"

echo "==> Done"
{
    echo "system tree:"
    du -sh "$SYSTEM_DIR"
    echo "system_ext tree:"
    du -sh trees/system_ext
    echo "archives:"
    ls -lh "$OUT"/*.zst
} | sed 's/^/    /'
