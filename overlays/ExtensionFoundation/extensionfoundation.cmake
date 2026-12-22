# Copyright (C) 2026 Lubos Dolezel

# libswiftExtensionFoundation.dylib and libswiftExtensionKit.dylib are empty re-exporters of the frameworks, as in the macOS SDK
# (usr/lib/swift/libswiftExtensionFoundation.tbd and libswiftExtensionKit.tbd). Apps built for macOS 10.15 to 14.0 ask for
# the libswift names, which have no exports of their own.
#
# The frameworks themselves are served by the dyld shared cache, so no framework binary is installed: a file on disk at the
# framework path would win over the cache. ld64 needs a dylib with the framework's install name to record the re-export, so each
# re-exporter links against a stand-in that stays in the build tree and is never installed.
#
# The $ld$previous entries of the framework tbd are not reproduced; they only matter to clients linking against our image.
function(add_extension_reexporter name framework)
	# The SDK tbd omits current-version, which means 1.0.0.
	set(DYLIB_CURRENT_VERSION 1.0.0)
	set(framework_name "/System/Library/Frameworks/${framework}.framework/Versions/A/${framework}")

	set(DYLIB_INSTALL_NAME "${framework_name}")
	set(${name}LinkStub_NO_DSYM ON)
	add_darling_library(${name}LinkStub SHARED "${CMAKE_CURRENT_LIST_DIR}/../../swift_darwin_split.S")
	target_link_libraries(${name}LinkStub system)
	set_target_properties(${name}LinkStub PROPERTIES LINKER_LANGUAGE C)

	set(DYLIB_INSTALL_NAME "/usr/lib/swift/lib${name}.dylib")
	add_darling_library(${name} SHARED "${CMAKE_CURRENT_LIST_DIR}/../../swift_darwin_split.S")
	target_link_libraries(${name} system)
	set_target_properties(${name} PROPERTIES LINKER_LANGUAGE C)
	target_link_options(${name} PRIVATE "LINKER:-reexport_library,$<TARGET_FILE:${name}LinkStub>")
	add_dependencies(${name} ${name}LinkStub)
	unset(DYLIB_INSTALL_NAME)

	install(TARGETS ${name} DESTINATION libexec/darling/usr/lib/swift)
endfunction()

add_extension_reexporter(swiftExtensionFoundation ExtensionFoundation)
add_extension_reexporter(swiftExtensionKit ExtensionKit)
