// Copyright (C) 2026 Lubos Dolezel
//
// Plottable values: what a mark can be drawn from.

import Foundation
import SwiftUI

/// The form every plotted value is reduced to before it is placed on a scale.
enum Datum: Hashable {
    case number(Double)
    case date(Date)
    case category(String)

    var scalar: Double? {
        switch self {
        case .number(let v): return v
        case .date(let d): return d.timeIntervalSinceReferenceDate
        case .category: return nil
        }
    }

    var name: String {
        switch self {
        case .number(let v): return formatNumber(v)
        case .date(let d): return formatDate(d, step: 86400)
        case .category(let s): return s
        }
    }
}

func formatNumber(_ v: Double) -> String {
    if !v.isFinite { return "" }
    if v == v.rounded() && abs(v) < 1e12 { return groupDigits(String(Int(v))) }
    var s = String(format: "%.3f", v)
    while s.hasSuffix("0") { s.removeLast() }
    if s.hasSuffix(".") { s.removeLast() }
    return s
}

private func groupDigits(_ s: String) -> String {
    let negative = s.hasPrefix("-")
    let digits = negative ? String(s.dropFirst()) : s
    if digits.count <= 4 { return s }
    var out = ""
    for (i, c) in digits.enumerated() {
        if i > 0 && (digits.count - i) % 3 == 0 { out.append(",") }
        out.append(c)
    }
    return negative ? "-" + out : out
}

func formatDate(_ date: Date, step: Double) -> String {
    let f = DateFormatter()
    f.locale = Locale.current
    if step >= 360 * 86400 { f.dateFormat = "yyyy" }
    else if step >= 27 * 86400 { f.dateFormat = "MMM" }
    else if step >= 86400 { f.dateFormat = "MMM d" }
    else { f.dateFormat = "HH:mm" }
    return f.string(from: date)
}

public struct _PrimitivePlottableKind<Value> where Value: PrimitivePlottableProtocol {
    let encode: (Value) -> Datum
    let decode: (Datum) -> Value?
}

public protocol Plottable {
    associatedtype PrimitivePlottable: PrimitivePlottableProtocol
    var primitivePlottable: PrimitivePlottable { get }
    init?(primitivePlottable: PrimitivePlottable)
}

public protocol PrimitivePlottableProtocol: Plottable where Self == PrimitivePlottable {
    static var _primitivePlottableKind: _PrimitivePlottableKind<Self> { get }
}

extension PrimitivePlottableProtocol {
    public var primitivePlottable: Self { self }
    public init?(primitivePlottable: PrimitivePlottable) { self = primitivePlottable }
}

extension Plottable where Self: RawRepresentable, RawValue == String {
    public var primitivePlottable: String { rawValue }
    public init?(primitivePlottable: RawValue) { self.init(rawValue: primitivePlottable) }
}

func datum<P: Plottable>(_ value: P) -> Datum {
    P.PrimitivePlottable._primitivePlottableKind.encode(value.primitivePlottable)
}

func plottable<P: Plottable>(_ datum: Datum, as type: P.Type) -> P? {
    guard let primitive = P.PrimitivePlottable._primitivePlottableKind.decode(datum) else { return nil }
    return P(primitivePlottable: primitive)
}

extension Never: PrimitivePlottableProtocol {
    public static var _primitivePlottableKind: _PrimitivePlottableKind<Never> {
        _PrimitivePlottableKind<Never>(encode: { value in switch value {} }, decode: { _ in nil })
    }
    public var primitivePlottable: Never { switch self {} }
    public init?(primitivePlottable: Never) { switch primitivePlottable {} }
    public typealias PrimitivePlottable = Never
}

extension Double: Plottable, PrimitivePlottableProtocol {
    public static var _primitivePlottableKind: _PrimitivePlottableKind<Double> {
        _PrimitivePlottableKind<Double>(encode: { .number($0) }, decode: { $0.scalar })
    }
    public typealias PrimitivePlottable = Double
}

extension Float: PrimitivePlottableProtocol {
    public static var _primitivePlottableKind: _PrimitivePlottableKind<Float> {
        _PrimitivePlottableKind<Float>(encode: { .number(Double($0)) }, decode: { $0.scalar.map { Float($0) } })
    }
    public typealias PrimitivePlottable = Float
}

extension String: Plottable, PrimitivePlottableProtocol {
    public static var _primitivePlottableKind: _PrimitivePlottableKind<String> {
        _PrimitivePlottableKind<String>(encode: { .category($0) }, decode: { $0.name })
    }
    public typealias PrimitivePlottable = String
}

extension Date: Plottable, PrimitivePlottableProtocol {
    public static var _primitivePlottableKind: _PrimitivePlottableKind<Date> {
        _PrimitivePlottableKind<Date>(encode: { .date($0) }, decode: {
            if case .date(let d) = $0 { return d }
            return $0.scalar.map { Date(timeIntervalSinceReferenceDate: $0) }
        })
    }
    public typealias PrimitivePlottable = Date
}

extension Decimal: Plottable {
    public var primitivePlottable: Double { NSDecimalNumber(decimal: self).doubleValue }
    public init?(primitivePlottable: Double) { self.init(primitivePlottable) }
    public typealias PrimitivePlottable = Double
}

private func integerKind<T: FixedWidthInteger & PrimitivePlottableProtocol>(_: T.Type) -> _PrimitivePlottableKind<T> {
    _PrimitivePlottableKind<T>(encode: { .number(Double($0)) }, decode: { $0.scalar.flatMap { T(exactly: $0.rounded()) } })
}

