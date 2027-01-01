// Copyright (C) 2026 Lubos Dolezel
//
// Chart content: the protocol, the result builder and the modifiers. Content is turned into a flat list of marks, which the
// chart then places on its scales and draws.

import Foundation
import SwiftUI

public struct _ChartContentLayoutInputs {}
public struct _ChartContentRenderInputs {}
public struct _ChartContentRenderOutputs {}
public struct _ChartContentCollectInputs {}
public struct _ChartContentInputs {}
public struct _ChartContentOutputs {}
public struct _ChartContentCollectOutputs {
    var marks: [Mark]

    init(_ marks: [Mark] = []) { self.marks = marks }
}

@preconcurrency @MainActor public protocol ChartContent {
    associatedtype Body: ChartContent
    @ChartContentBuilder @preconcurrency @MainActor var body: Body { get }
    @preconcurrency @MainActor static func _layoutChartContent(_ content: Self, _ inputs: _ChartContentLayoutInputs)
    @preconcurrency @MainActor static func _renderChartContent(_ content: Self, _ inputs: _ChartContentRenderInputs) -> _ChartContentRenderOutputs
    @preconcurrency @MainActor static func _collectChartContent(content: Self, inputs: _ChartContentCollectInputs) -> _ChartContentCollectOutputs
    // Hooks into the view graph; this implementation draws from `_collectChartContent` and calls neither.
    nonisolated static func _makeChartContent(content: _GraphValue<Self>, inputs: _ChartContentInputs) -> _ChartContentOutputs
    nonisolated static func _chartContentCount(inputs: _ChartContentInputs) -> Int?
}

extension ChartContent {
    @preconcurrency @MainActor public static func _layoutChartContent(_ content: Self, _ inputs: _ChartContentLayoutInputs) {}
    @preconcurrency @MainActor public static func _renderChartContent(_ content: Self, _ inputs: _ChartContentRenderInputs) -> _ChartContentRenderOutputs {
        _ChartContentRenderOutputs()
    }
    @preconcurrency @MainActor public static func _collectChartContent(content: Self, inputs: _ChartContentCollectInputs) -> _ChartContentCollectOutputs {
        if Body.self == Never.self { return _ChartContentCollectOutputs() }
        return Body._collectChartContent(content: content.body, inputs: inputs)
    }

    nonisolated public static func _makeChartContent(content: _GraphValue<Self>, inputs: _ChartContentInputs) -> _ChartContentOutputs {
        _ChartContentOutputs()
    }
    nonisolated public static func _chartContentCount(inputs: _ChartContentInputs) -> Int? { nil }

    @usableFromInline nonisolated internal static var conformanceToChartContent: UnsafeRawPointer {
        // An existential metatype is the type's metadata followed by the witness table.
        let existential: any ChartContent.Type = Self.self
        return unsafeBitCast(existential, to: (UnsafeRawPointer, UnsafeRawPointer).self).1
    }

    @MainActor var collectedMarks: [Mark] {
        Self._collectChartContent(content: self, inputs: _ChartContentCollectInputs()).marks
    }
}

extension Never: ChartContent {
    @preconcurrency @MainActor public static func _collectChartContent(content: Never, inputs: _ChartContentCollectInputs) -> _ChartContentCollectOutputs {
        switch content {}
    }
}

/// The body of content that has no body of its own.
extension ChartContent where Body == Never {
    public var body: Never { fatalError("this chart content has no body") }
}

@MainActor private func marks<C: ChartContent>(of content: C) -> [Mark] {
    C._collectChartContent(content: content, inputs: _ChartContentCollectInputs()).marks
}

@MainActor private func marks(of content: any ChartContent) -> [Mark] {
    func open<C: ChartContent>(_ c: C) -> [Mark] { C._collectChartContent(content: c, inputs: _ChartContentCollectInputs()).marks }
    return open(content)
}

extension Optional: ChartContent where Wrapped: ChartContent {
    public var body: Never { fatalError("this chart content has no body") }
    public typealias Body = Never
    public static func _collectChartContent(content: Wrapped?, inputs: _ChartContentCollectInputs) -> _ChartContentCollectOutputs {
        guard let wrapped = content else { return _ChartContentCollectOutputs() }
        return Wrapped._collectChartContent(content: wrapped, inputs: inputs)
    }
}

