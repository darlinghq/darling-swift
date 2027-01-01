# Copyright (C) 2026 Lê Đình Quốc Hưng (@bobbyshop-vui)
#
# GRDBInternal.framework (private): groue/GRDB.swift (MIT) at the release of the src/external/GRDB.swift submodule,
# compiled under the module name GRDBInternal. Xcode's App Intents tools bind the library's API from there. Included
# from the parent CMakeLists.txt when the Swift toolchain was found; PROVENANCE.md says what is compiled. Every file is
# compiled from the checkout, unchanged.

set(GRDB_SOURCE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../GRDB.swift" CACHE PATH
	"Checkout of groue/GRDB.swift (5.26.1, see overlays/GRDBInternal/PROVENANCE.md)")

file(GLOB_RECURSE GRDB_INTERNAL_SOURCES CONFIGURE_DEPENDS "${GRDB_SOURCE_DIR}/GRDB/*.swift")
if (GRDB_INTERNAL_SOURCES)
	# SWIFT_PACKAGE selects the package's own SQLite module (Sources/CSQLite), which imports the system's sqlite3.h.
	# One file calls strcmp without an import: the macOS SDK's SQLite module makes the C library visible to it.
	add_darling_swift_library(GRDBInternal
		PRIVATE_FRAMEWORK
		SOURCES ${GRDB_INTERNAL_SOURCES}
		MODULES Combine os Foundation XPC CoreGraphics CoreFoundation Dispatch ObjectiveC Darwin
		FLAGS ${overlay_shims}
			-DSWIFT_PACKAGE -I "${GRDB_SOURCE_DIR}/Sources/CSQLite" -Xfrontend -import-module -Xfrontend Darwin
		LIBRARIES Foundation sqlite3)

	install(FILES "${GRDB_SOURCE_DIR}/LICENSE" DESTINATION share/licenses/darling-grdb)
else()
	# The main repository then keeps its own GRDBInternal.framework, which can only be loaded.
	message(STATUS "GRDBInternal is not built from source: no Swift files in ${GRDB_SOURCE_DIR}/GRDB")
endif()
