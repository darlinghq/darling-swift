#!/bin/sh
# Host unit test for overlays/OpenSwiftUI/filter-alias-list.py.
# Generates synthetic thin and fat 64-bit Mach-O object files and verifies all filtering rules.
set -eu
ulimit -c 0

here=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
script="$here/../OpenSwiftUI/filter-alias-list.py"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

python3 - "$script" "$tmp" <<'PY'
import os
import struct
import subprocess
import sys

script, tmp = sys.argv[1], sys.argv[2]

FAT_MAGIC = 0xCAFEBABE
MH_MAGIC_64 = 0xFEEDFACF
LC_SYMTAB = 2
LC_UUID = 0x1B
N_STAB = 0x20
N_PEXT = 0x10
N_SECT = 0x0E
N_EXT = 0x01
N_WEAK_DEF = 0x0080
CPU_X86_64 = 0x01000007
CPU_ARM64 = 0x0100000C


def build_macho64(cputype, syms, prepend_uuid=False):
    """syms: list of (name, n_type) or (name, n_type, n_desc)."""
    strtab = bytearray(b"\x00")
    nlists = bytearray()
    for item in syms:
        if len(item) == 2:
            name, n_type = item
            n_desc = 0
        else:
            name, n_type, n_desc = item
        strx = len(strtab)
        strtab.extend(name.encode("utf-8") + b"\x00")
        nlists.extend(struct.pack("<IBBHQ", strx, n_type, 1, n_desc, 0x100))
    prefix_cmds = b""
    ncmds = 1
    if prepend_uuid:
        prefix_cmds = struct.pack("<II16s", LC_UUID, 24, b"\x01" * 16)
        ncmds = 2
    symtab_cmd_size = 24
    sizeofcmds = len(prefix_cmds) + symtab_cmd_size
    symoff = 32 + sizeofcmds
    stroff = symoff + len(nlists)
    header = struct.pack("<IIIIIIII", MH_MAGIC_64, cputype, 0, 1, ncmds, sizeofcmds, 0, 0)
    symtab_cmd = struct.pack("<IIIIII", LC_SYMTAB, symtab_cmd_size, symoff, len(syms), stroff, len(strtab))
    return header + prefix_cmds + symtab_cmd + bytes(nlists) + bytes(strtab)


def build_fat(slices):
    """slices: list of (cputype, macho_bytes)."""
    offset = 8 + 20 * len(slices)
    header = bytearray(struct.pack(">II", FAT_MAGIC, len(slices)))
    body = bytearray()
    for cputype, data in slices:
        header.extend(struct.pack(">IIIII", cputype, 0, offset, len(data), 0))
        body.extend(data)
        offset += len(data)
    return bytes(header) + bytes(body)


def write_file(name, data):
    path = os.path.join(tmp, name)
    mode = "wb" if isinstance(data, bytes) else "w"
    with open(path, mode) as f:
        f.write(data)
    return path


def run_filter(aliases_text, core_objs, ui_objs, tag):
    aliases_path = write_file(f"aliases-{tag}.txt", aliases_text)
    core_list = write_file(f"core-{tag}.txt", "\n".join(core_objs) + ("\n" if core_objs else ""))
    ui_list = write_file(f"ui-{tag}.txt", "\n".join(ui_objs) + ("\n" if ui_objs else ""))
    core_out = os.path.join(tmp, f"core-out-{tag}.txt")
    ui_out = os.path.join(tmp, f"ui-out-{tag}.txt")
    subprocess.run([sys.executable, script, aliases_path, core_list, ui_list, core_out, ui_out], check=True)
    with open(core_out, encoding="utf-8") as f:
        c = [l for l in f.read().splitlines() if l and not l.startswith("#")]
    with open(ui_out, encoding="utf-8") as f:
        u = [l for l in f.read().splitlines() if l and not l.startswith("#")]
    return c, u


def expect_fail(aliases_path, core_list, ui_list, tag):
    res = subprocess.run(
        [sys.executable, script, aliases_path, core_list, ui_list,
         os.path.join(tmp, f"bad-c-{tag}.txt"), os.path.join(tmp, f"bad-u-{tag}.txt")],
        capture_output=True,
        text=True,
    )
    assert res.returncode != 0, f"expected failure for {tag}"


EXT_DEF = N_SECT | N_EXT
PEXT_DEF = N_SECT | N_EXT | N_PEXT
LOCAL_DEF = N_SECT
STAB_EXT = N_STAB | N_SECT | N_EXT
EXT_UNDEF = N_EXT