extension Int: PrimitivePlottableProtocol {
    public var primitivePlottable: Int { self }
    public init?(primitivePlottable: Int) { self = primitivePlottable }
    public static var _primitivePlottableKind: _PrimitivePlottableKind<Int> { integerKind(Int.self) }
    public typealias PrimitivePlottable = Int
}
extension Int8: PrimitivePlottableProtocol {
    public static var _primitivePlottableKind: _PrimitivePlottableKind<Int8> { integerKind(Int8.self) }
    public typealias PrimitivePlottable = Int8
}
extension Int16: PrimitivePlottableProtocol {
    public var primitivePlottable: Int16 { self }
    public init?(primitivePlottable: Int16) { self = primitivePlottable }
    public static var _primitivePlottableKind: _PrimitivePlottableKind<Int16> { integerKind(Int16.self) }
    public typealias PrimitivePlottable = Int16
}
extension Int32: PrimitivePlottableProtocol {
    public static var _primitivePlottableKind: _PrimitivePlottableKind<Int32> { integerKind(Int32.self) }
    public typealias PrimitivePlottable = Int32
}
extension Int64: PrimitivePlottableProtocol {
    public var primitivePlottable: Int64 { self }
    public init?(primitivePlottable: Int64) { self = primitivePlottable }
    public static var _primitivePlottableKind: _PrimitivePlottableKind<Int64> { integerKind(Int64.self) }
    public typealias PrimitivePlottable = Int64
}
extension UInt: PrimitivePlottableProtocol {
    public static var _primitivePlottableKind: _PrimitivePlottableKind<UInt> { integerKind(UInt.self) }
    public typealias PrimitivePlottable = UInt
}
extension UInt8: PrimitivePlottableProtocol {
    public var primitivePlottable: UInt8 { self }
    public init?(primitivePlottable: UInt8) { self = primitivePlottable }
    public static var _primitivePlottableKind: _PrimitivePlottableKind<UInt8> { integerKind(UInt8.self) }
    public typealias PrimitivePlottable = UInt8
}
extension UInt16: PrimitivePlottableProtocol {
    public static var _primitivePlottableKind: _PrimitivePlottableKind<UInt16> { integerKind(UInt16.self) }
    public typealias PrimitivePlottable = UInt16
}
extension UInt32: PrimitivePlottableProtocol {
    public static var _primitivePlottableKind: _PrimitivePlottableKind<UInt32> { integerKind(UInt32.self) }
    public typealias PrimitivePlottable = UInt32
}
extension UInt64: PrimitivePlottableProtocol {
    public static var _primitivePlottableKind: _PrimitivePlottableKind<UInt64> { integerKind(UInt64.self) }
    public typealias PrimitivePlottable = UInt64
}

// MARK: - PlottableValue

public struct PlottableValue<Value> where Value: Plottable {
    var lower: Datum
    var upper: Datum?

    init(lower: Datum, upper: Datum? = nil) {
        self.lower = lower
        self.upper = upper
    }
}

extension PlottableValue {
    public static func value(_ labelKey: LocalizedStringKey, _ value: Value) -> PlottableValue<Value> {
        PlottableValue(lower: datum(value))
    }

    @_disfavoredOverload public static func value<S>(_ label: S, _ value: Value) -> PlottableValue<Value> where S: StringProtocol {
        PlottableValue(lower: datum(value))
    }

    public static func value(_ label: Text, _ value: Value) -> PlottableValue<Value> {
        PlottableValue(lower: datum(value))
    }
}

extension PlottableValue {
    public static func value(_ labelKey: LocalizedStringKey, _ range: Range<Value>) -> PlottableValue<Value> where Value: Comparable {
        PlottableValue(lower: datum(range.lowerBound), upper: datum(range.upperBound))
    }

    @_disfavoredOverload public static func value<S>(_ label: S, _ range: Range<Value>) -> PlottableValue<Value> where Value: Comparable, S: StringProtocol {
        PlottableValue(lower: datum(range.lowerBound), upper: datum(range.upperBound))
    }

    public static func value(_ label: Text, _ range: Range<Value>) -> PlottableValue<Value> where Value: Comparable {
        PlottableValue(lower: datum(range.lowerBound), upper: datum(range.upperBound))
    }
}

/// A date in a calendar unit stands for the whole unit: the mark covers it.
private func dateInterval(_ date: Date, unit: Calendar.Component, calendar: Calendar?) -> (Datum, Datum?) {
    guard let interval = (calendar ?? .autoupdatingCurrent).dateInterval(of: unit, for: date) else { return (.date(date), nil) }
    return (.date(interval.start), .date(interval.end))
}

extension PlottableValue {
    public static func value(_ labelKey: LocalizedStringKey, _ date: Date, unit: Calendar.Component, calendar: Calendar? = nil) -> PlottableValue<Value> where Value == Date {
        let i = dateInterval(date, unit: unit, calendar: calendar)
        return PlottableValue(lower: i.0, upper: i.1)
    }

    @_disfavoredOverload public static func value<S>(_ label: S, _ date: Date, unit: Calendar.Component, calendar: Calendar? = nil) -> PlottableValue<Value> where Value == Date, S: StringProtocol {
        let i = dateInterval(date, unit: unit, calendar: calendar)
        return PlottableValue(lower: i.0, upper: i.1)
    }

    public static func value(_ label: Text, _ date: Date, unit: Calendar.Component, calendar: Calendar? = nil) -> PlottableValue<Value> where Value == Date {
        let i = dateInterval(date, unit: unit, calendar: calendar)
        return PlottableValue(lower: i.0, upper: i.1)
    }
}
