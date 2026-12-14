# veux — ColorOS 17 `CP2A.260605.016` `/system` + `/system_ext` extraction

## Source

- **Device:** OnePlus Nord CE 2 5G (`veux`, model `CPH2573`, product `OP595DL1`)
- **Release package:** `ColorOS17-v198-veux-integration-v8-FINAL` (2026-12-10)
- **Google Drive file id:** `1OOwHlaSLPjzzRNiIhqatfx96ORr5ugOY`
- **URL:** <https://drive.google.com/file/d/1OOwHlaSLPjzzRNiIhqatfx96ORr5ugOY/view>
- **ZIP size:** 5,544,277,400 bytes
- **ZIP SHA-256:** `67008d496a9cad2c79204a7cbc1d72783f621ac3f3d5e07e51fd14576690fef0`
- **Zip integrity:** `unzip -t` → no errors

The ZIP is a flashable ColorOS 17 package. The parts used here are:

```
images/super.img        9,126,805,504 bytes
tools/installer/release-manifest.json
tools/installer/SHA256SUMS.txt
```

`images/super.img` SHA-256:
`718648bd378197ce363472094c1d233e3e55fd4c21911dd699d41c6d9c495d83`

The embedded installer manifest declares kernel `5.4.302~nebula/4b24f910`,
slot `a`, and states that the complete super payload was verified.

### Build information (from `system/build.prop` / `system_ext/etc/build.prop`)

| Property | Value |
| --- | --- |
| `ro.system.build.fingerprint` | `qti/qssi_64/qssi_64:17/CP2A.260605.016/1793246579074:user/release-keys` |
| `ro.system_ext.build.fingerprint` | `oplus/ossi/ossi:17/CP2A.260605.016/1793246579074:user/release-keys` |
| `ro.system.build.id` | `CP2A.260605.016` |
| `ro.system.build.version.incremental` | `1793246579074` |
| `ro.system.build.version.release` | `17` |
| `ro.system.build.version.sdk` | `37` |
| `ro.system.build.date` | `Thu Oct 29 12:02:59 CST 2026` |
| `ro.build.version.security_patch` | `2026-11-01` |

## super.img contents

`super.img` is a raw liblp dynamic-partition image (metadata version 10.2).
The metadata was parsed directly; it contains 26 partition entries (13 real
`_a` partitions plus empty `_b` placeholders), 13 extents, 3 groups and one
block device (`super`, size 9,126,805,504 bytes).

Logical partitions (non-empty ones):

| Partition | Size (bytes) |
| --- | ---: |
| `system_a` | 819,011,584 |
| `system_ext_a` | 810,786,816 |
| `product_a` | 147,206,144 |
| `my_product_a` | 1,278,488,576 |
| `my_stock_a` | 2,143,088,640 |
| `my_region_a` | 11,968,512 |
| `my_manifest_a` | 614,400 |
| `my_engineering_a` | 335,872 |
| `my_carrier_a` | 335,872 |
| `my_bigball_a` | 335,872 |
| `my_heytap_a` | 335,872 |
| `vendor_a` | 1,163,350,016 |
| `odm_a` | 28,520,448 |

The two partitions requested here were dumped and match the hashes embedded in
`tools/installer/release-manifest.json` exactly:

```
46f217842785d3d84407681c558c3be6e55d05ed68bcc22a41e7fc59fd5e4104  system.img
50bd85110b1c288651b91e2ae5cb648097c695065919c9f44099937f64667051  system_ext.img
```

Both images are **EROFS** filesystems using `LZ4_0PADDING` and
`BIG_PCLUSTER` compression.

### `system.img` layout note

`system.img` uses a **system-as-root** layout. The image root only contains a
handful of mount-point directories, symlinks (`bin -> /system/bin`,
`etc -> /system/etc`, `init -> /system/bin/init`, …) and the files
`init.environ.rc` / `init.environ.rc.patch`. The real `/system` content is the
`system/` directory inside the image. `system.tar.zst` contains that real
`/system` tree directly. The image-root extras are preserved separately in
`system-root-extras.tar.zst` so nothing is lost.

