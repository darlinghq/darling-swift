# SPDX-License-Identifier: Apache-2.0
# Copyright (C) 2026 Lubos Dolezel

if (NOT TARGET swiftSystem OR NOT (COMPONENT_cli OR COMPONENT_dev_gui_common))
	return()
endif()

set(apple_archive_header "${DARLING_TOP_DIRECTORY}/src/libAppleArchive/include/AppleArchive/AppleArchive.h")
set(apple_archive_module_map "${CMAKE_CURRENT_BINARY_DIR}/DarlingAppleArchive.modulemap")
configure_file("${CMAKE_CURRENT_LIST_DIR}/DarlingAppleArchive.modulemap.in"
	"${apple_archive_module_map}" @ONLY)

add_darling_swift_library(AppleArchive
	SOURCES "${CMAKE_CURRENT_LIST_DIR}/ArchiveByteStream.swift" "${CMAKE_CURRENT_LIST_DIR}/ArchiveStream.swift"
	MODULES Darwin System
	FLAGS -Xcc "-fmodule-map-file=${apple_archive_module_map}"
	LIBRARIES AppleArchive)
