// Copyright (C) 2026 Lubos Dolezel
//
// The marks and the values that shape them.

import Foundation
import SwiftUI

struct Annotation {
    var position: AnnotationPosition
    var spacing: CGFloat?
    var overflow = AnnotationOverflowResolution.automatic
    var view: AnyView
}

/// One mark of a chart, before scales are applied.
struct Mark {
    enum Kind: Hashable { case bar, line, point, area, rule, rectangle, sector }

    var kind: Kind
    var x: Datum?
    var xEnd: Datum?
    var y: Datum?
    var yEnd: Datum?
    var angle: Double?
    /// Plot-relative bounds given in points; nil is the edge of the plot.
    var fixedXStart: CGFloat?
    var fixedXEnd: CGFloat?
    var fixedYStart: CGFloat?
    var fixedYEnd: CGFloat?
    var series: String?
    var width: MarkDimension = .automatic
    var height: MarkDimension = .automatic
    var stacking: MarkStackingMethod = .standard
    var style: AnyShapeStyle?
    var styleKey: Datum?
    var positionKey: String?
    var lineStyleKey: String?
    var lineStyle: StrokeStyle?
    var interpolation: InterpolationMethod = .linear
    var symbol: AnyChartSymbolShape?
    var symbolKey: String?
    var symbolView: AnyView?
    var showsSymbol = false
    var symbolArea: CGFloat?
    var cornerRadius: CGFloat = 0
    var opacity: Double = 1
    var offset = CGSize.zero
    var zIndex: Double = 0
    var annotations: [Annotation] = []
    var innerRadius: MarkDimension = .automatic
    var outerRadius: MarkDimension = .automatic
    var angularInset: CGFloat = 0
    var startOffset: CGFloat = 0
    var endOffset: CGFloat = 0
    var shadow: MarkShadow?
    var blendMode: BlendMode?
    var mask: [Mark]?
    var clip: (path: (CGRect) -> Path, style: FillStyle)?
    /// Innermost first.
    var groups: [MarkGroup] = []
    var alignsStyleWithPlot = false

    init(_ kind: Kind) { self.kind = kind }
}

/// Sets a value and, for a range or a date unit, its end.
private func assign<V>(_ value: PlottableValue<V>, _ lower: inout Datum?, _ upper: inout Datum?) {
    lower = value.lower
    upper = value.upper
}

private func seriesName<V>(_ value: PlottableValue<V>) -> String { value.lower.name }

private func leaf(_ mark: Mark) -> _ChartContentCollectOutputs { _ChartContentCollectOutputs([mark]) }

// MARK: - BarMark

public struct BarMark {
    var mark = Mark(.bar)

    public init<X, Y>(x: PlottableValue<X>, y: PlottableValue<Y>, width: MarkDimension = .automatic, height: MarkDimension = .automatic, stacking: MarkStackingMethod = .standard) where X: Plottable, Y: Plottable {
        assign(x, &mark.x, &mark.xEnd)
        assign(y, &mark.y, &mark.yEnd)
        mark.width = width; mark.height = height; mark.stacking = stacking
    }

    public init<X>(x: PlottableValue<X>, yStart: CGFloat? = nil, yEnd: CGFloat? = nil, width: MarkDimension = .automatic, stacking: MarkStackingMethod = .standard) where X: Plottable {
        assign(x, &mark.x, &mark.xEnd)
        mark.fixedYStart = yStart; mark.fixedYEnd = yEnd; mark.width = width; mark.stacking = stacking
    }

    public init<Y>(xStart: CGFloat? = nil, xEnd: CGFloat? = nil, y: PlottableValue<Y>, height: MarkDimension = .automatic, stacking: MarkStackingMethod = .standard) where Y: Plottable {
        assign(y, &mark.y, &mark.yEnd)
        mark.fixedXStart = xStart; mark.fixedXEnd = xEnd; mark.height = height; mark.stacking = stacking
    }

