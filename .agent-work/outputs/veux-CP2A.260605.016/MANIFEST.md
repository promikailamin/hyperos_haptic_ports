# veux — ColorOS 17 `CP2A.260605.016` `/system` + `/system_ext` + `/product` + `/vendor`

## Source

- **Device:** OnePlus Nord CE 2 5G (`veux`, model `CPH2573`)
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

### Build information

| Property | Value |
| --- | --- |
| `ro.system.build.fingerprint` | `qti/qssi_64/qssi_64:17/CP2A.260605.016/1793246579074:user/release-keys` |
| `ro.system_ext.build.fingerprint` | `oplus/ossi/ossi:17/CP2A.260605.016/1793246579074:user/release-keys` |
| `ro.product.build.fingerprint` | `qti/qssi_64/qssi_64:17/CP2A.260605.016/1793246579074:user/release-keys` |
| `ro.system.build.id` | `CP2A.260605.016` |
| `ro.system.build.version.incremental` | `1793246579074` |
| `ro.system.build.version.release` | `17` |
| `ro.system.build.version.sdk` | `37` |
| `ro.system.build.date` | `Thu Oct 29 12:02:59 CST 2026` |
| `ro.build.version.security_patch` | `2026-11-01` |
| `ro.vendor.build.id` | `CP2A.260605.016` |
| `ro.vendor.build.version.release` | `17` |
| `ro.vendor.build.version.sdk` | `37` |
| `ro.vendor.build.security_patch` | `2026-09-01` |
| `ro.vendor.build.fingerprint` | `Redmi/veux_eea/veux:13/TKQ1.221114.001/V816.0.13.0.TKCEUXM:user/release-keys` |

The ColorOS port keeps the HyperOS/Redmi base vendor fingerprint while overriding
`ro.vendor.build.id`/release/SDK to the ColorOS 17 build, which is expected for
this integration package.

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

The four requested partitions were dumped and match the hashes embedded in
`tools/installer/release-manifest.json` exactly:

```
46f217842785d3d84407681c558c3be6e55d05ed68bcc22a41e7fc59fd5e4104  system.img
50bd85110b1c288651b91e2ae5cb648097c695065919c9f44099937f64667051  system_ext.img
f071d03fffc561b6bb13c1b775eeefff873e2202e77311f20440e4670dc66fb1  product.img
d1d5ffe9001dd84ddebea0bde38f58b3a1178aeec8ae928a59da4924f36370c6  vendor.img
```

`system`, `system_ext` and `product` are **EROFS** filesystems using
`LZ4_0PADDING` and `BIG_PCLUSTER` compression. `vendor` is an **ext4**
filesystem.

### Filesystem layout notes

`system.img` uses a **system-as-root** layout. The image root only contains a
handful of mount-point directories, symlinks (`bin -> /system/bin`,
`etc -> /system/etc`, `init -> /system/bin/init`, …) and the files
`init.environ.rc` / `init.environ.rc.patch`. The real `/system` content is the
`system/` directory inside the image. `system.tar.zst` contains that real
`/system` tree directly. The image-root extras are preserved separately in
`system-root-extras.tar.zst` so nothing is lost.

`system_ext.img`, `product.img` and `vendor.img` extract directly to their
respective `/system_ext`, `/product` and `/vendor` trees.

## Extracted tree statistics

| Tree | Files | Symlinks | Directories | Disk usage |
| --- | ---: | ---: | ---: | ---: |
| `/system` | 2,637 | 279 | 189 | 1.3 GiB |
| `/system_ext` | 2,803 | 11 | 396 | 1.5 GiB |
| `/product` | 230 | 0 | 51 | 165 MiB |
| `/vendor` | 2,008 | 291 | 149 | 1.1 GiB |
| system-root extras | 2 | 21 | 38 | < 64 KiB |

Total for the four filesystems: 7,678 regular files, 581 symlinks, 785
directories.

Full per-file SHA-256 and mode/size/path listings are in this directory:

