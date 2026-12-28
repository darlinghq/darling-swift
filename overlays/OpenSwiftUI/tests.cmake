# The tests of overlays/OpenSwiftUI, registered with CTest (cmake -DENABLE_TESTS=ON, then ctest -R openswiftui), and the file
# that gives a program which imports the module SwiftUI the flags it needs. Included by openswiftui.cmake, which sets
# osui_swiftui_test_flags.
#
# openswiftui_stage stages the OpenSwiftUI and OpenAttributeGraph submodules (it needs them checked out). openswiftui_smoke runs a program in a Darling guest: it needs
# an installed tree (libexec/darling) with the result of this build in it, and the darling executable, which are not
# products of this build, so it is registered when they are given:
#   -DDARLING_OPENSWIFTUI_TEST_ROOT=<libexec/darling> -DDARLING_OPENSWIFTUI_TEST_DARLING=<darling executable>
# Arguments of run_swiftui_smoke.sh, in order: build directory of the overlays, swiftc, SDK, installed root, darling, ld64,
# module directory, Swift resource directory, directory of the standard library modules.

string(REPLACE ";" "\n" osui_test_flags "${osui_swiftui_test_flags}")
file(CONFIGURE OUTPUT "${CMAKE_CURRENT_BINARY_DIR}/openswiftui-test-flags.rsp" CONTENT "${osui_test_flags}\n" @ONLY)
if (ENABLE_TESTS)
	set(osui_tests "${CMAKE_CURRENT_SOURCE_DIR}/overlays/tests")
	add_test(NAME openswiftui_stage COMMAND sh "${osui_tests}/openswiftui_stage.sh")
	add_test(NAME openswiftui_check_undefined COMMAND sh "${osui_tests}/openswiftui_check_undefined.sh")
	add_test(NAME openswiftui_filter_alias_list COMMAND sh "${osui_tests}/openswiftui_filter_alias_list.sh")
	add_test(NAME openswiftui_prerequisites COMMAND sh "${osui_tests}/openswiftui_prerequisites.sh")
	# The types SwiftUI declares @frozen are frozen in this build too (it reads the ABI descriptor of the module).
	add_test(NAME openswiftui_frozen_types COMMAND sh "${osui_tests}/openswiftui_frozen_types.sh" "${DARLING_SWIFT_MODULE_DIR}")
	set(DARLING_OPENSWIFTUI_TEST_ROOT "" CACHE PATH "Installed libexec/darling that holds this build's SwiftUI, for the openswiftui_smoke test")
	set(DARLING_OPENSWIFTUI_TEST_DARLING "" CACHE FILEPATH "The darling executable that runs the openswiftui_smoke test")
	if (DARLING_OPENSWIFTUI_TEST_ROOT AND DARLING_OPENSWIFTUI_TEST_DARLING)
		# The test programs are built for one slice: the host's, when this build has it.
		list(GET osui_archs 0 osui_test_arch)
		if (CMAKE_HOST_SYSTEM_PROCESSOR MATCHES "^(aarch64|arm64)$" AND "arm64" IN_LIST osui_archs)
			set(osui_test_arch arm64)
		elseif (CMAKE_HOST_SYSTEM_PROCESSOR MATCHES "^(x86_64|AMD64|amd64)$" AND "x86_64" IN_LIST osui_archs)
			set(osui_test_arch x86_64)
		endif()
		set(osui_ld_prefix ${osui_test_arch})
		if (osui_test_arch STREQUAL "arm64")
			set(osui_ld_prefix aarch64)
		endif()
		add_test(NAME openswiftui_smoke COMMAND sh "${osui_tests}/run_swiftui_smoke.sh"
			"${CMAKE_CURRENT_BINARY_DIR}" "${SWIFT_COMPILER}" "${DARLING_SWIFT_SDK}" "${DARLING_OPENSWIFTUI_TEST_ROOT}"
			"${DARLING_OPENSWIFTUI_TEST_DARLING}" "${CMAKE_BINARY_DIR}/src/external/cctools-port/cctools/ld64/src/${osui_ld_prefix}-apple-darwin20-ld"
			"${DARLING_SWIFT_MODULE_DIR}/${osui_test_arch}" "${CMAKE_BINARY_DIR}/swift-resource" "${DARLING_SWIFT_STDLIB_MODULES}")
		# The programs that host views in a window (overlays/tests/swiftui_gui_*.swift) need a compositor of your own: DISPLAY (X11)
		# or WAYLAND_DISPLAY and XDG_RUNTIME_DIR (Wayland) in the environment of ctest.
		set(DARLING_OPENSWIFTUI_TEST_GUI OFF CACHE BOOL "Register openswiftui_gui, which hosts views in a window on the display of the environment")
		if (DARLING_OPENSWIFTUI_TEST_GUI)
			add_test(NAME openswiftui_gui COMMAND sh "${osui_tests}/run_swiftui_gui.sh"
				"${CMAKE_CURRENT_BINARY_DIR}" "${SWIFT_COMPILER}" "${DARLING_SWIFT_SDK}" "${DARLING_OPENSWIFTUI_TEST_ROOT}"
				"${DARLING_OPENSWIFTUI_TEST_DARLING}" "${CMAKE_BINARY_DIR}/src/external/cctools-port/cctools/ld64/src/${osui_ld_prefix}-apple-darwin20-ld"
				"${DARLING_SWIFT_MODULE_DIR}/${osui_test_arch}" "${CMAKE_BINARY_DIR}/swift-resource" "${DARLING_SWIFT_STDLIB_MODULES}")
			# It builds every program and then runs them one by one, which takes longer than CTest's usual limit on a busy machine.
			set_tests_properties(openswiftui_gui PROPERTIES TIMEOUT 900)
		endif()
	endif()
endif()
