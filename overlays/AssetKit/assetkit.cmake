# Copyright (C) 2026 Lubos Dolezel

option(DARLING_ASSETKIT "Build the private asset catalog writer" ON)
if (NOT DARLING_ASSETKIT OR NOT BUILD_TARGET_64BIT)
    return()
endif()

set(vendor "${CMAKE_CURRENT_LIST_DIR}/vendor")
set(assetkit_source "${vendor}/AssetKit")
set(png_source "${vendor}/swift-png")
set(h_source "${vendor}/h")
if (NOT EXISTS "${assetkit_source}/Package.swift" OR
    NOT EXISTS "${png_source}/Package.swift" OR NOT EXISTS "${h_source}/Package.swift")
    message(STATUS "Skipping AssetKit because its source submodules are missing")
    return()
endif()

find_program(ASSETKIT_PATCH_EXECUTABLE patch REQUIRED)

set(adapter_patch "${CMAKE_CURRENT_LIST_DIR}/in-process.patch")
file(GLOB_RECURSE upstream_sources CONFIGURE_DEPENDS "${assetkit_source}/Sources/AssetKit/*")
set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS "${adapter_patch}" ${upstream_sources})
set(source_hashes)
foreach(input IN ITEMS "${adapter_patch}" ${upstream_sources})
    file(SHA256 "${input}" input_hash)
    string(APPEND source_hashes "${input_hash}")
endforeach()
string(SHA256 adapter_hash "${source_hashes}")
set(adapted "${CMAKE_CURRENT_BINARY_DIR}/assetkit/source-${adapter_hash}")
if (NOT EXISTS "${adapted}/applied")
    file(REMOVE_RECURSE "${adapted}")
    file(COPY "${assetkit_source}/Sources/AssetKit" DESTINATION "${adapted}/Sources")
    execute_process(COMMAND "${ASSETKIT_PATCH_EXECUTABLE}" -p1 --batch --forward --fuzz=0 -i "${adapter_patch}"
        WORKING_DIRECTORY "${adapted}" RESULT_VARIABLE result)
    if (NOT result EQUAL 0)
        message(FATAL_ERROR "Could not apply the in-process AssetKit adaptation")
    endif()
    file(WRITE "${adapted}/applied" "")
endif()

set(h_sources "${h_source}/Sources")
file(GLOB_RECURSE base_digits CONFIGURE_DEPENDS "${h_sources}/BaseDigits/*.swift")
file(GLOB_RECURSE base16 CONFIGURE_DEPENDS "${h_sources}/Base16/*.swift")
file(GLOB_RECURSE crc CONFIGURE_DEPENDS "${h_sources}/CRC/*.swift")
add_darling_swift_object(BaseDigits SOURCES ${base_digits})
add_darling_swift_object(Base16 SOURCES ${base16} MODULES BaseDigits)
add_darling_swift_object(CRC SOURCES ${crc} MODULES Base16 BaseDigits)

set(png_sources "${png_source}/Sources")
file(GLOB_RECURSE lz77 CONFIGURE_DEPENDS "${png_sources}/LZ77/*.swift")
file(GLOB_RECURSE png CONFIGURE_DEPENDS "${png_sources}/PNG/*.swift")
set(png_flags -enable-upcoming-feature BareSlashRegexLiterals
    -enable-upcoming-feature ConciseMagicFile -enable-upcoming-feature ExistentialAny)
add_darling_swift_object(LZ77 SOURCES ${lz77} MODULES CRC Base16 BaseDigits Darwin FLAGS ${png_flags})
add_darling_swift_object(PNG SOURCES ${png} MODULES LZ77 CRC Base16 BaseDigits Darwin FLAGS ${png_flags})

# AssetKit's CLZFSE import refers to the same API as Darling's existing LZFSE target.
set(lzfse_header "${CMAKE_SOURCE_DIR}/src/external/lzfse/src/lzfse.h")
set(lzfse_map "${CMAKE_CURRENT_BINARY_DIR}/assetkit-lzfse.modulemap")
_darling_swift_write_if_different("${lzfse_map}" "module CLZFSE { header \"${lzfse_header}\" export * }\n")
file(GLOB_RECURSE assetkit_sources "${adapted}/Sources/AssetKit/*.swift")
add_darling_swift_library(AssetKit
    SOURCES ${assetkit_sources}
    MODULES PNG LZ77 CRC Base16 BaseDigits Foundation Dispatch CoreFoundation ObjectiveC Darwin
    OBJECTS "${PNG_OBJECT}" "${LZ77_OBJECT}" "${CRC_OBJECT}" "${Base16_OBJECT}" "${BaseDigits_OBJECT}"
    FLAGS -Xcc "-fmodule-map-file=${lzfse_map}"
    LIBRARIES Foundation lzfse
)

set(assetkit_licenses "libexec/darling/usr/share/darling/licenses/AssetKit")
install(FILES "${assetkit_source}/LICENSE" DESTINATION "${assetkit_licenses}")
install(FILES "${png_source}/LICENSE" "${png_source}/NOTICE"
    DESTINATION "${assetkit_licenses}/swift-png")
install(FILES "${h_source}/LICENSE" "${h_source}/NOTICE"
    DESTINATION "${assetkit_licenses}/h")
