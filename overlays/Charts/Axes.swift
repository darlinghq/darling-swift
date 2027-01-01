// Copyright (C) 2026 Lubos Dolezel
//
// Axes: which values are marked, and what is drawn at each.

import Foundation
import SwiftUI

/// What one axis mark draws at one value.
struct AxisItem {
    enum Kind {
        case gridLine
        case tick(length: CGFloat?)
        /// nil content is the formatted value.
        case label(AnyView?, text: String?)
    }

    var kind: Kind
    var stroke: StrokeStyle?
    var style: AnyShapeStyle?
    var font: Font?
    var offset = CGSize.zero
    var centered: Bool?
}

/// A request for axis marks, as `AxisMarks` describes them.
struct AxisSpec {
    var position: AxisMarkPosition
    var values: AxisMarkValues
    var items: @MainActor (AxisValue) -> [AxisItem]
    /// The `compositingLayer` styles around the marks, innermost first.
    var layers: [(AnyView) -> AnyView] = []
}

public struct _AxisContentInputs {}
public struct _AxisContentOutputs {
    var specs: [AxisSpec]

    init(_ specs: [AxisSpec] = []) { self.specs = specs }
}
public struct _AxisMarkCollectInputs {
    var value: AxisValue
}
public struct _AxisMarkCollectOutputs {
    var items: [AxisItem]

    init(_ items: [AxisItem] = []) { self.items = items }
}
public struct _AxisMarkLayoutInputs {}
public struct _AxisMarkRenderInputs {}
public struct _AxisMarkRenderOutputs {}

public protocol AxisContent {
    static func _makeAxisContent(_ content: Self, _ inputs: _AxisContentInputs) -> _AxisContentOutputs
}

public protocol AxisMark {
    static func _layoutAxisMark(_ content: Self, _ inputs: _AxisMarkLayoutInputs)
    static func _renderAxisMark(_ content: Self, _ inputs: _AxisMarkRenderInputs) -> _AxisMarkRenderOutputs
    static func _collectAxisMark(_ content: Self, _ inputs: _AxisMarkCollectInputs) -> _AxisMarkCollectOutputs
}

extension AxisContent {
    static var conformanceToAxisContentPointer: UnsafeRawPointer {
        let existential: any AxisContent.Type = Self.self
        return unsafeBitCast(existential, to: (UnsafeRawPointer, UnsafeRawPointer).self).1
    }

    @usableFromInline internal static var conformanceToAxisContent: UnsafeRawPointer { conformanceToAxisContentPointer }

    var axisSpecs: [AxisSpec] { Self._makeAxisContent(self, _AxisContentInputs()).specs }
}

extension AxisMark {
    @usableFromInline internal static var conformanceToAxisMark: UnsafeRawPointer {
        let existential: any AxisMark.Type = Self.self
        return unsafeBitCast(existential, to: (UnsafeRawPointer, UnsafeRawPointer).self).1
    }

    func axisItems(_ inputs: _AxisMarkCollectInputs) -> [AxisItem] { Self._collectAxisMark(self, inputs).items }
}

private func items(of mark: any AxisMark, _ inputs: _AxisMarkCollectInputs) -> [AxisItem] {
    func open<M: AxisMark>(_ m: M) -> [AxisItem] { m.axisItems(inputs) }
    return open(mark)
}

private func specs(of content: any AxisContent) -> [AxisSpec] {
    func open<C: AxisContent>(_ c: C) -> [AxisSpec] { c.axisSpecs }
    return open(content)
}

extension Never: AxisContent {
    public static func _makeAxisContent(_ content: Never, _ inputs: _AxisContentInputs) -> _AxisContentOutputs { switch content {} }
}

extension Never: AxisMark {
    public static func _layoutAxisMark(_ content: Never, _ inputs: _AxisMarkLayoutInputs) {}
    public static func _renderAxisMark(_ content: Never, _ inputs: _AxisMarkRenderInputs) -> _AxisMarkRenderOutputs { switch content {} }
    public static func _collectAxisMark(_ content: Never, _ inputs: _AxisMarkCollectInputs) -> _AxisMarkCollectOutputs { switch content {} }
}

// MARK: - Containers

@frozen public struct AnyAxisContent: AxisContent {
    @usableFromInline internal let storage: any AxisContent

    @inlinable public init(_ content: any AxisContent) {
        storage = content
    }

