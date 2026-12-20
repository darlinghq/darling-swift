# SPDX-License-Identifier: Apache-2.0
# Copyright (C) 2026 Lubos Dolezel
#
# libswiftCoreMediaIO, written for Darling from the macOS 26 SDK's CoreMediaIO.swiftinterface (see overlays/README.md).
# Darling's CoreMediaIO has no CMIOExtension classes: the Clang module in shims/ declares the three the overlay wraps as
# weak imports, and the link leaves the one class the objects bind to dynamic lookup (-U), so the library loads without
# it and binds to it when a process has a CoreMediaIO that defines it. The CoreMedia module is imported for CMTime.

set(cmio_overlay "${CMAKE_CURRENT_LIST_DIR}")
# A clang response file, so that the `$` in the name reaches the linker unexpanded by make or the shell.
set(cmio_link_file "${CMAKE_CURRENT_BINARY_DIR}/swiftCoreMediaIO-undefined.rsp")
file(WRITE "${cmio_link_file}" "-Wl,-U,_OBJC_CLASS_$_CMIOExtensionStreamFormat\n")

add_darling_swift_library(CoreMediaIO
	SOURCES "${cmio_overlay}/CoreMediaIO.swift"
	MODULES CoreMedia Foundation Dispatch CoreFoundation ObjectiveC Darwin
	FLAGS ${overlay_shims} -Xcc "-fmodule-map-file=${cmio_overlay}/shims/module.modulemap"
	LINK_FLAGS "@${cmio_link_file}"
	LIBRARIES CoreMediaIO CoreMedia Foundation)
if (TARGET swiftCoreMediaIO)
	set_property(TARGET swiftCoreMediaIO APPEND PROPERTY LINK_DEPENDS "${cmio_link_file}")
endif()
