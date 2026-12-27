// Copyright (C) 2026 Lubos Dolezel
//
// The Chart view and the proxy that overlays and backgrounds get.

import Foundation
import SwiftUI

@preconcurrency @MainActor public struct Chart<Content>: View where Content: ChartContent {
    let content: Content
    @Environment(\.chartConfiguration) private var configuration

    public init(@ChartContentBuilder content: () -> Content) {
        self.content = content()
    }

    public init<Data, C>(_ data: Data, @ChartContentBuilder content: @escaping (Data.Element) -> C) where Content == ForEach<Data, Data.Element.ID, C>, Data: RandomAccessCollection, C: ChartContent, Data.Element: Identifiable {
        self.content = ForEach(data, content: content)
    }

    public init<Data, ID, C>(_ data: Data, id: KeyPath<Data.Element, ID>, @ChartContentBuilder content: @escaping (Data.Element) -> C) where Content == ForEach<Data, ID, C>, Data: RandomAccessCollection, ID: Hashable, C: ChartContent {
        self.content = ForEach(data, id: id, content: content)
    }

    public var body: some View {
        ChartRenderer(marks: content.collectedMarks, configuration: configuration)
    }
}

extension Chart: @unchecked @preconcurrency Sendable {}

@preconcurrency @MainActor public struct ChartPlotContent: View {
    let view: AnyView

    public var body: some View { view }
}

public struct ChartProxy {
    let layout: ChartLayout

    /// The plot area in the coordinate space of the chart view, which overlays and backgrounds cover.
    public var plotAreaFrame: Anchor<CGRect> { Anchor(fixed: layout.plot) }
    public var plotFrame: Anchor<CGRect>? { plotAreaFrame }
    public var plotContainerFrame: Anchor<CGRect>? { plotAreaFrame }
    public var plotAreaSize: CGSize { layout.plot.size }
    public var plotSize: CGSize { layout.plot.size }

    public func yDomain<P>(dataType: P.Type) -> [P] where P: Plottable {
        guard let scale = layout.y else { return [] }
        switch scale.kind {
        case .band(let values):
            return values.compactMap { plottable($0, as: P.self) }
        case .continuous(let lower, let upper, _):
            return [lower, upper].compactMap {
                plottable(scale.isDate ? .date(Date(timeIntervalSinceReferenceDate: $0)) : .number($0), as: P.self)
            }
        }
    }

    public func position<P>(forX value: P) -> CGFloat? where P: Plottable {
        layout.x?.position(datum(value))
    }

    public func position<P>(forY value: P) -> CGFloat? where P: Plottable {
        layout.y?.position(datum(value))
    }

    public func position<X, Y>(for point: (x: X, y: Y)) -> CGPoint? where X: Plottable, Y: Plottable {
        guard let x = position(forX: point.x), let y = position(forY: point.y) else { return nil }
        return CGPoint(x: x, y: y)
    }

    public func positionRange<P>(forX value: P) -> ClosedRange<CGFloat>? where P: Plottable {
        layout.x?.range(datum(value))
    }

    public func positionRange<P>(forY value: P) -> ClosedRange<CGFloat>? where P: Plottable {
        layout.y?.range(datum(value))
    }

    public func value<P>(atX position: CGFloat, as: P.Type = P.self) -> P? where P: Plottable {
        layout.x?.value(at: position).flatMap { plottable($0, as: P.self) }
    }

    public func value<P>(atY position: CGFloat, as: P.Type = P.self) -> P? where P: Plottable {
        layout.y?.value(at: position).flatMap { plottable($0, as: P.self) }
    }

    public func value<X, Y>(at position: CGPoint, as: (X, Y).Type = (X, Y).self) -> (X, Y)? where X: Plottable, Y: Plottable {
        guard let x = value(atX: position.x, as: X.self), let y = value(atY: position.y, as: Y.self) else { return nil }
        return (x, y)
    }

    public func foregroundStyle<P>(for value: P) -> AnyShapeStyle? where P: Plottable {
        layout.style(for: datum(value).name)
    }
}