    @inlinable public init(erasing content: some AxisContent) {
        self.init(content)
    }

    public static func _makeAxisContent(_ content: AnyAxisContent, _ inputs: _AxisContentInputs) -> _AxisContentOutputs {
        _AxisContentOutputs(specs(of: content.storage))
    }
}

@frozen public struct AnyAxisMark: AxisMark {
    @usableFromInline internal let storage: any AxisMark

    @inlinable public init(_ content: any AxisMark) {
        storage = content
    }

    @inlinable public init(erasing content: some AxisMark) {
        self.init(content)
    }

    public static func _layoutAxisMark(_ content: AnyAxisMark, _ inputs: _AxisMarkLayoutInputs) {}
    public static func _renderAxisMark(_ content: AnyAxisMark, _ inputs: _AxisMarkRenderInputs) -> _AxisMarkRenderOutputs { _AxisMarkRenderOutputs() }
    public static func _collectAxisMark(_ content: AnyAxisMark, _ inputs: _AxisMarkCollectInputs) -> _AxisMarkCollectOutputs {
        _AxisMarkCollectOutputs(items(of: content.storage, inputs))
    }
}

extension Optional: AxisContent where Wrapped: AxisContent {
    public static func _makeAxisContent(_ content: Wrapped?, _ inputs: _AxisContentInputs) -> _AxisContentOutputs {
        content.map { Wrapped._makeAxisContent($0, inputs) } ?? _AxisContentOutputs()
    }
}

extension Optional: AxisMark where Wrapped: AxisMark {
    public static func _layoutAxisMark(_ content: Wrapped?, _ inputs: _AxisMarkLayoutInputs) {}
    public static func _renderAxisMark(_ content: Wrapped?, _ inputs: _AxisMarkRenderInputs) -> _AxisMarkRenderOutputs { _AxisMarkRenderOutputs() }
    public static func _collectAxisMark(_ content: Wrapped?, _ inputs: _AxisMarkCollectInputs) -> _AxisMarkCollectOutputs {
        content.map { Wrapped._collectAxisMark($0, inputs) } ?? _AxisMarkCollectOutputs()
    }
}

extension BuilderEmpty: AxisContent {
    @usableFromInline static func _makeAxisContent(_: BuilderEmpty, _: _AxisContentInputs) -> _AxisContentOutputs { _AxisContentOutputs() }
}

extension BuilderEmpty: AxisMark {
    @usableFromInline static func _layoutAxisMark(_: BuilderEmpty, _: _AxisMarkLayoutInputs) {}
    @usableFromInline static func _renderAxisMark(_: BuilderEmpty, _: _AxisMarkRenderInputs) -> _AxisMarkRenderOutputs { _AxisMarkRenderOutputs() }
    @usableFromInline static func _collectAxisMark(_: BuilderEmpty, _: _AxisMarkCollectInputs) -> _AxisMarkCollectOutputs { _AxisMarkCollectOutputs() }
}

extension BuilderConditional: AxisContent where TrueContent: AxisContent, FalseContent: AxisContent {
    public static func _makeAxisContent(_ content: BuilderConditional<TrueContent, FalseContent>, _ inputs: _AxisContentInputs) -> _AxisContentOutputs {
        switch content.storage {
        case .trueContent(let c): return TrueContent._makeAxisContent(c, inputs)
        case .falseContent(let c): return FalseContent._makeAxisContent(c, inputs)
        }
    }
}

extension BuilderConditional: AxisMark where TrueContent: AxisMark, FalseContent: AxisMark {
    public static func _layoutAxisMark(_ content: BuilderConditional<TrueContent, FalseContent>, _ inputs: _AxisMarkLayoutInputs) {}
    public static func _renderAxisMark(_ content: BuilderConditional<TrueContent, FalseContent>, _ inputs: _AxisMarkRenderInputs) -> _AxisMarkRenderOutputs { _AxisMarkRenderOutputs() }
    public static func _collectAxisMark(_ content: BuilderConditional<TrueContent, FalseContent>, _ inputs: _AxisMarkCollectInputs) -> _AxisMarkCollectOutputs {
        switch content.storage {
        case .trueContent(let c): return TrueContent._collectAxisMark(c, inputs)
        case .falseContent(let c): return FalseContent._collectAxisMark(c, inputs)
        }
    }
}

