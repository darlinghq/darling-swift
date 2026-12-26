#!/usr/bin/env python3
# Copyright (C) 2026 Lubos Dolezel
"""Copies SwiftUICore's objects, making global the hidden names that SwiftUI's objects use.

export-for-swiftui.py <output directory> <file that lists SwiftUICore's objects> <file that lists SwiftUI's objects>

SwiftUI and SwiftUICore are one Swift module linked into two libraries, so SwiftUI's code refers to names that the
compiler marked hidden (N_PEXT): it took both for one image. The copies, <output directory>/<index>.o in the order of the
list, have that mark cleared on exactly the names that SwiftUI's objects leave undefined. Objects are thin or fat 64-bit
Mach-O.
"""
import struct
import sys

FAT_MAGIC = 0xCAFEBABE
MH_MAGIC_64 = 0xFEEDFACF
LC_SYMTAB = 2
N_STAB, N_PEXT, N_TYPE, N_EXT = 0xE0, 0x10, 0x0E, 0x01
N_WEAK_REF = 0x40  # on a definition: the linker may hide it
CPU_TYPES = {0x01000007: "x86_64", 0x0100000C: "arm64"}


def slices(data):
    if struct.unpack_from(">I", data)[0] != FAT_MAGIC:
        return [0]
    count = struct.unpack_from(">I", data, 4)[0]
    return [struct.unpack_from(">IIIII", data, 8 + 20 * i)[2] for i in range(count)]


def symbols(data, base):
    """Yields (name, offset of the nlist_64 entry, n_type, n_desc) of the slice at base."""
    magic, cputype, _, _, ncmds = struct.unpack_from("<IIIII", data, base)
    if magic != MH_MAGIC_64 or cputype not in CPU_TYPES:
        raise SystemExit("export-for-swiftui: not a 64-bit Mach-O object")
    offset = base + 32
    for _ in range(ncmds):
        command, size = struct.unpack_from("<II", data, offset)
        if command == LC_SYMTAB:
            symoff, nsyms, stroff = struct.unpack_from("<III", data, offset + 8)
            for i in range(nsyms):
                entry = base + symoff + 16 * i
                strx, n_type, _, n_desc = struct.unpack_from("<IBBH", data, entry)
                start = base + stroff + strx
                yield cputype, bytes(data[start:data.index(0, start)]), entry, n_type, n_desc
        offset += size


def main():
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    output, core_list, ui_list = sys.argv[1:]
    with open(core_list) as f:
        core = [line for line in f.read().splitlines() if line]
    with open(ui_list) as f:
        ui = [line for line in f.read().splitlines() if line]
    used = set()
    for path in ui:
        with open(path, "rb") as f:
            data = f.read()
        for base in slices(data):
            for cpu, name, _, n_type, _ in symbols(data, base):
                if not n_type & N_STAB and n_type & N_EXT and n_type & N_TYPE == 0:
                    used.add((cpu, name))
    for index, path in enumerate(core):
        with open(path, "rb") as f:
            data = bytearray(f.read())
        for base in slices(data):
            for cpu, name, entry, n_type, n_desc in symbols(data, base):
                if not n_type & N_STAB and n_type & N_PEXT and n_type & N_TYPE and (cpu, name) in used:
                    data[entry + 4] = (n_type & ~N_PEXT) | N_EXT
                    struct.pack_into("<H", data, entry + 6, n_desc & ~N_WEAK_REF)
        with open(f"{output}/{index}.o", "wb") as f:
            f.write(data)


if __name__ == "__main__":
    main()
