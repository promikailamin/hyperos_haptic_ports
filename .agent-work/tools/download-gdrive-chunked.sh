#!/usr/bin/env bash
#
# Robustly download a large public Google Drive file in verified byte ranges.
#
# Google Drive intermittently returns HTML quota/scan-warning pages even for
# public files. This script requests fixed-size ranges with a fresh random UUID
# per attempt and appends only chunks whose Content-Range matches the request.
# It resumes from the current partial file, so it is safe to re-run.
#
# Usage:
#   ./download-gdrive-chunked.sh <DRIVE_ID> <EXPECTED_BYTES> <OUT_FILE> [EXPECTED_SHA256]
#
# Environment:
#   CHUNK_BYTES   byte range size (default 67108864 / 64 MiB)
#   MAX_ATTEMPTS  consecutive failed attempts before giving up (default 0 = never)
#
set -euo pipefail

if [ "$#" -lt 3 ]; then
    echo "usage: $0 <DRIVE_ID> <EXPECTED_BYTES> <OUT_FILE> [EXPECTED_SHA256]" >&2
    exit 2
fi

DRIVE_ID="$1"
EXPECTED_BYTES="$2"
OUT="$3"
EXPECTED_SHA256="${4:-}"
CHUNK="${CHUNK_BYTES:-$((64 * 1024 * 1024))}"
MAX_ATTEMPTS="${MAX_ATTEMPTS:-0}"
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
hdr="chunk.$$.hdr"
trap 'rm -f "$tmp" "$hdr"' EXIT

attempt=0
while [ "$have" -lt "$EXPECTED_BYTES" ]; do
    end=$((have + CHUNK - 1))
    [ "$end" -ge "$EXPECTED_BYTES" ] && end=$((EXPECTED_BYTES - 1))
    uuid="$(openssl rand -hex 16 2>/dev/null || echo "$RANDOM$RANDOM$RANDOM$RANDOM")"
    url="https://drive.usercontent.google.com/download?id=$DRIVE_ID&export=download&authuser=0&confirm=t&uuid=$uuid"

    attempt=$((attempt + 1))
    rm -f "$tmp" "$hdr"
    if curl -sS -L --max-time 600 -A "$UA" -r "$have-$end" "$url" -o "$tmp" -D "$hdr"; then
        if grep -qi "^content-range: bytes $have-$end/$EXPECTED_BYTES" "$hdr" \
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
    if [ "$MAX_ATTEMPTS" -gt 0 ] && [ "$attempt" -ge "$MAX_ATTEMPTS" ]; then
        echo "error: exceeded MAX_ATTEMPTS ($MAX_ATTEMPTS) at byte $have" >&2
        exit 1
    fi
    sleep $(( (attempt % 5) + 2 ))
done

rm -f "$tmp" "$hdr"

echo "==> Verifying $OUT_NAME"
[ "$(stat -c %s "$OUT_NAME")" = "$EXPECTED_BYTES" ] || { echo "error: size mismatch" >&2; exit 1; }
if [ -n "$EXPECTED_SHA256" ]; then
    echo "$EXPECTED_SHA256  $OUT_NAME" | sha256sum -c -
else
    sha256sum "$OUT_NAME"
fi
echo "==> Download complete: $OUT"
