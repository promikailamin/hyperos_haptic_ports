#!/usr/bin/env python3
"""List/extract logical partitions from an Android dynamic-partition super image.

This is a small, dependency-free replacement for `lpunpack` that understands
the liblp metadata format (version 10.0-10.2). It handles raw and Android
sparse super images (sparse images are converted with `simg2img`).

Examples:
    # List all logical partitions
    ./extract-super-partitions.py --super super.img --list

    # Extract system_a and system_ext_a as images/system.img, images/system_ext.img
    ./extract-super-partitions.py --super super.img --out images \
        --partitions system_a system_ext_a

    # Verify extracted images against a sha256 manifest (sha256sum format)
    ./extract-super-partitions.py --super super.img --out images \
        --partitions system_a system_ext_a --manifest SHA256SUMS.txt
"""
import argparse
import hashlib
import os
import struct
import subprocess
import sys
import tempfile

GEOMETRY_MAGIC = 0x616C4467  # "gDla"
METADATA_MAGIC = 0x414C5030  # "LP\0A"
RESERVED_BYTES = 4096
GEOMETRY_SIZE = 4096
BLOCK_SIZE = 512

PARTITION_FMT = "<36sIIII"   # name, attributes, first_extent, num_extents, group
EXTENT_FMT = "<QIQI"         # num_sectors, target_type, target_data, target_source
GROUP_FMT = "<36sIQ"         # name, flags, maximum_size
BLOCK_DEVICE_FMT = "<QIIQ36sI"  # first_sector, alignment, alignment_offset, size, name, flags


def _name(raw):
    return raw.rstrip(b"\0").decode("utf-8", "replace")


def _is_sparse(path):
    with open(path, "rb") as f:
        return struct.unpack("<I", f.read(4))[0] == 0xED26FF3A


def _read_desc(header, offset):
    return struct.unpack_from("<III", header, offset)


def _read_table(f, table_start, desc, fmt):
    offset, count, entry_size = desc
    if entry_size != struct.calcsize(fmt):
        raise SystemExit(
            "unexpected entry size %d (expected %d)" % (entry_size, struct.calcsize(fmt))
        )
    f.seek(table_start + offset)
    out = []
    for _ in range(count):
        data = f.read(entry_size)
        if len(data) != entry_size:
            raise SystemExit("truncated metadata table")
        out.append(struct.unpack(fmt, data))
    return out


def load_metadata(path):
    with open(path, "rb") as f:
        f.seek(RESERVED_BYTES)
        geometry = f.read(GEOMETRY_SIZE)
        magic = struct.unpack_from("<I", geometry, 0)[0]
        if magic != GEOMETRY_MAGIC:
            raise SystemExit("not a liblp super image (bad geometry magic)")
        metadata_max_size, metadata_slot_count = struct.unpack_from("<II", geometry, 40)
        if metadata_slot_count < 1:
            raise SystemExit("geometry reports no metadata slots")

        metadata_start = RESERVED_BYTES + GEOMETRY_SIZE * 2
        slot = None
        for i in range(metadata_slot_count):
            start = metadata_start + metadata_max_size * i
            f.seek(start)
            candidate = f.read(256)
            if len(candidate) >= 256 and struct.unpack_from("<I", candidate, 0)[0] == METADATA_MAGIC:
                slot = (start, candidate)
                break
        if slot is None:
            raise SystemExit("could not find liblp metadata header")
        metadata_start, header = slot

        major, minor = struct.unpack_from("<HH", header, 4)
        header_size = struct.unpack_from("<I", header, 8)[0]
        tables_start = metadata_start + header_size

        if (major, minor) < (10, 2):
            # Older headers do not contain the tables_size/checksum fields in
            # the same place; the descriptors still live at these offsets.
            pass

        partitions = _read_table(f, tables_start, _read_desc(header, 80), PARTITION_FMT)
        extents = _read_table(f, tables_start, _read_desc(header, 92), EXTENT_FMT)
        groups = _read_table(f, tables_start, _read_desc(header, 104), GROUP_FMT)
        block_devices = _read_table(f, tables_start, _read_desc(header, 116), BLOCK_DEVICE_FMT)

    return {
        "major": major,
        "minor": minor,
        "partitions": partitions,
        "extents": extents,
        "groups": groups,
        "block_devices": block_devices,
    }


def unique_partition_names(partitions):
    seen = []
    for p in partitions:
        name = _name(p[0])
        if name not in seen:
            seen.append(name)
    return seen


