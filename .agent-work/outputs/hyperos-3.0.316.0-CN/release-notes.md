# veux HyperOS 3.0.316.0 CN "Ultra Debloated - Plus" — all super partitions

Extraction of every real logical partition from `imgs/super.img` in the public
`UltraDebloatedPlus-3.0.316.0-CN.zip` package.

- Device: Redmi Note 11 Pro 5G / Poco X4 Pro 5G (`veux` / `peux`)
- Source Google Drive file: `1GYKYmQcAtReEY99MbkkflPXs0cD3Dv5G`
- ZIP SHA-256: `a638f24c2632ff53bc238c0c96b4afead5419038d6a704f0ac154ca74dd59df4`
- super.img SHA-256: `e8f5f1edeff820012920680e4bf2586fe77f3feaa01ef5a2969bf5ba1f28ca3b`
- system fingerprint: `Xiaomi/missi/missi:16/BP2A.250605.031.A3/16OS3.1.260708.214314857.QCPECN.S:user/release-keys`
- product fingerprint: `Redmi/veux/miproduct:16/BP2A.250605.031.A3/OS3.0.316.0.WNRCNXM:user/release-keys`

## Assets

| Asset | Contents | Size | SHA-256 |
| --- | --- | ---: | --- |
| `system.tar.zst` | real `/system` tree | 689 MiB | `a940c799b2df3be605e32b18277a746557726a8c198254c6525c354feab54fd0` |
| `system_ext.tar.zst` | `/system_ext` tree | 584 MiB | `68b7b0562f1ffc4741e622c8e676441fac839394d3f7e7d370e0b9eca174473f` |
| `product.tar.zst.part-00` | `/product` archive part 1/2 | 2.0 GiB | `0b2197cf18a1a850c35cbce1ba6528f1288a1b39ca0c3d5e953d098cdc9efc16` |
| `product.tar.zst.part-01` | `/product` archive part 2/2 | 360 MiB | `6e301291707f8eaf9ef9cdc29358d3dd35ac63b278acc8d0984e7b692684d790` |
| `product.tar.zst` (reassembled) | `/product` tree | 2.3 GiB | `6fdd09f3c32b409562feb5dcabe7d886c319c1fa6eb944609751136ee82f05f7` |
| `vendor.tar.zst` | `/vendor` tree | 582 MiB | `945c6efc76cbd183646329a5ae2e5f73f64f4069955217d329a3ac3273fc4b1a` |
| `odm.tar.zst` | `/odm` tree | 461 KiB | `760b029d44be037669f9a8a803028ed021c0e48b3f875287648f27e262d9c08e` |
| `mi_ext.tar.zst` | `/mi_ext` tree | 105 KiB | `4409c7349fdd7cee743b6836bfb2196026497568e83c778e67b5a347f168c5d7` |
| `system-root-extras.tar.zst` | system-as-root wrapper | 1.2 KiB | `23276c0b5671b90d528f734a300e2f26405211cf983a780bcfc26bcc4364dfc9` |
| `veux_3.0.316.0-CN_system.img` | raw ext4 `system.img` | 1.36 GiB | `c2d931e550e7b8ebdd0d9e093d2660d3af72c82d2d42de59dea1d45b921c1177` |
| `veux_3.0.316.0-CN_system_ext.img` | raw ext4 `system_ext.img` | 1.36 GiB | `8ca00fa1842e8549579590ebf075cda8779cf3dc030d81dc8558f2fb00b22cad` |
| `veux_3.0.316.0-CN_vendor.img` | raw ext4 `vendor.img` | 1.40 GiB | `90c767c35c994917cd9f17e98e8191de0ea18ba9397ef677ee8f4a766a068d87` |
| `veux_3.0.316.0-CN_odm.img` | raw ext4 `odm.img` | 3.1 MiB | `1f99f880cc9c903c28d59243caa2da570dfdbb430512fbc297ddb876d6728423` |
| `veux_3.0.316.0-CN_mi_ext.img` | raw ext4 `mi_ext.img` | 1.5 MiB | `8164922de183872cb9178bfb894378f0ae2ddb16f03baa9add238e0e1eaf3119` |

`product.tar.zst` is split into two parts because it exceeds GitHub's 2 GiB
per-asset limit:

```bash
cat product.tar.zst.part-* > product.tar.zst
sha256sum -c product.tar.zst-SHA256SUMS.txt
```

The raw `product.img` (3.7 GiB) is not published for the same reason; recreate
it with `.agent-work/tools/extract-hyperos-3.0.316.0-CN.sh`.

Manifests: `system-SHA256SUMS.txt`, `system_ext-SHA256SUMS.txt`,
`product-SHA256SUMS.txt`, `vendor-SHA256SUMS.txt`, `odm-SHA256SUMS.txt`,
`mi_ext-SHA256SUMS.txt`, the corresponding `*-filelist.txt` files,
`system-root-extras-filelist.txt`, `partition-images-SHA256SUMS.txt`,
`product.tar.zst-parts-SHA256SUMS.txt`, `product.tar.zst-SHA256SUMS.txt` and
`SHA256SUMS-binaries.txt`.

## super.img partitions

The liblp metadata (version 10.0) has six real `_a` partitions and empty `_b`
placeholders. All six are extracted here:

| Partition | Size (bytes) | Filesystem |
| --- | ---: | --- |
| `system_a` | 1,456,746,496 | ext4 |
| `system_ext_a` | 1,461,755,904 | ext4 |
| `product_a` | 4,016,533,504 | ext4 |
| `vendor_a` | 1,497,980,928 | ext4 |
| `odm_a` | 3,301,376 | ext4 |
| `mi_ext_a` | 1,540,096 | ext4 |

## Notes

- `system.img` is a system-as-root image; `system.tar.zst` contains the real
  `/system` tree (the `system/` directory inside the image). The image-root
  wrapper files/symlinks are in `system-root-extras.tar.zst`.
- All partitions were extracted with a privileged read-only loop mount, so
  ownership, permission bits, symlinks and extended attributes are preserved.
- `lost+found` directories are intentionally omitted.

See `MANIFEST.md` for full build metadata, tree statistics, per-file manifests
and reproduction commands.
