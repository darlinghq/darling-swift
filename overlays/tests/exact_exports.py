#!/usr/bin/env python3
# Checks that a linked overlay dylib exports exactly the names of a list file: one demangled symbol per line,
# written from the declarations of the overlay's sources ('#' lines are comments). Only symbol names are read.
# Different symbols can demangle to the same text, so it also fails when there are more symbols than demangled names,
# and on an initializer exported only as its initializing entry (fc) where clients bind the allocating one (fC).
#
# usage: [ARCH=arm64] [NM=llvm-nm] [SWIFT_DEMANGLE=swift-demangle] exact_exports.py <list> <dylib>
import os
import subprocess
import sys


def main():
    if len(sys.argv) != 3:
        print("usage: exact_exports.py <list> <dylib>", file=sys.stderr)
        return 2
    with open(sys.argv[1]) as f:
        want = {line.strip() for line in f if line.strip() and not line.startswith("#")}
    nm = [os.environ.get("NM", "llvm-nm"), "-gjU", "--arch=" + os.environ.get("ARCH", "arm64"), sys.argv[2]]
    names = subprocess.run(nm, capture_output=True, text=True, check=True).stdout
    demangle = os.environ.get("SWIFT_DEMANGLE", "swift-demangle")
    have = set(subprocess.run([demangle], input=names, capture_output=True, text=True, check=True).stdout.splitlines())
    symbols = set(names.split())
    # A class's designated initializer exports both entries; fc alone leaves a client's fC reference unresolved.
    lone = sorted(s for s in symbols if s.startswith("_$s") and s.endswith("fc") and s[:-1] + "C" not in symbols)
    for name in sorted(want - have):
        print("FAIL: not exported: " + name)
    for name in sorted(have - want):
        print("FAIL: exported but not listed: " + name)
    for symbol in lone:
        print("FAIL: initializing entry without its allocating entry: " + symbol)
    if len(symbols) != len(have):
        print("FAIL: %d exported symbols but %d distinct demangled names" % (len(symbols), len(have)))
    if want != have or lone or len(symbols) != len(have):
        return 1
    print("PASS: exactly the %d listed names are exported" % len(want))
    return 0


if __name__ == "__main__":
    sys.exit(main())
