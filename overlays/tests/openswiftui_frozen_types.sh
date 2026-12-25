#!/bin/sh
# Checks that the SwiftUICore and SwiftUI modules built from OpenSwiftUI declare @frozen each type in
# swiftui_frozen_types.txt, as Apple's SwiftUI/SwiftUICore do: a client built against SwiftUI passes such a type by
# value, its stored properties in registers, and a SwiftUI that takes it by reference reads garbage (a Binding<String>
# argument crashed TextField(_:text:prompt:)). Reads both ABI descriptors that swiftc writes next to the modules
# (SwiftUICore.abi.json and SwiftUI.abi.json in each architecture directory of the module directory).
#
#   openswiftui_frozen_types.sh <module directory: the directory with one subdirectory per architecture>
set -eu

[ $# -eq 1 ] || { echo "usage: $0 <module directory>" >&2; exit 2; }
here=$(cd "$(dirname "$0")" && pwd)
found=0
fail=0
for archdir in "$1"/*; do
	[ -d "$archdir" ] || continue
	core_abi="$archdir/SwiftUICore.abi.json"
	ui_abi="$archdir/SwiftUI.abi.json"
	if [ ! -f "$core_abi" ] && [ ! -f "$ui_abi" ]; then
		continue
	fi
	found=1
	if [ ! -f "$core_abi" ] || [ ! -f "$ui_abi" ]; then
		echo "FAIL: $archdir: both SwiftUICore.abi.json and SwiftUI.abi.json are required"
		fail=1
		continue
	fi
	python3 - "$core_abi" "$ui_abi" "$here/swiftui_frozen_types.txt" <<"PY" || fail=1
import json, sys
core_abi, ui_abi, listing = sys.argv[1], sys.argv[2], sys.argv[3]
names = [l.strip() for l in open(listing) if l.strip() and not l.startswith("#")]
top = {}
origin = {}
conflicts = 0
for expected_module, abi in (("SwiftUICore", core_abi), ("SwiftUI", ui_abi)):
    root = json.load(open(abi))["ABIRoot"]
    for n in root.get("children", []):
        if n.get("kind") != "TypeDecl":
            continue
        # Ignore cross-module extension entries (e.g. SwiftUICore types extended in SwiftUI.abi.json).
        if n.get("moduleName") is not None and n.get("moduleName") != expected_module:
            continue
        is_frozen = "Frozen" in n.get("declAttributes", [])
        name = n["name"]
        if name in top and top[name] != is_frozen:
            where = "within %s" % abi if origin[name] == abi else "across %s and %s" % (origin[name], abi)
            print("FAIL: %s has conflicting Frozen attribute %s" % (name, where))
            conflicts += 1
            top[name] = top[name] and is_frozen
        else:
            top[name] = is_frozen
            origin[name] = abi
bad = conflicts
frozen_ok = 0
for name in names:
    if name not in top:
        print("FAIL: %s+%s: %s is not declared" % (core_abi, ui_abi, name)); bad += 1
    elif not top[name]:
        print("FAIL: %s+%s: %s is not frozen" % (core_abi, ui_abi, name)); bad += 1
    else:
        frozen_ok += 1
print("%s+%s: %d of %d types frozen" % (core_abi, ui_abi, frozen_ok, len(names)))
sys.exit(1 if bad else 0)
PY
done
[ "$found" -eq 1 ] || { echo "FAIL: no SwiftUICore.abi.json/SwiftUI.abi.json under $1"; exit 1; }
if [ "$fail" -eq 0 ]; then echo "PASS: openswiftui_frozen_types"; else echo "FAIL: openswiftui_frozen_types"; exit 1; fi