extension BuilderPair: AxisContent where T0: AxisContent, T1: AxisContent {
    @inlinable internal init(_ first: T0, _ second: T1) {
        self.first = first
        self.firstConformance = T0.conformanceToAxisContent
        self.second = second
        self.secondConformance = T1.conformanceToAxisContent
    }
    @usableFromInline internal static func _makeAxisContent(_ content: BuilderPair<T0, T1>, _ inputs: _AxisContentInputs) -> _AxisContentOutputs {
        _AxisContentOutputs(content.first.axisSpecs + content.second.axisSpecs)
    }
}

extension BuilderPair: AxisMark where T0: AxisMark, T1: AxisMark {
    @inlinable internal init(_ first: T0, _ second: T1) {
        self.first = first
        self.firstConformance = T0.conformanceToAxisMark
        self.second = second
        self.secondConformance = T1.conformanceToAxisMark
    }
    @usableFromInline internal static func _layoutAxisMark(_ content: BuilderPair<T0, T1>, _ inputs: _AxisMarkLayoutInputs) {}
    @usableFromInline internal static func _renderAxisMark(_ content: BuilderPair<T0, T1>, _ inputs: _AxisMarkRenderInputs) -> _AxisMarkRenderOutputs { _AxisMarkRenderOutputs() }
    @usableFromInline internal static func _collectAxisMark(_ content: BuilderPair<T0, T1>, _ inputs: _AxisMarkCollectInputs) -> _AxisMarkCollectOutputs {
        _AxisMarkCollectOutputs(content.first.axisItems(inputs) + content.second.axisItems(inputs))
    }
}

extension BuilderTuple: AxisContent where repeat each T: AxisContent {
    @usableFromInline internal static func _makeAxisContent(_ content: BuilderTuple<repeat each T>, _ inputs: _AxisContentInputs) -> _AxisContentOutputs {
        var all: [AxisSpec] = []
        repeat all += (each content.elements).axisSpecs
        return _AxisContentOutputs(all)
    }
}

extension BuilderTuple: AxisMark where repeat each T: AxisMark {
    @usableFromInline internal static func _layoutAxisMark(_ content: BuilderTuple<repeat each T>, _ inputs: _AxisMarkLayoutInputs) {}
    @usableFromInline internal static func _renderAxisMark(_ content: BuilderTuple<repeat each T>, _ inputs: _AxisMarkRenderInputs) -> _AxisMarkRenderOutputs { _AxisMarkRenderOutputs() }
    @usableFromInline internal static func _collectAxisMark(_ content: BuilderTuple<repeat each T>, _ inputs: _AxisMarkCollectInputs) -> _AxisMarkCollectOutputs {
        var all: [AxisItem] = []
        repeat all += (each content.elements).axisItems(inputs)
        return _AxisMarkCollectOutputs(all)
    }
}

@resultBuilder public struct AxisContentBuilder {
    public static func buildBlock() -> some AxisContent { BuilderEmpty() }
    public static func buildBlock<Content: AxisContent>(_ content: Content) -> Content { content }
    public static func buildPartialBlock<Content: AxisContent>(first content: Content) -> Content { content }
    public static func buildPartialBlock<C0: AxisContent, C1: AxisContent>(accumulated: C0, next: C1) -> some AxisContent {
        BuilderPair(accumulated, next)
    }
    public static func buildBlock<each Content: AxisContent>(_ content: repeat each Content) -> some AxisContent {
        BuilderTuple(elements: (repeat each content))
    }
    public static func buildOptional<Content: AxisContent>(_ content: Content?) -> Content? { content }
    public static func buildEither<C1: AxisContent, C2: AxisContent>(first: C1) -> BuilderConditional<C1, C2> { .init(storage: .trueContent(first)) }
    public static func buildEither<C1: AxisContent, C2: AxisContent>(second: C2) -> BuilderConditional<C1, C2> { .init(storage: .falseContent(second)) }
    public static func buildLimitedAvailability(_ content: some AxisContent) -> AnyAxisContent { AnyAxisContent(content) }
    public static func buildExpression<Content: AxisContent>(_ content: Content) -> Content { content }
}

