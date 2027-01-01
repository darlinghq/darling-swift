// SPDX-License-Identifier: Apache-2.0

import Foundation
func checkSameCount(_ lhs: Int, _ rhs: Int) {
	precondition(lhs == rhs, "Columns in an arithmetic operation must have the same number of elements")
}

// MARK: + on AdditiveArithmetic

public func + <L, R>(lhs: L, rhs: R) -> Column<R.Element> where L: OptionalColumnProtocol, R: ColumnProtocol, L.WrappedElement: AdditiveArithmetic, L.WrappedElement == R.Element {
	checkSameCount(lhs.count, rhs.count)
	return Column<R.Element>(name: lhs.name, contents: zip(lhs, rhs).map { left, right in left.map { $0 + right } })
}

public func + <L, R>(lhs: L, rhs: R) -> Column<L.Element> where L: ColumnProtocol, R: OptionalColumnProtocol, L.Element: AdditiveArithmetic, L.Element == R.WrappedElement {
	checkSameCount(lhs.count, rhs.count)
	return Column<L.Element>(name: lhs.name, contents: zip(lhs, rhs).map { left, right in right.map { left + $0 } })
}

extension ColumnProtocol where Self.Element: AdditiveArithmetic {
	public static func + (lhs: Self, rhs: Self) -> Column<Self.Element> {
		checkSameCount(lhs.count, rhs.count)
		return Column<Self.Element>(name: lhs.name, contents: zip(lhs, rhs).map { $0 + $1 })
	}
}

extension OptionalColumnProtocol where Self.WrappedElement: AdditiveArithmetic {
	public static func + (lhs: Self, rhs: Self) -> Column<Self.WrappedElement> {
		checkSameCount(lhs.count, rhs.count)
		return Column<Self.WrappedElement>(name: lhs.name, contents: zip(lhs, rhs).map { left, right in
			guard let left, let right else { return nil }
			return left + right
		})
	}
}

// MARK: - on AdditiveArithmetic

public func - <L, R>(lhs: L, rhs: R) -> Column<R.Element> where L: OptionalColumnProtocol, R: ColumnProtocol, L.WrappedElement: AdditiveArithmetic, L.WrappedElement == R.Element {
	checkSameCount(lhs.count, rhs.count)
	return Column<R.Element>(name: lhs.name, contents: zip(lhs, rhs).map { left, right in left.map { $0 - right } })
}

public func - <L, R>(lhs: L, rhs: R) -> Column<L.Element> where L: ColumnProtocol, R: OptionalColumnProtocol, L.Element: AdditiveArithmetic, L.Element == R.WrappedElement {
	checkSameCount(lhs.count, rhs.count)
	return Column<L.Element>(name: lhs.name, contents: zip(lhs, rhs).map { left, right in right.map { left - $0 } })
}

extension ColumnProtocol where Self.Element: AdditiveArithmetic {
	public static func - (lhs: Self, rhs: Self) -> Column<Self.Element> {
		checkSameCount(lhs.count, rhs.count)
		return Column<Self.Element>(name: lhs.name, contents: zip(lhs, rhs).map { $0 - $1 })
	}
}

extension OptionalColumnProtocol where Self.WrappedElement: AdditiveArithmetic {
	public static func - (lhs: Self, rhs: Self) -> Column<Self.WrappedElement> {
		checkSameCount(lhs.count, rhs.count)
		return Column<Self.WrappedElement>(name: lhs.name, contents: zip(lhs, rhs).map { left, right in
			guard let left, let right else { return nil }
			return left - right
		})
	}
}

extension ColumnProtocol {
	@available(macOS 12, iOS 15, tvOS 15, watchOS 8, *)
	public static func + (lhs: Self, rhs: Self.Element) -> Column<Self.Element> where Self.Element: AdditiveArithmetic {
		Column<Self.Element>(name: lhs.name, contents: lhs.map { $0 + rhs })
	}
	@available(macOS 12, iOS 15, tvOS 15, watchOS 8, *)
	public static func + (lhs: Self.Element, rhs: Self) -> Column<Self.Element> where Self.Element: AdditiveArithmetic {
		Column<Self.Element>(name: rhs.name, contents: rhs.map { lhs + $0 })
	}
	@available(macOS 12, iOS 15, tvOS 15, watchOS 8, *)
	public static func - (lhs: Self, rhs: Self.Element) -> Column<Self.Element> where Self.Element: AdditiveArithmetic {
		Column<Self.Element>(name: lhs.name, contents: lhs.map { $0 - rhs })
	}
	@available(macOS 12, iOS 15, tvOS 15, watchOS 8, *)
	public static func - (lhs: Self.Element, rhs: Self) -> Column<Self.Element> where Self.Element: AdditiveArithmetic {
		Column<Self.Element>(name: rhs.name, contents: rhs.map { lhs - $0 })
	}
}
extension OptionalColumnProtocol {
	@available(macOS 12, iOS 15, tvOS 15, watchOS 8, *)
	public static func + (lhs: Self, rhs: Self.WrappedElement) -> Column<Self.WrappedElement> where Self.WrappedElement: AdditiveArithmetic {
		Column<Self.WrappedElement>(name: lhs.name, contents: lhs.map { $0.map { $0 + rhs } })
	}
	@available(macOS 12, iOS 15, tvOS 15, watchOS 8, *)
	public static func + (lhs: Self.WrappedElement, rhs: Self) -> Column<Self.WrappedElement> where Self.WrappedElement: AdditiveArithmetic {
		Column<Self.WrappedElement>(name: rhs.name, contents: rhs.map { $0.map { lhs + $0 } })
	}
	@available(macOS 12, iOS 15, tvOS 15, watchOS 8, *)
	public static func - (lhs: Self, rhs: Self.WrappedElement) -> Column<Self.WrappedElement> where Self.WrappedElement: AdditiveArithmetic {
		Column<Self.WrappedElement>(name: lhs.name, contents: lhs.map { $0.map { $0 - rhs } })
	}
	@available(macOS 12, iOS 15, tvOS 15, watchOS 8, *)
	public static func - (lhs: Self.WrappedElement, rhs: Self) -> Column<Self.WrappedElement> where Self.WrappedElement: AdditiveArithmetic {
		Column<Self.WrappedElement>(name: rhs.name, contents: rhs.map { $0.map { lhs - $0 } })
	}
}

