# SPDX-License-Identifier: Apache-2.0
# Copyright (C) 2026 Lubos Dolezel

if (NOT TARGET swiftSystem OR NOT TARGET swiftFoundation OR NOT TARGET swiftCompression
		OR NOT (COMPONENT_cli OR COMPONENT_dev_gui_common))
	return()
endif()

set(apple_archive_include "${DARLING_TOP_DIRECTORY}/src/libAppleArchive/include")
set(apple_archive_header "${apple_archive_include}/AppleArchive/AppleArchive.h")
set(apple_archive_custom_header "${CMAKE_CURRENT_LIST_DIR}/DarlingAppleArchiveCustom.h")
set(apple_archive_module_map "${CMAKE_CURRENT_BINARY_DIR}/DarlingAppleArchive.modulemap")
configure_file("${CMAKE_CURRENT_LIST_DIR}/DarlingAppleArchive.modulemap.in"
	"${apple_archive_module_map}" @ONLY)

set(apple_archive_sources)
foreach(source AAObjectWrapper ArchiveTypes ArchiveHeader ArchiveHeaderCodec ArchiveHeaderEntries ArchiveHeaderPath
		ArchiveFieldKeySet ArchiveEntryXATBlob ArchiveByteStream ArchiveStream ArchiveCustomStreams
		ArchiveEncodeStream ArchiveSharedBufferPipe)
	list(APPEND apple_archive_sources "${CMAKE_CURRENT_LIST_DIR}/${source}.swift")
endforeach()
set(apple_archive_modules Darwin System Foundation Compression)
set(apple_archive_flags -Xcc "-fmodule-map-file=${apple_archive_module_map}" -Xcc "-I${apple_archive_include}")
if (TARGET swiftCryptoKit)
	list(APPEND apple_archive_sources "${CMAKE_CURRENT_LIST_DIR}/ArchiveEncryptionContext.swift")
	list(APPEND apple_archive_modules CryptoKit)
	list(APPEND apple_archive_flags ${overlay_shims})
endif()

add_darling_swift_library(AppleArchive
	SOURCES ${apple_archive_sources}
	MODULES ${apple_archive_modules}
	FLAGS ${apple_archive_flags}
	LIBRARIES AppleArchive Foundation)