@resultBuilder public struct AxisMarkBuilder {
    public static func buildBlock() -> some AxisMark { BuilderEmpty() }
    public static func buildBlock<Content: AxisMark>(_ content: Content) -> Content { content }
    public static func buildPartialBlock<Content: AxisMark>(first content: Content) -> Content { content }
    public static func buildPartialBlock<C0: AxisMark, C1: AxisMark>(accumulated: C0, next: C1) -> some AxisMark {
        BuilderPair(accumulated, next)
    }
    public static func buildBlock<each Content: AxisMark>(_ content: repeat each Content) -> some AxisMark {
        BuilderTuple(elements: (repeat each content))
    }
    public static func buildOptional<Content: AxisMark>(_ content: Content?) -> Content? { content }
    public static func buildEither<C1: AxisMark, C2: AxisMark>(first: C1) -> BuilderConditional<C1, C2> { .init(storage: .trueContent(first)) }
    public static func buildEither<C1: AxisMark, C2: AxisMark>(second: C2) -> BuilderConditional<C1, C2> { .init(storage: .falseContent(second)) }
    public static func buildLimitedAvailability(_ content: some AxisMark) -> AnyAxisMark { AnyAxisMark(content) }
    public static func buildExpression<Content: AxisMark>(_ content: Content) -> Content { content }
}

// MARK: - Modifiers

struct ModifiedAxisMark<Content: AxisMark>: AxisMark {
    let content: Content
    let change: (inout AxisItem) -> Void

    static func _layoutAxisMark(_ content: Self, _ inputs: _AxisMarkLayoutInputs) {}
    static func _renderAxisMark(_ content: Self, _ inputs: _AxisMarkRenderInputs) -> _AxisMarkRenderOutputs { _AxisMarkRenderOutputs() }
    static func _collectAxisMark(_ content: Self, _ inputs: _AxisMarkCollectInputs) -> _AxisMarkCollectOutputs {
        var all = content.content.axisItems(inputs)
        for i in all.indices { content.change(&all[i]) }
        return _AxisMarkCollectOutputs(all)
    }
}

extension AxisMark {
    public func font(_ font: Font?) -> some AxisMark {
        ModifiedAxisMark(content: self) { $0.font = font }
    }

    public func foregroundStyle<S>(_ style: S) -> some AxisMark where S: ShapeStyle {
        let erased = AnyShapeStyle(style)
        return ModifiedAxisMark(content: self) { $0.style = erased }
    }

    public func offset(x: CGFloat = 0, y: CGFloat = 0) -> some AxisMark {
        ModifiedAxisMark(content: self) { $0.offset.width += x; $0.offset.height += y }
    }

    public func offset(_ value: CGSize) -> some AxisMark {
        ModifiedAxisMark(content: self) { $0.offset.width += value.width; $0.offset.height += value.height }
    }
}

// MARK: - AxisValue and the options of AxisMarks

public struct AxisValue: Sendable {
    let datum: Datum
    public let index: Int
    public let count: Int

    public func `as`<P>(_ type: P.Type) -> P? where P: Plottable {
        plottable(datum, as: type)
    }
}

public struct AxisMarkPreset: CustomStringConvertible {
    let name: String
    public static var automatic: AxisMarkPreset { .init(name: "automatic") }
    public static var extended: AxisMarkPreset { .init(name: "extended") }
    public static var aligned: AxisMarkPreset { .init(name: "aligned") }
    public static var inset: AxisMarkPreset { .init(name: "inset") }
    public var description: String { name }
}

public struct AxisMarkPosition: CustomStringConvertible {
    let name: String
    public static var automatic: AxisMarkPosition { .init(name: "automatic") }
    public static var leading: AxisMarkPosition { .init(name: "leading") }
    public static var trailing: AxisMarkPosition { .init(name: "trailing") }
    public static var top: AxisMarkPosition { .init(name: "top") }
    public static var bottom: AxisMarkPosition { .init(name: "bottom") }
    public var description: String { name }
}

public struct AxisMarkValues: CustomStringConvertible {
    enum Kind {
        case automatic(desiredCount: Int?)
        case values([Datum])
        case step(Double)
        case calendar(Calendar.Component, Int, Calendar)
    }
    var kind: Kind

    public static var automatic: AxisMarkValues { .init(kind: .automatic(desiredCount: nil)) }

    public static func automatic(desiredCount: Int? = nil, roundLowerBound: Bool? = nil, roundUpperBound: Bool? = nil) -> AxisMarkValues {
        .init(kind: .automatic(desiredCount: desiredCount))
    }

