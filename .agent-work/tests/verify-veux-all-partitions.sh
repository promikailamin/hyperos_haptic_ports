#!/usr/bin/env bash
#
# Verify the veux ColorOS 17 CP2A.260605.016
# system/system_ext/product/vendor extraction.
#
# Usage:
#   ./verify-veux-all-partitions.sh [DIR_WITH_ARCHIVES_OR_TREES]
#
# With no argument only the committed manifests/metadata are checked.
# If DIR contains system.tar.zst ... vendor.tar.zst they are verified and, if
# extracted trees exist, every file is checked against its SHA-256 manifest.
#
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT="$HERE/../outputs/veux-CP2A.260605.016"
DIR="${1:-.}"
REPO="promikailamin/hyperos_haptic_ports"
TAG="veux-CP2A.260605.016-system"

declare -A ARCHIVE_SHA=(
    [system.tar.zst]="500e991bb97dee87c3882ccae9bd6eea9f20cd15dc9556c0eb20dbe944d92a8b"
    [system_ext.tar.zst]="7954df32813d2f82640abacc9b6e01ea190de2b88cf8780a67e2ca9d216e1c9d"
    [product.tar.zst]="52e8f0db5aae08f9b468bab03eab6f88cce3e8df4f81c4aa5bad9dc2575fba27"
    [vendor.tar.zst]="12c9143e95b444a1827be24f9808c931034c9d70409c01c47efe9a50d4e3bd69"
    [system-root-extras.tar.zst]="13d4824f31c4f48d03004347d0c06516d2fa388e77abe259c1e95454f7142b47"
)
TREES=(system system_ext product vendor)

fail=0
check() {
    if eval "$1"; then
        echo "PASS: $2"
    else
        echo "FAIL: $2"
        fail=1
    fi
}

echo "== Committed manifests =="
for f in MANIFEST.md release-notes.md SHA256SUMS-binaries.txt source-SHA256SUMS.txt \
         system-SHA256SUMS.txt system_ext-SHA256SUMS.txt \
         product-SHA256SUMS.txt vendor-SHA256SUMS.txt \
         system-filelist.txt system_ext-filelist.txt \
         product-filelist.txt vendor-filelist.txt system-root-extras-filelist.txt; do
    check "[ -s '$OUT/$f' ]" "$f exists and is non-empty"
done

check "grep -q 'CP2A.260605.016' '$OUT/MANIFEST.md'" "MANIFEST records the build id"
check "grep -q 'veux' '$OUT/MANIFEST.md'" "MANIFEST records the device"
for n in "${TREES[@]}"; do
    files="$(grep -c '^f' "$OUT/$n-filelist.txt" || true)"
    sums="$(wc -l < "$OUT/$n-SHA256SUMS.txt")"
    check "[ '$files' -gt 0 ]" "$n file list is non-empty"
    check "[ '$files' -eq '$sums' ]" "$n manifest matches file list ($files files)"
done

echo "== Release assets =="
if command -v gh >/dev/null 2>&1; then
    assets="$(gh release view "$TAG" --repo "$REPO" --json assets --jq '.assets[].name' 2>/dev/null || true)"
    for a in system.tar.zst system_ext.tar.zst product.tar.zst vendor.tar.zst \
             system-root-extras.tar.zst \
             veux_CP2A.260605.016_system.img veux_CP2A.260605.016_system_ext.img \
             veux_CP2A.260605.016_product.img veux_CP2A.260605.016_vendor.img \
             SHA256SUMS-binaries.txt system-SHA256SUMS.txt system_ext-SHA256SUMS.txt \
             product-SHA256SUMS.txt vendor-SHA256SUMS.txt \
             system-filelist.txt system_ext-filelist.txt product-filelist.txt vendor-filelist.txt; do
        check "grep -qx '$a' <<<\"\$assets\"" "release asset $a is present"
    done
else
    echo "SKIP: gh not available"
fi

echo "== Local archives ($DIR) =="
if [ -f "$DIR/system.tar.zst" ]; then
    for a in "${!ARCHIVE_SHA[@]}"; do
        check "[ -f '$DIR/$a' ]" "$a exists"
        check "echo '${ARCHIVE_SHA[$a]}  $DIR/$a' | sha256sum -c - >/dev/null" \
            "$a checksum"
        check "tar -tf '$DIR/$a' >/dev/null" "$a is a valid tar"
        check "zstd -t '$DIR/$a' >/dev/null 2>&1" "$a zstd integrity"
    done
else
    echo "SKIP: archives not present in $DIR"
fi

echo "== Extracted trees ($DIR) =="
found_tree=0
for n in "${TREES[@]}"; do
    if [ -d "$DIR/$n" ]; then
        found_tree=1
        check "(cd '$DIR/$n' && sha256sum -c '$OUT/$n-SHA256SUMS.txt' >/dev/null)" \
            "every /$n file matches"
    fi
done
[ "$found_tree" = 1 ] || echo "SKIP: extracted trees not present in $DIR"

if [ "$fail" -ne 0 ]; then
    echo "RESULT: FAILED"
    exit 1
fi
echo "RESULT: OK"
