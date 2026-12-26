#!/usr/bin/env python3
"""Filters a checked-in ld64 -alias_list file against the actual SwiftUICore and SwiftUI objects.

filter-alias-list.py <aliases.txt> <core-objects-list> <ui-objects-list> <core-out> <ui-out>

For each thin or fat 64-bit Mach-O object file listed, collects:
- per-architecture external non-hidden defined symbols for SwiftUICore and SwiftUI;
- per-architecture definition multiplicity (including N_PEXT and N_WEAK_DEF), because ld64
  creates a combineNever AliasAtom for every non-translation-unit definition matching realName
  before coalescing duplicates;
- all non-STAB defined non-translation-unit symbols (including N_PEXT) across both units,
  so no alias collides with a symbol already defined in either link unit.

Emits <real> <alias> to core-out when <real> is uniquely defined and exported in every
architecture of core-objects, otherwise to ui-out under the same rule for ui-objects.
"""
import struct
import sys

FAT_MAGIC = 0xCAFEBABE
MH_MAGIC_64 = 0xFEEDFACF
LC_SYMTAB = 2
N_STAB, N_PEXT, N_TYPE, N_EXT = 0xE0, 0x10, 0x0E, 0x01
CPU_TYPES = {0x01000007: "x86_64", 0x0100000C: "arm64"}


def slices(data, path):
    if len(data) < 4:
        raise SystemExit(f"filter-alias-list: {path}: truncated Mach-O object")
    if struct.unpack_from(">I", data)[0] != FAT_MAGIC:
        return [(0, len(data))]
    if len(data) < 8:
        raise SystemExit(f"filter-alias-list: {path}: truncated fat header")
    count = struct.unpack_from(">I", data, 4)[0]
    table_end = 8 + 20 * count
    if table_end > len(data):
        raise SystemExit(f"filter-alias-list: {path}: truncated fat arch table")
    result = []
    for i in range(count):
        _, _, offset, size, _ = struct.unpack_from(">IIIII", data, 8 + 20 * i)
        if offset < table_end or offset + size > len(data):
            raise SystemExit(f"filter-alias-list: {path}: fat slice {i} out of bounds")
        result.append((offset, offset + size))
    return result


def symbols(data, base, end, path):
    if base + 32 > end:
        raise SystemExit(f"filter-alias-list: {path}: truncated mach_header_64")
    magic, cputype, _, _, ncmds, sizeofcmds = struct.unpack_from("<IIIIII", data, base)
    if magic != MH_MAGIC_64 or cputype not in CPU_TYPES:
        raise SystemExit(f"filter-alias-list: {path}: not a 64-bit Mach-O object")
    cmds_end = base + 32 + sizeofcmds
    if cmds_end > end:
        raise SystemExit(f"filter-alias-list: {path}: load commands exceed slice")
    offset = base + 32
    for _ in range(ncmds):
        if offset + 8 > cmds_end:
            raise SystemExit(f"filter-alias-list: {path}: truncated load command")
        command, size = struct.unpack_from("<II", data, offset)
        if size < 8 or offset + size > cmds_end:
            raise SystemExit(f"filter-alias-list: {path}: invalid load command size {size}")
        if command == LC_SYMTAB:
            if size < 24:
                raise SystemExit(f"filter-alias-list: {path}: truncated LC_SYMTAB")
            symoff, nsyms, stroff, strsize = struct.unpack_from("<IIII", data, offset + 8)
            sym_base = base + symoff
            sym_end = sym_base + 16 * nsyms
            str_base = base + stroff
            str_end = str_base + strsize
            if sym_end > end or str_end > end:
                raise SystemExit(f"filter-alias-list: {path}: symbol/string table out of bounds")
            for i in range(nsyms):
                entry = sym_base + 16 * i
                strx, n_type, _, _ = struct.unpack_from("<IBBH", data, entry)
                if strx >= strsize:
                    raise SystemExit(f"filter-alias-list: {path}: strx {strx} out of bounds")
                start = str_base + strx
                try:
                    nul = data.index(0, start, str_end)
                except ValueError:
                    raise SystemExit(f"filter-alias-list: {path}: unterminated string table entry")
                name = data[start:nul].decode("utf-8", errors="replace")
                yield cputype, name, n_type
        offset += size


def read_object_list(path):
    with open(path, encoding="utf-8") as f:
        return [line for line in f.read().splitlines() if line]


def scan_objects(paths, all_def):
    ext = {}
    def_counts = {}
    for path in paths:
        with open(path, "rb") as f:
            data = f.read()
        for base, end in slices(data, path):
            for cpu, name, n_type in symbols(data, base, end, path):
                if (n_type & N_STAB) or not (n_type & N_EXT) or (n_type & N_TYPE) == 0:
                    continue
                all_def.setdefault(cpu, set()).add(name)
                cpu_counts = def_counts.setdefault(cpu, {})
                cpu_counts[name] = cpu_counts.get(name, 0) + 1
                if not (n_type & N_PEXT):
                    ext.setdefault(cpu, set()).add(name)
    dups = {name for counts in def_counts.values() for name, count in counts.items() if count > 1}
    return ext, dups


def read_aliases(path):
    pairs = []
    with open(path, encoding="utf-8") as f:
        for lineno, raw in enumerate(f, 1):
            line = raw.split("#", 1)[0].strip()
            if not line:
                continue
            parts = line.split()
            if len(parts) != 2:
                raise SystemExit(
                    f"filter-alias-list: {path}:{lineno}: expected 2 fields, got {len(parts)}"
                )
            pairs.append((parts[0], parts[1]))
    return pairs


def write_aliases(path, pairs):
    with open(path, "w", encoding="utf-8") as f:
        f.write("# Generated by filter-alias-list.py\n")
        for real, alias in pairs:
            f.write(f"{real} {alias}\n")


def main():
    if len(sys.argv) != 6:
        sys.exit(__doc__)
    aliases_path, core_list_path, ui_list_path, core_out_path, ui_out_path = sys.argv[1:]

    all_def = {}
    core_ext, core_dups = scan_objects(read_object_list(core_list_path), all_def)
    ui_ext, ui_dups = scan_objects(read_object_list(ui_list_path), all_def)

    core_ext_all = set.intersection(*core_ext.values()) if core_ext else set()
    ui_ext_all = set.intersection(*ui_ext.values()) if ui_ext else set()
    any_def = set().union(*all_def.values()) if all_def else set()

    core_pairs = []
    ui_pairs = []
    seen_aliases = set()
    for real, alias in read_aliases(aliases_path):
        if real == alias or alias in any_def or alias in seen_aliases:
            continue
        if real in core_ext_all and real not in core_dups:
            core_pairs.append((real, alias))
            seen_aliases.add(alias)
        elif real in ui_ext_all and real not in ui_dups:
            ui_pairs.append((real, alias))
            seen_aliases.add(alias)

    write_aliases(core_out_path, core_pairs)
    write_aliases(ui_out_path, ui_pairs)


if __name__ == "__main__":
    main()
