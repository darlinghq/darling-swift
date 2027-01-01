#!/usr/bin/env python3
"""Checks that every slice of a built libswiftsimd.dylib exports every name in simd-exports.txt, and that the
expected slices are there. The list holds what a client cannot inline from the SDK: conformance descriptors, the
matrix_* functions, the quaternion-to-matrix initialisers, debugDescription, the quaternions' Hashable,
_descriptionAsArray and the names the prebuilt libswiftSceneKit imports.

usage: simd-exports.py <path to libswiftsimd.dylib> <expected arch>...   (tools: $LLVM_NM, $LLVM_LIPO)

Only symbol names are read (llvm-nm), no code.
"""
import os
import subprocess
import sys


def run(*cmd):
    return subprocess.run(cmd, capture_output=True, text=True, check=True).stdout


def main():
    if len(sys.argv) < 3:
        print("usage: simd-exports.py <binary> <expected arch>...", file=sys.stderr)
        return 2
    binary, expected = sys.argv[1], sys.argv[2:]
    with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "simd-exports.txt")) as f:
        required = f.read().split()
    if not required:
        print("FAIL: simd-exports.txt is empty")
        return 1
    slices = run(os.environ.get("LLVM_LIPO", "llvm-lipo"), "-archs", binary).split()
    failed = False
    for arch in expected:
        if arch not in slices:
            print("FAIL: no %s slice" % arch)
            failed = True
    for arch in slices:
        out = run(os.environ.get("LLVM_NM", "llvm-nm"), "--arch=" + arch, "--defined-only", "-g", binary)
        have = {line.split()[-1] for line in out.splitlines() if line.strip()}
        missing = [n for n in required if n not in have]
        for n in missing:
            print("FAIL: %s: %s is not exported" % (arch, n))
        print("%s: %d of %d names exported" % (arch, len(required) - len(missing), len(required)))
        failed = failed or bool(missing)
    print("FAIL" if failed else "PASS: every slice (%s) exports all %d names" % (" ".join(slices), len(required)))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