    public static func automatic<P>(minimumStride: P, desiredCount: Int? = nil, roundLowerBound: Bool? = nil, roundUpperBound: Bool? = nil) -> AxisMarkValues where P: BinaryFloatingPoint {
        .init(kind: .automatic(desiredCount: desiredCount))
    }

    public static func stride(by component: Calendar.Component, count: Int = 1, roundLowerBound: Bool? = nil, roundUpperBound: Bool? = nil, calendar: Calendar? = nil) -> AxisMarkValues {
        .init(kind: .calendar(component, max(1, count), calendar ?? .autoupdatingCurrent))
    }

    public static func stride<P>(by stepSize: P, roundLowerBound: Bool? = nil, roundUpperBound: Bool? = nil) -> AxisMarkValues where P: BinaryFloatingPoint {
        .init(kind: .step(Double(stepSize)))
    }

    public var description: String { String(describing: kind) }
}

public struct AxisValueLabelOrientation: CustomStringConvertible {
    let name: String
    public static var automatic: AxisValueLabelOrientation { .init(name: "automatic") }
    public static var horizontal: AxisValueLabelOrientation { .init(name: "horizontal") }
    public static var vertical: AxisValueLabelOrientation { .init(name: "vertical") }
    public static var verticalReversed: AxisValueLabelOrientation { .init(name: "verticalReversed") }
    public var description: String { name }
}

public struct AxisValueLabelCollisionResolution: CustomStringConvertible {
    let name: String
    public static var automatic: AxisValueLabelCollisionResolution { .init(name: "automatic") }
    public static var greedy: AxisValueLabelCollisionResolution { .init(name: "greedy") }
    public static func greedy(priority: Double = 0, minimumSpacing: CGFloat? = nil) -> AxisValueLabelCollisionResolution { .init(name: "greedy") }
    public static var truncate: AxisValueLabelCollisionResolution { .init(name: "truncate") }
    public static var disabled: AxisValueLabelCollisionResolution { .init(name: "disabled") }
    public var description: String { name }
}

// MARK: - AxisMarks

public struct AxisMarks<Content>: AxisContent where Content: AxisMark {
    let position: AxisMarkPosition
    let values: AxisMarkValues
    let items: @MainActor (AxisValue) -> [AxisItem]

    init(position: AxisMarkPosition, values: AxisMarkValues, items: @escaping @MainActor (AxisValue) -> [AxisItem]) {
        self.position = position
        self.values = values
        self.items = items
    }

    public static func _makeAxisContent(_ content: AxisMarks<Content>, _ inputs: _AxisContentInputs) -> _AxisContentOutputs {
        _AxisContentOutputs([AxisSpec(position: content.position, values: content.values, items: content.items)])
    }
}

private func builtItems(_ content: some AxisMark, _ value: AxisValue) -> [AxisItem] {
    content.axisItems(_AxisMarkCollectInputs(value: value))
}

extension AxisMarks {
    public init(preset: AxisMarkPreset = .automatic, position: AxisMarkPosition = .automatic, values: AxisMarkValues = .automatic, @AxisMarkBuilder content: @escaping (AxisValue) -> Content) {
        self.init(position: position, values: values, items: { builtItems(content($0), $0) })
    }

    public init<Value>(preset: AxisMarkPreset = .automatic, position: AxisMarkPosition = .automatic, values: [Value], @AxisMarkBuilder content: @escaping (AxisValue) -> Content) where Value: Plottable {
        self.init(position: position, values: AxisMarkValues(kind: .values(values.map { datum($0) })), items: { builtItems(content($0), $0) })
    }

    public init(preset: AxisMarkPreset = .automatic, position: AxisMarkPosition = .automatic, values: AxisMarkValues = .automatic, @AxisMarkBuilder content: @escaping () -> Content) {
        self.init(position: position, values: values, items: { builtItems(content(), $0) })
    }

    public init<Value>(preset: AxisMarkPreset = .automatic, position: AxisMarkPosition = .automatic, values: [Value], @AxisMarkBuilder content: @escaping () -> Content) where Value: Plottable {
        self.init(position: position, values: AxisMarkValues(kind: .values(values.map { datum($0) })), items: { builtItems(content(), $0) })
    }
}

