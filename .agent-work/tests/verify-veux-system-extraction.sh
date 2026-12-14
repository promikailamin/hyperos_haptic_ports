#!/usr/bin/env bash
#
# Verify the veux ColorOS 17 CP2A.260605.016 system/system_ext extraction.
#
# Usage:
#   ./verify-veux-system-extraction.sh [DIR_WITH_ARCHIVES]
#
# If DIR_WITH_ARCHIVES is given and contains the release archives, the archives
# and extracted trees are verified against the committed SHA-256 manifests.
# Otherwise only the release metadata and committed manifests are checked.
#
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT="$HERE/../outputs/veux-CP2A.260605.016"
DIR="${1:-.}"
REPO="promikailamin/hyperos_haptic_ports"
TAG="veux-CP2A.260605.016-system"

SYSTEM_SHA256="500e991bb97dee87c3882ccae9bd6eea9f20cd15dc9556c0eb20dbe944d92a8b"
SYSTEM_EXT_SHA256="7954df32813d2f82640abacc9b6e01ea190de2b88cf8780a67e2ca9d216e1c9d"
ROOT_EXTRAS_SHA256="13d4824f31c4f48d03004347d0c06516d2fa388e77abe259c1e95454f7142b47"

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
         system-filelist.txt system_ext-filelist.txt system-root-extras-filelist.txt; do
    check "[ -s '$OUT/$f' ]" "$f exists and is non-empty"
done

check "grep -q 'CP2A.260605.016' '$OUT/MANIFEST.md'" "MANIFEST records the build id"
check "grep -q 'veux' '$OUT/MANIFEST.md'" "MANIFEST records the device"
check "[ \$(wc -l < '$OUT/system-SHA256SUMS.txt') -eq 2637 ]" "system manifest has 2637 files"
check "[ \$(wc -l < '$OUT/system_ext-SHA256SUMS.txt') -eq 2803 ]" "system_ext manifest has 2803 files"

if command -v gh >/dev/null 2>&1; then
    echo "== Release assets =="
    assets="$(gh release view "$TAG" --repo "$REPO" --json assets --jq '.assets[].name' 2>/dev/null || true)"
    for a in system.tar.zst system_ext.tar.zst system-root-extras.tar.zst \
             veux_CP2A.260605.016_system.img \
             veux_CP2A.260605.016_system_ext.img \
             SHA256SUMS-binaries.txt system-SHA256SUMS.txt \
             system_ext-SHA256SUMS.txt system-filelist.txt system_ext-filelist.txt; do
        check "grep -qx '$a' <<<\"\$assets\"" "release asset $a is present"
    done
fi

if [ -f "$DIR/system.tar.zst" ]; then
    echo "== Local archives ($DIR) =="
    check "echo '$SYSTEM_SHA256  $DIR/system.tar.zst' | sha256sum -c - >/dev/null" \
        "system.tar.zst checksum"
    check "echo '$SYSTEM_EXT_SHA256  $DIR/system_ext.tar.zst' | sha256sum -c - >/dev/null" \
        "system_ext.tar.zst checksum"
    check "echo '$ROOT_EXTRAS_SHA256  $DIR/system-root-extras.tar.zst' | sha256sum -c - >/dev/null" \
        "system-root-extras.tar.zst checksum"
    check "tar -tf '$DIR/system.tar.zst' >/dev/null" "system.tar.zst is a valid tar"
    check "tar -tf '$DIR/system_ext.tar.zst' >/dev/null" "system_ext.tar.zst is a valid tar"
    check "zstd -t '$DIR/system.tar.zst' >/dev/null 2>&1" "system.tar.zst zstd integrity"
    check "zstd -t '$DIR/system_ext.tar.zst' >/dev/null 2>&1" "system_ext.tar.zst zstd integrity"
fi

if [ -d "$DIR/system" ] && [ -d "$DIR/system_ext" ]; then
    echo "== Extracted trees =="
    check "(cd '$DIR/system' && sha256sum -c '$OUT/system-SHA256SUMS.txt' >/dev/null)" \
        "every /system file matches"
    check "(cd '$DIR/system_ext' && sha256sum -c '$OUT/system_ext-SHA256SUMS.txt' >/dev/null)" \
        "every /system_ext file matches"
fi

if [ "$fail" -ne 0 ]; then
    echo "RESULT: FAILED"
    exit 1
fi
echo "RESULT: OK"
