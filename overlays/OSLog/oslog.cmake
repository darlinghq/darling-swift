# SPDX-License-Identifier: Apache-2.0
# Copyright (C) 2026 Lubos Dolezel

set(oslog_header "${DARLING_TOP_DIRECTORY}/src/frameworks/OSLog/include/OSLog/OSLog.h")
set(oslog_module_map "${CMAKE_CURRENT_BINARY_DIR}/DarlingOSLog.modulemap")
configure_file("${CMAKE_CURRENT_LIST_DIR}/OSLog.modulemap.in" "${oslog_module_map}" @ONLY)

add_darling_swift_library(OSLog
	SOURCES "${CMAKE_CURRENT_LIST_DIR}/OSLog.swift"
	MODULES Foundation CoreGraphics Dispatch CoreFoundation ObjectiveC Darwin XPC
	WEAK_MODULES Combine
	FLAGS ${overlay_shims} -Xcc "-fmodule-map-file=${oslog_module_map}"
	LIBRARIES OSLog Foundation)