    public init<X, Y>(xStart: PlottableValue<X>, xEnd: PlottableValue<X>, y: PlottableValue<Y>, height: MarkDimension = .automatic) where X: Plottable, Y: Plottable {
        mark.x = xStart.lower; mark.xEnd = xEnd.lower
        assign(y, &mark.y, &mark.yEnd)
        mark.height = height; mark.stacking = .unstacked
    }

    public init<X>(xStart: PlottableValue<X>, xEnd: PlottableValue<X>, yStart: CGFloat? = nil, yEnd: CGFloat? = nil) where X: Plottable {
        mark.x = xStart.lower; mark.xEnd = xEnd.lower
        mark.fixedYStart = yStart; mark.fixedYEnd = yEnd; mark.stacking = .unstacked
    }

    public init<X, Y>(x: PlottableValue<X>, yStart: PlottableValue<Y>, yEnd: PlottableValue<Y>, width: MarkDimension = .automatic) where X: Plottable, Y: Plottable {
        assign(x, &mark.x, &mark.xEnd)
        mark.y = yStart.lower; mark.yEnd = yEnd.lower
        mark.width = width; mark.stacking = .unstacked
    }

    public init<Y>(xStart: CGFloat? = nil, xEnd: CGFloat? = nil, yStart: PlottableValue<Y>, yEnd: PlottableValue<Y>) where Y: Plottable {
        mark.y = yStart.lower; mark.yEnd = yEnd.lower
        mark.fixedXStart = xStart; mark.fixedXEnd = xEnd; mark.stacking = .unstacked
    }

    public typealias Body = Never
}

extension BarMark: ChartContent {
    public static func _collectChartContent(content: BarMark, inputs: _ChartContentCollectInputs) -> _ChartContentCollectOutputs { leaf(content.mark) }
}
extension BarMark: @unchecked Sendable {}

// MARK: - LineMark

public struct LineMark {
    var mark = Mark(.line)

    public init<X, Y>(x: PlottableValue<X>, y: PlottableValue<Y>) where X: Plottable, Y: Plottable {
        mark.x = x.lower; mark.y = y.lower
    }

    public init<X, Y, S>(x: PlottableValue<X>, y: PlottableValue<Y>, series: PlottableValue<S>) where X: Plottable, Y: Plottable, S: Plottable {
        mark.x = x.lower; mark.y = y.lower; mark.series = seriesName(series)
    }

    public typealias Body = Never
}

extension LineMark: ChartContent {
    public static func _collectChartContent(content: LineMark, inputs: _ChartContentCollectInputs) -> _ChartContentCollectOutputs { leaf(content.mark) }
}
extension LineMark: @unchecked Sendable {}

// MARK: - PointMark

public struct PointMark {
    var mark = Mark(.point)

    public init<X, Y>(x: PlottableValue<X>, y: PlottableValue<Y>) where X: Plottable, Y: Plottable {
        mark.x = x.lower; mark.y = y.lower
    }

    public init<X>(x: PlottableValue<X>, y: CGFloat? = nil) where X: Plottable {
        mark.x = x.lower; mark.fixedYStart = y
    }

    public init<Y>(x: CGFloat? = nil, y: PlottableValue<Y>) where Y: Plottable {
        mark.fixedXStart = x; mark.y = y.lower
    }

    public typealias Body = Never
}

extension PointMark: ChartContent {
    public static func _collectChartContent(content: PointMark, inputs: _ChartContentCollectInputs) -> _ChartContentCollectOutputs { leaf(content.mark) }
}
extension PointMark: @unchecked Sendable {}

// MARK: - AreaMark

public struct AreaMark {
    var mark = Mark(.area)

    public init<X, Y>(x: PlottableValue<X>, y: PlottableValue<Y>, stacking: MarkStackingMethod = .standard) where X: Plottable, Y: Plottable {
        mark.x = x.lower; mark.y = y.lower; mark.stacking = stacking
    }

    public init<X, Y>(xStart: PlottableValue<X>, xEnd: PlottableValue<X>, y: PlottableValue<Y>) where X: Plottable, Y: Plottable {
        mark.x = xStart.lower; mark.xEnd = xEnd.lower; mark.y = y.lower; mark.stacking = .unstacked
    }

