# flame — OS3.0.304.0.WGUINXM `/system` + `/system_ext` extraction

## Source

- **Device:** Xiaomi 14 (`flame`, global / India)
- **OTA:** `flame_in_global-ota_full-OS3.0.304.0.WGUINXM-user-16.0-f3500e7eac.zip`
- **URL:** <https://cdnorg.d.miui.com/OS3.0.304.0.WGUINXM/flame_in_global-ota_full-OS3.0.304.0.WGUINXM-user-16.0-f3500e7eac.zip>
- **OTA size:** 4,618,025,666 bytes
- **OTA SHA-256:** `7fbe48b020db9f71ccd3dc227af9c97780270041d54d9a460e3b15437b791c8a`
- **Zip integrity:** `unzip -t` → no errors

### Build information (from `system/build.prop`)

| Property | Value |
| --- | --- |
| `ro.system.build.fingerprint` | `Xiaomi/missi/missi:16/BP2A.250605.031.A3/OS3.0.304.0.WGUINXM:user/release-keys` |
| `ro.system.build.version.incremental` | `OS3.0.304.0.WGUINXM` |
| `ro.system.build.version.release` | `16` |
| `ro.system.build.version.sdk` | `36` |
| `ro.system.build.id` | `BP2A.250605.031.A3` |
| `ro.system.build.date` | `Tue Dec  1 15:01:57 CST 2026` |
| `ro.build.version.security_patch` | `2026-12-01` |

## What the OTA contains

The zip is a **full `payload.bin` OTA**, not a fastboot package:

```
META-INF/com/android/metadata
META-INF/com/android/metadata.pb
META-INF/com/android/otacert
apex_info.pb
care_map.pb
payload.bin             4,618,017,221 bytes
payload_properties.txt
```

There is no `super.img` file inside the archive. `payload.bin` contains the
logical partitions directly (`system`, `system_ext`, `product`, `vendor`, …),
so dumping those partitions is equivalent to unpacking `super.img` and then
unpacking its logical partitions.

Partitions listed by the payload (relevant ones):

| Partition | Payload size | Raw image size | Filesystem |
| --- | --- | --- | --- |
| `system` | 1.4 GB | 1,398,783,488 bytes | ext4 |
| `system_ext` | 839 MB | 839,598,080 bytes | EROFS (LZ4_0PADDING) |

Raw image SHA-256:

```
22b72b258f1426f77f341539301476593dfba94825a8d0ae39b2388aca2913f5  system.img
32b657fa59df8bf2446be1a7dd76ef84237b932812f4971a1121e9c208eaf28d  system_ext.img
```

### `system.img` layout note

`system.img` is an ext4 image with a small root wrapper (empty `product/`,
`vendor/`, `system_ext/`, … mount points). The real `/system` content is the
`system/` directory inside the image. The `system.tar.zst` asset contains that
real `/system` tree directly (`./framework`, `./priv-app`, `./etc`, …).

`system_ext.img` is EROFS and extracts directly to the `/system_ext` tree.

## Extracted tree statistics

| Tree | Files | Symlinks | Directories | Disk usage |
| --- | ---: | ---: | ---: | ---: |
| `/system` | 3,718 | 394 | 227 | 1.3 GiB |
| `/system_ext` | 3,448 | 26 | 510 | 1.4 GiB |

Total: 7,166 regular files, 1,248 symlinks, 737 directories.

Full per-file SHA-256 and mode/size/path listings are in this directory:

- `system-SHA256SUMS.txt`
- `system_ext-SHA256SUMS.txt`
- `system-filelist.txt`
- `system_ext-filelist.txt`
- `SHA256SUMS-binaries.txt`

## Where the extracted files are published

Because the trees are ~2.7 GiB and GitHub rejects files over 100 MiB, the
complete extraction is published as release assets:

<https://github.com/promikailamin/hyperos_haptic_ports/releases/tag/flame-os3.0.304.0.WGUINXM-system>

| Asset | SHA-256 |
| --- | --- |
| `system.tar.zst` | `68cba862eaec52cf9919ddf73600b17d9a161950d43920abca5bafdc1ef53b55` |
| `system_ext.tar.zst` | `132ed237380e12134f2f0f03de2913c661f2601f4cd02b7b0ba454f3c8481460` |
| `flame_OS3.0.304.0.WGUINXM_system.img` | `22b72b258f1426f77f341539301476593dfba94825a8d0ae39b2388aca2913f5` |
| `flame_OS3.0.304.0.WGUINXM_system_ext.img` | `32b657fa59df8bf2446be1a7dd76ef84237b932812f4971a1121e9c208eaf28d` |

Archives are zstd-compressed tar files; paths are relative to the filesystem
root.

## Reproduce

Use the scripts in this workspace:

```bash
# Download + verify + extract the published release assets
.agent-work/tools/fetch-flame-system.sh ./flame-extracted

# Or redo the whole pipeline from the OTA (download, payload dump, extract)
.agent-work/tools/extract-ota-system.sh
```

The extraction commands used were, in short:

```bash
# 1. Dump the two logical partitions from payload.bin
payload-dumper-go -p system,system_ext -o images ota.zip

# 2. Extract /system (ext4)
sudo mount -o loop,ro images/system.img /mnt/sysro
sudo cp -a /mnt/sysro/system/. extracted/system/
sudo umount /mnt/sysro

# 3. Extract /system_ext (EROFS)
fsck.erofs --extract=extracted/system_ext images/system_ext.img
```

## Verification

```bash
cd .agent-work/outputs/flame-os3.0.304.0.WGUINXM
sha256sum -c SHA256SUMS-binaries.txt   # for files that are present
```

After downloading the release archives:

```bash
tar -I zstd -xf system.tar.zst
tar -I zstd -xf system_ext.tar.zst
# verify the trees
(cd system && sha256sum -c ../system-SHA256SUMS.txt)
(cd system_ext && sha256sum -c ../system_ext-SHA256SUMS.txt)
```
