#!/usr/bin/env bash
#
# Download, verify and extract the published filesystem dumps for the veux
# "Ultra Debloated - Plus" HyperOS 3.0.316.0 CN port (issue #35).
#
# Assets are published here:
#   https://github.com/promikailamin/hyperos_haptic_ports/releases/tag/hyperos-3.0.316.0-CN-system
#
# The 3.7 GiB /product tree compresses to a 2.3 GiB archive, which is larger
# than the 2 GiB GitHub release asset limit, so product.tar.zst is published as
# split parts and reassembled here.
#
# Usage:
#   GH_TOKEN=<token> ./fetch-hyperos-3.0.316.0-CN.sh [DEST_DIR]
#
# DEST_DIR defaults to ./hyperos-3.0.316.0-CN-extracted
#
set -euo pipefail

REPO="promikailamin/hyperos_haptic_ports"
TAG="hyperos-3.0.316.0-CN-system"
DEST="${1:-hyperos-3.0.316.0-CN-extracted}"

SYSTEM_SHA256="a940c799b2df3be605e32b18277a746557726a8c198254c6525c354feab54fd0"
SYSTEM_EXT_SHA256="68b7b0562f1ffc4741e622c8e676441fac839394d3f7e7d370e0b9eca174473f"
PRODUCT_SHA256="6fdd09f3c32b409562feb5dcabe7d886c319c1fa6eb944609751136ee82f05f7"
PRODUCT_PART_00_SHA256="0b2197cf18a1a850c35cbce1ba6528f1288a1b39ca0c3d5e953d098cdc9efc16"
PRODUCT_PART_01_SHA256="6e301291707f8eaf9ef9cdc29358d3dd35ac63b278acc8d0984e7b692684d790"
VENDOR_SHA256="945c6efc76cbd183646329a5ae2e5f73f64f4069955217d329a3ac3273fc4b1a"
ODM_SHA256="760b029d44be037669f9a8a803028ed021c0e48b3f875287648f27e262d9c08e"
MI_EXT_SHA256="4409c7349fdd7cee743b6836bfb2196026497568e83c778e67b5a347f168c5d7"
ROOT_EXTRAS_SHA256="23276c0b5671b90d528f734a300e2f26405211cf983a780bcfc26bcc4364dfc9"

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
    --pattern 'product.tar.zst.part-*' \
    --pattern 'vendor.tar.zst' \
    --pattern 'odm.tar.zst' \
    --pattern 'mi_ext.tar.zst' \
    --pattern 'system-root-extras.tar.zst' \
    --pattern '*-SHA256SUMS.txt' \
    --pattern '*-filelist.txt' \
    --pattern 'partition-images-SHA256SUMS.txt' \
    --pattern 'veux_3.0.316.0-CN_*.img' \
    --clobber

echo "==> Verifying archive assets"
echo "$SYSTEM_SHA256  system.tar.zst" | sha256sum -c -
echo "$SYSTEM_EXT_SHA256  system_ext.tar.zst" | sha256sum -c -
echo "$PRODUCT_PART_00_SHA256  product.tar.zst.part-00" | sha256sum -c -
echo "$PRODUCT_PART_01_SHA256  product.tar.zst.part-01" | sha256sum -c -
echo "$VENDOR_SHA256  vendor.tar.zst" | sha256sum -c -
echo "$ODM_SHA256  odm.tar.zst" | sha256sum -c -
echo "$MI_EXT_SHA256  mi_ext.tar.zst" | sha256sum -c -
echo "$ROOT_EXTRAS_SHA256  system-root-extras.tar.zst" | sha256sum -c -

echo "==> Reassembling product.tar.zst"
cat product.tar.zst.part-* > product.tar.zst
echo "$PRODUCT_SHA256  product.tar.zst" | sha256sum -c -

echo "==> Extracting"
for name in system system_ext product vendor odm mi_ext system-root-extras; do
    rm -rf "$name"
    mkdir -p "$name"
    tar -I zstd -xf "$name.tar.zst" -C "$name"
done

echo "==> Verifying extracted trees"
for name in system system_ext product vendor odm mi_ext system-root-extras; do
    (cd "$name" && sha256sum -c "../$name-SHA256SUMS.txt")
done

echo "==> Done: $DEST/{system,system_ext,product,vendor,odm,mi_ext,system-root-extras}"
du -sh system system_ext product vendor odm mi_ext system-root-extras
