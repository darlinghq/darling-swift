# Run with: cmake -P tests/prebuilt_rewrite_names_test.cmake (exits non-zero on failure; needs Ninja)
# A prebuilt library's @rpath dependency on a library that is only built from source must be rewritten too.
set(dir "${CMAKE_CURRENT_BINARY_DIR}/prebuilt_rewrite_names_test")
file(REMOVE_RECURSE "${dir}")

# The start of a 64-bit Mach-O file (MH_MAGIC_64), followed by the dependency that makes a library need rewriting.
string(ASCII 207 250 237 254 macho)
file(WRITE "${dir}/src/libswiftShipped.dylib" "${macho}@rpath/libswiftBuilt.dylib")
file(WRITE "${dir}/src/CMakeLists.txt" "
cmake_minimum_required(VERSION 3.15)
project(prebuilt_rewrite_names_test NONE)
foreach(tool install_name_tool_host adhoc-sign)
	add_executable(\${tool} IMPORTED)
	set_target_properties(\${tool} PROPERTIES IMPORTED_LOCATION \"\${CMAKE_COMMAND}\")
endforeach()
add_custom_target(swiftBuilt)
include(\"${CMAKE_CURRENT_LIST_DIR}/../prebuilt_install.cmake\")
")
execute_process(COMMAND "${CMAKE_COMMAND}" -G Ninja -S "${dir}/src" -B "${dir}/build" RESULT_VARIABLE result)
if (NOT result EQUAL 0)
	message(FATAL_ERROR "configure failed")
endif()

file(READ "${dir}/build/build.ninja" commands)
if (NOT commands MATCHES "-change @rpath/libswiftBuilt\\.dylib /usr/lib/swift/libswiftBuilt\\.dylib")
	message(FATAL_ERROR "the dependency on the source-built libswiftBuilt is not rewritten")
endif()

file(REMOVE_RECURSE "${dir}")
message(STATUS "PASS")