    public init<X, Y>(x: PlottableValue<X>, yStart: PlottableValue<Y>, yEnd: PlottableValue<Y>) where X: Plottable, Y: Plottable {
        mark.x = x.lower; mark.y = yStart.lower; mark.yEnd = yEnd.lower; mark.stacking = .unstacked
    }

    public init<X, Y, S>(x: PlottableValue<X>, y: PlottableValue<Y>, series: PlottableValue<S>, stacking: MarkStackingMethod = .standard) where X: Plottable, Y: Plottable, S: Plottable {
        mark.x = x.lower; mark.y = y.lower; mark.series = seriesName(series); mark.stacking = stacking
    }

    public init<X, Y, S>(xStart: PlottableValue<X>, xEnd: PlottableValue<X>, y: PlottableValue<Y>, series: PlottableValue<S>) where X: Plottable, Y: Plottable, S: Plottable {
        mark.x = xStart.lower; mark.xEnd = xEnd.lower; mark.y = y.lower; mark.series = seriesName(series); mark.stacking = .unstacked
    }

    public init<X, Y, S>(x: PlottableValue<X>, yStart: PlottableValue<Y>, yEnd: PlottableValue<Y>, series: PlottableValue<S>) where X: Plottable, Y: Plottable, S: Plottable {
        mark.x = x.lower; mark.y = yStart.lower; mark.yEnd = yEnd.lower; mark.series = seriesName(series); mark.stacking = .unstacked
    }

    public typealias Body = Never
}

extension AreaMark: ChartContent {
    public static func _collectChartContent(content: AreaMark, inputs: _ChartContentCollectInputs) -> _ChartContentCollectOutputs { leaf(content.mark) }
}
extension AreaMark: @unchecked Sendable {}

// MARK: - RectangleMark

public struct RectangleMark {
    var mark = Mark(.rectangle)

    public init<X, Y>(x: PlottableValue<X>, y: PlottableValue<Y>, width: MarkDimension = .automatic, height: MarkDimension = .automatic) where X: Plottable, Y: Plottable {
        assign(x, &mark.x, &mark.xEnd)
        assign(y, &mark.y, &mark.yEnd)
        mark.width = width; mark.height = height
    }

    public init<X>(x: PlottableValue<X>, yStart: CGFloat? = nil, yEnd: CGFloat? = nil, width: MarkDimension = .automatic) where X: Plottable {
        assign(x, &mark.x, &mark.xEnd)
        mark.fixedYStart = yStart; mark.fixedYEnd = yEnd; mark.width = width
    }

    public init<Y>(xStart: CGFloat? = nil, xEnd: CGFloat? = nil, y: PlottableValue<Y>, height: MarkDimension = .automatic) where Y: Plottable {
        assign(y, &mark.y, &mark.yEnd)
        mark.fixedXStart = xStart; mark.fixedXEnd = xEnd; mark.height = height
    }

    public init<X, Y>(xStart: PlottableValue<X>, xEnd: PlottableValue<X>, y: PlottableValue<Y>, height: MarkDimension = .automatic) where X: Plottable, Y: Plottable {
        mark.x = xStart.lower; mark.xEnd = xEnd.lower
        assign(y, &mark.y, &mark.yEnd)
        mark.height = height
    }

    public init<X>(xStart: PlottableValue<X>, xEnd: PlottableValue<X>, yStart: CGFloat? = nil, yEnd: CGFloat? = nil) where X: Plottable {
        mark.x = xStart.lower; mark.xEnd = xEnd.lower
        mark.fixedYStart = yStart; mark.fixedYEnd = yEnd
    }

    public init<X, Y>(x: PlottableValue<X>, yStart: PlottableValue<Y>, yEnd: PlottableValue<Y>, width: MarkDimension = .automatic) where X: Plottable, Y: Plottable {
        assign(x, &mark.x, &mark.xEnd)
        mark.y = yStart.lower; mark.yEnd = yEnd.lower; mark.width = width
    }

