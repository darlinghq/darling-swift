# The Swift demangler uses LLVM's headers. Keep that include directory separate
# from the host C and C++ headers when compiling for Darwin.
find_program(DARLING_LLVM_CONFIG NAMES llvm-config)
if (DARLING_LLVM_CONFIG)
    execute_process(COMMAND "${DARLING_LLVM_CONFIG}" --includedir
        OUTPUT_VARIABLE llvm_include_hint OUTPUT_STRIP_TRAILING_WHITESPACE)
endif()
find_path(DARLING_SWIFT_DEMANGLE_LLVM_INCLUDE_DIR llvm/ADT/StringRef.h
    HINTS "${llvm_include_hint}")
mark_as_advanced(DARLING_LLVM_CONFIG DARLING_SWIFT_DEMANGLE_LLVM_INCLUDE_DIR)

if (NOT DARLING_SWIFT_DEMANGLE_LLVM_INCLUDE_DIR)
    message(STATUS "Swift demangler: LLVM development headers unavailable")
    return()
endif()

include(FetchContent)
if (POLICY CMP0135)
    cmake_policy(SET CMP0135 NEW)
endif()
set(demangle_source_subdir)
if (CMAKE_VERSION VERSION_GREATER_EQUAL 3.18)
    set(demangle_source_subdir SOURCE_SUBDIR include/swift/SwiftDemangle)
endif()
FetchContent_Declare(darling_swift_demangle
    URL https://codeload.github.com/swiftlang/swift/tar.gz/refs/tags/swift-6.3.3-RELEASE
    URL_HASH SHA256=a96425b6626ede8518423810450763da541fb28501e27009badb6a6f6534c411
    ${demangle_source_subdir}
)
# Only the Swift demangler's sources build here. Swift's top-level build
# expects its own LLVM and toolchain targets.
if (CMAKE_VERSION VERSION_LESS 3.18)
    FetchContent_GetProperties(darling_swift_demangle)
    if (NOT darling_swift_demangle_POPULATED)
        FetchContent_Populate(darling_swift_demangle)
    endif()
else()
    FetchContent_MakeAvailable(darling_swift_demangle)
endif()
set(swift_source "${darling_swift_demangle_SOURCE_DIR}")
set(demangling "${swift_source}/lib/Demangling")
set(swift_demangle "${swift_source}/lib/SwiftDemangle")
set(header_root "${CMAKE_CURRENT_BINARY_DIR}/demangle-headers")
file(MAKE_DIRECTORY "${header_root}")
create_symlink("${DARLING_SWIFT_DEMANGLE_LLVM_INCLUDE_DIR}/llvm" "${header_root}/llvm")
# LLVM headers can include public C headers such as llvm-c/DataTypes.h.
if (IS_DIRECTORY "${DARLING_SWIFT_DEMANGLE_LLVM_INCLUDE_DIR}/llvm-c")
    create_symlink("${DARLING_SWIFT_DEMANGLE_LLVM_INCLUDE_DIR}/llvm-c" "${header_root}/llvm-c")
endif()

set(DYLIB_INSTALL_NAME "/usr/lib/swift/libswiftDemangle.dylib")
add_darling_library(swiftDemangle SHARED
    "${demangling}/Context.cpp"
    "${demangling}/CrashReporter.cpp"
    "${demangling}/Demangler.cpp"
    "${demangling}/Errors.cpp"
    "${demangling}/ManglingUtils.cpp"
    "${demangling}/NodeDumper.cpp"
    "${demangling}/NodePrinter.cpp"
    "${demangling}/OldDemangler.cpp"
    "${demangling}/OldRemangler.cpp"
    "${demangling}/Punycode.cpp"
    "${demangling}/Remangler.cpp"
    "${swift_demangle}/MangleHack.cpp"
    "${swift_demangle}/SwiftDemangle.cpp"
)
target_include_directories(swiftDemangle PRIVATE
    "${swift_source}/include"
    "${CMAKE_CURRENT_SOURCE_DIR}/../libcxx/include"
)
target_include_directories(swiftDemangle SYSTEM PRIVATE "${header_root}")
target_compile_features(swiftDemangle PRIVATE cxx_std_20)
target_compile_definitions(swiftDemangle PRIVATE
    LLVM_DISABLE_ABI_BREAKING_CHECKS_ENFORCING=1
    SWIFT_SUPPORT_OLD_MANGLING=1
    SWIFT_STDLIB_HAS_TYPE_PRINTING=1
)
target_link_libraries(swiftDemangle PRIVATE system cxx)
install(TARGETS swiftDemangle DESTINATION libexec/darling/usr/lib/swift)
