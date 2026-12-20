# SPDX-License-Identifier: Apache-2.0
# Copyright (C) 2026 Lubos Dolezel
#
# libswiftMLCompute, written for Darling from the macOS 26 SDK's MLCompute.swiftinterface (see
# overlays/SDK-FRAMEWORK-OVERLAYS.md). Darling has no MLCompute framework: the Clang module in shims/ declares the
# Objective-C API the overlay wraps as weak imports, and the link leaves those symbols to dynamic lookup (-U), so the
# library loads without the framework and binds to it when a process has one loaded.

set(mlc_overlay "${CMAKE_CURRENT_LIST_DIR}")
set(mlc_weak_symbols _MLCPaddingPolicyDebugDescription _MLCPoolingTypeDebugDescription)
# The classes the overlay's code refers to (the graph classes are only messaged, never named).
foreach(class IN ITEMS MLCTensorData MLCTensor MLCTensorDescriptor MLCEmbeddingDescriptor MLCConvolutionDescriptor
		MLCPoolingDescriptor MLCPaddingLayer MLCLayerNormalizationLayer MLCSplitLayer MLCUpsampleLayer MLCSliceLayer
		MLCReductionLayer MLCTransposeLayer MLCReshapeLayer)
	list(APPEND mlc_weak_symbols "_OBJC_CLASS_$_${class}")
endforeach()
# A clang response file, so that the `$` in the names reaches the linker unexpanded by make or the shell.
set(mlc_link_options)
foreach(sym IN LISTS mlc_weak_symbols)
	string(APPEND mlc_link_options "-Wl,-U,${sym}\n")
endforeach()
set(mlc_link_file "${CMAKE_CURRENT_BINARY_DIR}/swiftMLCompute-undefined.rsp")
file(WRITE "${mlc_link_file}" "${mlc_link_options}")

add_darling_swift_library(MLCompute
	SOURCES "${mlc_overlay}/MLCompute.swift" "${mlc_overlay}/Layers.swift"
		"${mlc_overlay}/InitializingEntryPoints.swift"
	MODULES Foundation CoreGraphics Dispatch CoreFoundation ObjectiveC Darwin
	FLAGS ${overlay_shims} -Xcc "-fmodule-map-file=${mlc_overlay}/shims/module.modulemap"
	LINK_FLAGS "@${mlc_link_file}"
	LIBRARIES Foundation)
if (TARGET swiftMLCompute)
	set_property(TARGET swiftMLCompute APPEND PROPERTY LINK_DEPENDS "${mlc_link_file}")
endif()