`system_ext.img` extracts directly to the `/system_ext` tree.

## Extracted tree statistics

| Tree | Files | Symlinks | Directories | Disk usage |
| --- | ---: | ---: | ---: | ---: |
| `/system` | 2,637 | 279 | 189 | 1.3 GiB |
| `/system_ext` | 2,803 | 11 | 396 | 1.5 GiB |
| system-root extras | 2 | 21 | 38 | < 64 KiB |

Total: 5,442 regular files, 311 symlinks, 623 directories.

Full per-file SHA-256 and mode/size/path listings are in this directory:

- `system-SHA256SUMS.txt`
- `system_ext-SHA256SUMS.txt`
- `system-filelist.txt`
- `system_ext-filelist.txt`
- `system-root-extras-filelist.txt`
- `SHA256SUMS-binaries.txt`
- `source-SHA256SUMS.txt`

## Where the extracted files are published

The trees are ~2.9 GiB and GitHub rejects files over 100 MiB, so the complete
extraction is published as release assets:

<https://github.com/promikailamin/hyperos_haptic_ports/releases/tag/veux-CP2A.260605.016-system>

| Asset | SHA-256 |
| --- | --- |
| `system.tar.zst` | `500e991bb97dee87c3882ccae9bd6eea9f20cd15dc9556c0eb20dbe944d92a8b` |
| `system_ext.tar.zst` | `7954df32813d2f82640abacc9b6e01ea190de2b88cf8780a67e2ca9d216e1c9d` |
| `system-root-extras.tar.zst` | `13d4824f31c4f48d03004347d0c06516d2fa388e77abe259c1e95454f7142b47` |
| `veux_CP2A.260605.016_system.img` | `46f217842785d3d84407681c558c3be6e55d05ed68bcc22a41e7fc59fd5e4104` |
| `veux_CP2A.260605.016_system_ext.img` | `50bd85110b1c288651b91e2ae5cb648097c695065919c9f44099937f64667051` |

Archives are zstd-compressed tar files; paths are relative to the filesystem
root. The raw EROFS images are also available because they are below the
2 GiB GitHub release asset limit. `super.img` itself (8.5 GiB) is not published;
use the script below to regenerate it from the Google Drive source.

## Reproduce

```bash
# Full pipeline: download from Google Drive, unpack super.img,
# dump system/system_ext, extract both EROFS trees, write archives.
.agent-work/tools/extract-veux-coloros17-system.sh

# Or download + verify + extract the published release assets only
.agent-work/tools/fetch-veux-system.sh ./veux-extracted
```

The key extraction commands are:

```bash
# 1. Extract super.img from the flashable ZIP
unzip -o source.zip images/super.img

# 2. Parse liblp metadata and dump the two logical partitions
.agent-work/tools/extract-super-partitions.py \
    --super super.img --out images --partitions system_a system_ext_a

# 3. Extract both EROFS images
fsck.erofs --extract=trees/system images/system.img
fsck.erofs --extract=trees/system_ext images/system_ext.img

# 4. The real /system tree is trees/system/system (system-as-root layout)
```

## Verification

```bash
cd .agent-work/outputs/veux-CP2A.260605.016
sha256sum -c SHA256SUMS-binaries.txt   # for files that are present locally
```

After downloading the release archives:

```bash
tar -I zstd -xf system.tar.zst
tar -I zstd -xf system_ext.tar.zst
tar -I zstd -xf system-root-extras.tar.zst
(cd system && sha256sum -c ../system-SHA256SUMS.txt)
(cd system_ext && sha256sum -c ../system_ext-SHA256SUMS.txt)
```

## Limitations

- `fsck.erofs` ran unprivileged, so file owner/group fields are the build user
  rather than Android `system`/`root`; permission bits and symlinks are
  preserved.
- Extended attributes such as `security.capability` are not restored by this
  unprivileged extraction. This matches the limitations of the earlier flame
  extraction.