// MARK: Comparison with a scalar

@available(macOS 12, iOS 15, tvOS 15, watchOS 8, *)
extension ColumnProtocol where Self.Element: Comparable {
	public static func < (lhs: Self, rhs: Self.Element) -> [Bool] { lhs.map { $0 < rhs } }
	public static func < (lhs: Self.Element, rhs: Self) -> [Bool] { rhs.map { lhs < $0 } }
	public static func <= (lhs: Self, rhs: Self.Element) -> [Bool] { lhs.map { $0 <= rhs } }
	public static func <= (lhs: Self.Element, rhs: Self) -> [Bool] { rhs.map { lhs <= $0 } }
	public static func > (lhs: Self, rhs: Self.Element) -> [Bool] { lhs.map { $0 > rhs } }
	public static func > (lhs: Self.Element, rhs: Self) -> [Bool] { rhs.map { lhs > $0 } }
	public static func >= (lhs: Self, rhs: Self.Element) -> [Bool] { lhs.map { $0 >= rhs } }
	public static func >= (lhs: Self.Element, rhs: Self) -> [Bool] { rhs.map { lhs >= $0 } }
	public static func == (lhs: Self, rhs: Self.Element) -> [Bool] { lhs.map { $0 == rhs } }
	public static func == (lhs: Self.Element, rhs: Self) -> [Bool] { rhs.map { lhs == $0 } }
	public static func != (lhs: Self, rhs: Self.Element) -> [Bool] { lhs.map { $0 != rhs } }
	public static func != (lhs: Self.Element, rhs: Self) -> [Bool] { rhs.map { lhs != $0 } }
}

// MARK: * on Numeric

public func * <L, R>(lhs: L, rhs: R) -> Column<R.Element> where L: OptionalColumnProtocol, R: ColumnProtocol, L.WrappedElement: Numeric, L.WrappedElement == R.Element {
	checkSameCount(lhs.count, rhs.count)
	return Column<R.Element>(name: lhs.name, contents: zip(lhs, rhs).map { left, right in left.map { $0 * right } })
}

public func * <L, R>(lhs: L, rhs: R) -> Column<L.Element> where L: ColumnProtocol, R: OptionalColumnProtocol, L.Element: Numeric, L.Element == R.WrappedElement {
	checkSameCount(lhs.count, rhs.count)
	return Column<L.Element>(name: lhs.name, contents: zip(lhs, rhs).map { left, right in right.map { left * $0 } })
}

extension ColumnProtocol where Self.Element: Numeric {
	public static func * (lhs: Self, rhs: Self) -> Column<Self.Element> {
		checkSameCount(lhs.count, rhs.count)
		return Column<Self.Element>(name: lhs.name, contents: zip(lhs, rhs).map { $0 * $1 })
	}

	public static func * (lhs: Self, rhs: Self.Element) -> Column<Self.Element> {
		Column<Self.Element>(name: lhs.name, contents: lhs.map { $0 * rhs })
	}

	public static func * (lhs: Self.Element, rhs: Self) -> Column<Self.Element> {
		Column<Self.Element>(name: rhs.name, contents: rhs.map { lhs * $0 })
	}
}

extension OptionalColumnProtocol where Self.WrappedElement: Numeric {
	public static func * (lhs: Self, rhs: Self) -> Column<Self.WrappedElement> {
		checkSameCount(lhs.count, rhs.count)
		return Column<Self.WrappedElement>(name: lhs.name, contents: zip(lhs, rhs).map { left, right in
			guard let left, let right else { return nil }
			return left * right
		})
	}

	public static func * (lhs: Self, rhs: Self.WrappedElement) -> Column<Self.WrappedElement> {
		Column<Self.WrappedElement>(name: lhs.name, contents: lhs.map { $0.map { $0 * rhs } })
	}