private func defaultItems(label: String?, stroke: StrokeStyle?) -> [AxisItem] {
    [AxisItem(kind: .gridLine, stroke: stroke), AxisItem(kind: .tick(length: nil), stroke: stroke), AxisItem(kind: .label(nil, text: label))]
}

extension AxisMarks {
    public init<Format>(format: Format, preset: AxisMarkPreset = .automatic, position: AxisMarkPosition = .automatic, values: AxisMarkValues = .automatic, stroke: StrokeStyle? = nil) where Content == Never, Format: FormatStyle, Format.FormatInput: Plottable, Format.FormatOutput == String {
        self.init(position: position, values: values, items: { value in
            defaultItems(label: value.as(Format.FormatInput.self).map { format.format($0) }, stroke: stroke)
        })
    }

    public init<Value, Format>(format: Format, preset: AxisMarkPreset = .automatic, position: AxisMarkPosition = .automatic, values: [Value], stroke: StrokeStyle? = nil) where Content == Never, Value: Plottable, Value == Format.FormatInput, Format: FormatStyle, Format.FormatOutput == String {
        self.init(position: position, values: AxisMarkValues(kind: .values(values.map { datum($0) })), items: { value in
            defaultItems(label: value.as(Value.self).map { format.format($0) }, stroke: stroke)
        })
    }

    public init(preset: AxisMarkPreset = .automatic, position: AxisMarkPosition = .automatic, values: AxisMarkValues = .automatic, stroke: StrokeStyle? = nil) where Content == Never {
        self.init(position: position, values: values, items: { _ in defaultItems(label: nil, stroke: stroke) })
    }

    public init<Value>(preset: AxisMarkPreset = .automatic, position: AxisMarkPosition = .automatic, values: [Value], stroke: StrokeStyle? = nil) where Content == Never, Value: Plottable {
        self.init(position: position, values: AxisMarkValues(kind: .values(values.map { datum($0) })), items: { _ in defaultItems(label: nil, stroke: stroke) })
    }
}

// MARK: - The axis marks

public struct AxisGridLine: AxisMark {
    let centered: Bool?
    let stroke: StrokeStyle?

    public init(centered: Bool? = nil, stroke: StrokeStyle? = nil) {
        self.centered = centered
        self.stroke = stroke
    }

    public static func _layoutAxisMark(_ content: AxisGridLine, _ inputs: _AxisMarkLayoutInputs) {}
    public static func _renderAxisMark(_ content: AxisGridLine, _ inputs: _AxisMarkRenderInputs) -> _AxisMarkRenderOutputs { _AxisMarkRenderOutputs() }
    public static func _collectAxisMark(_ content: AxisGridLine, _ inputs: _AxisMarkCollectInputs) -> _AxisMarkCollectOutputs {
        _AxisMarkCollectOutputs([AxisItem(kind: .gridLine, stroke: content.stroke, centered: content.centered)])
    }
}

public struct AxisTick: AxisMark {
    let centered: Bool?
    let length: CGFloat?
    let stroke: StrokeStyle?

    public init(centered: Bool? = nil, length: AxisTick.Length = .automatic, stroke: StrokeStyle? = nil) {
        self.centered = centered
        self.length = length.points
        self.stroke = stroke
    }

    public init(centered: Bool? = nil, length: CGFloat, stroke: StrokeStyle? = nil) {
        self.centered = centered
        self.length = length
        self.stroke = stroke
    }

    public static func _layoutAxisMark(_ content: AxisTick, _ inputs: _AxisMarkLayoutInputs) {}
    public static func _renderAxisMark(_ content: AxisTick, _ inputs: _AxisMarkRenderInputs) -> _AxisMarkRenderOutputs { _AxisMarkRenderOutputs() }
    public static func _collectAxisMark(_ content: AxisTick, _ inputs: _AxisMarkCollectInputs) -> _AxisMarkCollectOutputs {
        _AxisMarkCollectOutputs([AxisItem(kind: .tick(length: content.length), stroke: content.stroke, centered: content.centered)])
    }

    public struct Length: CustomStringConvertible {
        let name: String
        var points: CGFloat?
        public static var automatic: AxisTick.Length { .init(name: "automatic") }
        public static var label: AxisTick.Length { .init(name: "label", points: 14) }
        public static func label(extendPastBy: CGFloat = 0) -> AxisTick.Length { .init(name: "label", points: 14 + extendPastBy) }
        public static var longestLabel: AxisTick.Length { .init(name: "longestLabel", points: 14) }
        public static func longestLabel(extendPastBy: CGFloat = 0) -> AxisTick.Length { .init(name: "longestLabel", points: 14 + extendPastBy) }
        public var description: String { name }
    }
}

