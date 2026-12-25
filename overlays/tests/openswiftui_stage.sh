#!/bin/sh
# Stages the OpenSwiftUI sources of Darling as the two modules SwiftUICore and SwiftUI (overlays/OpenSwiftUI/stage) and checks
# the result: both targets kept separate, imports of OpenSwiftUICore rewritten to SwiftUICore, no reference qualified with the
# old module names, the SPI headers and the sources changed for Darling (commits of the checkout), a same-target self alias
# dropped while a cross-target alias is preserved, no condition on an importable Accessibility module left, same-target
# duplicate basenames refused while cross-target duplicates are allowed. Also stages OpenAttributeGraph as AttributeGraph.
# Needs python3 and the OpenSwiftUI and OpenAttributeGraph submodules (src/external) checked out; OPENSWIFTUI_SOURCE names
# another checkout.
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
check "no import of OpenSwiftUICore is left" test -z "$(grep -rlE '^[[:space:]]*(@[[:alnum:]_]+(\([^)]*\))?[[:space:]]+)*(package |public |internal |fileprivate |private )?import ([[:alpha:]]+ )?OpenSwiftUICore([^[:alnum:]_]|$)' "$stage/Sources/OpenSwiftUICore" "$stage/Sources/OpenSwiftUI" || true)"
check "OpenSwiftUI imports SwiftUICore" grep -rqE 'import SwiftUICore([^[:alnum:]_]|$)' "$stage/Sources/OpenSwiftUI"
check "no reference is qualified with OpenSwiftUI. or OpenSwiftUICore." test -z "$(find "$stage/Sources/OpenSwiftUICore" "$stage/Sources/OpenSwiftUI" -name '*.swift' -exec grep -HE '(^|[^[:alnum:]_.])OpenSwiftUI(Core)?\.[A-Za-z_]' {} + | grep -v '^[^:]*:[[:space:]]*//' | head -1 || true)"
check "the SPI headers of the checkout carry the AppKit guards (a Darling commit of OpenSwiftUI)" grep -q '__has_include(<AppKit/NSTextTab.h>)' "$src/Sources/OpenSwiftUI_SPI/Shims/UIFoundation/NSParagraphStyle.h"
check "Log.runtimeIssues is exported under the OSLog name" grep -q 'runtimeIssuesC0So9OS_os_logCvgZ' "$stage/Sources/OpenSwiftUICore/Log/DarlingRuntimeIssuesABI.swift"
check "the morphology adaptation is in place" grep -q 'openSwiftUIHasMorphology' "$stage/Sources/OpenSwiftUICore/View/Text/Localized/Text+Localized.swift"
check "no condition on canImport(Accessibility) is left" test -z "$(grep -rlE '^[[:space:]]*#(if|elseif).*canImport[[:space:]]*\([[:space:]]*Accessibility' --include='*.swift' "$stage/Sources" || true)"

# Two files that would be staged under one base name in the same target are refused, whatever order the file system lists
# them in (the second of d2 is renamed to the name of the third), while cross-target same base names stay as-is.
mkdir -p "$scratch/dup/OpenSwiftUICore/d1" "$scratch/dup/OpenSwiftUICore/d2" "$scratch/dup/OpenSwiftUI"
echo 'let a = 1' > "$scratch/dup/OpenSwiftUICore/d1/X.swift"
echo 'let b = 2' > "$scratch/dup/OpenSwiftUICore/d2/X.swift"
echo 'let c = 3' > "$scratch/dup/OpenSwiftUICore/d2/X+OpenSwiftUICore.swift"
dup_fail=0
for attempt in 1 2 3; do
	rm -rf "$scratch/dupstage"
	if python3 "$dir/stage/stage-as-swiftui.py" "$scratch/dup" "$scratch/dupstage" > "$scratch/dup.log" 2>&1; then
		echo "FAIL: two files were staged under one name"; dup_fail=1; fail=1
	fi
