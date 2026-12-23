#!/bin/sh
# Checks that the SwiftUI module built from OpenSwiftUI declares @frozen each type in swiftui_frozen_types.txt, as SwiftUI does:
# a client built against SwiftUI passes such a type by value, its stored properties in registers, and a SwiftUI that takes it
# by reference reads garbage (a Binding<String> argument crashed TextField(_:text:prompt:)). For the types in
# swiftui_frozen_layouts.txt it also checks the stored instance properties, in order: a client that creates such a value
# from an inlinable initializer lays it out as SwiftUI's interface declares it. Reads the ABI descriptor that swiftc writes
# next to the module (SwiftUI.abi.json in each architecture directory of the module directory).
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
	python3 - "$abi" "$here/swiftui_frozen_types.txt" "$here/swiftui_frozen_layouts.txt" <<"PY" || fail=1
import json, sys
abi, listing, layouts = sys.argv[1], sys.argv[2], sys.argv[3]
names = [l.strip() for l in open(listing, encoding="utf-8") if l.strip() and not l.startswith("#")]
root = json.load(open(abi, encoding="utf-8"))["ABIRoot"]
types = {n["name"]: n for n in root.get("children", []) if n.get("kind") == "TypeDecl"}
bad = 0
for name in names:
    if name not in types:
        print("FAIL: %s: %s is not declared" % (abi, name)); bad += 1
    elif "Frozen" not in types[name].get("declAttributes", []):
        print("FAIL: %s: %s is not frozen" % (abi, name)); bad += 1
print("%s: %d of %d types frozen" % (abi, len(names) - bad, len(names)))
checked = 0
for line in open(layouts, encoding="utf-8"):
    if not line.strip() or line.startswith("#"):
        continue
    name, *expected = line.rstrip("\n").split("\t")
    checked += 1
    if name not in types:
        print("FAIL: %s: %s is not declared" % (abi, name)); bad += 1
        continue
    stored = ["%s:%s" % (c["name"], c["children"][0]["printedName"]) for c in types[name].get("children", [])
              if c.get("kind") == "Var" and c.get("hasStorage") and not c.get("static")]
    if stored != expected:
        print("FAIL: %s: %s stores %s, SwiftUI stores %s" % (abi, name, " ".join(stored) or "nothing", " ".join(expected))); bad += 1
print("%s: %d stored layouts checked" % (abi, checked))
sys.exit(1 if bad else 0)
PY
done
[ "$found" -eq 1 ] || { echo "FAIL: no SwiftUI.abi.json under $1"; exit 1; }
if [ "$fail" -eq 0 ]; then echo "PASS: openswiftui_frozen_types"; else echo "FAIL: openswiftui_frozen_types"; exit 1; fi
