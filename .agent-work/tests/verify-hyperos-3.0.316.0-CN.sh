#!/usr/bin/env bash
#
# Verify the HyperOS 3.0.316.0 CN (veux) extraction produced by
# extract-hyperos-3.0.316.0-CN.sh.
#
# Checks:
#   * source ZIP size + SHA-256 (when present)
#   * super.img size + SHA-256 (when present)
#   * dumped partition image hashes against the manifest
#   * every zstd tar archive hash against SHA256SUMS-binaries.txt
#   * extracted archive contents against the per-tree SHA-256 manifests
#
# Usage:
#   ./verify-hyperos-3.0.316.0-CN.sh [WORK_DIR] [OUT_DIR]
#
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$HERE/../.." && pwd)"

WORK="${1:-$REPO_ROOT/.agent-work/tmp/hyperos-3.0.316.0-CN-work}"
OUT="${2:-$REPO_ROOT/.agent-work/outputs/hyperos-3.0.316.0-CN}"

ZIP_BYTES="4884383217"
ZIP_SHA256="a638f24c2632ff53bc238c0c96b4afead5419038d6a704f0ac154ca74dd59df4"
SUPER_BYTES="9126805504"
SUPER_SHA256="e8f5f1edeff820012920680e4bf2586fe77f3feaa01ef5a2969bf5ba1f28ca3b"

TREES=(system system_ext product vendor odm mi_ext system-root-extras)

fail() { echo "FAIL: $*" >&2; exit 1; }
ok() { echo "ok: $*"; }

[ -d "$OUT" ] || fail "output directory missing: $OUT"
[ -f "$OUT/SHA256SUMS-binaries.txt" ] || fail "missing $OUT/SHA256SUMS-binaries.txt"

if [ -f "$WORK/source.zip" ]; then
    [ "$(stat -c %s "$WORK/source.zip")" = "$ZIP_BYTES" ] || fail "source.zip size"
    echo "$ZIP_SHA256  $WORK/source.zip" | sha256sum -c - >/dev/null
    ok "source.zip size + sha256"
else
    echo "skip: source.zip not present"
fi

if [ -f "$WORK/super.img" ]; then
    [ "$(stat -c %s "$WORK/super.img")" = "$SUPER_BYTES" ] || fail "super.img size"
    echo "$SUPER_SHA256  $WORK/super.img" | sha256sum -c - >/dev/null
    ok "super.img size + sha256"
else
    echo "skip: super.img not present"
fi

if [ -d "$WORK/images" ]; then
    (cd "$WORK/images" && sha256sum -c "$OUT/partition-images-SHA256SUMS.txt" >/dev/null)
    ok "partition images match manifest"
else
    echo "skip: images/ not present"
fi

if [ -d "$WORK/out" ]; then
    for name in "${TREES[@]}"; do
        archive="$WORK/out/$name.tar.zst"
        [ -f "$archive" ] || { echo "skip: $archive not present"; continue; }
        expected="$(awk -v f="out/$name.tar.zst" '$2==f {print $1}' "$OUT/SHA256SUMS-binaries.txt")"
        actual="$(sha256sum "$archive" | awk '{print $1}')"
        [ "$actual" = "$expected" ] || fail "$name.tar.zst sha256 mismatch"
        ok "$name.tar.zst sha256"

        tmp="$(mktemp -d "$WORK/verify.XXXXXX")"
        tar -I zstd -xf "$archive" -C "$tmp"
        (cd "$tmp" && sha256sum -c "$OUT/$name-SHA256SUMS.txt" >/dev/null)
        rm -rf "$tmp"
        ok "$name.tar.zst contents match $name-SHA256SUMS.txt"
    done
else
    echo "skip: out/ archives not present"
fi

echo "ALL CHECKS PASSED"
