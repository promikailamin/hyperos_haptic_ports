# veux — HyperOS 3.0.316.0 CN "Ultra Debloated - Plus" filesystem extraction

Extraction of every real logical partition inside `imgs/super.img` from the
public `UltraDebloatedPlus-3.0.316.0-CN.zip` package (issue #35).

## Source

- **Device:** Redmi Note 11 Pro 5G / Poco X4 Pro 5G (`veux` / `peux`)
- **ROM:** Ultra Debloated - Plus `3.0.316.0` CN (ported, Android 16)
- **Google Drive file id:** `1GYKYmQcAtReEY99MbkkflPXs0cD3Dv5G`
- **URL:** <https://drive.google.com/file/d/1GYKYmQcAtReEY99MbkkflPXs0cD3Dv5G/view>
- **ZIP size:** 4,884,383,217 bytes
- **ZIP SHA-256:** `a638f24c2632ff53bc238c0c96b4afead5419038d6a704f0ac154ca74dd59df4`
- **Zip integrity:** `unzip -t` → no errors

The ZIP is a flashable package. The part used here is:

```
imgs/super.img          9,126,805,504 bytes
```

`imgs/super.img` SHA-256:
`e8f5f1edeff820012920680e4bf2586fe77f3feaa01ef5a2969bf5ba1f28ca3b`

### Build information

| Property | Value |
| --- | --- |
| `ro.system.build.fingerprint` | `Xiaomi/missi/missi:16/BP2A.250605.031.A3/16OS3.1.260708.214314857.QCPECN.S:user/release-keys` |
| `ro.system_ext.build.fingerprint` | `Xiaomi/missi/missi:16/BP2A.250605.031.A3/16OS3.1.260708.214314857.QCPECN.S:user/release-keys` |
| `ro.product.build.fingerprint` | `Redmi/veux/miproduct:16/BP2A.250605.031.A3/OS3.0.316.0.WNRCNXM:user/release-keys` |
| `ro.vendor.build.fingerprint` | `Redmi/veux_global/veux:13/TKQ1.221114.001/V816.0.12.0.TKCMIXM:user/release-keys` |
| `ro.odm.build.fingerprint` | `Redmi/veux_global/veux:13/TKQ1.221114.001/V816.0.12.0.TKCMIXM:user/release-keys` |
| `ro.system.build.id` | `BP2A.250605.031.A3` |
| `ro.system.build.version.incremental` | `16OS3.1.260708.214314857.QCPECN.S` |
| `ro.system.build.version.release` | `16` |
| `ro.system.build.version.sdk` | `36` |
| `ro.system.build.date` | `Wed Jul  8 21:51:44 CST 2026` |
| `ro.build.version.security_patch` | `2026-07-01` |
| `ro.product.build.version.incremental` | `OS3.0.316.0.WNRCNXM` |

The port keeps the Redmi `veux` vendor/odm base (`V816.0.12.0.TKCMIXM`,
Android 13) while replacing the system/product trees with the HyperOS 3 /
Android 16 CN build, which is expected for this port.

## super.img contents

`super.img` is a raw liblp dynamic-partition image (metadata version 10.0).
The metadata contains 12 partition entries (6 real `_a` partitions plus empty
`_b` placeholders), 6 extents, 3 groups and one block device.

Logical partitions (non-empty ones):

| Partition | Size (bytes) | Filesystem | SHA-256 |
| --- | ---: | --- | --- |
| `system_a` | 1,456,746,496 | ext4 | `c2d931e550e7b8ebdd0d9e093d2660d3af72c82d2d42de59dea1d45b921c1177` |
| `system_ext_a` | 1,461,755,904 | ext4 | `8ca00fa1842e8549579590ebf075cda8779cf3dc030d81dc8558f2fb00b22cad` |
| `product_a` | 4,016,533,504 | ext4 | `274d5542dbf1a09d5bc60491c5e8db679b9076cd6a76692dd2076adbc9e42d31` |
| `vendor_a` | 1,497,980,928 | ext4 | `90c767c35c994917cd9f17e98e8191de0ea18ba9397ef677ee8f4a766a068d87` |
| `odm_a` | 3,301,376 | ext4 | `1f99f880cc9c903c28d59243caa2da570dfdbb430512fbc297ddb876d6728423` |
| `mi_ext_a` | 1,540,096 | ext4 | `8164922de183872cb9178bfb894378f0ae2ddb16f03baa9add238e0e1eaf3119` |

All six partitions were dumped and extracted. There are no `my_*` partitions
in this particular super image.

### Filesystem layout notes

`system.img` uses a **system-as-root** layout. The image root contains mount
point directories, symlinks (`bin -> /system/bin`, `etc -> /system/etc`,
`init -> /system/bin/init`, …) and `init.environ.rc`. The real `/system`
content is the `system/` directory inside the image. `system.tar.zst` contains
that real `/system` tree directly; the image-root wrapper is preserved in
`system-root-extras.tar.zst`.

`system_ext.img`, `product.img`, `vendor.img`, `odm.img` and `mi_ext.img`
extract directly to their respective trees.

All six filesystems are **ext4** (`ext_attr`, `extent`, `dir_index`,
`filetype`, …). They were extracted with a privileged read-only loop mount, so
ownership, permission bits, symlinks and extended attributes are preserved.

## Extracted tree statistics

| Tree | Files | Symlinks | Directories | Disk usage |
| --- | ---: | ---: | ---: | ---: |
| `/system` | 3,724 | 391 | 227 | 1.4 GiB |
| `/system_ext` | 3,270 | 25 | 297 | 1.4 GiB |
| `/product` | 1,545 | 0 | 459 | 3.7 GiB |
| `/vendor` | 3,923 | 261 | 147 | 1.4 GiB |
| `/odm` | 45 | 0 | 10 | 2.3 MiB |
| `/mi_ext` | 41 | 0 | 55 | 844 KiB |
| system-root extras | 1 | 20 | 29 | 120 KiB |

Full per-file SHA-256 and mode/owner/size/path listings are in this directory:

- `system-SHA256SUMS.txt` / `system-filelist.txt`
- `system_ext-SHA256SUMS.txt` / `system_ext-filelist.txt`
- `product-SHA256SUMS.txt` / `product-filelist.txt`
- `vendor-SHA256SUMS.txt` / `vendor-filelist.txt`
- `odm-SHA256SUMS.txt` / `odm-filelist.txt`
- `mi_ext-SHA256SUMS.txt` / `mi_ext-filelist.txt`
- `system-root-extras-SHA256SUMS.txt` / `system-root-extras-filelist.txt`
- `partition-images-SHA256SUMS.txt`
- `SHA256SUMS-binaries.txt`
- `product.tar.zst-parts-SHA256SUMS.txt`
- `product.tar.zst-SHA256SUMS.txt`

## Where the extracted files are published

The trees total over 8 GiB and GitHub rejects repository files over 100 MiB, so
the complete extraction is published as release assets:

<https://github.com/promikailamin/hyperos_haptic_ports/releases/tag/hyperos-3.0.316.0-CN-system>

| Asset | Contents | Size | SHA-256 |
| --- | --- | ---: | --- |
| `system.tar.zst` | real `/system` tree | 689 MiB | `a940c799b2df3be605e32b18277a746557726a8c198254c6525c354feab54fd0` |
| `system_ext.tar.zst` | `/system_ext` tree | 584 MiB | `68b7b0562f1ffc4741e622c8e676441fac839394d3f7e7d370e0b9eca174473f` |
| `product.tar.zst.part-00` | first part of `/product` archive | 2.0 GiB | `0b2197cf18a1a850c35cbce1ba6528f1288a1b39ca0c3d5e953d098cdc9efc16` |
| `product.tar.zst.part-01` | second part of `/product` archive | 360 MiB | `6e301291707f8eaf9ef9cdc29358d3dd35ac63b278acc8d0984e7b692684d790` |
| `product.tar.zst` | reassembled `/product` archive | 2.3 GiB | `6fdd09f3c32b409562feb5dcabe7d886c319c1fa6eb944609751136ee82f05f7` |
| `vendor.tar.zst` | `/vendor` tree | 582 MiB | `945c6efc76cbd183646329a5ae2e5f73f64f4069955217d329a3ac3273fc4b1a` |
| `odm.tar.zst` | `/odm` tree | 461 KiB | `760b029d44be037669f9a8a803028ed021c0e48b3f875287648f27e262d9c08e` |
| `mi_ext.tar.zst` | `/mi_ext` tree | 105 KiB | `4409c7349fdd7cee743b6836bfb2196026497568e83c778e67b5a347f168c5d7` |
| `system-root-extras.tar.zst` | system-as-root wrapper | 1.2 KiB | `23276c0b5671b90d528f734a300e2f26405211cf983a780bcfc26bcc4364dfc9` |
| `veux_3.0.316.0-CN_system.img` | raw ext4 `system.img` | 1.36 GiB | `c2d931e550e7b8ebdd0d9e093d2660d3af72c82d2d42de59dea1d45b921c1177` |
| `veux_3.0.316.0-CN_system_ext.img` | raw ext4 `system_ext.img` | 1.36 GiB | `8ca00fa1842e8549579590ebf075cda8779cf3dc030d81dc8558f2fb00b22cad` |
| `veux_3.0.316.0-CN_vendor.img` | raw ext4 `vendor.img` | 1.40 GiB | `90c767c35c994917cd9f17e98e8191de0ea18ba9397ef677ee8f4a766a068d87` |
| `veux_3.0.316.0-CN_odm.img` | raw ext4 `odm.img` | 3.1 MiB | `1f99f880cc9c903c28d59243caa2da570dfdbb430512fbc297ddb876d6728423` |
| `veux_3.0.316.0-CN_mi_ext.img` | raw ext4 `mi_ext.img` | 1.5 MiB | `8164922de183872cb9178bfb894378f0ae2ddb16f03baa9add238e0e1eaf3119` |

`product.tar.zst` is split because the archive is larger than the 2 GiB GitHub
release asset limit. Reassemble it with:

```bash
cat product.tar.zst.part-* > product.tar.zst
sha256sum -c product.tar.zst-SHA256SUMS.txt
```

The raw `product.img` (3.7 GiB) is not published because it exceeds the release
asset limit; regenerate it with the extraction script below.

Archives are zstd-compressed tar files; paths are relative to the filesystem
root.

## Reproduce

```bash
# Full pipeline: download from Google Drive, unpack super.img, dump and extract
# all six partitions, write manifests and archives.
.agent-work/tools/extract-hyperos-3.0.316.0-CN.sh

# Download + verify + extract the published release assets only
.agent-work/tools/fetch-hyperos-3.0.316.0-CN.sh ./hyperos-extracted

# Verify a completed local extraction
.agent-work/tests/verify-hyperos-3.0.316.0-CN.sh
```

The key extraction commands are:

```bash
# 1. Extract super.img from the flashable ZIP
unzip -o source.zip imgs/super.img

# 2. Parse liblp metadata and dump all real logical partitions
.agent-work/tools/extract-super-partitions.py \
    --super super.img --out images \
    --partitions system_a system_ext_a product_a vendor_a odm_a mi_ext_a

# 3. Extract the ext4 filesystems (root mount preserves ownership/xattrs)
sudo mount -o loop,ro images/system.img /mnt/sys
sudo cp -a /mnt/sys/system/. trees/system/      # system-as-root
sudo umount /mnt/sys
sudo mount -o loop,ro images/system_ext.img /mnt/sys_ext
sudo cp -a /mnt/sys_ext/. trees/system_ext/
sudo umount /mnt/sys_ext
# … same for product, vendor, odm, mi_ext
```

## Verification

```bash
cd .agent-work/outputs/hyperos-3.0.316.0-CN
sha256sum -c SHA256SUMS-binaries.txt   # for files that are present locally
```

After downloading the release archives:

```bash
cat product.tar.zst.part-* > product.tar.zst
sha256sum -c product.tar.zst-SHA256SUMS.txt
tar -I zstd -xf system.tar.zst
tar -I zstd -xf system_ext.tar.zst
tar -I zstd -xf product.tar.zst
tar -I zstd -xf vendor.tar.zst
tar -I zstd -xf odm.tar.zst
tar -I zstd -xf mi_ext.tar.zst
(cd system && sha256sum -c ../system-SHA256SUMS.txt)
(cd system_ext && sha256sum -c ../system_ext-SHA256SUMS.txt)
(cd product && sha256sum -c ../product-SHA256SUMS.txt)
(cd vendor && sha256sum -c ../vendor-SHA256SUMS.txt)
(cd odm && sha256sum -c ../odm-SHA256SUMS.txt)
(cd mi_ext && sha256sum -c ../mi_ext-SHA256SUMS.txt)
```

The full local verification (`verify-hyperos-3.0.316.0-CN.sh`) re-checks the
source ZIP, `super.img`, every partition image, every archive hash and the
extracted contents of every archive against these manifests.

## Limitations

- The trees are relative to each filesystem root; `/system` is the real
  system-as-root tree, with the wrapper in `system-root-extras.tar.zst`.
- SELinux labels are stored in the filesystem's `security.selinux` xattrs; the
  tar archives preserve xattrs where the local tar supports them, but labels
  are not separately enumerated in the manifests.
- `lost+found` directories from the ext4 images are intentionally omitted.
