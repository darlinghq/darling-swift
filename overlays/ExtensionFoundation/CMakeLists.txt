# SPDX-License-Identifier: Apache-2.0

# ExtensionFoundation.framework (README.md), written for Darling from the SDK's module interface and .tbd. Added from the
# parent CMakeLists.txt with EXCLUDE_FROM_ALL: the shared cache serves the framework, and a binary on disk would win over it
# (README.md), so nothing of this directory is installed. add_darling_swift_library has no switch to skip its install rules, and
# a directory added with EXCLUDE_FROM_ALL has none. The target is built when an overlay lists ExtensionFoundation in MODULES (none
# does yet; AppIntents will), and its ExtensionFoundation.swiftmodule lands in ${DARLING_SWIFT_MODULE_DIR} for those importers.
# A later task that installs the binary (README.md) turns this into an include() of a file that calls the function.
add_darling_swift_library(ExtensionFoundation
	FRAMEWORK
	SOURCES "${CMAKE_CURRENT_LIST_DIR}/Protocols.swift"
	MODULES Foundation Dispatch CoreFoundation ObjectiveC Darwin
	FLAGS ${overlay_shims}
	LIBRARIES Foundation)
