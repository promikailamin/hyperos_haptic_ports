#!/usr/bin/env bash
#
# Download and extract the filesystem partitions from the veux
# "Ultra Debloated - Plus" HyperOS 3.0.316.0 CN port (issue #35).
#
# Source is the public Google Drive flashable ZIP
# "UltraDebloatedPlus-3.0.316.0-CN.zip", which contains imgs/super.img.
#
# The liblp super image holds six real logical partitions:
#   system_a, system_ext_a, product_a, vendor_a, odm_a, mi_ext_a
# All of them are dumped and extracted. system.img uses the system-as-root
# layout, so the real /system tree is the system/ directory inside the image;
# the image-root wrapper files/symlinks are preserved separately as
# system-root-extras.
#
# Usage:
#   ./extract-hyperos-3.0.316.0-CN.sh [WORK_DIR] [OUT_DIR]
#
# Defaults:
#   WORK_DIR = .agent-work/tmp/hyperos-3.0.316.0-CN-work
#   OUT_DIR  = .agent-work/outputs/hyperos-3.0.316.0-CN
#
# Requirements: curl, openssl, unzip, zstd, tar, python3, e2fsprogs (debugfs),
#               and sudo + loop mount for the preferred extraction path.
#
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$HERE/../.." && pwd)"

WORK="${1:-$REPO_ROOT/.agent-work/tmp/hyperos-3.0.316.0-CN-work}"
OUT="${2:-$REPO_ROOT/.agent-work/outputs/hyperos-3.0.316.0-CN}"

DRIVE_ID="1GYKYmQcAtReEY99MbkkflPXs0cD3Dv5G"
ZIP_BYTES="4884383217"
ZIP_SHA256="a638f24c2632ff53bc238c0c96b4afead5419038d6a704f0ac154ca74dd59df4"
SUPER_BYTES="9126805504"
SUPER_SHA256="e8f5f1edeff820012920680e4bf2586fe77f3feaa01ef5a2969bf5ba1f28ca3b"

PARTITIONS=(system system_ext product vendor odm mi_ext)

die() { echo "error: $*" >&2; exit 1; }

command -v curl >/dev/null || die "curl is required"
command -v unzip >/dev/null || die "unzip is required"
command -v zstd >/dev/null || die "zstd is required"
command -v tar >/dev/null || die "tar is required"
command -v python3 >/dev/null || die "python3 is required"

mkdir -p "$WORK" "$OUT"
cd "$WORK"

if [ ! -f source.zip ]; then
    echo "==> Downloading source ZIP"
    "$HERE/download-gdrive-chunked.sh" "$DRIVE_ID" "$ZIP_BYTES" "$WORK/source.zip" "$ZIP_SHA256"
else
    echo "==> Verifying existing source.zip"
    echo "$ZIP_SHA256  source.zip" | sha256sum -c -
fi

echo "==> Testing source ZIP"
unzip -t source.zip >/dev/null

if [ ! -f super.img ]; then
    echo "==> Extracting imgs/super.img from source.zip"
    rm -rf unpacked
    unzip -o source.zip imgs/super.img -d unpacked
    mv unpacked/imgs/super.img super.img
    rm -rf unpacked
else
    echo "==> Reusing existing super.img"
fi

echo "==> Verifying super.img"
[ "$(stat -c %s super.img)" = "$SUPER_BYTES" ] || die "super.img size mismatch"
echo "$SUPER_SHA256  super.img" | sha256sum -c -

echo "==> Listing logical partitions"
python3 "$HERE/extract-super-partitions.py" --super super.img --list | tee partition-list.txt

echo "==> Dumping logical partitions"
rm -rf images
mkdir -p images
PART_ARGS=()
for p in "${PARTITIONS[@]}"; do
    PART_ARGS+=("${p}_a")
done
python3 "$HERE/extract-super-partitions.py" --super super.img --out images \
    --partitions "${PART_ARGS[@]}"

echo "==> Extracted partition image hashes"
(
    cd images
    sha256sum "${PARTITIONS[@]/%/.img}"
) | tee "$OUT/partition-images-SHA256SUMS.txt"

# Prefer a privileged loop mount: it preserves ownership, permissions,
# symlinks and extended attributes exactly. Fall back to debugfs.
can_mount=0
if command -v sudo >/dev/null && command -v mount >/dev/null && sudo -n true 2>/dev/null; then
    can_mount=1
fi

extract_ext4() {
    local img="$1" tree="$2" mp
    rm -rf "$tree"
    mkdir -p "$tree"
    if [ "$can_mount" = 1 ]; then
        mp="$(mktemp -d)"
        sudo mount -o loop,ro "$img" "$mp"
        sudo cp -a "$mp/." "$tree/"
        sudo umount "$mp"
        rmdir "$mp"
        sudo rm -rf "$tree/lost+found"
        sudo chown -R "$(id -u):$(id -g)" "$tree"
    else
        command -v debugfs >/dev/null || die "debugfs is required for $img"
        debugfs -R "rdump / $tree" "$img" >/dev/null 2>&1
        rm -rf "$tree/lost+found"
    fi
}

echo "==> Extracting filesystems"
rm -rf trees
mkdir -p trees

extract_ext4 images/system.img trees/system
SYSTEM_DIR="trees/system/system"
[ -d "$SYSTEM_DIR" ] || die "expected system-as-root layout (system/system) not found"

extract_ext4 images/system_ext.img trees/system_ext
extract_ext4 images/product.img trees/product
extract_ext4 images/vendor.img trees/vendor
extract_ext4 images/odm.img trees/odm
extract_ext4 images/mi_ext.img trees/mi_ext

# The real /system tree is trees/system/system. Keep the image-root wrapper
# files/symlinks separately so nothing from system.img is lost.
rm -rf trees/system-root-extras
mkdir -p trees/system-root-extras
(
    cd trees/system
    find . -mindepth 1 -maxdepth 1 ! -name system -exec cp -a {} "$WORK/trees/system-root-extras/" \;
)

write_tree() {
    local tree="$1" name="$2"
    echo "==> Writing $name file list and per-file SHA-256 manifest"
    (cd "$tree" && find . -printf '%y %m %u %g %s %p -> %l\n' | sort) > "$OUT/$name-filelist.txt"
    (cd "$tree" && find . -type f -print0 | sort -z | xargs -0 -r sha256sum) > "$OUT/$name-SHA256SUMS.txt"
}

write_tree "$SYSTEM_DIR" system
write_tree trees/system_ext system_ext
write_tree trees/product product
write_tree trees/vendor vendor
write_tree trees/odm odm
write_tree trees/mi_ext mi_ext
write_tree trees/system-root-extras system-root-extras

echo "==> Creating zstd tar archives"
rm -rf "$WORK/out"
mkdir -p "$WORK/out"
for name in system system_ext product vendor odm mi_ext system-root-extras; do
    case "$name" in
        system) src="$SYSTEM_DIR" ;;
        *)      src="trees/$name" ;;
    esac
    echo "    archiving $name"
    tar -C "$src" -cf - . | zstd -T0 -3 -q -o "$WORK/out/$name.tar.zst"
done

echo "==> Writing binary checksum manifest"
(
    cd "$WORK"
    {
        sha256sum images/*.img
        sha256sum out/*.tar.zst
        sha256sum super.img source.zip
    }
) > "$OUT/SHA256SUMS-binaries.txt"

echo "==> Done"
{
    du -sh "$SYSTEM_DIR" trees/system_ext trees/product trees/vendor trees/odm trees/mi_ext trees/system-root-extras
    ls -lh "$WORK/out/"*.zst
} | sed 's/^/    /'
