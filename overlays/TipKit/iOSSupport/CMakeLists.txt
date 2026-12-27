# TipKit for Mac Catalyst: the sources of the macOS TipKit with UIKit's views in place of AppKit's. It is a second
# binary, because a Mac Catalyst process looks up every system path in /System/iOSSupport first. It has a directory of
# its own, because the files of a build are named after the module, and both modules have the name TipKit.
set(DYLIB_COMPAT_VERSION "1.0.0")
set(DYLIB_CURRENT_VERSION "1.0.0")
set(DARLING_LIB_64BIT_ONLY TRUE)

set(tipkit_sources)
foreach(source IN LISTS TIPKIT_SHARED_SOURCES)
	list(APPEND tipkit_sources "${TIPKIT_DIR}/${source}")
endforeach()

add_darling_swift_object(TipKit
	SOURCES ${tipkit_sources}
		"${TIPKIT_DIR}/TipUIContent.swift"
		"${TIPKIT_DIR}/TipUIView.swift"
		"${TIPKIT_DIR}/TipUIPopoverViewController.swift"
	MODULES SwiftUI Foundation Combine
	MODULE_SUBDIR iOSSupport
	SUBDIR_MODULES iOSSupport/SwiftUIUIKit
	# No autolinking: it would add the macOS SwiftUI and AppKit.
	FLAGS ${osui_swiftui_test_flags} -enable-library-evolution
		-F "${DARLING_SWIFT_SDK}/System/iOSSupport/System/Library/Frameworks"
		-define-availability "SwiftStdlib 5.7:macOS 13.0"
		-Xfrontend -disable-all-autolinking -Xfrontend -disable-force-load-symbols)

add_framework(TipKit
	IOSSUPPORT
	TARGET_NAME TipKit_iOSSupport
	CURRENT_VERSION
	VERSION A
	SOURCES
		${TipKit_OBJECT}
	DEPENDENCIES
		UIKitCore
		system
		objc
		Foundation
		CoreFoundation
		CoreGraphics
)
set_target_properties(TipKit_iOSSupport PROPERTIES LINKER_LANGUAGE C)
set_property(TARGET TipKit_iOSSupport APPEND_STRING PROPERTY LINK_FLAGS
	" -mmacosx-version-min=${DARLING_SWIFT_DEPLOYMENT_TARGET} \"-Wl,-L,${CMAKE_BINARY_DIR}/src/external/swift\" \"-Wl,-L,${DARLING_SWIFT_SOURCE_DIR}\"")
set(tipkit_modules swiftFoundation swiftObjectiveC swiftCoreGraphics swiftCoreFoundation swiftDispatch swiftDarwin)
if (TARGET swiftObservation)
	list(APPEND tipkit_modules swiftObservation)
	set(tipkit_observation)
else()
	set(tipkit_observation "${DARLING_SWIFT_SOURCE_DIR}/libswiftObservation.dylib")
endif()
target_link_libraries(TipKit_iOSSupport PRIVATE "${DARLING_SWIFT_SOURCE_DIR}/libswiftCore.dylib"
	"${DARLING_SWIFT_SOURCE_DIR}/libswift_Concurrency.dylib" ${tipkit_observation} swiftSwiftUI_iOSSupport ${tipkit_modules})
add_dependencies(TipKit_iOSSupport swiftSwiftUI_iOSSupport ${tipkit_modules})
add_dependencies(openswiftui TipKit_iOSSupport)
