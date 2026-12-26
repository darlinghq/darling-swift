# SPDX-License-Identifier: Apache-2.0
# Copyright (C) 2026 Lubos Dolezel
#
# libswiftCoreMediaIO, written for Darling from the macOS 26 SDK's CoreMediaIO.swiftinterface (see overlays/README.md).
# Darling's CoreMediaIO has no CMIOExtension classes: the Clang module in shims/ declares the three the overlay wraps as
# weak imports. The library binds none of them (it only sends messages, and its initializer uses the caller's class),
# so it loads without them. The CoreMedia module is imported for CMTime.

set(cmio_overlay "${CMAKE_CURRENT_LIST_DIR}")

add_darling_swift_library(CoreMediaIO
	SOURCES "${cmio_overlay}/CoreMediaIO.swift"
	MODULES CoreMedia Foundation Dispatch CoreFoundation ObjectiveC Darwin
	FLAGS ${overlay_shims} -Xcc "-fmodule-map-file=${cmio_overlay}/shims/module.modulemap"
	LIBRARIES CoreMediaIO CoreMedia Foundation)
