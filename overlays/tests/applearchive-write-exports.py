#!/usr/bin/env python3
# Copyright (C) 2026 Lubos Dolezel
"""Checks that a built libswiftAppleArchive binary exports the Swift symbols of the Apple Archive write side that
Xcode's Swift package support binds (10 names, taken from the imports of those frameworks).

usage: applearchive-write-exports.py <path to libswiftAppleArchive.dylib> [<llvm-nm>]

Only symbol names are read (llvm-nm), no code.
"""
import subprocess
import sys

REQUIRED = [
    "_$s12AppleArchive0B10ByteStreamC011compressionD011appendingTo5flags11threadCountACSgAC_AA0B5FlagsVSitFZ",
    "_$s12AppleArchive0B10ByteStreamC011compressionD05using9writingTo9blockSize5flags11threadCountACSgAA0B11CompressionV_ACSiAA0B5FlagsVSitFZ",
    "_$s12AppleArchive0B10ByteStreamC08withFileD02fd14automaticClose_x6System0F10DescriptorV_SbxACKXEtKlFZ",
    "_$s12AppleArchive0B11CompressionV5lzfseACvgZ",
    "_$s12AppleArchive0B11CompressionVMa",
    "_$s12AppleArchive0B6HeaderC11FieldKeySetC010defaultForB0AEvgZ",
    "_$s12AppleArchive0B6HeaderC11FieldKeySetCMa",
    "_$s12AppleArchive0B6HeaderC11FieldKeySetCyAESgSScfc",
    "_$s12AppleArchive0B6StreamC06encodeC09writingTo11selectUsing5flags11threadCountACSgAA0b4ByteC0C_AA0B6HeaderC18EntryMessageStatusVAM0nO0V_6System8FilePathVAM0N10FilterDataOSgtcSgAA0B5FlagsVSitFZ",
    "_$s12AppleArchive0B6StreamC22writeDirectoryContents11archiveFrom4path6keySet11selectUsing5flags11threadCounty6System8FilePathV_AMSgAA0B6HeaderC08FieldKeyK0CAP18EntryMessageStatusVAP0wX0V_AmP0W10FilterDataOSgtcSgAA0B5FlagsVSitKF",
]


def main():
    if len(sys.argv) < 2:
        print("usage: applearchive-write-exports.py <binary> [<llvm-nm>]", file=sys.stderr)
        return 2
    nm = sys.argv[2] if len(sys.argv) > 2 else "llvm-nm"
    out = subprocess.run([nm, "--defined-only", "-g", sys.argv[1]], capture_output=True, text=True, check=True).stdout
    have = {line.split()[-1] for line in out.splitlines() if line.strip()}
    missing = [n for n in REQUIRED if n not in have]
    for n in missing:
        print("FAIL: %s is not exported" % n)
    if missing:
        print("FAIL: %d of %d names missing" % (len(missing), len(REQUIRED)))
        return 1
    print("PASS: all %d names are exported" % len(REQUIRED))
    return 0


if __name__ == "__main__":
    sys.exit(main())