@frozen @usableFromInline internal struct BuilderEmpty {
    @inlinable internal init() {}
}

extension BuilderEmpty: ChartContent {
    @usableFromInline @MainActor internal var body: Never { fatalError("this chart content has no body") }
    @usableFromInline internal typealias Body = Never
    @usableFromInline static func _layoutChartContent(_: BuilderEmpty, _: _ChartContentLayoutInputs) {}
    @usableFromInline static func _renderChartContent(_: BuilderEmpty, _: _ChartContentRenderInputs) -> _ChartContentRenderOutputs {
        _ChartContentRenderOutputs()
    }
}

extension BuilderEmpty {
    @preconcurrency @MainActor public static func _collectChartContent(content: BuilderEmpty, inputs: _ChartContentCollectInputs) -> _ChartContentCollectOutputs {
        _ChartContentCollectOutputs()
    }
}

@frozen public struct BuilderConditional<TrueContent, FalseContent> {
    @frozen @usableFromInline internal enum Storage {
        case trueContent(TrueContent)
        case falseContent(FalseContent)
    }

    @usableFromInline internal let storage: Storage

    @inlinable internal init(storage: Storage) {
        self.storage = storage
    }
}

extension BuilderConditional: ChartContent where TrueContent: ChartContent, FalseContent: ChartContent {
    public var body: Never { fatalError("this chart content has no body") }
    public typealias Body = Never
    public static func _collectChartContent(content: BuilderConditional<TrueContent, FalseContent>, inputs: _ChartContentCollectInputs) -> _ChartContentCollectOutputs {
        switch content.storage {
        case .trueContent(let c): return TrueContent._collectChartContent(content: c, inputs: inputs)
        case .falseContent(let c): return FalseContent._collectChartContent(content: c, inputs: inputs)
        }
    }
}

@frozen @usableFromInline internal struct BuilderPair<T0, T1> {
    @usableFromInline internal let first: T0
    @usableFromInline internal let firstConformance: UnsafeRawPointer
    @usableFromInline internal let second: T1
    @usableFromInline internal let secondConformance: UnsafeRawPointer
}

extension BuilderPair: ChartContent where T0: ChartContent, T1: ChartContent {
    @inlinable nonisolated internal init(_ first: T0, _ second: T1) {
        self.first = first
        self.firstConformance = T0.conformanceToChartContent
        self.second = second
        self.secondConformance = T1.conformanceToChartContent
    }
    @usableFromInline internal var body: Never { fatalError("this chart content has no body") }
    @usableFromInline internal typealias Body = Never
}

extension BuilderPair where T0: ChartContent, T1: ChartContent {
    @usableFromInline @preconcurrency @MainActor internal static func _collectChartContent(content: BuilderPair<T0, T1>, inputs: _ChartContentCollectInputs) -> _ChartContentCollectOutputs {
        _ChartContentCollectOutputs(marks(of: content.first) + marks(of: content.second))
    }
}

@frozen @usableFromInline internal struct BuilderTuple<each T> {
    @usableFromInline internal var elements: (repeat each T)

    @inlinable internal init(elements: (repeat each T)) {
        self.elements = elements
    }
}

extension BuilderTuple: ChartContent where repeat each T: ChartContent {
    @usableFromInline internal var body: Never { fatalError("this chart content has no body") }
    @usableFromInline internal typealias Body = Never
    @usableFromInline @preconcurrency @MainActor static func _collectChartContent(content: BuilderTuple<repeat each T>, inputs: _ChartContentCollectInputs) -> _ChartContentCollectOutputs {
        var all: [Mark] = []
        repeat all += marks(of: each content.elements)
        return _ChartContentCollectOutputs(all)
    }
}

@frozen public struct AnyChartContent {
    @usableFromInline internal let storage: any ChartContent

    @inlinable public init(_ content: any ChartContent) {
        self.storage = content
    }

    @inlinable public init(erasing content: some ChartContent) {
        self.init(content)
    }

    public static func _layoutChartContent(_ content: AnyChartContent, _ inputs: _ChartContentLayoutInputs) {}
    public static func _renderChartContent(_ content: AnyChartContent, _ inputs: _ChartContentRenderInputs) -> _ChartContentRenderOutputs {
        _ChartContentRenderOutputs()
    }
    public typealias Body = Never
}

