#!/bin/sh
# Stages the patched OpenSwiftUI sources as the one module SwiftUI (overlays/OpenSwiftUI/stage) and checks the result:
# one tree with both targets, no import of OpenSwiftUICore left, no reference qualified with the old module names, the SPI
# headers patched for Darling's SDK, and the adaptations of the sources (patch 0010) in place. Also checks that the steps refuse a tree that does
# not match what they were written for. Needs git, cmake, python3, patch and network access to GitHub (about 100 MB).
#
#   overlays/tests/openswiftui_stage.sh [<scratch directory>]
set -eu

here=$(cd "$(dirname "$0")" && pwd)
dir=$here/../OpenSwiftUI
scratch=${1:-$(mktemp -d)}
mkdir -p "$scratch"
fail=0
check() { # check <label> <command...>
	label=$1; shift
	if "$@" >/dev/null 2>&1; then echo "ok: $label"; else echo "FAIL: $label"; fail=1; fi
}

cmake -DOPENSWIFTUI_DEST="$scratch/sources" -P "$dir/fetch-sources.cmake" > "$scratch/fetch.log" 2>&1 || { cat "$scratch/fetch.log"; echo "FAIL: fetch"; exit 1; }
src=$(ls -d "$scratch"/sources/OpenSwiftUI-[0-9a-f]*)
stage=$scratch/stage

python3 "$dir/stage/stage-as-swiftui.py" "$src/Sources" "$stage/Sources" > "$scratch/merge.log"
sh "$dir/stage/stage-spi.sh" "$src" "$stage" > "$scratch/spi.log"

count=$(find "$stage/Sources/OpenSwiftUICore" "$stage/Sources/OpenSwiftUI" -name '*.swift' | wc -l)
check "both targets are in the tree and renamed duplicates are kept ($count Swift files)" test "$count" -eq 894
check "no import of OpenSwiftUICore is left" test -z "$(grep -rlE '^[[:space:]]*(@_spi\([^)]*\)[[:space:]]*)*(package |public |internal )?import OpenSwiftUICore[[:space:]]*$' "$stage/Sources/OpenSwiftUICore" "$stage/Sources/OpenSwiftUI" || true)"
check "no reference is qualified with OpenSwiftUI. or OpenSwiftUICore." test -z "$(grep -rE '(^|[^[:alnum:]_.])OpenSwiftUI(Core)?\.[A-Za-z]' --include='*.swift' "$stage/Sources/OpenSwiftUICore" "$stage/Sources/OpenSwiftUI" | grep -v '^[^:]*:[[:space:]]*//' | head -1 || true)"
check "the SPI headers carry the AppKit guards" grep -q '__has_include(<AppKit/NSTextTab.h>)' "$stage/Sources/OpenSwiftUI_SPI/Shims/UIFoundation/NSParagraphStyle.h"
check "the checkout's SPI headers are untouched" test -z "$(grep -l '__has_include(<AppKit/NSTextTab.h>)' "$src/Sources/OpenSwiftUI_SPI/Shims/UIFoundation/NSParagraphStyle.h" || true)"
check "Log.runtimeIssues is exported under the OSLog name" grep -q 'runtimeIssuesC0So9OS_os_logCvgZ' "$stage/Sources/OpenSwiftUICore/Log/DarlingRuntimeIssuesABI.swift"
check "the morphology adaptation is in place" grep -q 'openSwiftUIHasMorphology' "$stage/Sources/OpenSwiftUICore/View/Text/Localized/Text+Localized.swift"

# Two files of one directory that would be staged under one name: refused, not overwritten.
mkdir -p "$scratch/dup/OpenSwiftUICore/d1" "$scratch/dup/OpenSwiftUICore/d2" "$scratch/dup/OpenSwiftUI"
echo 'let a = 1' > "$scratch/dup/OpenSwiftUICore/d1/X.swift"
echo 'let b = 2' > "$scratch/dup/OpenSwiftUICore/d2/X.swift"
echo 'let c = 3' > "$scratch/dup/OpenSwiftUICore/d2/X+OpenSwiftUICore.swift"
if python3 "$dir/stage/stage-as-swiftui.py" "$scratch/dup" "$scratch/dupstage" > "$scratch/dup.log" 2>&1; then
	echo "FAIL: two files were staged under one name"; fail=1
else
	echo "ok: two files that would be staged under one name are refused"
fi

# A patch whose context does not match is not applied with fuzz.
mkdir -p "$scratch/badsrc/Sources"
cp -R "$src/Sources/OpenSwiftUI_SPI" "$scratch/badsrc/Sources/"
echo "// drift" >> "$scratch/badsrc/Sources/OpenSwiftUI_SPI/Shims/UIFoundation/NSParagraphStyle.h"
sed -i 's/^#import "NSText.h"$/#import "NSTextX.h"/' "$scratch/badsrc/Sources/OpenSwiftUI_SPI/Shims/UIFoundation/NSParagraphStyle.h"
if sh "$dir/stage/stage-spi.sh" "$scratch/badsrc" "$scratch/badstage" > "$scratch/badspi.log" 2>&1; then
	echo "FAIL: stage-spi.sh applied a patch to a header that does not match"; fail=1
else
	echo "ok: stage-spi.sh refuses a header that does not match its patch and leaves no staged copy"
	check "no half staged copy is left" test ! -d "$scratch/badstage/Sources/OpenSwiftUI_SPI"
fi

if [ "$fail" -eq 0 ]; then echo "PASS: openswiftui_stage"; else echo "FAIL: openswiftui_stage"; exit 1; fi
