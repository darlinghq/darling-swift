#!/usr/bin/env python3
# Copyright (C) 2026 Lubos Dolezel
# SPDX-License-Identifier: Apache-2.0
"""Compares the exported names of a built Swift package framework with a list of names.

usage: swiftpkg-exports.py <binary> <names.txt> <Module> [<llvm-nm>]

names.txt holds one exported symbol name per line (names only, the Swift mangled names the Xcode tools bind).
Every name must be exported. Any other export is reported as extra, except the one load marker
`__swift_FORCE_LOAD_$_swift<Module>` that the overlay build adds to every library. Known differences are lines of
the same file: `-name` is a wanted name that the build does not export, `+name` an export that is not wanted; one
that no longer differs is an error too. A fat binary is checked slice by slice. Exit status 1 when a slice differs
from the file in any other way.
"""
import re
import subprocess
import sys


def slices(nm, binary):
    """Returns {slice name: set of exported names}; llvm-nm headers each slice of a fat binary with '(for architecture X):'."""
    out = subprocess.run([nm, "--defined-only", "--extern-only", "-j", binary],
                         capture_output=True, text=True, check=True).stdout
    result = {"": set()}
    current = ""
    for line in out.splitlines():
        line = line.strip()
        header = re.match(r".* \(for architecture (\S+)\):$", line)
        if header:
            current = header.group(1)
            result[current] = set()
        elif line:
            result[current].add(line)
    if len(result) > 1:
        del result[""]
    return result


def main():
    if len(sys.argv) < 4:
        print(__doc__, file=sys.stderr)
        return 2
    binary, names, module = sys.argv[1:4]
    nm = sys.argv[4] if len(sys.argv) > 4 else "llvm-nm"
    lines = {line.strip() for line in open(names) if line.strip()}
    known_missing = {n[1:] for n in lines if n.startswith("-")}
    known_extra = {n[1:] for n in lines if n.startswith("+")}
    want = {n for n in lines if n[0] not in "-+"} | known_missing
    marker = "__swift_FORCE_LOAD_$_swift" + module
    failed = False
    for arch, have in slices(nm, binary).items():
        label = "[%s] " % arch if arch else ""
        missing = sorted(want - have - known_missing)
        extra = sorted(have - want - known_extra - {marker})
        stale = sorted((known_missing & have) | (known_extra - have))
        for n in missing[:20]:
            print("FAIL: %s%s is not exported" % (label, n))
        for n in extra[:20]:
            print("FAIL: %s%s is exported but not in the list" % (label, n))
        for n in stale[:20]:
            print("FAIL: %s%s is listed as a known difference but no longer differs" % (label, n))
        if missing or extra or stale:
            print("FAIL: %s%d of %d names missing, %d extra, %d stale" % (label, len(missing), len(want), len(extra), len(stale)))
            failed = True
        else:
            print("PASS: %s%d names, %d known missing, %d known extra" % (label, len(want), len(known_missing), len(known_extra)))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
