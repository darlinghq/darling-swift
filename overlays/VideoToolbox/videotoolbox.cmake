# SPDX-License-Identifier: Apache-2.0
# Copyright (C) 2026 Lubos Dolezel
#
# libswiftVideoToolbox, written for Darling from the macOS 26 SDK's VideoToolbox.swiftinterface (see
# overlays/SDK-FRAMEWORK-OVERLAYS.md). Its Clang module is overlays/VideoToolbox/shims. CVReadOnlyPixelBuffer, which
# its API names, belongs to the Swift part of CoreVideo.framework, which Darling does not have: CoreVideo.swiftinterface
# declares it, compiled here into <module dir>/<arch>/CoreVideo.swiftmodule (so the overlay's compile depends on it and
# clients that import VideoToolbox find it), and the overlay weak-links its symbols (-U).

set(vt_overlay "${CMAKE_CURRENT_LIST_DIR}")
set(vt_corevideo_modules)
_darling_swift_resource_dir(vt_resource_dir)
_darling_swift_archs(vt_archs)
foreach(arch IN LISTS vt_archs)
	set(module "${DARLING_SWIFT_MODULE_DIR}/${arch}/CoreVideo.swiftmodule")
	file(MAKE_DIRECTORY "${DARLING_SWIFT_MODULE_DIR}/${arch}")
	add_custom_command(
		OUTPUT "${module}"
		COMMAND "${SWIFT_COMPILER}" -frontend -compile-module-from-interface "${vt_overlay}/CoreVideo.swiftinterface"
			-module-name CoreVideo -target "${arch}-apple-macosx${DARLING_SWIFT_DEPLOYMENT_TARGET}"
			-sdk "${DARLING_SWIFT_SDK}" -resource-dir "${vt_resource_dir}" -I "${DARLING_SWIFT_STDLIB_MODULES}"
			-module-cache-path "${DARLING_SWIFT_MODULE_CACHE}" -O
			-Fsystem "${DARLING_SWIFT_SDK}/System/Library/Frameworks/CoreServices.framework/Frameworks" -o "${module}"
		DEPENDS "${vt_overlay}/CoreVideo.swiftinterface"
		COMMENT "Compiling the CoreVideo interface for the VideoToolbox overlay (${arch})"
		VERBATIM)
	list(APPEND vt_corevideo_modules "${module}")
endforeach()
add_custom_target(swiftVideoToolbox_CoreVideo DEPENDS ${vt_corevideo_modules})

# The names the overlay's objects bind (checked against the SDK's CoreVideo.tbd).
set(vt_corevideo_symbols
	"_$s9CoreVideo21CVReadOnlyPixelBufferC010withUnsafeF0yxxSo11CVBufferRefaKYTXEKlF"
	"_$s9CoreVideo21CVReadOnlyPixelBufferC06unsafeF0ACSo11CVBufferRefan_tcfC"
	"_$s9CoreVideo21CVReadOnlyPixelBufferC06unsafeF0ACSo11CVBufferRefan_tcfc"
	"_$s9CoreVideo21CVReadOnlyPixelBufferCMa"
	"_$s9CoreVideo21CVReadOnlyPixelBufferCMn")
# A clang response file, so that the `$` in the names reaches the linker unexpanded by make or the shell.
set(vt_link_options)
foreach(sym IN LISTS vt_corevideo_symbols)
	string(APPEND vt_link_options "-Wl,-U,${sym}\n")
endforeach()
set(vt_link_file "${CMAKE_CURRENT_BINARY_DIR}/swiftVideoToolbox-corevideo-undefined.rsp")
_darling_swift_write_if_different("${vt_link_file}" "${vt_link_options}")

add_darling_swift_library(VideoToolbox
	SOURCES "${vt_overlay}/VideoToolbox.swift" "${vt_overlay}/FrameProcessor.swift" "${vt_overlay}/Sessions.swift"
		"${vt_overlay}/RAWProcessing.swift"
	MODULES CoreVideo CoreMedia Foundation CoreGraphics CoreText UniformTypeIdentifiers Dispatch CoreFoundation ObjectiveC Darwin
	FLAGS ${overlay_shims} -Xcc "-fmodule-map-file=${vt_overlay}/shims/module.modulemap"
	LINK_FLAGS "@${vt_link_file}"
	LIBRARIES VideoToolbox CoreMedia CoreVideo Metal Foundation)
if (TARGET swiftVideoToolbox)
	add_dependencies(swiftVideoToolbox swiftVideoToolbox_CoreVideo)
endif()
# The SDK's headers import Metal, whose overlay the compile takes only if it is built by then.
if (TARGET swiftVideoToolbox AND TARGET swiftMetal)
	add_dependencies(swiftVideoToolbox swiftMetal)
endif()
