# Copyright (C) 2026 Lubos Dolezel
# SPDX-License-Identifier: Apache-2.0
#
# AsyncAlgorithmsInternal.framework (private): apple/swift-async-algorithms (Apache-2.0 with Runtime Library
# Exception, https://github.com/apple/swift-async-algorithms) at the release 1.0.4 (commit
# 042e1c4d9d19748c9c228f8d4ebc97bb1e339b0b) compiled under the module name AsyncAlgorithmsInternal, so that the
# mangled names are the ones the Xcode tools import. PROVENANCE.md has the sources, the build settings and how the
# export names were compared.
#
# The package imports DequeModule and OrderedCollections of swift-collections. Here both are the one module
# CollectionsInternal, so the seven import lines are rewritten in a copy of the sources in the
# build directory; the checkout is never written to. Without that module the configuration stops.
#
# The export names equal those of the library the Xcode tools bind only without library evolution, as for
# AtomicsInternal.
#
# SWIFT_ASYNC_ALGORITHMS_SOURCE_DIR is a checkout of swift-async-algorithms at 1.0.4 (the main repository's
# src/external/swift-async-algorithms submodule). A missing checkout or CollectionsInternal target stops the
# configuration, as for ArgumentParserInternal; DARLING_ASYNC_ALGORITHMS_INTERNAL=OFF skips the framework.

set(DARLING_ASYNC_ALGORITHMS_INTERNAL ON CACHE BOOL "Build AsyncAlgorithmsInternal.framework from apple/swift-async-algorithms")
set(SWIFT_ASYNC_ALGORITHMS_SOURCE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../swift-async-algorithms" CACHE PATH
	"Checkout of apple/swift-async-algorithms at the tag 1.0.4 (commit 042e1c4d9d19748c9c228f8d4ebc97bb1e339b0b)")

if (NOT DARLING_ASYNC_ALGORITHMS_INTERNAL)
	return()
endif()
if (NOT EXISTS "${SWIFT_ASYNC_ALGORITHMS_SOURCE_DIR}/Sources/AsyncAlgorithms")
	message(FATAL_ERROR "SWIFT_ASYNC_ALGORITHMS_SOURCE_DIR (${SWIFT_ASYNC_ALGORITHMS_SOURCE_DIR}) is not a checkout: "
		"fetch the submodules (git submodule update --init), point it at a checkout of apple/swift-async-algorithms at "
		"the tag 1.0.4, or configure with -DDARLING_ASYNC_ALGORITHMS_INTERNAL=OFF")
endif()
if (NOT TARGET swiftCollectionsInternal)
	message(FATAL_ERROR "AsyncAlgorithmsInternal.framework imports CollectionsInternal, which is not a target here")
endif()

file(GLOB_RECURSE async_algorithms_originals CONFIGURE_DEPENDS "${SWIFT_ASYNC_ALGORITHMS_SOURCE_DIR}/Sources/AsyncAlgorithms/*.swift")
list(SORT async_algorithms_originals)
set(ASYNC_ALGORITHMS_SOURCE_COPY "${CMAKE_CURRENT_BINARY_DIR}/async-algorithms-internal-src")
set(ASYNC_ALGORITHMS_INTERNAL_SOURCES)
foreach(original IN LISTS async_algorithms_originals)
	file(RELATIVE_PATH relative "${SWIFT_ASYNC_ALGORITHMS_SOURCE_DIR}/Sources/AsyncAlgorithms" "${original}")
	file(READ "${original}" text)
	string(REGEX REPLACE "(^|\n)import (DequeModule|OrderedCollections)\n" "\\1import CollectionsInternal\n" text "${text}")
	set(copy "${ASYNC_ALGORITHMS_SOURCE_COPY}/${relative}")
	_darling_swift_write_if_different("${copy}" "${text}")
	set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS "${original}")
	list(APPEND ASYNC_ALGORITHMS_INTERNAL_SOURCES "${copy}")
endforeach()

# The availability macro the 1.0.4 sources use (its Package.swift defines it as an experimental feature).
add_darling_swift_library(AsyncAlgorithmsInternal
	PRIVATE_FRAMEWORK
	NO_LIBRARY_EVOLUTION
	SOURCES ${ASYNC_ALGORITHMS_INTERNAL_SOURCES}
	MODULES CollectionsInternal Darwin
	FLAGS ${overlay_shims}
		-define-availability "AsyncAlgorithms 1.0:macOS 10.15")

install(FILES "${SWIFT_ASYNC_ALGORITHMS_SOURCE_DIR}/LICENSE.txt" DESTINATION share/licenses/darling-swift-async-algorithms)
