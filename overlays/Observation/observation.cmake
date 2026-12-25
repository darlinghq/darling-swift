# Copyright (C) 2026 Lubos Dolezel

set(observation_directory "${CMAKE_CURRENT_LIST_DIR}/Sources")
set(observation_runtime_headers "${CMAKE_CURRENT_SOURCE_DIR}/../swift-runtime-headers")
if (NOT EXISTS "${observation_runtime_headers}/include/swift/Threading/ThreadLocalStorage.h")
    message(STATUS "Swift Observation source build requires the swift-runtime-headers submodule")
    return()
endif()

# The runtime headers include the configured Swift version and platform flags.
set(SWIFT_VERSION_MAJOR 6)
set(SWIFT_VERSION_MINOR 3)
set(observation_generated "${CMAKE_CURRENT_BINARY_DIR}/observation-generated")
configure_file("${observation_runtime_headers}/include/swift/Runtime/CMakeConfig.h.in"
    "${observation_generated}/swift/Runtime/CMakeConfig.h" @ONLY)

add_darling_swift_library(Observation
    SOURCES
        "${observation_directory}/Locking.swift"
        "${observation_directory}/Observable.swift"
        "${observation_directory}/ObservationRegistrar.swift"
        "${observation_directory}/ObservationTracking.swift"
        "${observation_directory}/Observations.swift"
        "${observation_directory}/ThreadLocal.swift"
    MODULES Darwin
    FLAGS
        ${overlay_shims}
        -define-availability "SwiftStdlib 5.9:macOS 14.0"
        -define-availability "SwiftStdlib 6.0:macOS 15.0"
        -define-availability "SwiftStdlib 6.2:macOS 26.0"
        -enable-experimental-feature Macros
        -enable-experimental-feature ExtensionMacros
        -disable-implicit-string-processing-module-import
    NATIVE_SOURCES "${observation_directory}/ThreadLocal.cpp"
    NATIVE_FLAGS
        -std=c++17
        "-I${observation_runtime_headers}/include"
        "-I${observation_runtime_headers}/stdlib/include"
        "-I${observation_runtime_headers}/stdlib/public/SwiftShims"
        "-I${observation_generated}"
    LIBRARIES "${DARLING_SWIFT_RUNTIME_DIR}/libswift_Concurrency.dylib")
