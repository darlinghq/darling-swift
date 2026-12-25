#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
"""Compares the names a built AppIntents-family library exports with those of the SDK's .tbd (arm64-macos).

usage: check-exports.py <Framework.tbd> <built library> [<llvm-nm>] [--list] [--known <names.txt>]

Only symbol names are read (the .tbd, and llvm-nm -gU of our own build). Prints done/total, missing and extra counts and,
with --list, the missing names. --known adds a file of further names (one per line) that count as expected, for a library
whose public .tbd is not in the SDK; nothing from that file is committed. Exits 1 when a name is exported that neither lists.
"""
import re
import subprocess
import sys


def tbd_names(path):
    names = set()
    for block in open(path).read().split("  - targets:")[1:]:
        head, _, body = block.partition("symbols:")
        if "arm64-macos" not in head:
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
    want = tbd_names(args[0]) | known
    out = subprocess.run([nm, "-gU", "--defined-only", args[1]], capture_output=True, text=True, check=True).stdout
    have = {line.split()[-1] for line in out.splitlines() if line.strip()}
    done, missing, extra = want & have, want - have, have - want
    print("%d of %d names exported, %d missing, %d extra" % (len(done), len(want), len(missing), len(extra)))
    if show:
        for n in sorted(missing):
            print("MISSING", n)
    for n in sorted(extra):
        print("EXTRA", n)
    return 1 if extra else 0


if __name__ == "__main__":
    sys.exit(main())
