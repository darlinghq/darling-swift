# Marker libraries: overlays/README.md says why each has no arm64 build of its overlay. A marker defines only the
# symbol every client of the overlay binds. It is named swiftMarker<name>, not swift<name>, so that nothing takes it for
# a source build that replaces the prebuilt: with x86_64 too, prebuilt_install.cmake merges the prebuilt into its file.
function(add_swift_marker name)
	if (NOT "arm64" IN_LIST DARLING_ARCHS_64BIT OR TARGET swift${name})
		return()
	endif()
	set(DYLIB_INSTALL_NAME "/usr/lib/swift/libswift${name}.dylib")
	set(DARLING_LIB_ARCHS arm64)
	add_darling_library(swiftMarker${name} SHARED libswift${name}.S)
	target_link_libraries(swiftMarker${name} system)
	set_target_properties(swiftMarker${name} PROPERTIES
		LINKER_LANGUAGE C
		OUTPUT_NAME "swift${name}"
	)
	install(TARGETS swiftMarker${name} DESTINATION libexec/darling/usr/lib/swift)
endfunction()

add_swift_marker(Metal)
add_swift_marker(ModelIO)
add_swift_marker(GameplayKit)
add_swift_marker(Intents)
add_swift_marker(CoreImage)
