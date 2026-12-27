# Copyright (C) 2026 Lubos Dolezel

# libswiftExtensionFoundation.dylib and libswiftExtensionKit.dylib are empty re-exporters of the frameworks, as in the macOS SDK
# (usr/lib/swift/libswiftExtensionFoundation.tbd and libswiftExtensionKit.tbd). Apps built for macOS 10.15 to 14.0 ask for
# the libswift names, which have no exports of their own.
#
# A re-exporter is installed together with its framework.
# ld64 needs a dylib with the framework's install name to record the re-export, so each re-exporter links against a
# stand-in that stays in the build tree.
#
# The $ld$previous entries of the framework tbd are not reproduced; they only matter to clients linking against our image.
function(add_extension_reexporter name framework)
	# The SDK tbd omits current-version, which means 1.0.0.
	set(DYLIB_CURRENT_VERSION 1.0.0)
	set(framework_name "/System/Library/Frameworks/${framework}.framework/Versions/A/${framework}")

	set(DYLIB_INSTALL_NAME "${framework_name}")
	set(${name}LinkStub_NO_DSYM ON)
	add_darling_library(${name}LinkStub SHARED "${CMAKE_CURRENT_LIST_DIR}/reexport.S")
	target_link_libraries(${name}LinkStub system)
	set_target_properties(${name}LinkStub PROPERTIES LINKER_LANGUAGE C)

	# The framework built from source below is the target swift<Module>.
	set(DYLIB_INSTALL_NAME "/usr/lib/swift/lib${name}.dylib")
	add_darling_library(${name}Reexport SHARED "${CMAKE_CURRENT_LIST_DIR}/reexport.S")
	target_link_libraries(${name}Reexport system)
	# Away from the overlay build directory, where lib${name}.dylib of the build is the framework that autolinked
	# code links with.
	set_target_properties(${name}Reexport PROPERTIES LINKER_LANGUAGE C OUTPUT_NAME "${name}"
		LIBRARY_OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/reexport")
	target_link_options(${name}Reexport PRIVATE "LINKER:-reexport_library,$<TARGET_FILE:${name}LinkStub>")
	add_dependencies(${name}Reexport ${name}LinkStub)
	unset(DYLIB_INSTALL_NAME)
endfunction()

add_extension_reexporter(swiftExtensionFoundation ExtensionFoundation)
add_extension_reexporter(swiftExtensionKit ExtensionKit)
# Darling has ExtensionFoundation (darling, src/frameworks/ExtensionFoundation), so its re-exporter is installed. ExtensionKit
# exists for Mac Catalyst only, so its macOS re-exporter is not.
install(TARGETS swiftExtensionFoundationReexport DESTINATION libexec/darling/usr/lib/swift)

if (SWIFT_TOOLCHAIN_FOUND)
	add_darling_swift_library(ExtensionFoundation
		FRAMEWORK
		SOURCES "${CMAKE_CURRENT_LIST_DIR}/AppExtensionPoint.swift" "${CMAKE_CURRENT_LIST_DIR}/Protocols.swift"
			"${CMAKE_CURRENT_LIST_DIR}/AppExtensionQuery.swift"
		NATIVE_SOURCES "${CMAKE_CURRENT_LIST_DIR}/QueryClasses.m"
		NATIVE_FLAGS -fobjc-arc
		MODULES Foundation Dispatch CoreFoundation ObjectiveC Darwin
		FLAGS ${overlay_shims}
		LIBRARIES Foundation)
endif()
