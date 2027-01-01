// SPDX-License-Identifier: Apache-2.0

import Foundation

extension Column {
	public static func += (lhs: inout Column<WrappedElement>, rhs: WrappedElement) where WrappedElement: AdditiveArithmetic {
		for index in lhs.indices {
			if let value = lhs[index] { lhs[index] = value + rhs }
		}
	}

	public static func += <C>(lhs: inout Column<WrappedElement>, rhs: C) where WrappedElement: AdditiveArithmetic, WrappedElement == C.Element, C: Collection {
		checkSameCount(lhs.count, rhs.count)
		for (index, right) in zip(lhs.indices, rhs) {
			if let value = lhs[index] { lhs[index] = value + right }
		}
	}

	public static func += <C>(lhs: inout Column<WrappedElement>, rhs: C) where WrappedElement: AdditiveArithmetic, C: Collection, C.Element == WrappedElement? {
		checkSameCount(lhs.count, rhs.count)
		for (index, right) in zip(lhs.indices, rhs) {
			if let value = lhs[index] { lhs[index] = right.map { value + $0 } }
		}
	}

	public static func -= (lhs: inout Column<WrappedElement>, rhs: WrappedElement) where WrappedElement: AdditiveArithmetic {
		for index in lhs.indices {
			if let value = lhs[index] { lhs[index] = value - rhs }
		}
	}

	public static func -= <C>(lhs: inout Column<WrappedElement>, rhs: C) where WrappedElement: AdditiveArithmetic, WrappedElement == C.Element, C: Collection {
		checkSameCount(lhs.count, rhs.count)
		for (index, right) in zip(lhs.indices, rhs) {
			if let value = lhs[index] { lhs[index] = value - right }
		}
	}

	public static func -= <C>(lhs: inout Column<WrappedElement>, rhs: C) where WrappedElement: AdditiveArithmetic, C: Collection, C.Element == WrappedElement? {
		checkSameCount(lhs.count, rhs.count)
		for (index, right) in zip(lhs.indices, rhs) {
			if let value = lhs[index] { lhs[index] = right.map { value - $0 } }
		}
	}

	public static func *= (lhs: inout Column<WrappedElement>, rhs: WrappedElement) where WrappedElement: Numeric {
		for index in lhs.indices {
			if let value = lhs[index] { lhs[index] = value * rhs }
		}
	}

	public static func *= <C>(lhs: inout Column<WrappedElement>, rhs: C) where WrappedElement: Numeric, WrappedElement == C.Element, C: Collection {
		checkSameCount(lhs.count, rhs.count)
		for (index, right) in zip(lhs.indices, rhs) {
			if let value = lhs[index] { lhs[index] = value * right }
		}
	}

	public static func *= <C>(lhs: inout Column<WrappedElement>, rhs: C) where WrappedElement: Numeric, C: Collection, C.Element == WrappedElement? {
		checkSameCount(lhs.count, rhs.count)
		for (index, right) in zip(lhs.indices, rhs) {
			if let value = lhs[index] { lhs[index] = right.map { value * $0 } }
		}
	}

	public static func /= (lhs: inout Column<WrappedElement>, rhs: WrappedElement) where WrappedElement: BinaryInteger {
		for index in lhs.indices {
			if let value = lhs[index] { lhs[index] = value / rhs }
		}
	}

	public static func /= <C>(lhs: inout Column<WrappedElement>, rhs: C) where WrappedElement: BinaryInteger, WrappedElement == C.Element, C: Collection {
		checkSameCount(lhs.count, rhs.count)
		for (index, right) in zip(lhs.indices, rhs) {
			if let value = lhs[index] { lhs[index] = value / right }
		}
	}

	public static func /= <C>(lhs: inout Column<WrappedElement>, rhs: C) where WrappedElement: BinaryInteger, C: Collection, C.Element == WrappedElement? {
		checkSameCount(lhs.count, rhs.count)
		for (index, right) in zip(lhs.indices, rhs) {
			if let value = lhs[index] { lhs[index] = right.map { value / $0 } }
		}
	}

