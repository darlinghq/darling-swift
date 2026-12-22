#!/usr/bin/env python3
# Copyright (C) 2026 Lubos Dolezel
"""Checks that a built libswiftQuickLookUI.dylib exports the names that the macOS SDK's libswiftQuickLookUI.tbd lists for
arm64 (the 10 Swift symbols of QLPreviewReply and the force-load symbol): none missing but the 3 known gaps, none extra.
The known gaps are the initializing entry points (`cfc`) of the three convenience initializers: Swift 6.3.3 emits none
for a convenience initializer in this toolchain (observed difference from Apple's 6.2, cause not established).

usage: quicklookui-exports.py <path to libswiftQuickLookUI.dylib> [<llvm-nm>]

Only symbol names are read (llvm-nm), no code.
"""
import subprocess
import sys

WANTED = [
    "_$sSo14QLPreviewReplyC11QuickLookUIE11contextSize8isBitmap9drawUsingABSo6CGSizeV_SbySo12CGContextRefa_ABtKctcfC",
    "_$sSo14QLPreviewReplyC11QuickLookUIE11contextSize8isBitmap9drawUsingABSo6CGSizeV_SbySo12CGContextRefa_ABtKctcfc",
    "_$sSo14QLPreviewReplyC11QuickLookUIE14stringEncodingSS10FoundationE0G0VvM",
    "_$sSo14QLPreviewReplyC11QuickLookUIE14stringEncodingSS10FoundationE0G0Vvg",
    "_$sSo14QLPreviewReplyC11QuickLookUIE14stringEncodingSS10FoundationE0G0VvpMV",
    "_$sSo14QLPreviewReplyC11QuickLookUIE14stringEncodingSS10FoundationE0G0Vvs",
    "_$sSo14QLPreviewReplyC11QuickLookUIE17dataOfContentType11contentSize15createDataUsingAB07UniformI11Identifiers6UTTypeV_So6CGSizeV10Foundation0M0VABKctcfC",
    "_$sSo14QLPreviewReplyC11QuickLookUIE17dataOfContentType11contentSize15createDataUsingAB07UniformI11Identifiers6UTTypeV_So6CGSizeV10Foundation0M0VABKctcfc",
    "_$sSo14QLPreviewReplyC11QuickLookUIE18forPDFWithPageSize19createDocumentUsingABSo6CGSizeV_So11PDFDocumentCABKctcfC",
    "_$sSo14QLPreviewReplyC11QuickLookUIE18forPDFWithPageSize19createDocumentUsingABSo6CGSizeV_So11PDFDocumentCABKctcfc",
    "__swift_FORCE_LOAD_$_swiftQuickLookUI",
]


def main():
    if len(sys.argv) < 2:
        print("usage: quicklookui-exports.py <dylib> [<llvm-nm>]", file=sys.stderr)
        return 2
    nm = sys.argv[2] if len(sys.argv) > 2 else "llvm-nm"
    out = subprocess.run([nm, "-gU", "--format=just-symbols", sys.argv[1]], capture_output=True, text=True, check=True).stdout
    have = {line.strip() for line in out.splitlines() if line.strip()}
    missing = [n for n in WANTED if n not in have and not n.endswith("cfc")]
    gap = [n for n in WANTED if n not in have and n.endswith("cfc")]
    extra = sorted(have - set(WANTED))
    for n in missing:
        print("FAIL: %s is not exported" % n)
    for n in extra:
        print("FAIL: %s is exported but not in the .tbd" % n)
    print("%s: %d missing, %d known gap, %d extra of %d names" % ("FAIL" if missing or extra else "PASS", len(missing), len(gap), len(extra), len(WANTED)))
    return 1 if missing or extra else 0


if __name__ == "__main__":
    sys.exit(main())
