/*
 This file is part of Darling.

 Copyright (C) 2026 Darling Team

 Darling is free software: you can redistribute it and/or modify
 it under the terms of the GNU General Public License as published by
 the Free Software Foundation, either version 3 of the License, or
 (at your option) any later version.

 Darling is distributed in the hope that it will be useful,
 but WITHOUT ANY WARRANTY; without even the implied warranty of
 MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 GNU General Public License for more details.

 You should have received a copy of the GNU General Public License
 along with Darling.  If not, see <http://www.gnu.org/licenses/>.
*/

// The BNNS types the Accelerate Swift overlay needs, following the public BNNS headers and documentation (names, field
// types and constant values). They belong in Darling's BNNS.h and should move there; the overlay itself builds
// layouts and data types from raw values, so only the types and a few constants are declared here.
#ifndef DARLING_BNNS_SHIMS_H
#define DARLING_BNNS_SHIMS_H

#include <stddef.h>
#include <stdint.h>

typedef enum : uint32_t {
	BNNSDataTypeFloat32 = 0x10020,
	BNNSDataTypeInt8 = 0x20008,
	BNNSDataTypeUInt8 = 0x40008,
} BNNSDataType;

typedef enum : uint32_t {
	BNNSDataLayoutVector = 0x10000,
	BNNSDataLayoutRowMajorMatrix = 0x20000,
	BNNSDataLayoutColumnMajorMatrix = 0x20001,
} BNNSDataLayout;

typedef enum : uint32_t {
	BNNSNDArrayFlagBackpropSet = 0,
	BNNSNDArrayFlagBackpropAccumulate = 1,
} BNNSNDArrayFlags;

#define BNNS_MAX_TENSOR_DIMENSION 8

typedef struct {
	BNNSNDArrayFlags flags;
	BNNSDataLayout layout;
	size_t size[BNNS_MAX_TENSOR_DIMENSION];
	size_t stride[BNNS_MAX_TENSOR_DIMENSION];
	void * _Nullable data;
	BNNSDataType data_type;
	void * _Nullable table_data;
	BNNSDataType table_data_type;
	float data_scale;
	float data_bias;
} BNNSNDArrayDescriptor;

#endif
