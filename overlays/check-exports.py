#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
"""Compares the names a built framework or library exports with those of the SDK's .tbd, slice by slice.

usage: check-exports.py <Framework.tbd> <built library> [<llvm-nm>] [--list] [--known <names.txt>]

Only symbol names are read (the .tbd, and llvm-nm -gU of our own build) and the Mach-O headers of our build. Prints for
each slice done/total, missing and extra counts and, with --list, the missing names. --known adds a file of further names (one per line) that count as expected, for a library
whose public .tbd is not in the SDK; nothing from that file is committed. Exits 1 when a slice exports a name that neither lists.
"""
import re
import struct
import subprocess
import sys

CPU_X86_64, CPU_ARM64 = 0x01000007, 0x0100000C


def slices(path):
    """The architectures of a thin or universal Mach-O file."""
    with open(path, "rb") as f:
        magic, count = struct.unpack(">II", f.read(8))
        if magic in (0xCAFEBABE, 0xCAFEBABF):
            size = 20 if magic == 0xCAFEBABE else 32
            cpus = [struct.unpack(">II", f.read(size)[:8]) for _ in range(count)]
        else:
            f.seek(0)
            magic, cpu, subtype = struct.unpack("<III", f.read(12))
            if magic != 0xFEEDFACF:
                sys.exit("%s: not a 64-bit Mach-O file" % path)
            cpus = [(cpu, subtype)]
    names = {CPU_X86_64: "x86_64", CPU_ARM64: "arm64"}
    result = []
    for cpu, subtype in cpus:
        if cpu not in names:
            sys.exit("%s: unknown cputype %#x" % (path, cpu))
        result.append("arm64e" if cpu == CPU_ARM64 and subtype & 0xFFFFFF == 2 else names[cpu])
    return result


def tbd_names(path, arch):
    names = set()
    for block in open(path).read().split("  - targets:")[1:]:
        head, _, body = block.partition("symbols:")
        if not re.search(r"\b%s-macos\b" % arch, head):
            continue
        for key, listing in re.findall(r"(symbols|objc-classes):\s*\[(.*?)\]", "symbols:" + body, re.S):
            for name in re.findall(r"'([^']+)'|([^\s,\[\]']+)", listing):
                name = name[0] or name[1]
                if name.startswith("$ld$"):
                    continue
                if key == "objc-classes":
                    names.update(("_OBJC_CLASS_$_" + name, "_OBJC_METACLASS_$_" + name))
                else:
                    names.add(name)
    return names


def main():
    argv = sys.argv[1:]
    show = "--list" in argv
    known = set()
    if "--known" in argv:
        i = argv.index("--known")
        known = set(open(argv[i + 1]).read().split())
        del argv[i:i + 2]
    args = [a for a in argv if a != "--list"]
    if len(args) < 2:
        print(__doc__, file=sys.stderr)
        return 2
    nm = args[2] if len(args) > 2 else "llvm-nm"
    wrong = False
    for arch in slices(args[1]):
        listed = tbd_names(args[0], arch)
        if not listed:
            sys.exit("%s lists no names for %s-macos" % (args[0], arch))
        want = listed | known
        out = subprocess.run([nm, "-gU", "--defined-only", "--arch=" + arch, args[1]], capture_output=True, text=True,
                             check=True).stdout
        have = {line.split()[-1] for line in out.splitlines() if line.strip() and not line.endswith(":")}
        done, missing, extra = want & have, want - have, have - want
        print("%s: %d of %d names exported, %d missing, %d extra" % (arch, len(done), len(want), len(missing), len(extra)))
        if show:
            for n in sorted(missing):
                print("MISSING", n)
        for n in sorted(extra):
            print("EXTRA", n)
        wrong = wrong or bool(extra)
    return 1 if wrong else 0


if __name__ == "__main__":
    sys.exit(main())
