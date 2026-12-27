# Copyright (C) 2026 Lubos Dolezel
#
# InternalSwiftProtobuf.framework (private): apple/swift-protobuf (Apache-2.0) at the release of the
# src/external/swift-protobuf submodule, compiled under the module name InternalSwiftProtobuf. Xcode's tools bind the
# library's API from there. Included from the parent CMakeLists.txt when the Swift toolchain was found; PROVENANCE.md
# says what is compiled and what is changed.
#
# Every file is compiled from the checkout, unchanged.

set(SWIFT_PROTOBUF_SOURCE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../swift-protobuf" CACHE PATH
	"Checkout of apple/swift-protobuf (1.33.3, see overlays/InternalSwiftProtobuf/PROVENANCE.md)")
if (NOT EXISTS "${SWIFT_PROTOBUF_SOURCE_DIR}/Package.swift")
	message(FATAL_ERROR "SWIFT_PROTOBUF_SOURCE_DIR (${SWIFT_PROTOBUF_SOURCE_DIR}) is not a checkout: "
		"fetch the submodules (git submodule update --init) or point it at one")
endif()

set(INTERNAL_PROTOBUF_SOURCES_DIR "${SWIFT_PROTOBUF_SOURCE_DIR}/Sources/SwiftProtobuf")
file(GLOB_RECURSE INTERNAL_PROTOBUF_SOURCES CONFIGURE_DEPENDS "${INTERNAL_PROTOBUF_SOURCES_DIR}/*.swift")
if (NOT INTERNAL_PROTOBUF_SOURCES)
	message(FATAL_ERROR "No Swift files in ${INTERNAL_PROTOBUF_SOURCES_DIR}: SWIFT_PROTOBUF_SOURCE_DIR is not a "
		"swift-protobuf checkout this overlay was made for")
endif()

# The settings of swift-protobuf's Package.swift that matter here: the package name (the library declares `package`
# API) and the upcoming feature ExistentialAny.
add_darling_swift_library(InternalSwiftProtobuf
	PRIVATE_FRAMEWORK
	SOURCES ${INTERNAL_PROTOBUF_SOURCES}
	MODULES os Foundation XPC CoreFoundation Dispatch ObjectiveC Darwin
	FLAGS ${overlay_shims}
		-package-name swift-protobuf -enable-upcoming-feature ExistentialAny
	LIBRARIES Foundation)

install(FILES "${SWIFT_PROTOBUF_SOURCE_DIR}/LICENSE.txt" DESTINATION share/licenses/darling-swift-protobuf)