public struct AxisValueLabel<Content>: AxisMark where Content: View {
    /// nil when the label is the formatted value.
    let content: (@MainActor () -> AnyView)?
    let text: (@MainActor (AxisValue) -> String?)?
    let centered: Bool?

    init(content: (@MainActor () -> AnyView)?, text: (@MainActor (AxisValue) -> String?)?, centered: Bool?) {
        self.content = content
        self.text = text
        self.centered = centered
    }

    public static func _layoutAxisMark(_ content: AxisValueLabel<Content>, _ inputs: _AxisMarkLayoutInputs) {}
    public static func _renderAxisMark(_ content: AxisValueLabel<Content>, _ inputs: _AxisMarkRenderInputs) -> _AxisMarkRenderOutputs { _AxisMarkRenderOutputs() }
    public static func _collectAxisMark(_ content: AxisValueLabel<Content>, _ inputs: _AxisMarkCollectInputs) -> _AxisMarkCollectOutputs {
        let item = MainActor.assumeIsolated {
            AxisItem(kind: .label(content.content?(), text: content.text?(inputs.value)), centered: content.centered)
        }
        return _AxisMarkCollectOutputs([item])
    }
}

extension AxisValueLabel {
    public init(centered: Bool? = nil, anchor: UnitPoint? = nil, multiLabelAlignment: Alignment? = nil, collisionResolution: AxisValueLabelCollisionResolution = .automatic, offsetsMarks: Bool? = nil, orientation: AxisValueLabelOrientation = .automatic, horizontalSpacing: CGFloat? = nil, verticalSpacing: CGFloat? = nil) where Content == Never {
        self.init(content: nil, text: nil, centered: centered)
    }

    public init<Format>(format: Format, centered: Bool? = nil, anchor: UnitPoint? = nil, multiLabelAlignment: Alignment? = nil, collisionResolution: AxisValueLabelCollisionResolution = .automatic, offsetsMarks: Bool? = nil, orientation: AxisValueLabelOrientation = .automatic, horizontalSpacing: CGFloat? = nil, verticalSpacing: CGFloat? = nil) where Content == Never, Format: FormatStyle, Format.FormatInput: Plottable, Format.FormatOutput == String {
        self.init(content: nil, text: { value in value.as(Format.FormatInput.self).map { format.format($0) } }, centered: centered)
    }
}

extension AxisValueLabel {
    public init(centered: Bool? = nil, anchor: UnitPoint? = nil, multiLabelAlignment: Alignment? = nil, collisionResolution: AxisValueLabelCollisionResolution = .automatic, offsetsMarks: Bool? = nil, orientation: AxisValueLabelOrientation = .automatic, horizontalSpacing: CGFloat? = nil, verticalSpacing: CGFloat? = nil, @ViewBuilder content: () -> Content) {
        let view = AnyView(content())
        self.init(content: { view }, text: nil, centered: centered)
    }
}

extension AxisValueLabel {
    public init(_ titleKey: LocalizedStringKey, centered: Bool? = nil, anchor: UnitPoint? = nil, multiLabelAlignment: Alignment? = nil, collisionResolution: AxisValueLabelCollisionResolution = .automatic, offsetsMarks: Bool? = nil, orientation: AxisValueLabelOrientation = .automatic, horizontalSpacing: CGFloat? = nil, verticalSpacing: CGFloat? = nil) where Content == Text {
        let view = AnyView(Text(titleKey))
        self.init(content: { view }, text: nil, centered: centered)
    }

    @_disfavoredOverload public init<S>(_ title: S, centered: Bool? = nil, anchor: UnitPoint? = nil, multiLabelAlignment: Alignment? = nil, collisionResolution: AxisValueLabelCollisionResolution = .automatic, offsetsMarks: Bool? = nil, orientation: AxisValueLabelOrientation = .automatic, horizontalSpacing: CGFloat? = nil, verticalSpacing: CGFloat? = nil) where Content == Text, S: StringProtocol {
        let view = AnyView(Text(title))
        self.init(content: { view }, text: nil, centered: centered)
    }
}