core_arm64 = build_macho64(CPU_ARM64, [
    ("_core_real", EXT_DEF),
    ("_hidden_real", PEXT_DEF),
    ("_local_real", LOCAL_DEF),
    ("_stab_real", STAB_EXT),
    ("_arm_only_real", EXT_DEF),
    ("_collide_with_core_ext", EXT_DEF),
    ("_collide_with_core_pext", PEXT_DEF),
    ("_core_for_pext_collision", EXT_DEF),
    ("_core_for_ui_collision", EXT_DEF),
    ("_core_for_ui_pext_collision", EXT_DEF),
    ("_core_for_ext_collision", EXT_DEF),
    ("_undef_sym", EXT_UNDEF),
    ("_dup_real", EXT_DEF),
    ("_self_real", EXT_DEF),
    ("_weak_dup_real", EXT_DEF, N_WEAK_DEF),
    ("_pext_ext_dup_real", EXT_DEF),
], prepend_uuid=True)
core_x86 = build_macho64(CPU_X86_64, [
    ("_core_real", EXT_DEF),
    ("_hidden_real", PEXT_DEF),
    ("_local_real", LOCAL_DEF),
    ("_stab_real", STAB_EXT),
    ("_collide_with_core_ext", EXT_DEF),
    ("_collide_with_core_pext", PEXT_DEF),
    ("_core_for_pext_collision", EXT_DEF),
    ("_core_for_ui_collision", EXT_DEF),
    ("_core_for_ui_pext_collision", EXT_DEF),
    ("_core_for_ext_collision", EXT_DEF),
    ("_dup_real", EXT_DEF),
    ("_self_real", EXT_DEF),
    ("_weak_dup_real", EXT_DEF, N_WEAK_DEF),
    ("_pext_ext_dup_real", EXT_DEF),
])
# Second object in core creates duplicate real definitions (weak+weak and pext+ext).
core2_arm64 = build_macho64(CPU_ARM64, [
    ("_weak_dup_real", EXT_DEF, N_WEAK_DEF),
    ("_pext_ext_dup_real", PEXT_DEF),
    ("_core2_unique_real", EXT_DEF),
])
core2_x86 = build_macho64(CPU_X86_64, [
    ("_weak_dup_real", EXT_DEF, N_WEAK_DEF),
    ("_pext_ext_dup_real", PEXT_DEF),
    ("_core2_unique_real", EXT_DEF),
])
ui_arm64 = build_macho64(CPU_ARM64, [
    ("_ui_real", EXT_DEF),
    ("_ui_arm_only_real", EXT_DEF),
    ("_collide_with_ui", EXT_DEF),
    ("_collide_with_ui_pext", PEXT_DEF),
    ("_core_real", EXT_DEF),  # core takes precedence if present in both
])
ui_x86 = build_macho64(CPU_X86_64, [
    ("_ui_real", EXT_DEF),
    ("_collide_with_ui", EXT_DEF),
    ("_collide_with_ui_pext", PEXT_DEF),
    ("_core_real", EXT_DEF),
])

core_fat = write_file("core_fat.o", build_fat([(CPU_ARM64, core_arm64), (CPU_X86_64, core_x86)]))
core2_fat = write_file("core2_fat.o", build_fat([(CPU_ARM64, core2_arm64), (CPU_X86_64, core2_x86)]))
ui_fat = write_file("ui_fat.o", build_fat([(CPU_ARM64, ui_arm64), (CPU_X86_64, ui_x86)]))

aliases = "\n".join([
    "# comment line",
    "_core_real _core_alias # inline comment",
    "_core2_unique_real _core2_unique_alias",
    "_ui_real _ui_alias",
    "_hidden_real _hidden_alias",
    "_local_real _local_alias",
    "_stab_real _stab_alias",
    "_arm_only_real _arm_only_alias",
    "_ui_arm_only_real _ui_arm_only_alias",
    "_core_for_ext_collision _collide_with_core_ext",
    "_core_for_pext_collision _collide_with_core_pext",
    "_core_for_ui_collision _collide_with_ui",
    "_core_for_ui_pext_collision _collide_with_ui_pext",
    "_self_real _self_real",
    "_missing_real _dropped_first_dup",
    "_ui_real _dropped_first_dup",
    "_dup_real _dup_alias",
    "_ui_real _dup_alias",
    "_missing_real _missing_alias",
    "_undef_sym _undef_alias",
    "_weak_dup_real _weak_dup_alias",
    "_pext_ext_dup_real _pext_ext_dup_alias",
]) + "\n"

c_out, u_out = run_filter(aliases, [core_fat, core2_fat], [ui_fat], "fat")
assert c_out == [
    "_core_real _core_alias",
    "_core2_unique_real _core2_unique_alias",
    "_dup_real _dup_alias",
], f"unexpected core: {c_out}"
assert u_out == [
    "_ui_real _ui_alias",
    "_ui_real _dropped_first_dup",
], f"unexpected ui: {u_out}"

# Thin object case: _arm_only_real and _ui_arm_only_real are exported in the only slice.
core_thin = write_file("core_thin.o", core_arm64)
ui_thin = write_file("ui_thin.o", ui_arm64)
c_thin, u_thin = run_filter(
    "_arm_only_real _arm_only_alias\n_ui_arm_only_real _ui_arm_only_alias\n",
    [core_thin],
    [ui_thin],
    "thin",
)
assert c_thin == ["_arm_only_real _arm_only_alias"], f"unexpected thin core: {c_thin}"
assert u_thin == ["_ui_arm_only_real _ui_arm_only_alias"], f"unexpected thin ui: {u_thin}"

# Empty object lists produce valid comment-only output files.
c_empty, u_empty = run_filter(aliases, [], [], "empty")
assert c_empty == [] and u_empty == [], f"unexpected empty: {c_empty} {u_empty}"

# Malformed alias lines (1 field, 3 fields) must fail loudly.
empty_list = write_file("empty-list.txt", "")
expect_fail(write_file("aliases-bad1.txt", "_only_one_field\n"), empty_list, empty_list, "1field")
expect_fail(write_file("aliases-bad3.txt", "_a _b _c\n"), empty_list, empty_list, "3field")

# Bounds checks: truncated fat header and zero-sized load command must fail loudly.
valid_aliases = write_file("aliases-ok.txt", "_a _b\n")
trunc_fat = write_file("trunc_fat.o", struct.pack(">I", FAT_MAGIC) + b"\x00")
expect_fail(valid_aliases, write_file("trunc-list.txt", trunc_fat + "\n"), empty_list, "truncfat")
zero_cmd = write_file("zero_cmd.o", struct.pack("<IIIIIIIIII", MH_MAGIC_64, CPU_ARM64, 0, 1, 1, 8, 0, 0, LC_UUID, 0))
expect_fail(valid_aliases, write_file("zero-list.txt", zero_cmd + "\n"), empty_list, "zerocmd")

print("PASS: openswiftui_filter_alias_list")
PY