	public static func /= (lhs: inout Column<WrappedElement>, rhs: WrappedElement) where WrappedElement: FloatingPoint {
		for index in lhs.indices {
			if let value = lhs[index] { lhs[index] = value / rhs }
		}
	}

	public static func /= <C>(lhs: inout Column<WrappedElement>, rhs: C) where WrappedElement: FloatingPoint, WrappedElement == C.Element, C: Collection {
		checkSameCount(lhs.count, rhs.count)
		for (index, right) in zip(lhs.indices, rhs) {
			if let value = lhs[index] { lhs[index] = value / right }
		}
	}

	public static func /= <C>(lhs: inout Column<WrappedElement>, rhs: C) where WrappedElement: FloatingPoint, C: Collection, C.Element == WrappedElement? {
		checkSameCount(lhs.count, rhs.count)
		for (index, right) in zip(lhs.indices, rhs) {
			if let value = lhs[index] { lhs[index] = right.map { value / $0 } }
		}
	}
}

extension ColumnSlice {
	public static func += (lhs: inout ColumnSlice<WrappedElement>, rhs: WrappedElement) where WrappedElement: AdditiveArithmetic {
		for index in lhs.indices {
			if let value = lhs[index] { lhs[index] = value + rhs }
		}
	}

	public static func += <C>(lhs: inout ColumnSlice<WrappedElement>, rhs: C) where WrappedElement: AdditiveArithmetic, WrappedElement == C.Element, C: Collection {
		checkSameCount(lhs.count, rhs.count)
		for (index, right) in zip(lhs.indices, rhs) {
			if let value = lhs[index] { lhs[index] = value + right }
		}
	}

	public static func += <C>(lhs: inout ColumnSlice<WrappedElement>, rhs: C) where WrappedElement: AdditiveArithmetic, C: Collection, C.Element == WrappedElement? {
		checkSameCount(lhs.count, rhs.count)
		for (index, right) in zip(lhs.indices, rhs) {
			if let value = lhs[index] { lhs[index] = right.map { value + $0 } }
		}
	}

	public static func -= (lhs: inout ColumnSlice<WrappedElement>, rhs: WrappedElement) where WrappedElement: AdditiveArithmetic {
		for index in lhs.indices {
			if let value = lhs[index] { lhs[index] = value - rhs }
		}
	}

	public static func -= <C>(lhs: inout ColumnSlice<WrappedElement>, rhs: C) where WrappedElement: AdditiveArithmetic, WrappedElement == C.Element, C: Collection {
		checkSameCount(lhs.count, rhs.count)
		for (index, right) in zip(lhs.indices, rhs) {
			if let value = lhs[index] { lhs[index] = value - right }
		}
	}

	public static func -= <C>(lhs: inout ColumnSlice<WrappedElement>, rhs: C) where WrappedElement: AdditiveArithmetic, C: Collection, C.Element == WrappedElement? {
		checkSameCount(lhs.count, rhs.count)
		for (index, right) in zip(lhs.indices, rhs) {
			if let value = lhs[index] { lhs[index] = right.map { value - $0 } }
		}
	}

	public static func *= (lhs: inout ColumnSlice<WrappedElement>, rhs: WrappedElement) where WrappedElement: Numeric {
		for index in lhs.indices {
			if let value = lhs[index] { lhs[index] = value * rhs }
		}
	}

	public static func *= <C>(lhs: inout ColumnSlice<WrappedElement>, rhs: C) where WrappedElement: Numeric, WrappedElement == C.Element, C: Collection {
		checkSameCount(lhs.count, rhs.count)
		for (index, right) in zip(lhs.indices, rhs) {
			if let value = lhs[index] { lhs[index] = value * right }
		}
	}

