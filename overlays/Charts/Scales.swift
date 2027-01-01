// Copyright (C) 2026 Lubos Dolezel
//
// Scale domains, ranges and types, and the modifiers that set them.

import Foundation
import SwiftUI

enum DomainSpec {
    /// The categories, in order, or numbers and dates whose extent is the domain.
    case values([Datum])
    case automatic(includesZero: Bool?, reversed: Bool, modify: (([Datum]) -> [Datum])?)
}

public struct _ScaleDomainOutputs {
    let spec: DomainSpec
}

public protocol ScaleDomain {
    func _makeScaleDomain() -> _ScaleDomainOutputs
}

public struct _ScaleRangeOutputs<VisualValue> {
    let values: [VisualValue]
    let startPadding: CGFloat
    let endPadding: CGFloat

    init(values: [VisualValue], startPadding: CGFloat = 0, endPadding: CGFloat = 0) {
        self.values = values
        self.startPadding = startPadding
        self.endPadding = endPadding
    }
}

public protocol ScaleRange {
    associatedtype VisualValue
    func _makeScaleRange() -> _ScaleRangeOutputs<VisualValue>
}

public protocol PositionScaleRange: ScaleRange where VisualValue == CGFloat {}

extension ClosedRange: ScaleDomain where Bound: Plottable {
    public func _makeScaleDomain() -> _ScaleDomainOutputs {
        _ScaleDomainOutputs(spec: .values([datum(lowerBound), datum(upperBound)]))
    }
}

extension ClosedRange: ScaleRange where Bound: BinaryFloatingPoint {
    public typealias VisualValue = Bound
    public func _makeScaleRange() -> _ScaleRangeOutputs<VisualValue> {
        _ScaleRangeOutputs(values: [lowerBound, upperBound])
    }
}

extension ClosedRange: PositionScaleRange where Bound == CGFloat {}

extension Array: ScaleDomain where Element: Plottable {
    public func _makeScaleDomain() -> _ScaleDomainOutputs { _ScaleDomainOutputs(spec: .values(map { datum($0) })) }
}

extension Array: ScaleRange {
    public typealias VisualValue = Element
    public func _makeScaleRange() -> _ScaleRangeOutputs<VisualValue> { _ScaleRangeOutputs(values: self) }
}

extension Array: PositionScaleRange where Element == CGFloat {}

extension ArraySlice: ScaleDomain where Element: Plottable {
    public func _makeScaleDomain() -> _ScaleDomainOutputs { _ScaleDomainOutputs(spec: .values(map { datum($0) })) }
}

extension ArraySlice: ScaleRange {
    public typealias VisualValue = Element
    public func _makeScaleRange() -> _ScaleRangeOutputs<VisualValue> { _ScaleRangeOutputs(values: Array(self)) }
}

extension ArraySlice: PositionScaleRange where Element == CGFloat {}

extension Gradient: @retroactive ScaleRange {
    public typealias VisualValue = Color
    public func _makeScaleRange() -> _ScaleRangeOutputs<VisualValue> { _ScaleRangeOutputs(values: stops.map(\.color)) }
}

public struct AutomaticScaleDomain: ScaleDomain {
    let spec: DomainSpec
    public func _makeScaleDomain() -> _ScaleDomainOutputs { _ScaleDomainOutputs(spec: spec) }
}

extension ScaleDomain where Self == AutomaticScaleDomain {
    public static var automatic: AutomaticScaleDomain { .init(spec: .automatic(includesZero: nil, reversed: false, modify: nil)) }

    public static func automatic(includesZero: Bool? = nil, reversed: Bool? = nil) -> AutomaticScaleDomain {
        .init(spec: .automatic(includesZero: includesZero, reversed: reversed ?? false, modify: nil))
    }

    public static func automatic<DataValue>(includesZero: Bool? = nil, reversed: Bool? = nil, dataType: DataValue.Type, modifyInferredDomain: @escaping (inout [DataValue]) -> Void) -> AutomaticScaleDomain where DataValue: Plottable {
        .init(spec: .automatic(includesZero: includesZero, reversed: reversed ?? false, modify: { inferred in
            var values = inferred.compactMap { plottable($0, as: DataValue.self) }
            modifyInferredDomain(&values)
            return values.map { datum($0) }
        }))
    }
}

public struct PlotDimensionScaleRange: PositionScaleRange {
    let startPadding: CGFloat
    let endPadding: CGFloat

    public func _makeScaleRange() -> _ScaleRangeOutputs<CGFloat> {
        _ScaleRangeOutputs(values: [], startPadding: startPadding, endPadding: endPadding)
    }
    public typealias VisualValue = CGFloat
}

extension PositionScaleRange where Self == PlotDimensionScaleRange {
    public static var plotDimension: PlotDimensionScaleRange { .init(startPadding: 0, endPadding: 0) }
    public static func plotDimension(padding: CGFloat) -> PlotDimensionScaleRange { .init(startPadding: padding, endPadding: padding) }
    public static func plotDimension(startPadding: CGFloat = 0, endPadding: CGFloat = 0) -> PlotDimensionScaleRange {
        .init(startPadding: startPadding, endPadding: endPadding)
    }
}

public struct ScaleType {
    enum Kind {
        case linear, log, date, category
        case power(Double)
        case symmetricLog(Double)
    }
    let kind: Kind

    public static var linear: ScaleType { .init(kind: .linear) }
    public static var log: ScaleType { .init(kind: .log) }
    public static var date: ScaleType { .init(kind: .date) }
    public static var category: ScaleType { .init(kind: .category) }
}

extension ScaleType {
    public static func power(exponent: Double) -> ScaleType { .init(kind: .power(exponent)) }
    public static var squareRoot: ScaleType { .init(kind: .power(0.5)) }
    public static func symmetricLog(slopeAtZero: Double) -> ScaleType { .init(kind: .symmetricLog(slopeAtZero)) }
    public static var symmetricLog: ScaleType { .init(kind: .symmetricLog(1)) }
}