    public init<Y>(xStart: CGFloat? = nil, xEnd: CGFloat? = nil, yStart: PlottableValue<Y>, yEnd: PlottableValue<Y>) where Y: Plottable {
        mark.y = yStart.lower; mark.yEnd = yEnd.lower
        mark.fixedXStart = xStart; mark.fixedXEnd = xEnd
    }

    public init<X, Y>(xStart: PlottableValue<X>, xEnd: PlottableValue<X>, yStart: PlottableValue<Y>, yEnd: PlottableValue<Y>) where X: Plottable, Y: Plottable {
        mark.x = xStart.lower; mark.xEnd = xEnd.lower; mark.y = yStart.lower; mark.yEnd = yEnd.lower
    }

    public init(xStart: CGFloat? = nil, xEnd: CGFloat? = nil, yStart: CGFloat? = nil, yEnd: CGFloat? = nil) {
        mark.fixedXStart = xStart; mark.fixedXEnd = xEnd; mark.fixedYStart = yStart; mark.fixedYEnd = yEnd
    }

    public typealias Body = Never
}

extension RectangleMark: ChartContent {
    public static func _collectChartContent(content: RectangleMark, inputs: _ChartContentCollectInputs) -> _ChartContentCollectOutputs { leaf(content.mark) }
}
extension RectangleMark: @unchecked Sendable {}

// MARK: - RuleMark

public struct RuleMark {
    var mark = Mark(.rule)

    public init<Y>(xStart: CGFloat? = nil, xEnd: CGFloat? = nil, y: PlottableValue<Y>) where Y: Plottable {
        mark.y = y.lower; mark.fixedXStart = xStart; mark.fixedXEnd = xEnd
    }

    public init<X, Y>(xStart: PlottableValue<X>, xEnd: PlottableValue<X>, y: PlottableValue<Y>) where X: Plottable, Y: Plottable {
        mark.x = xStart.lower; mark.xEnd = xEnd.lower; mark.y = y.lower
    }

    public init<X>(xStart: PlottableValue<X>, xEnd: PlottableValue<X>, y: CGFloat? = nil) where X: Plottable {
        mark.x = xStart.lower; mark.xEnd = xEnd.lower; mark.fixedYStart = y
    }

    public init<X>(x: PlottableValue<X>, yStart: CGFloat? = nil, yEnd: CGFloat? = nil) where X: Plottable {
        mark.x = x.lower; mark.fixedYStart = yStart; mark.fixedYEnd = yEnd
    }

    public init<X, Y>(x: PlottableValue<X>, yStart: PlottableValue<Y>, yEnd: PlottableValue<Y>) where X: Plottable, Y: Plottable {
        mark.x = x.lower; mark.y = yStart.lower; mark.yEnd = yEnd.lower
    }

    public init<Y>(x: CGFloat? = nil, yStart: PlottableValue<Y>, yEnd: PlottableValue<Y>) where Y: Plottable {
        mark.fixedXStart = x; mark.y = yStart.lower; mark.yEnd = yEnd.lower
    }

    public typealias Body = Never
}

extension RuleMark: ChartContent {
    public static func _collectChartContent(content: RuleMark, inputs: _ChartContentCollectInputs) -> _ChartContentCollectOutputs { leaf(content.mark) }
}
extension RuleMark: @unchecked Sendable {}

// MARK: - SectorMark

public struct SectorMark {
    var mark = Mark(.sector)

    public init(angle: PlottableValue<some Plottable>, innerRadius: MarkDimension = .automatic, outerRadius: MarkDimension = .automatic, angularInset: CGFloat? = nil) {
        mark.angle = angle.lower.scalar ?? 0
        mark.innerRadius = innerRadius; mark.outerRadius = outerRadius; mark.angularInset = angularInset ?? 0
    }

    public typealias Body = Never
}

extension SectorMark: ChartContent {
    public static func _collectChartContent(content: SectorMark, inputs: _ChartContentCollectInputs) -> _ChartContentCollectOutputs { leaf(content.mark) }
}
extension SectorMark: @unchecked Sendable {}

// MARK: - Shaping values

