# SPDX-License-Identifier: GPL-3.0-or-later

# libswiftQuickLookUI: the Swift API of QLPreviewReply (QuickLookUI.swift). Included from the parent CMakeLists.txt, so
# ${OVERLAYS} and ${overlay_shims} are set. QuickLookUI is built with the dev_gui_stubs_common component.
if (COMPONENT_dev_gui_stubs_common)
	# Darling's QuickLookUI headers carry no module map and no API notes. The module map names the framework's umbrella
	# header; Clang finds QuickLookUI.apinotes next to the map. Both are written to the build directory, which is also
	# where the overlay's own sources look for them.
	set(quicklookui_include "${DARLING_TOP_DIRECTORY}/src/frameworks/Quartz/QuickLookUI/include")
	set(quicklookui_modules_dir "${CMAKE_CURRENT_BINARY_DIR}/quicklookui-modules")
	set(quicklook_ui_header "${quicklookui_include}/QuickLookUI/QuickLookUI.h")
	configure_file("${OVERLAYS}/QuickLookSwiftUI/QuickLookUI.modulemap.in" "${quicklookui_modules_dir}/QuickLookUI.modulemap" @ONLY)
	configure_file("${CMAKE_CURRENT_LIST_DIR}/QuickLookUI.apinotes" "${quicklookui_modules_dir}/QuickLookUI.apinotes" COPYONLY)
	add_darling_swift_library(QuickLookUI
		SOURCES "${CMAKE_CURRENT_LIST_DIR}/QuickLookUI.swift"
		MODULES Foundation CoreGraphics UniformTypeIdentifiers Dispatch CoreFoundation ObjectiveC Darwin
		WEAK_MODULES Combine
		FLAGS ${overlay_shims}
			-Xcc -fmodule-map-file=${quicklookui_modules_dir}/QuickLookUI.modulemap
			-Xcc -I${quicklookui_include}
		LIBRARIES QuickLookUI UniformTypeIdentifiers Foundation)
endif()
