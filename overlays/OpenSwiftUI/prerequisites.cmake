# What SwiftUI.framework needs from Darling's submodules, checked at configure time so that a Darling whose submodule
# pointers are older says so (under AUTO: a warning and no SwiftUI) instead of failing a default build in the middle of the
# compile or at the link check.
#
# osui_missing_prerequisites(<Darling source directory> <out variable> <files variable>) sets the first variable to a message for
# each submodule that lacks a change SwiftUI needs, or to the empty string, and the second to the files it looked at (the caller
# makes CMake run again when one changes, so that a bumped submodule turns SwiftUI on without a hand-made reconfigure). Each entry is <submodule path>|<file>|<regular expression the file
# has when the change is in>|<what the change is>.
function(osui_missing_prerequisites top out files_out)
	set(requirements
		"src/external/foundation|include/Foundation/Foundation.apinotes|SwiftName: DateIntervalFormatter\\.Style|darlinghq/darling-foundation#213 (the Swift names of DateIntervalFormatter, MassFormatter, LengthFormatter and EnergyFormatter, without which SwiftUI does not compile: cannot find type 'DateIntervalFormatter')"
		"src/external/corefoundation|CFCalendar.c|[^_]_CFCalendarGetUnitsFromDateFormat|darlinghq/darling-corefoundation#97 (__CFCalendarGetUnitsFromDateFormat and __CFDateFormatterCreateSkeletonFromTemplate, without which SwiftUI imports two names that nothing defines)"
		"src/external/corefoundation|NSLocale.m|NSDateFormatterPatternCharacterKey|darlinghq/darling-corefoundation#128 (NSDateFormatterPatternCharacterKey, NSDateFormatterPatternLiteralKey and NSDateFormatterPatternStringKey, without which SwiftUI imports three names that nothing defines)")
	set(message "")
	set(files "")
	foreach(requirement IN LISTS requirements)
		string(REPLACE "|" ";" fields "${requirement}")
		list(GET fields 0 submodule)
		list(GET fields 1 file)
		list(GET fields 2 pattern)
		list(GET fields 3 change)
		set(found "")
		if (EXISTS "${top}/${submodule}/${file}")
			list(APPEND files "${top}/${submodule}/${file}")
			file(STRINGS "${top}/${submodule}/${file}" found REGEX "${pattern}" LIMIT_COUNT 1)
		endif()
		if (NOT found)
			string(APPEND message "\n  - the submodule ${submodule} does not have ${change}: it has no match for '${pattern}' in ${file}. "
				"Bump the submodule to a commit that contains it.")
		endif()
	endforeach()
	set(${out} "${message}" PARENT_SCOPE)
	set(${files_out} "${files}" PARENT_SCOPE)
endfunction()
