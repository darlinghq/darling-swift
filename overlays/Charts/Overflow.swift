// Copyright (C) 2026 Lubos Dolezel
//
// How an annotation that would leave the chart or the plot is moved back.

import Foundation
import SwiftUI

public struct AnnotationOverflowResolution: Sendable {
    public struct Boundary: Sendable {
        let isPlot: Bool?

        public static let automatic = Boundary(isPlot: nil)
        public static let chart = Boundary(isPlot: false)
        public static let plot = Boundary(isPlot: true)
    }

    public struct Strategy: Sendable {
        /// nil leaves the annotation where its position puts it.
        let fitted: Boundary?

        public static let automatic = Strategy(fitted: nil)
        public static let disabled = Strategy(fitted: nil)
        public static let fit = Strategy(fitted: .automatic)

        public static func fit(to boundary: Boundary) -> Strategy { Strategy(fitted: boundary) }
    }

    let x: Strategy
    let y: Strategy

    public init(x: Strategy = .automatic, y: Strategy = .automatic) {
        self.x = x
        self.y = y
    }

    public static let automatic = AnnotationOverflowResolution()
}

extension ChartContent {
    nonisolated public func annotation<C>(position: AnnotationPosition = .automatic, alignment: Alignment = .center, spacing: CGFloat? = nil, overflowResolution: AnnotationOverflowResolution, @ViewBuilder content: () -> C) -> some ChartContent where C: View {
        let view = AnyView(content())
        return changing { $0.annotations.append(Annotation(position: position, spacing: spacing, overflow: overflowResolution, view: view)) }
    }
}

/// The leading edge of something of the given length whose middle is wanted at `middle`, kept within `bounds` when fitted.
private func edge(_ middle: CGFloat, _ length: CGFloat, within bounds: ClosedRange<CGFloat>?) -> CGFloat {
    let start = middle - length / 2
    guard let bounds else { return start }
    return max(bounds.lowerBound, min(start, bounds.upperBound - length))
}

/// An annotation placed in the chart; its size is only known to the alignment guides.
struct PlacedAnnotation: View {
    let annotation: Annotation
    let center: CGPoint
    let plot: CGRect
    let size: CGSize

    private func bounds(_ strategy: AnnotationOverflowResolution.Strategy) -> CGRect? {
        guard let boundary = strategy.fitted else { return nil }
        return boundary.isPlot == true ? plot : CGRect(origin: .zero, size: size)
    }

    var body: some View {
        let horizontal = bounds(annotation.overflow.x).map { $0.minX...$0.maxX }
        let vertical = bounds(annotation.overflow.y).map { $0.minY...$0.maxY }
        annotation.view.fixedSize()
            .alignmentGuide(.leading) { -edge(center.x, $0.width, within: horizontal) }
            .alignmentGuide(.top) { -edge(center.y, $0.height, within: vertical) }
            .frame(width: size.width, height: size.height, alignment: .topLeading)
    }
}
