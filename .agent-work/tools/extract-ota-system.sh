#!/usr/bin/env bash
#
# Reproduce the /system and /system_ext extraction for Xiaomi 14 (flame)
# OS3.0.304.0.WGUINXM directly from the full OTA.
#
# Usage:
#   ./extract-ota-system.sh [WORK_DIR]
#
# WORK_DIR defaults to ./ota-work and is created if missing.
# Requires: curl, unzip, tar, zstd, erofs-utils (fsck.erofs),
#           payload-dumper-go, and sudo for mounting the ext4 system image.
#
set -euo pipefail

OTA_URL="https://cdnorg.d.miui.com/OS3.0.304.0.WGUINXM/flame_in_global-ota_full-OS3.0.304.0.WGUINXM-user-16.0-f3500e7eac.zip"
OTA_SHA256="7fbe48b020db9f71ccd3dc227af9c97780270041d54d9a460e3b15437b791c8a"
PDG_VERSION="2.1.0"
WORK="${1:-ota-work}"

mkdir -p "$WORK/images" "$WORK/extracted"
cd "$WORK"

if [ ! -f ota.zip ]; then
    echo "==> Downloading OTA"
    if command -v aria2c >/dev/null; then
        aria2c -x8 -s8 -k1M --file-allocation=none -o ota.zip "$OTA_URL"
    else
        curl -L --retry 5 -o ota.zip "$OTA_URL"
    fi
fi

echo "==> Verifying OTA"
echo "$OTA_SHA256  ota.zip" | sha256sum -c -
unzip -t ota.zip >/dev/null

if ! command -v payload-dumper-go >/dev/null; then
    echo "==> Installing payload-dumper-go $PDG_VERSION locally"
    curl -sL -o pdg.tar.gz \
        "https://github.com/ssut/payload-dumper-go/releases/download/${PDG_VERSION}/payload-dumper-go_${PDG_VERSION}_linux_amd64.tar.gz"
    tar -xzf pdg.tar.gz
    find . -maxdepth 2 -name payload-dumper-go -type f -exec mv {} ./payload-dumper-go \;
    chmod +x payload-dumper-go
    export PATH="$PWD:$PATH"
fi

echo "==> Dumping system and system_ext from payload.bin"
payload-dumper-go -p system,system_ext -o images ota.zip

if [ ! -f images/system.img ] || [ ! -f images/system_ext.img ]; then
    echo "error: payload dump did not produce both images" >&2
    exit 1
fi

echo "==> Extracting /system (ext4)"
mkdir -p extracted/system
MP=$(mktemp -d)
sudo mount -o loop,ro images/system.img "$MP"
sudo cp -a "$MP/system/." extracted/system/
sudo umount "$MP"
rmdir "$MP"
sudo chown -R "$(id -u):$(id -g)" extracted/system

echo "==> Extracting /system_ext (EROFS)"
mkdir -p extracted/system_ext
fsck.erofs --extract=extracted/system_ext images/system_ext.img

echo "==> Creating archives"
mkdir -p out
tar -C extracted/system -cf - . | zstd -T0 -3 -q -o out/system.tar.zst
tar -C extracted/system_ext -cf - . | zstd -T0 -3 -q -o out/system_ext.tar.zst

echo "==> Checksums"
(
    cd extracted/system && find . -type f -print0 | sort -z | xargs -0 sha256sum
) > out/system-SHA256SUMS.txt
(
    cd extracted/system_ext && find . -type f -print0 | sort -z | xargs -0 sha256sum
) > out/system_ext-SHA256SUMS.txt

sha256sum ota.zip images/system.img images/system_ext.img \
    out/system.tar.zst out/system_ext.tar.zst > out/SHA256SUMS-binaries.txt

echo "==> Done"
du -sh extracted/system extracted/system_ext
ls -lh out
