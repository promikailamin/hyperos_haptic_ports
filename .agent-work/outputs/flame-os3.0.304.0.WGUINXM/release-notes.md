# Xiaomi 14 (flame) HyperOS 3.0 / Android 16 — /system & /system_ext

Source OTA:
`flame_in_global-ota_full-OS3.0.304.0.WGUINXM-user-16.0-f3500e7eac.zip`
https://cdnorg.d.miui.com/OS3.0.304.0.WGUINXM/flame_in_global-ota_full-OS3.0.304.0.WGUINXM-user-16.0-f3500e7eac.zip

Build: `OS3.0.304.0.WGUINXM` / Android 16 / region IN / device flame.

## Assets

| Asset | Description |
| --- | --- |
| `system.tar.zst` | Full extracted `/system` tree (root of the system filesystem) |
| `system_ext.tar.zst` | Full extracted `/system_ext` tree |
| `flame_OS3.0.304.0.WGUINXM_system.img` | Raw `system` partition image (ext4) |
| `flame_OS3.0.304.0.WGUINXM_system_ext.img` | Raw `system_ext` partition image (EROFS) |
| `SHA256SUMS-binaries.txt` | SHA-256 of OTA zip, images and archives |
| `system-SHA256SUMS.txt` | SHA-256 of every extracted system file |
| `system_ext-SHA256SUMS.txt` | SHA-256 of every extracted system_ext file |
| `system-filelist.txt` | mode/size/path listing for /system |
| `system_ext-filelist.txt` | mode/size/path listing for /system_ext |

## Extraction

The OTA is a `payload.bin` full OTA (no `super.img` inside the zip). The
`system` and `system_ext` partitions were dumped from `payload.bin` with
`payload-dumper-go`, so the result is identical to unpacking `super.img`
and then extracting those two logical partitions.

```bash
# archives
tar -I zstd -xf system.tar.zst
tar -I zstd -xf system_ext.tar.zst
```

Archive paths are relative to the filesystem root: `./framework/...`,
`./priv-app/...`, `./etc/...` for `/system`, and `./app/...`, `./lib64/...`
for `/system_ext`.

## Notes

- `system.img` has a small root wrapper; the real `/system` content lives
  under the `system/` directory of the image. The `system.tar.zst` archive
  contains that real `/system` content directly.
- The extracted trees are large (1.4 GB / 1.4 GB, ~7,100 files), so they are
  published as release assets instead of being committed directly to Git.
