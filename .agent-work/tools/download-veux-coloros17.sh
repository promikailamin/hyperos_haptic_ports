#!/usr/bin/env bash
#
# Robustly download the veux ColorOS 17 flashable ZIP from Google Drive.
#
# Google Drive enforces per-file quotas that intermittently return an HTML
# "quota exceeded" page even for public files. This script downloads the file
# in verified byte ranges with a fresh random UUID per attempt and appends only
# chunks whose Content-Range matches the request.
#
# Usage:
#   ./download-veux-coloros17.sh [OUT_ZIP]
#
# Defaults:
#   OUT_ZIP = .agent-work/tmp/veux-cp2a-full-work/source.zip
#
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$HERE/../.." && pwd)"

DRIVE_ID="1OOwHlaSLPjzzRNiIhqatfx96ORr5ugOY"
EXPECTED_BYTES="5544277400"
EXPECTED_SHA256="67008d496a9cad2c79204a7cbc1d72783f621ac3f3d5e07e51fd14576690fef0"
OUT="${1:-$REPO_ROOT/.agent-work/tmp/veux-cp2a-full-work/source.zip}"
CHUNK=$((64 * 1024 * 1024))
UA="Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120 Safari/537.36"

command -v curl >/dev/null || { echo "error: curl is required" >&2; exit 1; }
mkdir -p "$(dirname "$OUT")"
cd "$(dirname "$OUT")"
OUT_NAME="$(basename "$OUT")"

have=0
if [ -f "$OUT_NAME" ]; then
    have="$(stat -c %s "$OUT_NAME")"
    if [ "$have" -gt "$EXPECTED_BYTES" ]; then
        echo "==> Existing $OUT_NAME is too large; restarting"
        rm -f "$OUT_NAME"
        have=0
    fi
fi

echo "==> Downloading Google Drive file $DRIVE_ID"
echo "    target: $OUT_NAME ($EXPECTED_BYTES bytes), resuming at $have"

tmp="chunk.$$.tmp"
trap 'rm -f "$tmp"' EXIT

attempt=0
while [ "$have" -lt "$EXPECTED_BYTES" ]; do
    end=$((have + CHUNK - 1))
    [ "$end" -ge "$EXPECTED_BYTES" ] && end=$((EXPECTED_BYTES - 1))
    uuid="$(openssl rand -hex 8 2>/dev/null || echo "$RANDOM$RANDOM$RANDOM")"
    url="https://drive.usercontent.google.com/download?id=$DRIVE_ID&export=download&authuser=0&confirm=t&uuid=$uuid"

    attempt=$((attempt + 1))
    rm -f "$tmp"
    if curl -sS -L --max-time 300 -A "$UA" -r "$have-$end" "$url" -o "$tmp" -D chunk.hdr; then
        if grep -qi "^content-range: bytes $have-$end/$EXPECTED_BYTES" chunk.hdr \
                && [ "$(stat -c %s "$tmp")" -eq $((end - have + 1)) ]; then
            cat "$tmp" >> "$OUT_NAME"
            have=$((end + 1))
            pct=$((have * 100 / EXPECTED_BYTES))
            printf '    %3d%%  %d/%d bytes (attempt %d)\n' "$pct" "$have" "$EXPECTED_BYTES" "$attempt"
            attempt=0
            continue
        fi
    fi

    echo "    quota/partial response at byte $have; retrying (failed attempts: $attempt)" >&2
    sleep $(( (attempt % 5) + 2 ))
done

rm -f "$tmp" chunk.hdr

echo "==> Verifying $OUT_NAME"
[ "$(stat -c %s "$OUT_NAME")" = "$EXPECTED_BYTES" ] || { echo "error: size mismatch" >&2; exit 1; }
echo "$EXPECTED_SHA256  $OUT_NAME" | sha256sum -c -
echo "==> Download complete: $OUT"
