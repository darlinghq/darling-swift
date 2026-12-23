#!/bin/sh
# Checks that the SwiftUI module built from OpenSwiftUI declares @frozen each type in swiftui_frozen_types.txt, as SwiftUI does:
# a client built against SwiftUI passes such a type by value, its stored properties in registers, and a SwiftUI that takes it
# by reference reads garbage (a Binding<String> argument crashed TextField(_:text:prompt:)). Reads the ABI descriptor that
# swiftc writes next to the module (SwiftUI.abi.json in each architecture directory of the module directory).
#
#   openswiftui_frozen_types.sh <module directory: the directory with one subdirectory per architecture>
set -eu

[ $# -eq 1 ] || { echo "usage: $0 <module directory>" >&2; exit 2; }
here=$(cd "$(dirname "$0")" && pwd)
found=0
fail=0
for abi in "$1"/*/SwiftUI.abi.json; do
	[ -f "$abi" ] || continue
	found=1
	python3 - "$abi" "$here/swiftui_frozen_types.txt" <<"PY" || fail=1
import json, sys
abi, listing = sys.argv[1], sys.argv[2]
names = [l.strip() for l in open(listing) if l.strip() and not l.startswith("#")]
root = json.load(open(abi))["ABIRoot"]
top = {n["name"]: "Frozen" in n.get("declAttributes", []) for n in root.get("children", []) if n.get("kind") == "TypeDecl"}
bad = 0
for name in names:
    if name not in top:
        print("FAIL: %s: %s is not declared" % (abi, name)); bad += 1
    elif not top[name]:
        print("FAIL: %s: %s is not frozen" % (abi, name)); bad += 1
print("%s: %d of %d types frozen" % (abi, len(names) - bad, len(names)))
sys.exit(1 if bad else 0)
PY
done
[ "$found" -eq 1 ] || { echo "FAIL: no SwiftUI.abi.json under $1"; exit 1; }
if [ "$fail" -eq 0 ]; then echo "PASS: openswiftui_frozen_types"; else echo "FAIL: openswiftui_frozen_types"; exit 1; fi