done
[ "$dup_fail" -ne 0 ] || echo "ok: two files that would be staged under one base name are refused"
mkdir -p "$scratch/xdup/OpenSwiftUICore" "$scratch/xdup/OpenSwiftUI"
echo 'let a = 1' > "$scratch/xdup/OpenSwiftUICore/Same.swift"
echo 'let b = 2' > "$scratch/xdup/OpenSwiftUI/Same.swift"
python3 "$dir/stage/stage-as-swiftui.py" "$scratch/xdup" "$scratch/xdupstage" > /dev/null
check "same base name across targets is kept without renaming" test -f "$scratch/xdupstage/OpenSwiftUI/Same.swift"
mkdir -p "$scratch/alias/OpenSwiftUICore" "$scratch/alias/OpenSwiftUI"
printf 'public typealias Foo = OpenSwiftUICore.Foo\ninternal typealias Local = OpenSwiftUICore.Local // comment\npublic let bar = OpenSwiftUI.Bar()\n' > "$scratch/alias/OpenSwiftUICore/A.swift"
printf '@_exported\n@_spi(Private)\npublic import OpenSwiftUICore\n@preconcurrency import OpenSwiftUICore\nimport struct OpenSwiftUICore.Foo\npackage typealias UniqueID = OpenSwiftUICore.UniqueID\npublic typealias Baz = OpenSwiftUI.Baz\npublic let core = OpenSwiftUICore.CoreType()\n' > "$scratch/alias/OpenSwiftUI/B.swift"
python3 "$dir/stage/stage-as-swiftui.py" "$scratch/alias" "$scratch/aliasstage" > /dev/null
check "a same-target self alias in Core is dropped" test -z "$(grep -c 'typealias Foo' "$scratch/aliasstage/OpenSwiftUICore/A.swift" | grep -v '^0$' || true)"
check "an internal same-target self alias with trailing comment is dropped" test -z "$(grep -c 'typealias Local' "$scratch/aliasstage/OpenSwiftUICore/A.swift" | grep -v '^0$' || true)"
check "a same-target self alias in UI is dropped" test -z "$(grep -c 'typealias Baz' "$scratch/aliasstage/OpenSwiftUI/B.swift" | grep -v '^0$' || true)"
check "a cross-target alias is kept and rewritten to SwiftUICore" grep -q 'package typealias UniqueID = SwiftUICore.UniqueID' "$scratch/aliasstage/OpenSwiftUI/B.swift"
check "an attributed import of OpenSwiftUICore is rewritten and keeps its attributes" grep -q '^public import SwiftUICore$' "$scratch/aliasstage/OpenSwiftUI/B.swift"
check "and @_exported attribute is preserved" grep -q '^@_exported$' "$scratch/aliasstage/OpenSwiftUI/B.swift"
check "and @_spi attribute is preserved" grep -q '^@_spi(Private)$' "$scratch/aliasstage/OpenSwiftUI/B.swift"
check "and @preconcurrency import is rewritten" grep -q '^@preconcurrency import SwiftUICore$' "$scratch/aliasstage/OpenSwiftUI/B.swift"
check "and a kind-scoped import is rewritten" grep -q '^import struct SwiftUICore\.Foo$' "$scratch/aliasstage/OpenSwiftUI/B.swift"
check "and a qualified OpenSwiftUI reference is requalified" grep -q 'SwiftUI.Bar()' "$scratch/aliasstage/OpenSwiftUICore/A.swift"
check "and a qualified OpenSwiftUICore reference is requalified" grep -q 'SwiftUICore.CoreType()' "$scratch/aliasstage/OpenSwiftUI/B.swift"
mkdir -p "$scratch/offscreen/OpenSwiftUICore/Render/DisplayList" "$scratch/offscreen/OpenSwiftUI"
printf 'import CoreGraphics\npackage func drawOffscreen() {}\n' > "$scratch/offscreen/OpenSwiftUICore/Render/DisplayList/DisplayList.Offscreen.swift"
python3 "$dir/stage/stage-as-swiftui.py" "$scratch/offscreen" "$scratch/offscreenstage" > /dev/null
check "DisplayList.Offscreen CoreGraphics import is promoted to package" grep -qx 'package import CoreGraphics' "$scratch/offscreenstage/OpenSwiftUICore/Render/DisplayList/DisplayList.Offscreen.swift"
mkdir -p "$scratch/offscreen_pkg/OpenSwiftUICore/Render/DisplayList" "$scratch/offscreen_pkg/OpenSwiftUI"
printf 'package import CoreGraphics\n' > "$scratch/offscreen_pkg/OpenSwiftUICore/Render/DisplayList/DisplayList.Offscreen.swift"
python3 "$dir/stage/stage-as-swiftui.py" "$scratch/offscreen_pkg" "$scratch/offscreen_pkgstage" > /dev/null
check "DisplayList.Offscreen package import CoreGraphics stays unchanged" grep -qx 'package import CoreGraphics' "$scratch/offscreen_pkgstage/OpenSwiftUICore/Render/DisplayList/DisplayList.Offscreen.swift"
mkdir -p "$scratch/offscreen_pub/OpenSwiftUICore/Render/DisplayList" "$scratch/offscreen_pub/OpenSwiftUI"
printf 'public import CoreGraphics\n' > "$scratch/offscreen_pub/OpenSwiftUICore/Render/DisplayList/DisplayList.Offscreen.swift"
python3 "$dir/stage/stage-as-swiftui.py" "$scratch/offscreen_pub" "$scratch/offscreen_pubstage" > /dev/null
check "DisplayList.Offscreen public import CoreGraphics is not downgraded" grep -qx 'public import CoreGraphics' "$scratch/offscreen_pubstage/OpenSwiftUICore/Render/DisplayList/DisplayList.Offscreen.swift"
mkdir -p "$scratch/imgr_bare/OpenSwiftUICore" "$scratch/imgr_bare/OpenSwiftUI/Render/DisplayList"
printf 'public import OpenSwiftUICore\n' > "$scratch/imgr_bare/OpenSwiftUI/Render/DisplayList/ImageRenderer.swift"
python3 "$dir/stage/stage-as-swiftui.py" "$scratch/imgr_bare" "$scratch/imgr_barestage" > /dev/null
check "ImageRenderer bare OpenSwiftUICore import gains @_spi(ForOpenSwiftUIOnly)" grep -qx '@_spi(ForOpenSwiftUIOnly) public import SwiftUICore' "$scratch/imgr_barestage/OpenSwiftUI/Render/DisplayList/ImageRenderer.swift"
mkdir -p "$scratch/imgr_same/OpenSwiftUICore" "$scratch/imgr_same/OpenSwiftUI/Render/DisplayList"
printf '@_spi(ForOpenSwiftUIOnly) public import OpenSwiftUICore\n' > "$scratch/imgr_same/OpenSwiftUI/Render/DisplayList/ImageRenderer.swift"
python3 "$dir/stage/stage-as-swiftui.py" "$scratch/imgr_same" "$scratch/imgr_samestage" > /dev/null
check "ImageRenderer same-line SPI import is not duplicated" grep -qx '@_spi(ForOpenSwiftUIOnly) public import SwiftUICore' "$scratch/imgr_samestage/OpenSwiftUI/Render/DisplayList/ImageRenderer.swift"
mkdir -p "$scratch/imgr_prev/OpenSwiftUICore" "$scratch/imgr_prev/OpenSwiftUI/Render/DisplayList"
printf '@_spi(ForOpenSwiftUIOnly)\npublic import OpenSwiftUICore\n' > "$scratch/imgr_prev/OpenSwiftUI/Render/DisplayList/ImageRenderer.swift"
python3 "$dir/stage/stage-as-swiftui.py" "$scratch/imgr_prev" "$scratch/imgr_prevstage" > /dev/null
check "ImageRenderer preceding-line SPI import is not duplicated" test "$(grep -c '@_spi(ForOpenSwiftUIOnly)' "$scratch/imgr_prevstage/OpenSwiftUI/Render/DisplayList/ImageRenderer.swift")" -eq 1
check "ImageRenderer preceding-line SPI leaves public import SwiftUICore intact" grep -qx 'public import SwiftUICore' "$scratch/imgr_prevstage/OpenSwiftUI/Render/DisplayList/ImageRenderer.swift"
mkdir -p "$scratch/imgr_stack/OpenSwiftUICore" "$scratch/imgr_stack/OpenSwiftUI/Render/DisplayList"
printf '@_spi(ForOpenSwiftUIOnly)\n// note\n\n@_spi(Private)\npublic import OpenSwiftUICore\n' > "$scratch/imgr_stack/OpenSwiftUI/Render/DisplayList/ImageRenderer.swift"
python3 "$dir/stage/stage-as-swiftui.py" "$scratch/imgr_stack" "$scratch/imgr_stackstage" > /dev/null
check "ImageRenderer stacked SPI attributes are not duplicated" test "$(grep -c '@_spi(ForOpenSwiftUIOnly)' "$scratch/imgr_stackstage/OpenSwiftUI/Render/DisplayList/ImageRenderer.swift")" -eq 1
check "ImageRenderer stacked SPI leaves public import SwiftUICore intact" grep -qx 'public import SwiftUICore' "$scratch/imgr_stackstage/OpenSwiftUI/Render/DisplayList/ImageRenderer.swift"
mkdir -p "$scratch/imgr_other/OpenSwiftUICore" "$scratch/imgr_other/OpenSwiftUI/Render/DisplayList"
printf '@_spi(ForOpenSwiftUIOnly) public import OtherModule\npublic import OpenSwiftUICore\n' > "$scratch/imgr_other/OpenSwiftUI/Render/DisplayList/ImageRenderer.swift"
python3 "$dir/stage/stage-as-swiftui.py" "$scratch/imgr_other" "$scratch/imgr_otherstage" > /dev/null
check "ImageRenderer unrelated preceding SPI decl still bridges OpenSwiftUICore" grep -qx '@_spi(ForOpenSwiftUIOnly) public import SwiftUICore' "$scratch/imgr_otherstage/OpenSwiftUI/Render/DisplayList/ImageRenderer.swift"
mkdir -p "$scratch/imgr_cmt/OpenSwiftUICore" "$scratch/imgr_cmt/OpenSwiftUI/Render/DisplayList"
printf '@_exported // @_spi(ForOpenSwiftUIOnly)\npublic import OpenSwiftUICore\n' > "$scratch/imgr_cmt/OpenSwiftUI/Render/DisplayList/ImageRenderer.swift"
python3 "$dir/stage/stage-as-swiftui.py" "$scratch/imgr_cmt" "$scratch/imgr_cmtstage" > /dev/null
check "ImageRenderer comment mentioning SPI does not suppress bridge" grep -qx '@_spi(ForOpenSwiftUIOnly) public import SwiftUICore' "$scratch/imgr_cmtstage/OpenSwiftUI/Render/DisplayList/ImageRenderer.swift"

# A condition on Accessibility is turned off, its #endif comment is left alone, and a form the script does not know is refused.
mkdir -p "$scratch/ax/OpenSwiftUICore" "$scratch/ax/OpenSwiftUI"
printf '#if canImport(Accessibility)\nimport Accessibility\n#endif // canImport(Accessibility)\n' > "$scratch/ax/OpenSwiftUICore/A.swift"
python3 "$dir/stage/stage-as-swiftui.py" "$scratch/ax" "$scratch/axstage" > /dev/null || fail=1
check "a condition on canImport(Accessibility) is turned off" grep -qx '#if false' "$scratch/axstage/OpenSwiftUICore/A.swift"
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
