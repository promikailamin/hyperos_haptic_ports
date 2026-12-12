#!/usr/bin/env bash
#
# Verify the flame OS3.0.304.0.WGUINXM system extraction.
#
# Usage:
#   ./verify-flame-system-extraction.sh [DIR_WITH_ARCHIVES]
#
# If DIR_WITH_ARCHIVES is given (or defaults to the current directory when
# system.tar.zst exists), the archives and extracted trees are verified
# against the committed SHA-256 manifests. Otherwise only the release
# metadata and committed manifests are checked.
#
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT="$HERE/../outputs/flame-os3.0.304.0.WGUINXM"
DIR="${1:-.}"
REPO="promikailamin/hyperos_haptic_ports"
TAG="flame-os3.0.304.0.WGUINXM-system"

SYSTEM_SHA256="68cba862eaec52cf9919ddf73600b17d9a161950d43920abca5bafdc1ef53b55"
SYSTEM_EXT_SHA256="132ed237380e12134f2f0f03de2913c661f2601f4cd02b7b0ba454f3c8481460"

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
for f in MANIFEST.md SHA256SUMS-binaries.txt \
         system-SHA256SUMS.txt system_ext-SHA256SUMS.txt \
         system-filelist.txt system_ext-filelist.txt; do
    check "[ -s '$OUT/$f' ]" "$f exists and is non-empty"
done

check "grep -q 'OS3.0.304.0.WGUINXM' '$OUT/MANIFEST.md'" "MANIFEST records the build id"
check "[ \$(wc -l < '$OUT/system-SHA256SUMS.txt') -eq 3718 ]" "system manifest has 3718 files"
check "[ \$(wc -l < '$OUT/system_ext-SHA256SUMS.txt') -eq 3448 ]" "system_ext manifest has 3448 files"

if command -v gh >/dev/null 2>&1; then
    echo "== Release assets =="
    assets="$(gh release view "$TAG" --repo "$REPO" --json assets --jq '.assets[].name' 2>/dev/null || true)"
    for a in system.tar.zst system_ext.tar.zst \
             flame_OS3.0.304.0.WGUINXM_system.img \
             flame_OS3.0.304.0.WGUINXM_system_ext.img \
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
    check "tar -tf '$DIR/system.tar.zst' >/dev/null" "system.tar.zst is a valid tar"
    check "tar -tf '$DIR/system_ext.tar.zst' >/dev/null" "system_ext.tar.zst is a valid tar"
    check "zstd -t '$DIR/system.tar.zst' >/dev/null 2>&1" "system.tar.zst zstd integrity"
    check "zstd -t '$DIR/system_ext.tar.zst' >/dev/null 2>&1" "system_ext.tar.zst zstd integrity"
fi

if [ -d "$DIR/system" ] && [ -d "$DIR/system_ext" ]; then
    echo "== Extracted trees =="
    check "cd '$DIR/system' && sha256sum -c '$OUT/system-SHA256SUMS.txt' >/dev/null" \
        "every /system file matches"
    check "cd '$DIR/system_ext' && sha256sum -c '$OUT/system_ext-SHA256SUMS.txt' >/dev/null" \
        "every /system_ext file matches"
fi

if [ "$fail" -ne 0 ]; then
    echo "RESULT: FAILED"
    exit 1
fi
echo "RESULT: OK"