extension AnyChartContent: ChartContent {
    public static func _collectChartContent(content: AnyChartContent, inputs: _ChartContentCollectInputs) -> _ChartContentCollectOutputs {
        _ChartContentCollectOutputs(marks(of: content.storage))
    }
}

@resultBuilder public struct ChartContentBuilder {
    public static func buildBlock() -> some ChartContent {
        BuilderEmpty()
    }

    public static func buildPartialBlock<Content: ChartContent>(first content: Content) -> Content {
        content
    }

    public static func buildPartialBlock<C0: ChartContent, C1: ChartContent>(accumulated: C0, next: C1) -> some ChartContent {
        BuilderPair(accumulated, next)
    }

    public static func buildBlock<Content: ChartContent>(_ content: Content) -> Content {
        content
    }

    public static func buildBlock<each Content: ChartContent>(_ content: repeat each Content) -> some ChartContent {
        BuilderTuple(elements: (repeat each content))
    }

    public static func buildOptional<Content: ChartContent>(_ content: Content?) -> Content? {
        content
    }

    public static func buildEither<C1: ChartContent, C2: ChartContent>(first: C1) -> BuilderConditional<C1, C2> {
        .init(storage: .trueContent(first))
    }

    public static func buildEither<C1: ChartContent, C2: ChartContent>(second: C2) -> BuilderConditional<C1, C2> {
        .init(storage: .falseContent(second))
    }

    public static func buildLimitedAvailability(_ content: some ChartContent) -> AnyChartContent {
        AnyChartContent(content)
    }

    public static func buildExpression<Content: ChartContent>(_ content: Content) -> Content {
        content
    }
}

// MARK: - ForEach

extension ForEach: @retroactive ChartContent where Content: ChartContent {
    public var body: Never { fatalError("this chart content has no body") }
    public typealias Body = Never
    public static func _collectChartContent(content: ForEach<Data, ID, Content>, inputs: _ChartContentCollectInputs) -> _ChartContentCollectOutputs {
        var all: [Mark] = []
        for element in content.data { all += marks(of: content.content(element)) }
        return _ChartContentCollectOutputs(all)
    }
}

extension ForEach where ID == Data.Element.ID, Content: ChartContent, Data.Element: Identifiable {
    public init(_ data: Data, @ChartContentBuilder content: @escaping (Data.Element) -> Content) {
        self.init(data, idGenerator: .keyPath(\Data.Element.id), content: content)
    }
}

extension ForEach where Content: ChartContent {
    public init(_ data: Data, id: KeyPath<Data.Element, ID>, @ChartContentBuilder content: @escaping (Data.Element) -> Content) {
        self.init(data, idGenerator: .keyPath(id), content: content)
    }
}

// MARK: - Modifiers

/// Content with a change applied to each of its marks.
struct ModifiedMarks<Content: ChartContent> {
    let content: Content
    let change: (inout Mark) -> Void
}

extension ModifiedMarks: ChartContent {
    var body: Never { fatalError("this chart content has no body") }

    static func _collectChartContent(content: ModifiedMarks<Content>, inputs: _ChartContentCollectInputs) -> _ChartContentCollectOutputs {
        var all = marks(of: content.content)
        for i in all.indices { content.change(&all[i]) }
        return _ChartContentCollectOutputs(all)
    }
}

extension ChartContent {
    nonisolated func changing(_ change: @escaping (inout Mark) -> Void) -> ModifiedMarks<Self> {
        ModifiedMarks(content: self, change: change)
    }
}

extension ChartContent {
    nonisolated public func foregroundStyle<S>(_ style: S) -> some ChartContent where S: ShapeStyle {
        let erased = AnyShapeStyle(style)
        return changing { $0.style = erased; $0.styleKey = nil }
    }

    nonisolated public func foregroundStyle<D>(by value: PlottableValue<D>) -> some ChartContent where D: Plottable {
        changing { $0.styleKey = value.lower; $0.style = nil }
    }

    nonisolated public func opacity(_ value: Double) -> some ChartContent {
        changing { $0.opacity *= value }
    }

