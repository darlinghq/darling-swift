# Copyright (C) 2026 Lubos Dolezel

if (NOT TARGET swiftSystem)
	return()
endif()

# Compile the extension in the cross-import module for its Swift ABI name.
# Foundation.framework exposes the implementation through its existing Swift overlay re-export.
add_darling_swift_object(_System_Foundation
	SOURCES "${CMAKE_CURRENT_LIST_DIR}/FilePath+URL.swift"
	MODULES Foundation System
	FLAGS ${overlay_shims} -enable-library-evolution -disable-cross-import-overlays
		-disable-autolink-library swiftFoundation -module-link-name swiftSystem_Foundation)
target_sources(swiftFoundation PRIVATE ${_System_Foundation_OBJECT})
target_link_libraries(swiftFoundation swiftSystem)

foreach (arch IN LISTS DARLING_ARCHS_64BIT)
	configure_file("${CMAKE_CURRENT_LIST_DIR}/Foundation.swiftoverlay"
		"${DARLING_SWIFT_MODULE_DIR}/${arch}/System.swiftcrossimport/Foundation.swiftoverlay" COPYONLY)
endforeach ()

# The macOS cross-import dylib has an empty export trie and re-exports Foundation.framework.
set(DYLIB_INSTALL_NAME "/usr/lib/swift/libswiftSystem_Foundation.dylib")
add_darling_library(swiftSystem_Foundation SHARED "${CMAKE_CURRENT_LIST_DIR}/forwarder.S")
unset(DYLIB_INSTALL_NAME)
set_target_properties(swiftSystem_Foundation PROPERTIES LINKER_LANGUAGE C)
target_link_libraries(swiftSystem_Foundation system)
target_link_options(swiftSystem_Foundation PRIVATE "LINKER:-reexport_library,$<TARGET_FILE:Foundation>")
add_dependencies(swiftSystem_Foundation swiftFoundation)
install(TARGETS swiftSystem_Foundation DESTINATION libexec/darling/usr/lib/swift)
