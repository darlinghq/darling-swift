#!/bin/sh
# Tests overlays/OpenSwiftUI/prerequisites.cmake on stand-in Darling trees: one that has what SwiftUI needs from the
# submodules passes, and one without it is refused with a message that names the submodule and the pull request.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
fail=0
cat > "$work/probe.cmake" <<CMAKE
include("$here/../OpenSwiftUI/prerequisites.cmake")
osui_missing_prerequisites("\${TOP}" missing files)
file(WRITE "\${OUT}" "\${missing}")
file(WRITE "\${OUT}.files" "\${files}")
CMAKE

tree() { # <dir> <with|without>
	mkdir -p "$1/src/external/foundation/include/Foundation" "$1/src/external/corefoundation"
	if [ "$2" = with ]; then
		printf 'SwiftName: DateIntervalFormatter.Style\n' > "$1/src/external/foundation/include/Foundation/Foundation.apinotes"
		printf 'CF_EXPORT CFCalendarUnit _CFCalendarGetUnitsFromDateFormat(CFStringRef format) {\n' > "$1/src/external/corefoundation/CFCalendar.c"
		printf 'NSString *const NSDateFormatterPatternCharacterKey = @"kCFDateFormatterPatternCharacterKey";\n' > "$1/src/external/corefoundation/NSLocale.m"
	else
		printf 'SwiftName: DateFormatter.Style\n' > "$1/src/external/foundation/include/Foundation/Foundation.apinotes"
		printf 'int nothing;\n' > "$1/src/external/corefoundation/CFCalendar.c"
		printf 'int nothing;\n' > "$1/src/external/corefoundation/NSLocale.m"
	fi
}
probe() { cmake -DTOP="$1" -DOUT="$2" -P "$work/probe.cmake"; }

tree "$work/new" with
tree "$work/old" without
probe "$work/new" "$work/new.out"
probe "$work/old" "$work/old.out"
probe "$work/empty" "$work/empty.out"
if [ -s "$work/new.out" ]; then echo "FAIL: a tree that has all changes is refused"; cat "$work/new.out"; fail=1; else echo "ok: a tree that has all changes passes"; fi
for needle in "src/external/foundation" "darling-foundation#213" "src/external/corefoundation" "darling-corefoundation#97" "darling-corefoundation#128"; do
	if grep -qF "$needle" "$work/old.out"; then echo "ok: the message for an old tree names $needle"; else echo "FAIL: the message does not name $needle"; fail=1; fi
done
tree "$work/under" with
printf '// __CFCalendarGetUnitsFromDateFormat\n' > "$work/under/src/external/corefoundation/CFCalendar.c"
probe "$work/under" "$work/under.out"
if grep -qF "darling-corefoundation#97" "$work/under.out"; then echo "ok: a name with an extra underscore is not the marker"; else echo "FAIL: a name with an extra underscore passes as the marker"; fail=1; fi
if grep -qF "Foundation.apinotes" "$work/new.out.files" && grep -qF "CFCalendar.c" "$work/new.out.files" && grep -qF "NSLocale.m" "$work/new.out.files"; then echo "ok: the files looked at are returned"; else echo "FAIL: the files looked at are not returned"; fail=1; fi
if grep -qF "darling-foundation#213" "$work/empty.out"; then echo "ok: a tree without the files is refused"; else echo "FAIL: a tree without the files passes"; fail=1; fi

if [ "$fail" -eq 0 ]; then echo "PASS: openswiftui_prerequisites"; else echo "FAIL: openswiftui_prerequisites"; exit 1; fi