	public static func *= <C>(lhs: inout ColumnSlice<WrappedElement>, rhs: C) where WrappedElement: Numeric, C: Collection, C.Element == WrappedElement? {
		checkSameCount(lhs.count, rhs.count)
		for (index, right) in zip(lhs.indices, rhs) {
			if let value = lhs[index] { lhs[index] = right.map { value * $0 } }
		}
	}

	public static func /= (lhs: inout ColumnSlice<WrappedElement>, rhs: WrappedElement) where WrappedElement: BinaryInteger {
		for index in lhs.indices {
			if let value = lhs[index] { lhs[index] = value / rhs }
		}
	}

	public static func /= <C>(lhs: inout ColumnSlice<WrappedElement>, rhs: C) where WrappedElement: BinaryInteger, WrappedElement == C.Element, C: Collection {
		checkSameCount(lhs.count, rhs.count)
		for (index, right) in zip(lhs.indices, rhs) {
			if let value = lhs[index] { lhs[index] = value / right }
		}
	}

	public static func /= <C>(lhs: inout ColumnSlice<WrappedElement>, rhs: C) where WrappedElement: BinaryInteger, C: Collection, C.Element == WrappedElement? {
		checkSameCount(lhs.count, rhs.count)
		for (index, right) in zip(lhs.indices, rhs) {
			if let value = lhs[index] { lhs[index] = right.map { value / $0 } }
		}
	}

	public static func /= (lhs: inout ColumnSlice<WrappedElement>, rhs: WrappedElement) where WrappedElement: FloatingPoint {
		for index in lhs.indices {
			if let value = lhs[index] { lhs[index] = value / rhs }
		}
	}

	public static func /= <C>(lhs: inout ColumnSlice<WrappedElement>, rhs: C) where WrappedElement: FloatingPoint, WrappedElement == C.Element, C: Collection {
		checkSameCount(lhs.count, rhs.count)
		for (index, right) in zip(lhs.indices, rhs) {
			if let value = lhs[index] { lhs[index] = value / right }
		}
	}

	public static func /= <C>(lhs: inout ColumnSlice<WrappedElement>, rhs: C) where WrappedElement: FloatingPoint, C: Collection, C.Element == WrappedElement? {
		checkSameCount(lhs.count, rhs.count)
		for (index, right) in zip(lhs.indices, rhs) {
			if let value = lhs[index] { lhs[index] = right.map { value / $0 } }
		}
	}
}

extension DiscontiguousColumnSlice {
	public static func += (lhs: inout DiscontiguousColumnSlice<WrappedElement>, rhs: WrappedElement) where WrappedElement: AdditiveArithmetic {
		for index in lhs.indices {
			if let value = lhs[index] { lhs[index] = value + rhs }
		}
	}

	public static func += <C>(lhs: inout DiscontiguousColumnSlice<WrappedElement>, rhs: C) where WrappedElement: AdditiveArithmetic, WrappedElement == C.Element, C: Collection {
		checkSameCount(lhs.count, rhs.count)
		for (index, right) in zip(lhs.indices, rhs) {
			if let value = lhs[index] { lhs[index] = value + right }
		}
	}

	public static func += <C>(lhs: inout DiscontiguousColumnSlice<WrappedElement>, rhs: C) where WrappedElement: AdditiveArithmetic, C: Collection, C.Element == WrappedElement? {
		checkSameCount(lhs.count, rhs.count)
		for (index, right) in zip(lhs.indices, rhs) {
			if let value = lhs[index] { lhs[index] = right.map { value + $0 } }
		}
	}

	public static func -= (lhs: inout DiscontiguousColumnSlice<WrappedElement>, rhs: WrappedElement) where WrappedElement: AdditiveArithmetic {
		for index in lhs.indices {
			if let value = lhs[index] { lhs[index] = value - rhs }
		}
	}