	public static func * (lhs: Self.WrappedElement, rhs: Self) -> Column<Self.WrappedElement> {
		Column<Self.WrappedElement>(name: rhs.name, contents: rhs.map { $0.map { lhs * $0 } })
	}
}

// MARK: / on BinaryInteger

public func / <L, R>(lhs: L, rhs: R) -> Column<R.Element> where L: OptionalColumnProtocol, R: ColumnProtocol, L.WrappedElement: BinaryInteger, L.WrappedElement == R.Element {
	checkSameCount(lhs.count, rhs.count)
	return Column<R.Element>(name: lhs.name, contents: zip(lhs, rhs).map { left, right in left.map { $0 / right } })
}

public func / <L, R>(lhs: L, rhs: R) -> Column<L.Element> where L: ColumnProtocol, R: OptionalColumnProtocol, L.Element: BinaryInteger, L.Element == R.WrappedElement {
	checkSameCount(lhs.count, rhs.count)
	return Column<L.Element>(name: lhs.name, contents: zip(lhs, rhs).map { left, right in right.map { left / $0 } })
}

extension ColumnProtocol where Self.Element: BinaryInteger {
	public static func / (lhs: Self, rhs: Self) -> Column<Self.Element> {
		checkSameCount(lhs.count, rhs.count)
		return Column<Self.Element>(name: lhs.name, contents: zip(lhs, rhs).map { $0 / $1 })
	}

	public static func / (lhs: Self, rhs: Self.Element) -> Column<Self.Element> {
		Column<Self.Element>(name: lhs.name, contents: lhs.map { $0 / rhs })
	}

	public static func / (lhs: Self.Element, rhs: Self) -> Column<Self.Element> {
		Column<Self.Element>(name: rhs.name, contents: rhs.map { lhs / $0 })
	}
}

extension OptionalColumnProtocol where Self.WrappedElement: BinaryInteger {
	public static func / (lhs: Self, rhs: Self) -> Column<Self.WrappedElement> {
		checkSameCount(lhs.count, rhs.count)
		return Column<Self.WrappedElement>(name: lhs.name, contents: zip(lhs, rhs).map { left, right in
			guard let left, let right else { return nil }
			return left / right
		})
	}

	public static func / (lhs: Self, rhs: Self.WrappedElement) -> Column<Self.WrappedElement> {
		Column<Self.WrappedElement>(name: lhs.name, contents: lhs.map { $0.map { $0 / rhs } })
	}

	public static func / (lhs: Self.WrappedElement, rhs: Self) -> Column<Self.WrappedElement> {
		Column<Self.WrappedElement>(name: rhs.name, contents: rhs.map { $0.map { lhs / $0 } })
	}
}

// MARK: / on FloatingPoint

public func / <L, R>(lhs: L, rhs: R) -> Column<R.Element> where L: OptionalColumnProtocol, R: ColumnProtocol, L.WrappedElement: FloatingPoint, L.WrappedElement == R.Element {
	checkSameCount(lhs.count, rhs.count)
	return Column<R.Element>(name: lhs.name, contents: zip(lhs, rhs).map { left, right in left.map { $0 / right } })
}

public func / <L, R>(lhs: L, rhs: R) -> Column<L.Element> where L: ColumnProtocol, R: OptionalColumnProtocol, L.Element: FloatingPoint, L.Element == R.WrappedElement {
	checkSameCount(lhs.count, rhs.count)
	return Column<L.Element>(name: lhs.name, contents: zip(lhs, rhs).map { left, right in right.map { left / $0 } })
}

extension ColumnProtocol where Self.Element: FloatingPoint {
	public static func / (lhs: Self, rhs: Self) -> Column<Self.Element> {
		checkSameCount(lhs.count, rhs.count)
		return Column<Self.Element>(name: lhs.name, contents: zip(lhs, rhs).map { $0 / $1 })
	}

	public static func / (lhs: Self, rhs: Self.Element) -> Column<Self.Element> {
		Column<Self.Element>(name: lhs.name, contents: lhs.map { $0 / rhs })
	}

	public static func / (lhs: Self.Element, rhs: Self) -> Column<Self.Element> {
		Column<Self.Element>(name: rhs.name, contents: rhs.map { lhs / $0 })
	}
}

extension OptionalColumnProtocol where Self.WrappedElement: FloatingPoint {
	public static func / (lhs: Self, rhs: Self) -> Column<Self.WrappedElement> {
		checkSameCount(lhs.count, rhs.count)
		return Column<Self.WrappedElement>(name: lhs.name, contents: zip(lhs, rhs).map { left, right in
			guard let left, let right else { return nil }
			return left / right
		})
	}

	public static func / (lhs: Self, rhs: Self.WrappedElement) -> Column<Self.WrappedElement> {
		Column<Self.WrappedElement>(name: lhs.name, contents: lhs.map { $0.map { $0 / rhs } })
	}

	public static func / (lhs: Self.WrappedElement, rhs: Self) -> Column<Self.WrappedElement> {
		Column<Self.WrappedElement>(name: rhs.name, contents: rhs.map { $0.map { lhs / $0 } })
	}
}
