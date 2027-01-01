#!/bin/sh
# Stages the OpenSwiftUI sources of Darling as the one module SwiftUI (overlays/OpenSwiftUI/stage) and checks the result: one
# tree with both targets, no import of OpenSwiftUICore left, no reference qualified with the old module names, the SPI
# headers and the sources changed for Darling (commits of the checkout), a self alias dropped, no condition on an importable
# Accessibility module left, and that two files that would be staged under one base name are refused. Also stages
# OpenAttributeGraph as AttributeGraph. Needs python3 and the OpenSwiftUI and OpenAttributeGraph submodules (src/external)
# checked out; OPENSWIFTUI_SOURCE names another checkout.
#
#   overlays/tests/openswiftui_stage.sh [<scratch directory>]
set -eu

here=$(cd "$(dirname "$0")" && pwd)
dir=$here/../OpenSwiftUI
if [ $# -ge 1 ]; then
	scratch=$1
	mkdir -p "$scratch"
else
	scratch=$(mktemp -d)
	trap 'rm -rf "$scratch"' EXIT
fi
fail=0
check() { # check <label> <command...>
	label=$1; shift
	if "$@" >/dev/null 2>&1; then echo "ok: $label"; else echo "FAIL: $label"; fail=1; fi
}

src=${OPENSWIFTUI_SOURCE:-$here/../../../OpenSwiftUI}
[ -d "$src/Sources/OpenSwiftUICore" ] || { echo "FAIL: $src is not a checkout of OpenSwiftUI (git submodule update --init src/external/OpenSwiftUI)"; exit 1; }
stage=$scratch/stage

python3 "$dir/stage/stage-as-swiftui.py" "$src/Sources" "$stage/Sources" > "$scratch/merge.log"

count=$(find "$stage/Sources/OpenSwiftUICore" "$stage/Sources/OpenSwiftUI" -name '*.swift' | wc -l)
# A lower bound: every OpenSwiftUI change that adds a source file raises the count, and the check is for the duplicates being kept.
check "both targets are in the tree and renamed duplicates are kept ($count Swift files)" test "$count" -ge 913
check "no import of OpenSwiftUICore is left" test -z "$(grep -rlE '^[[:space:]]*(@_spi\([^)]*\)[[:space:]]*)*(package |public |internal )?import OpenSwiftUICore[[:space:]]*$' "$stage/Sources/OpenSwiftUICore" "$stage/Sources/OpenSwiftUI" || true)"
check "no reference is qualified with OpenSwiftUI. or OpenSwiftUICore." test -z "$(grep -rE '(^|[^[:alnum:]_.])OpenSwiftUI(Core)?\.[A-Za-z]' --include='*.swift' "$stage/Sources/OpenSwiftUICore" "$stage/Sources/OpenSwiftUI" | grep -v '^[^:]*:[[:space:]]*//' | head -1 || true)"
check "the SPI headers of the checkout carry the AppKit guards (a Darling commit of OpenSwiftUI)" grep -q '__has_include(<AppKit/NSTextTab.h>)' "$src/Sources/OpenSwiftUI_SPI/Shims/UIFoundation/NSParagraphStyle.h"
check "Log.runtimeIssues is exported under the OSLog name" grep -q 'runtimeIssuesC0So9OS_os_logCvgZ' "$stage/Sources/OpenSwiftUICore/Log/DarlingRuntimeIssuesABI.swift"
check "the morphology adaptation is in place" grep -q 'openSwiftUIHasMorphology' "$stage/Sources/OpenSwiftUICore/View/Text/Localized/Text+Localized.swift"
check "no condition on canImport(Accessibility) is left" test -z "$(grep -rlE '^[[:space:]]*#(if|elseif).*canImport[[:space:]]*\([[:space:]]*Accessibility' --include='*.swift' "$stage/Sources" || true)"

# Two files that would be staged under one base name are refused, whatever order the file system lists them in (the
# second of d2 is renamed to the name of the third), and a file that names its own module is not an alias to keep.
mkdir -p "$scratch/dup/OpenSwiftUICore/d1" "$scratch/dup/OpenSwiftUICore/d2" "$scratch/dup/OpenSwiftUI"
echo 'let a = 1' > "$scratch/dup/OpenSwiftUICore/d1/X.swift"
echo 'let b = 2' > "$scratch/dup/OpenSwiftUICore/d2/X.swift"
echo 'let c = 3' > "$scratch/dup/OpenSwiftUICore/d2/X+OpenSwiftUICore.swift"
for attempt in 1 2 3; do
	rm -rf "$scratch/dupstage"
	if python3 "$dir/stage/stage-as-swiftui.py" "$scratch/dup" "$scratch/dupstage" > "$scratch/dup.log" 2>&1; then
		echo "FAIL: two files were staged under one name"; fail=1
	fi
done
[ "$fail" -ne 0 ] || echo "ok: two files that would be staged under one base name are refused"
mkdir -p "$scratch/alias/OpenSwiftUICore" "$scratch/alias/OpenSwiftUI"
printf 'public typealias Foo = OpenSwiftUICore.Foo\npublic let bar = OpenSwiftUI.Bar()\n' > "$scratch/alias/OpenSwiftUICore/A.swift"
: > "$scratch/alias/OpenSwiftUI/B.swift"
python3 "$dir/stage/stage-as-swiftui.py" "$scratch/alias" "$scratch/aliasstage" > /dev/null
check "a self alias is dropped" test -z "$(grep -c 'typealias Foo' "$scratch/aliasstage/OpenSwiftUICore/A.swift" | grep -v '^0$' || true)"
check "and a qualified reference is requalified" grep -q 'SwiftUI.Bar()' "$scratch/aliasstage/OpenSwiftUICore/A.swift"

# A condition on Accessibility is rewritten, its #endif comment is left alone, and a form the script does not know is refused.
mkdir -p "$scratch/ax/OpenSwiftUICore" "$scratch/ax/OpenSwiftUI"
printf '#if canImport(Accessibility)\nimport Accessibility\n#endif // canImport(Accessibility)\n' > "$scratch/ax/OpenSwiftUICore/A.swift"
python3 "$dir/stage/stage-as-swiftui.py" "$scratch/ax" "$scratch/axstage" > /dev/null || fail=1
check "a condition on canImport(Accessibility) is rewritten" grep -qx '#if OPENSWIFTUI_DARLING_ACCESSIBILITY' "$scratch/axstage/OpenSwiftUICore/A.swift"
for condition in '#if canImport(Accessibility) && os(macOS)' '#elseif canImport( Accessibility )' '#if canImport(Accessibility, _version: 1)'; do
	printf '%s\n' "$condition" > "$scratch/ax/OpenSwiftUICore/A.swift"
	if python3 "$dir/stage/stage-as-swiftui.py" "$scratch/ax" "$scratch/axstage" > /dev/null 2>&1; then
		echo "FAIL: not refused: $condition"; fail=1
	else
		echo "ok: refused: $condition"
	fi
done

# OpenAttributeGraph under the names of AttributeGraph: nothing keeps an OAG name, the same input gives the same tree, and a
# name the sources already have or an OAG no rule renames is refused. OPENATTRIBUTEGRAPH_SOURCE names another checkout.
oag=${OPENATTRIBUTEGRAPH_SOURCE:-$here/../../../OpenAttributeGraph}
[ -d "$oag/Sources/OpenAttributeGraph" ] || { echo "FAIL: $oag is not a checkout of OpenAttributeGraph (git submodule update --init src/external/OpenAttributeGraph)"; exit 1; }
for n in 1 2; do
	python3 "$dir/stage/stage-as-attributegraph.py" "$oag/Sources" "$scratch/ag$n" > /dev/null || fail=1
done
check "AttributeGraph is staged the same twice" diff -r --no-dereference "$scratch/ag1" "$scratch/ag2"
check "no OAG file name is left" test -z "$(find "$scratch/ag1" -name '*OAG*')"
check "the module and the C names are renamed" grep -rq '@_silgen_name("AGGraphGetValue")' "$scratch/ag1/AttributeGraph"
for case in 'int OAGName; int AGName;' 'int xOAGName;'; do
	mkdir -p "$scratch/agbad"
	echo "$case" > "$scratch/agbad/a.c"
	if python3 "$dir/stage/stage-as-attributegraph.py" "$scratch/agbad" "$scratch/agbadstage" > /dev/null 2>&1; then
		echo "FAIL: not refused: $case"; fail=1
	else
		echo "ok: refused: $case"
	fi
done

if [ "$fail" -eq 0 ]; then echo "PASS: openswiftui_stage"; else echo "FAIL: openswiftui_stage"; exit 1; fi