def extract(meta, src, out_dir, wanted):
    parts_by_name = {_name(p[0]): p for p in meta["partitions"]}
    extents = meta["extents"]
    results = {}

    for wanted_name in wanted:
        if wanted_name not in parts_by_name:
            raise SystemExit("partition not found: %s" % wanted_name)
        _, _, first_extent, num_extents, _ = parts_by_name[wanted_name]
        out_name = wanted_name
        for suffix in ("_a", "_b"):
            if out_name.endswith(suffix):
                out_name = out_name[: -len(suffix)]
                break
        out_path = os.path.join(out_dir, out_name + ".img")

        h = hashlib.sha256()
        total = 0
        with open(src, "rb") as f, open(out_path, "wb") as o:
            for i in range(first_extent, first_extent + num_extents):
                num_sectors, target_type, target_data, _ = extents[i]
                if target_type != 0:
                    raise SystemExit("unsupported extent target type %d" % target_type)
                if num_sectors == 0:
                    continue
                f.seek(target_data * BLOCK_SIZE)
                remaining = num_sectors * BLOCK_SIZE
                while remaining:
                    chunk = f.read(min(remaining, 16 * 1024 * 1024))
                    if not chunk:
                        raise SystemExit("unexpected end of super image")
                    o.write(chunk)
                    h.update(chunk)
                    total += len(chunk)
                    remaining -= len(chunk)
        results[out_name] = (total, h.hexdigest())
        print("%-24s %12d bytes  %s" % (out_name, total, h.hexdigest()))
    return results


def read_manifest(path):
    entries = {}
    with open(path, encoding="utf-8") as f:
        for line in f:
            line = line.strip()
            if not line or line.startswith("#"):
                continue
            digest, _, name = line.partition("  ")
            if not name:
                continue
            entries[os.path.basename(name)] = digest
    return entries


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--super", required=True, help="path to super.img (raw or sparse)")
    ap.add_argument("--out", help="output directory for extracted partition images")
    ap.add_argument("--partitions", nargs="+", help="partition names to extract (e.g. system_a)")
    ap.add_argument("--manifest", help="sha256sum file used to verify extracted images")
    ap.add_argument("--list", action="store_true", help="list logical partitions and exit")
    args = ap.parse_args()

    if not os.path.isfile(args.super):
        raise SystemExit("super image not found: %s" % args.super)

    tmp = None
    src = args.super
    if _is_sparse(args.super):
        if not shutil_which("simg2img"):
            raise SystemExit("sparse super image requires simg2img (android-sdk-libsparse-utils)")
        tmp = tempfile.NamedTemporaryFile(prefix="super-raw-", suffix=".img", delete=False)
        tmp.close()
        subprocess.run(["simg2img", args.super, tmp.name], check=True)
        src = tmp.name

    try:
        meta = load_metadata(src)
        print("liblp metadata version %d.%d: %d partitions, %d extents, %d groups, %d block device(s)"
              % (meta["major"], meta["minor"], len(meta["partitions"]), len(meta["extents"]),
                 len(meta["groups"]), len(meta["block_devices"])))

        names = unique_partition_names(meta["partitions"])
        if args.list:
            for name in names:
                p = next(x for x in meta["partitions"] if _name(x[0]) == name)
                total = sum(meta["extents"][j][0] for j in range(p[2], p[2] + p[3]))
                print("%-24s %12d bytes  %d extent(s)" % (name, total * BLOCK_SIZE, p[3]))
            return 0

        if not args.partitions or not args.out:
            raise SystemExit("--out and --partitions are required unless --list is used")

        os.makedirs(args.out, exist_ok=True)
        results = extract(meta, src, args.out, args.partitions)

        if args.manifest:
            manifest = read_manifest(args.manifest)
            failed = False
            for name, (_, digest) in results.items():
                key = name + ".img"
                expected = manifest.get(key)
                if expected is None:
                    print("WARN: %s not present in manifest" % key)
                    continue
                if expected != digest:
                    print("FAIL: %s sha256 %s != %s" % (key, digest, expected))
                    failed = True
                else:
                    print("OK:   %s %s" % (key, digest))
            if failed:
                return 1
        return 0
    finally:
        if tmp is not None:
            try:
                os.unlink(tmp.name)
            except OSError:
                pass


def shutil_which(cmd):
    import shutil
    return shutil.which(cmd)


if __name__ == "__main__":
    sys.exit(main())
