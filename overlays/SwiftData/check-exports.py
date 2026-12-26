#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
"""Compares the names a built SwiftData library exports with those of the SDK's SwiftData.tbd (arm64-macos).

usage: check-exports.py <SwiftData.tbd> <built library> [<llvm-nm>] [--list]

Only symbol names are read (the .tbd, and llvm-nm -gU of our own build). Prints done/total, missing and extra counts and,
with --list, the names. Exits 1 when a name is exported that the .tbd does not list.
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
        # the first "symbols:" list of the block, up to its closing bracket
        names.update(re.findall(r"'([^']+)'", body.split("]", 1)[0]))
    return names


def main():
    args = [a for a in sys.argv[1:] if a != "--list"]
    show = "--list" in sys.argv
    if len(args) < 2:
        print(__doc__, file=sys.stderr)
        return 2
    nm = args[2] if len(args) > 2 else "llvm-nm"
    want = tbd_names(args[0])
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
