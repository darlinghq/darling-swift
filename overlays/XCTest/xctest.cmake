# SPDX-License-Identifier: Apache-2.0
# Copyright (C) 2026 Lubos Dolezel
#
# libswiftXCTest, built from Swift 5.2.2 open-source overlay sources (see overlays/XCTest/README.md).
# Darling does not ship XCTest.framework (it comes with Xcode): the Clang module in shims/ declares
# the Objective-C and C API the overlay references as weak imports, and the link leaves those symbols
# to dynamic lookup (-U) so the library loads without the framework and binds when one is loaded.

set(xctest_overlay "${CMAKE_CURRENT_LIST_DIR}")
set(xctest_weak_symbols
	__XCTContextCurrent
	__XCTContextDidFinishActivity
	__XCTContextShouldStartActivity
	__XCTContextWillStartActivity
	__XCTCurrentTestCase
	__XCTPreformattedFailureHandler
	_XCTActivityTypeUserCreated
	"_OBJC_CLASS_$_XCTestCase"
)
# A clang response file, so that the `$` in the names reaches the linker unexpanded by make or the shell.
set(xctest_link_options)
foreach(sym IN LISTS xctest_weak_symbols)
	string(APPEND xctest_link_options "-Wl,-U,${sym}\n")
endforeach()
set(xctest_link_file "${CMAKE_CURRENT_BINARY_DIR}/swiftXCTest-undefined.rsp")
_darling_swift_write_if_different("${xctest_link_file}" "${xctest_link_options}")

add_darling_swift_library(XCTest
	SOURCES
		"${xctest_overlay}/XCTest.swift"
		"${xctest_overlay}/XCTestAssertions.swift"
		"${xctest_overlay}/XCTestNumericAssertions.swift"
	NATIVE_SOURCES "${xctest_overlay}/XCTestCaseAdditions.mm"
	NATIVE_FLAGS -std=c++17 -fobjc-arc -O2 "-I${xctest_overlay}"
	MODULES Foundation CoreGraphics Dispatch CoreFoundation ObjectiveC Darwin
	FLAGS ${overlay_shims} -Xfrontend -module-interface-preserve-types-as-written -Xcc "-fmodule-map-file=${xctest_overlay}/shims/module.modulemap"
	LINK_FLAGS "@${xctest_link_file}"
	LIBRARIES Foundation)
if (TARGET swiftXCTest)
	set_property(TARGET swiftXCTest APPEND PROPERTY LINK_DEPENDS "${xctest_link_file}")
endif()
