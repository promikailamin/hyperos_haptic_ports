# veux ColorOS 17 `CP2A.260605.016` — `/system` + `/system_ext` + `/product` + `/vendor`

Extraction of the four main read-only partitions from the OnePlus Nord CE 2 5G
(`veux`, `CPH2573`) ColorOS 17 package
`ColorOS17-v198-veux-integration-v8-FINAL`.

Source Google Drive file: `1OOwHlaSLPjzzRNiIhqatfx96ORr5ugOY`

## Assets

| Asset | Contents | Size | SHA-256 |
| --- | --- | ---: | --- |
| `system.tar.zst` | real `/system` tree (from `system.img`) | ~668 MiB | `500e991bb97dee87c3882ccae9bd6eea9f20cd15dc9556c0eb20dbe944d92a8b` |
| `system_ext.tar.zst` | `/system_ext` tree | ~635 MiB | `7954df32813d2f82640abacc9b6e01ea190de2b88cf8780a67e2ca9d216e1c9d` |
| `product.tar.zst` | `/product` tree | ~124 MiB | `52e8f0db5aae08f9b468bab03eab6f88cce3e8df4f81c4aa5bad9dc2575fba27` |
| `vendor.tar.zst` | `/vendor` tree | ~485 MiB | `12c9143e95b444a1827be24f9808c931034c9d70409c01c47efe9a50d4e3bd69` |
| `system-root-extras.tar.zst` | system-as-root wrapper files/symlinks | 1.6 KiB | `13d4824f31c4f48d03004347d0c06516d2fa388e77abe259c1e95454f7142b47` |
| `veux_CP2A.260605.016_system.img` | raw EROFS `system.img` | 781 MiB | `46f217842785d3d84407681c558c3be6e55d05ed68bcc22a41e7fc59fd5e4104` |
| `veux_CP2A.260605.016_system_ext.img` | raw EROFS `system_ext.img` | 773 MiB | `50bd85110b1c288651b91e2ae5cb648097c695065919c9f44099937f64667051` |
| `veux_CP2A.260605.016_product.img` | raw EROFS `product.img` | 141 MiB | `f071d03fffc561b6bb13c1b775eeefff873e2202e77311f20440e4670dc66fb1` |
| `veux_CP2A.260605.016_vendor.img` | raw ext4 `vendor.img` | 1.09 GiB | `d1d5ffe9001dd84ddebea0bde38f58b3a1178aeec8ae928a59da4924f36370c6` |

Manifests: `system-SHA256SUMS.txt`, `system_ext-SHA256SUMS.txt`,
`product-SHA256SUMS.txt`, `vendor-SHA256SUMS.txt`, the corresponding
`*-filelist.txt` files, `system-root-extras-filelist.txt`,
`SHA256SUMS-binaries.txt`.

## Source verification

- ZIP SHA-256: `67008d496a9cad2c79204a7cbc1d72783f621ac3f3d5e07e51fd14576690fef0`
- `super.img` SHA-256: `718648bd378197ce363472094c1d233e3e55fd4c21911dd699d41c6d9c495d83`
- All four dumped partition images match the hashes embedded in the ZIP's own
  `tools/installer/release-manifest.json`.

## Notes

- `system.img` is a system-as-root EROFS image; the actual `/system` tree is
  the `system/` directory in the image and is what `system.tar.zst` contains.
- `system`, `system_ext` and `product` use EROFS with LZ4 + BIG_PCLUSTER
  compression. `vendor` is ext4.
- Extraction was performed unprivileged, so Android uid/gid and file
  capabilities are not preserved (permission bits and symlinks are).

See `MANIFEST.md` for the full device/build metadata, partition table and
reproduction commands.
