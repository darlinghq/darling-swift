# SPDX-License-Identifier: Apache-2.0

# AppIntents.framework (README.md), written for Darling from the SDK's module interface and .tbd. Included from the parent
# CMakeLists.txt, so ${OVERLAYS} and ${overlay_shims} are set. CompileTimeValues is what lets the `_const` parameters of
# IntentCollectionSize reach the mangled names the .tbd lists.
set(appintents_dir "${CMAKE_CURRENT_LIST_DIR}")
add_darling_swift_library(AppIntents
	FRAMEWORK
	SOURCES "${appintents_dir}/Modes.swift" "${appintents_dir}/Display.swift"
		"${appintents_dir}/DisplayRepresentation.swift" "${appintents_dir}/Protocols.swift"
		"${appintents_dir}/AppIntentError.swift" "${appintents_dir}/Confirmation.swift"
		"${appintents_dir}/Resolvers.swift" "${appintents_dir}/IntentValues.swift" "${appintents_dir}/StandardResolvers.swift"
		"${appintents_dir}/AppValue.swift"
		"${appintents_dir}/AppDependency.swift"
	MODULES Foundation Dispatch CoreFoundation ObjectiveC Darwin
	FLAGS ${overlay_shims} -enable-experimental-feature CompileTimeValues
	LIBRARIES Foundation)

# Tests that need internals (overlays/tests/appintents.swift uses `@testable import`) use build-testing.sh: a -enable-testing build
# of the same sources into its own module directory, never installed. add_darling_swift_library cannot make it: it would put a
# second AppIntents module in the shipping module directory. The shipping binary is the framework above and is built without it.