@frozen public struct MarkStackingMethod: Equatable {
    @usableFromInline internal let storage: Storage

    @frozen @usableFromInline internal enum Storage: Hashable {
        case standard
        case normalized
        case center
        case unstacked
    }

    @inlinable internal init(_ storage: Storage) {
        self.storage = storage
    }

    @inlinable public static var standard: MarkStackingMethod { .init(.standard) }
    @inlinable public static var normalized: MarkStackingMethod { .init(.normalized) }
    @inlinable public static var center: MarkStackingMethod { .init(.center) }
    @inlinable public static var unstacked: MarkStackingMethod { .init(.unstacked) }
}

extension MarkStackingMethod: CustomStringConvertible {
    public var description: String { String(describing: storage) }
}
extension MarkStackingMethod: Sendable {}
extension MarkStackingMethod.Storage: Sendable {}

@frozen public struct MarkDimension: ExpressibleByFloatLiteral, ExpressibleByIntegerLiteral {
    public typealias IntegerLiteralType = Int
    public typealias FloatLiteralType = Double

    @usableFromInline internal let storage: Storage

    @frozen @usableFromInline internal enum Storage {
        case automatic
        case fixed(CGFloat)
        case ratio(CGFloat)
        case inset(CGFloat)
    }

    @inlinable internal init(_ storage: Storage) {
        self.storage = storage
    }

    @inlinable public static var automatic: MarkDimension { .init(.automatic) }
    @inlinable public static func ratio(_ value: CGFloat) -> MarkDimension { .init(.ratio(value)) }
    @inlinable public static func inset(_ value: CGFloat) -> MarkDimension { .init(.inset(value)) }
    @inlinable public static func fixed(_ value: CGFloat) -> MarkDimension { .init(.fixed(value)) }
    @inlinable public init(floatLiteral value: Double) { self = .fixed(CGFloat(value)) }
    @inlinable public init(integerLiteral value: Int) { self = .fixed(CGFloat(value)) }

    /// The size within a slot of the given length; `ratio` is what `automatic` means there.
    func resolve(in slot: CGFloat, automatic: CGFloat) -> CGFloat {
        switch storage {
        case .automatic: return slot * automatic
        case .fixed(let v): return v
        case .ratio(let v): return slot * v
        case .inset(let v): return max(0, slot - 2 * v)
        }
    }
}

extension MarkDimension: CustomStringConvertible {
    public var description: String { String(describing: storage) }
}
extension MarkDimension: Sendable {}
extension MarkDimension.Storage: Sendable {}

@frozen public struct InterpolationMethod {
    @usableFromInline internal let storage: Storage

    @frozen @usableFromInline internal enum Storage {
        case linear
        case cardinal(tension: CGFloat)
        case catmullRom(alpha: CGFloat)
        case step(transition: CGFloat)
        case monotone
    }

    @inlinable internal init(_ storage: Storage) {
        self.storage = storage
    }

    @inlinable public static var linear: InterpolationMethod { .init(.linear) }
    @inlinable public static var cardinal: InterpolationMethod { .init(.cardinal(tension: 0)) }
    @inlinable public static func cardinal(tension: CGFloat) -> InterpolationMethod { .init(.cardinal(tension: tension)) }
    @inlinable public static var catmullRom: InterpolationMethod { .init(.catmullRom(alpha: 0.5)) }
    @inlinable public static func catmullRom(alpha: CGFloat) -> InterpolationMethod { .init(.catmullRom(alpha: alpha)) }
    @inlinable public static var monotone: InterpolationMethod { .init(.monotone) }
    @inlinable public static var stepStart: InterpolationMethod { .init(.step(transition: 0)) }
    @inlinable public static var stepCenter: InterpolationMethod { .init(.step(transition: 0.5)) }
    @inlinable public static var stepEnd: InterpolationMethod { .init(.step(transition: 1)) }
}

extension InterpolationMethod: CustomStringConvertible {
    public var description: String { String(describing: storage) }
}
extension InterpolationMethod: Sendable {}
extension InterpolationMethod.Storage: Sendable {}

// MARK: - Symbols

