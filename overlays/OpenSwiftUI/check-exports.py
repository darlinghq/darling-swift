#!/usr/bin/env python3
# Copyright (C) 2026 Lubos Dolezel
"""Checks what SwiftUICore.framework and SwiftUI.framework export after the link that splits the module SwiftUI.

check-exports.py <llvm-nm> <file that lists the objects, one a line> <SwiftUICore> <SwiftUI> <required-exports.txt>

For every slice:
- every name the objects define for other images is exported by one of the two (what one framework linked from the same
  objects would export is what the two export together);
- SwiftUICore imports nothing that only SwiftUI defines, since SwiftUI is above it and may not be loaded;
- every name of required-exports.txt is exported by one of the two (SwiftUI re-exports SwiftUICore, so a program that
  binds a name to SwiftUI finds it in either), and by SwiftUICore where its line says so.
"""
import subprocess
import sys


def nm(tool, args):
    return subprocess.run([tool] + args, check=True, capture_output=True, text=True).stdout.splitlines()


def archs(tool, path):
    # "<path> (for architecture x86_64):" heads each slice of a fat file; a thin file has no such line.
    found = [line.rsplit(" ", 1)[1].rstrip("):") for line in nm(tool, ["--arch=all", path]) if " (for architecture " in line]
    return found or [None]


def symbols(tool, arch, args, path):
    flags = [f"--arch={arch}"] if arch else []
    return {line.split()[-1] for line in nm(tool, flags + args + [path]) if line and not line.endswith(":")}


def defined_for_others(tool, arch, path):
    flags = [f"--arch={arch}"] if arch else []
    names = set()
    for line in nm(tool, flags + ["-m", "--extern-only", "--defined-only", path]):
        # nm -m marks a hidden name "private external" or "weak private external".
        if " external " in line and "private external" not in line:
            names.add(line.split()[-1])
    return names


def report(what, names):
    if names:
        print(f"check-exports: {what}: {len(names)} names, for example:")
        for name in sorted(names)[:20]:
            print(f"  {name}")
    return bool(names)


def main():
    if len(sys.argv) != 6:
        sys.exit(__doc__)
    tool, object_list, core, ui, required_list = sys.argv[1:]
    with open(object_list) as f:
        objects = [line for line in f.read().splitlines() if line]
    with open(required_list) as f:
        required = {line for line in f.read().splitlines() if line and not line.startswith("#")}
    failed = False
    for arch in archs(tool, ui):
        core_exports = symbols(tool, arch, ["--extern-only", "--defined-only", "--just-symbol-name"], core)
        ui_exports = symbols(tool, arch, ["--extern-only", "--defined-only", "--just-symbol-name"], ui)
        exports = core_exports | ui_exports
        defined = set()
        for obj in objects:
            defined |= defined_for_others(tool, arch, obj)
        imports = symbols(tool, arch, ["--undefined-only", "--just-symbol-name"], core)
        where = f" ({arch})" if arch else ""
        failed |= report(f"defined by the objects and exported by neither framework{where}", defined - exports)
        failed |= report(f"imported by SwiftUICore and defined only by SwiftUI{where}", (imports & ui_exports) - core_exports)
        in_core = {line.split()[1] for line in required if line.startswith("SwiftUICore ")}
        anywhere = {line for line in required if " " not in line}
        failed |= report(f"required and exported by neither framework{where}", anywhere - exports)
        failed |= report(f"required of SwiftUICore and not exported by it{where}", in_core - core_exports)
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
