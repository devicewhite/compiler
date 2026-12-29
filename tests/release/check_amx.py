#!/usr/bin/env python3
"""Check that an .amx file is a 32-bit-cell AMX with a sane header.

Usage: check_amx.py <file.amx>
Exits non-zero and prints why when the header does not match.
"""
import struct
import sys

AMX_MAGIC_32 = 0xF1E0


def main():
    path = sys.argv[1]
    with open(path, "rb") as handle:
        data = handle.read()
    if len(data) < 8:
        print(f"{path}: too small ({len(data)} bytes)")
        return 1
    size, magic = struct.unpack_from("<iH", data, 0)
    file_version, amx_version = data[6], data[7]
    print(f"{path}: {len(data)} bytes, header size {size}, "
          f"magic 0x{magic:04x}, file_ver {file_version}, amx_ver {amx_version}")
    if magic != AMX_MAGIC_32:
        print(f"{path}: magic is not the 32-bit-cell magic 0xf1e0")
        return 1
    if size != len(data):
        print(f"{path}: header size does not match the file size")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