public protocol ChartSymbolShape: Shape {
    var perceptualUnitRect: CGRect { get }
}

@frozen public struct AnyChartSymbolShape: ChartSymbolShape {
    internal let storage: any ChartSymbolShape

    public init(_ content: any ChartSymbolShape) {
        self.storage = content
    }

    public func path(in rect: CGRect) -> Path { storage.path(in: rect) }
    public var perceptualUnitRect: CGRect { storage.perceptualUnitRect }
    public typealias AnimatableData = EmptyAnimatableData
}

extension Circle: @retroactive ChartSymbolShape {
    public var perceptualUnitRect: CGRect { CGRect(x: 0, y: 0, width: 1, height: 1) }
}

public struct BasicChartSymbolShape: ChartSymbolShape {
    let kind: Int

    public func path(in rect: CGRect) -> Path {
        var p = Path()
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let r = min(rect.width, rect.height) / 2
        func polygon(_ points: [CGPoint]) { p.addLines(points); p.closeSubpath() }
        func regular(_ n: Int) {
            polygon((0..<n).map { i in
                let a = -CGFloat.pi / 2 + CGFloat(i) * 2 * .pi / CGFloat(n)
                return CGPoint(x: c.x + r * cos(a), y: c.y + r * sin(a))
            })
        }
        func arms(_ angles: [CGFloat]) {
            let t = r * 0.3
            for a in angles {
                let d = CGPoint(x: cos(a) * r, y: sin(a) * r)
                let n = CGPoint(x: -sin(a) * t, y: cos(a) * t)
                polygon([CGPoint(x: c.x - d.x + n.x, y: c.y - d.y + n.y), CGPoint(x: c.x + d.x + n.x, y: c.y + d.y + n.y),
                         CGPoint(x: c.x + d.x - n.x, y: c.y + d.y - n.y), CGPoint(x: c.x - d.x - n.x, y: c.y - d.y - n.y)])
            }
        }
        switch kind {
        case 1: p.addRect(CGRect(x: c.x - r * 0.886, y: c.y - r * 0.886, width: r * 1.772, height: r * 1.772))
        case 2: regular(3)
        case 3: regular(4)
        case 4: regular(5)
        case 5: arms([0, .pi / 2])
        case 6: arms([.pi / 4, 3 * .pi / 4])
        case 7: arms([.pi / 2, .pi / 6, -.pi / 6])
        default: p.addEllipse(in: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r))
        }
        return p
    }

    public var perceptualUnitRect: CGRect { CGRect(x: 0, y: 0, width: 1, height: 1) }
    public typealias AnimatableData = EmptyAnimatableData
}

/// The outline of a symbol, drawn inside the symbol's frame.
struct SymbolBorder: ChartSymbolShape {
    let symbol: BasicChartSymbolShape
    let lineWidth: CGFloat

    func path(in rect: CGRect) -> Path {
        symbol.path(in: rect.insetBy(dx: lineWidth / 2, dy: lineWidth / 2)).strokedPath(StrokeStyle(lineWidth: lineWidth))
    }

    var perceptualUnitRect: CGRect { symbol.perceptualUnitRect }
    typealias AnimatableData = EmptyAnimatableData
}

extension BasicChartSymbolShape {
    public func strokeBorder(lineWidth: CGFloat) -> some ChartSymbolShape { SymbolBorder(symbol: self, lineWidth: lineWidth) }
}

extension ChartSymbolShape where Self == BasicChartSymbolShape {
    public static var circle: BasicChartSymbolShape { .init(kind: 0) }
    public static var square: BasicChartSymbolShape { .init(kind: 1) }
    public static var triangle: BasicChartSymbolShape { .init(kind: 2) }
    public static var diamond: BasicChartSymbolShape { .init(kind: 3) }
    public static var pentagon: BasicChartSymbolShape { .init(kind: 4) }
    public static var plus: BasicChartSymbolShape { .init(kind: 5) }
    public static var cross: BasicChartSymbolShape { .init(kind: 6) }
    public static var asterisk: BasicChartSymbolShape { .init(kind: 7) }
}