    nonisolated public func cornerRadius(_ radius: CGFloat, style: RoundedCornerStyle = .continuous) -> some ChartContent {
        changing { $0.cornerRadius = radius }
    }

    nonisolated public func interpolationMethod(_ method: InterpolationMethod) -> some ChartContent {
        changing { $0.interpolation = method }
    }

    nonisolated public func lineStyle(_ style: StrokeStyle) -> some ChartContent {
        changing { $0.lineStyle = style }
    }

    nonisolated public func lineStyle<D>(by value: PlottableValue<D>) -> some ChartContent where D: Plottable {
        changing { $0.lineStyleKey = value.lower.name; if $0.styleKey == nil && $0.series == nil { $0.series = value.lower.name } }
    }

    nonisolated public func position<P>(by value: PlottableValue<P>, axis: Axis? = nil, span: MarkDimension = .automatic) -> some ChartContent where P: Plottable {
        changing { $0.positionKey = value.lower.name }
    }

    nonisolated public func symbol<S>(_ symbol: S) -> some ChartContent where S: ChartSymbolShape {
        let erased = AnyChartSymbolShape(symbol)
        return changing { $0.symbol = erased; $0.showsSymbol = true }
    }

    nonisolated public func symbol<D>(by value: PlottableValue<D>) -> some ChartContent where D: Plottable {
        changing { $0.symbolKey = value.lower.name; $0.showsSymbol = true }
    }

    nonisolated public func symbol<V>(@ViewBuilder symbol: () -> V) -> some ChartContent where V: View {
        let view = AnyView(symbol())
        return changing { $0.symbolView = view; $0.showsSymbol = true }
    }

    nonisolated public func symbolSize(_ area: CGFloat) -> some ChartContent {
        changing { $0.symbolArea = area }
    }

    nonisolated public func symbolSize(_ size: CGSize) -> some ChartContent {
        changing { $0.symbolArea = size.width * size.height }
    }

    nonisolated public func offset(x: CGFloat = 0, y: CGFloat = 0) -> some ChartContent {
        changing { $0.offset.width += x; $0.offset.height += y }
    }

    nonisolated public func offset(_ value: CGSize) -> some ChartContent {
        changing { $0.offset.width += value.width; $0.offset.height += value.height }
    }

    nonisolated public func zIndex(_ value: Double) -> some ChartContent {
        changing { $0.zIndex = value }
    }

    nonisolated public func annotation<C>(position: AnnotationPosition = .automatic, alignment: Alignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> C) -> some ChartContent where C: View {
        let view = AnyView(content())
        return changing { $0.annotations.append(Annotation(position: position, spacing: spacing, view: view)) }
    }

    nonisolated public func accessibilityLabel<S>(_ label: S) -> some ChartContent where S: StringProtocol { changing { _ in } }
    nonisolated public func accessibilityLabel(_ labelKey: LocalizedStringKey) -> some ChartContent { changing { _ in } }
    nonisolated public func accessibilityLabel(_ label: Text) -> some ChartContent { changing { _ in } }
    nonisolated public func accessibilityValue<S>(_ value: S) -> some ChartContent where S: StringProtocol { changing { _ in } }
    nonisolated public func accessibilityValue(_ valueKey: LocalizedStringKey) -> some ChartContent { changing { _ in } }
    nonisolated public func accessibilityValue(_ valueDescription: Text) -> some ChartContent { changing { _ in } }
    nonisolated public func accessibilityHidden(_ hidden: Bool) -> some ChartContent { changing { _ in } }
    nonisolated public func accessibilityIdentifier(_ identifier: String) -> some ChartContent { changing { _ in } }
}

public struct AnnotationPosition: Equatable {
    let edge: Int

    public static let automatic = AnnotationPosition(edge: 0)
    public static let overlay = AnnotationPosition(edge: 1)
    public static let top = AnnotationPosition(edge: 2)
    public static let bottom = AnnotationPosition(edge: 3)
    public static let leading = AnnotationPosition(edge: 4)
    public static let trailing = AnnotationPosition(edge: 5)
    public static let topLeading = AnnotationPosition(edge: 6)
    public static let topTrailing = AnnotationPosition(edge: 7)
    public static let bottomLeading = AnnotationPosition(edge: 8)
    public static let bottomTrailing = AnnotationPosition(edge: 9)
}
