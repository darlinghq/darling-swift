# SPDX-License-Identifier: Apache-2.0

# RelevanceKit.framework: RelevantContext and the RKRelevantContext / LNRelevantContext classes (README.md). Included from
# the parent CMakeLists.txt, so ${OVERLAYS} and ${overlay_shims} are set. It links CoreLocation, which is built with the
# cli and dev_gui_common components.
if (COMPONENT_cli OR COMPONENT_dev_gui_common)
	# The compiler emits `$ld$hide$os<N>$` directives for a type that moved out of AppIntents (@_originallyDefinedIn);
	# they are for clients that link against the framework and are not among the names the SDK's .tbd lists.
	set(relevancekit_unexported "${CMAKE_CURRENT_BINARY_DIR}/relevancekit-unexported.txt")
	_darling_swift_write_if_different("${relevancekit_unexported}" "$ld$hide$*\n")
	# RelevantContext.swift imports CoreLocation, so its objects autolink that overlay when it is built from source.
	set(relevancekit_corelocation "")
	if (TARGET swiftCoreLocation)
		set(relevancekit_corelocation CoreLocation)
	endif()
	add_darling_swift_library(RelevanceKit
		FRAMEWORK
		SOURCES "${CMAKE_CURRENT_LIST_DIR}/RelevantContext.swift"
		NATIVE_SOURCES "${CMAKE_CURRENT_LIST_DIR}/RelevantContextClasses.m"
		NATIVE_FLAGS -fobjc-arc -I${CMAKE_CURRENT_LIST_DIR} -I${CMAKE_CURRENT_LIST_DIR}/shims
		MODULES ${relevancekit_corelocation} Foundation Dispatch CoreFoundation ObjectiveC Darwin
		FLAGS ${overlay_shims}
			-Xcc -fmodule-map-file=${CMAKE_CURRENT_LIST_DIR}/shims/module.modulemap
			-Xcc -I${CMAKE_CURRENT_LIST_DIR}/shims
		LINK_FLAGS "-Wl,-unexported_symbols_list,${relevancekit_unexported}"
		LIBRARIES CoreLocation Foundation)
	set_property(TARGET swiftRelevanceKit APPEND PROPERTY LINK_DEPENDS "${relevancekit_unexported}")
endif()