- `system-SHA256SUMS.txt` / `system-filelist.txt`
- `system_ext-SHA256SUMS.txt` / `system_ext-filelist.txt`
- `product-SHA256SUMS.txt` / `product-filelist.txt`
- `vendor-SHA256SUMS.txt` / `vendor-filelist.txt`
- `system-root-extras-filelist.txt`
- `SHA256SUMS-binaries.txt`
- `source-SHA256SUMS.txt`

## Where the extracted files are published

The trees total over 4 GiB and GitHub rejects repository files over 100 MiB, so
the complete extraction is published as release assets:

<https://github.com/promikailamin/hyperos_haptic_ports/releases/tag/veux-CP2A.260605.016-system>

| Asset | SHA-256 |
| --- | --- |
| `system.tar.zst` | `500e991bb97dee87c3882ccae9bd6eea9f20cd15dc9556c0eb20dbe944d92a8b` |
| `system_ext.tar.zst` | `7954df32813d2f82640abacc9b6e01ea190de2b88cf8780a67e2ca9d216e1c9d` |
| `product.tar.zst` | `52e8f0db5aae08f9b468bab03eab6f88cce3e8df4f81c4aa5bad9dc2575fba27` |
| `vendor.tar.zst` | `12c9143e95b444a1827be24f9808c931034c9d70409c01c47efe9a50d4e3bd69` |
| `system-root-extras.tar.zst` | `13d4824f31c4f48d03004347d0c06516d2fa388e77abe259c1e95454f7142b47` |
| `veux_CP2A.260605.016_system.img` | `46f217842785d3d84407681c558c3be6e55d05ed68bcc22a41e7fc59fd5e4104` |
| `veux_CP2A.260605.016_system_ext.img` | `50bd85110b1c288651b91e2ae5cb648097c695065919c9f44099937f64667051` |
| `veux_CP2A.260605.016_product.img` | `f071d03fffc561b6bb13c1b775eeefff873e2202e77311f20440e4670dc66fb1` |
| `veux_CP2A.260605.016_vendor.img` | `d1d5ffe9001dd84ddebea0bde38f58b3a1178aeec8ae928a59da4924f36370c6` |

Archives are zstd-compressed tar files; paths are relative to the filesystem
root. The raw partition images are also available because they are below the
2 GiB GitHub release asset limit. `super.img` itself (8.5 GiB) is not published;
use the script below to regenerate it from the Google Drive source.

## Reproduce

```bash
# Full pipeline: download from Google Drive, unpack super.img, dump all four
# partitions, extract the filesystems, write manifests and archives.
.agent-work/tools/extract-veux-coloros17-partitions.sh

# Or download + verify + extract the published release assets only
.agent-work/tools/fetch-veux-all-partitions.sh ./veux-extracted
```

The key extraction commands are:

```bash
# 1. Extract super.img from the flashable ZIP
unzip -o source.zip images/super.img

# 2. Parse liblp metadata and dump the four logical partitions
.agent-work/tools/extract-super-partitions.py \
    --super super.img --out images \
    --partitions system_a system_ext_a product_a vendor_a

# 3. Extract EROFS images and the ext4 vendor image
fsck.erofs --extract=trees/system images/system.img
fsck.erofs --extract=trees/system_ext images/system_ext.img
fsck.erofs --extract=trees/product images/product.img
debugfs -R 'rdump / trees/vendor' images/vendor.img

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
tar -I zstd -xf product.tar.zst
tar -I zstd -xf vendor.tar.zst
(cd system && sha256sum -c ../system-SHA256SUMS.txt)
(cd system_ext && sha256sum -c ../system_ext-SHA256SUMS.txt)
(cd product && sha256sum -c ../product-SHA256SUMS.txt)
(cd vendor && sha256sum -c ../vendor-SHA256SUMS.txt)
```

## Limitations

- `fsck.erofs` and `debugfs` ran unprivileged, so file owner/group fields are
  the build user rather than Android `system`/`root`; permission bits and
  symlinks are preserved.
- Extended attributes such as `security.capability` are not restored by this
  unprivileged extraction. This matches the limitations of the earlier flame
  extraction.
- `vendor` is ext4, so its root contains the normal `lost+found` directory.