	public static func -= <C>(lhs: inout DiscontiguousColumnSlice<WrappedElement>, rhs: C) where WrappedElement: AdditiveArithmetic, WrappedElement == C.Element, C: Collection {
		checkSameCount(lhs.count, rhs.count)
		for (index, right) in zip(lhs.indices, rhs) {
			if let value = lhs[index] { lhs[index] = value - right }
		}
	}

	public static func -= <C>(lhs: inout DiscontiguousColumnSlice<WrappedElement>, rhs: C) where WrappedElement: AdditiveArithmetic, C: Collection, C.Element == WrappedElement? {
		checkSameCount(lhs.count, rhs.count)
		for (index, right) in zip(lhs.indices, rhs) {
			if let value = lhs[index] { lhs[index] = right.map { value - $0 } }
		}
	}

	public static func *= (lhs: inout DiscontiguousColumnSlice<WrappedElement>, rhs: WrappedElement) where WrappedElement: Numeric {
		for index in lhs.indices {
			if let value = lhs[index] { lhs[index] = value * rhs }
		}
	}

	public static func *= <C>(lhs: inout DiscontiguousColumnSlice<WrappedElement>, rhs: C) where WrappedElement: Numeric, WrappedElement == C.Element, C: Collection {
		checkSameCount(lhs.count, rhs.count)
		for (index, right) in zip(lhs.indices, rhs) {
			if let value = lhs[index] { lhs[index] = value * right }
		}
	}

	public static func *= <C>(lhs: inout DiscontiguousColumnSlice<WrappedElement>, rhs: C) where WrappedElement: Numeric, C: Collection, C.Element == WrappedElement? {
		checkSameCount(lhs.count, rhs.count)
		for (index, right) in zip(lhs.indices, rhs) {
			if let value = lhs[index] { lhs[index] = right.map { value * $0 } }
		}
	}

	public static func /= (lhs: inout DiscontiguousColumnSlice<WrappedElement>, rhs: WrappedElement) where WrappedElement: BinaryInteger {
		for index in lhs.indices {
			if let value = lhs[index] { lhs[index] = value / rhs }
		}
	}

	public static func /= <C>(lhs: inout DiscontiguousColumnSlice<WrappedElement>, rhs: C) where WrappedElement: BinaryInteger, WrappedElement == C.Element, C: Collection {
		checkSameCount(lhs.count, rhs.count)
		for (index, right) in zip(lhs.indices, rhs) {
			if let value = lhs[index] { lhs[index] = value / right }
		}
	}

	public static func /= <C>(lhs: inout DiscontiguousColumnSlice<WrappedElement>, rhs: C) where WrappedElement: BinaryInteger, C: Collection, C.Element == WrappedElement? {
		checkSameCount(lhs.count, rhs.count)
		for (index, right) in zip(lhs.indices, rhs) {
			if let value = lhs[index] { lhs[index] = right.map { value / $0 } }
		}
	}

	public static func /= (lhs: inout DiscontiguousColumnSlice<WrappedElement>, rhs: WrappedElement) where WrappedElement: FloatingPoint {
		for index in lhs.indices {
			if let value = lhs[index] { lhs[index] = value / rhs }
		}
	}

	public static func /= <C>(lhs: inout DiscontiguousColumnSlice<WrappedElement>, rhs: C) where WrappedElement: FloatingPoint, WrappedElement == C.Element, C: Collection {
		checkSameCount(lhs.count, rhs.count)
		for (index, right) in zip(lhs.indices, rhs) {
			if let value = lhs[index] { lhs[index] = value / right }
		}
	}

	public static func /= <C>(lhs: inout DiscontiguousColumnSlice<WrappedElement>, rhs: C) where WrappedElement: FloatingPoint, C: Collection, C.Element == WrappedElement? {
		checkSameCount(lhs.count, rhs.count)
		for (index, right) in zip(lhs.indices, rhs) {
			if let value = lhs[index] { lhs[index] = right.map { value / $0 } }
		}
	}
}
