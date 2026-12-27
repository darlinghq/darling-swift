// Copyright (C) 2026 Lubos Dolezel
//
// How an annotation that would leave the chart or the plot is moved back.

import Foundation
import SwiftUI

/// Only what apps need to run is here: fitting to the plot, and leaving the annotation where it is.
public struct AnnotationOverflowResolution: Sendable {
    public struct Boundary: Sendable {
        public static var plot: Boundary { Boundary() }
    }

    public struct Strategy: Sendable {
        /// nil leaves the annotation where its position puts it.
        let boundary: Boundary?

        public static func fit(to boundary: Boundary) -> Strategy { Strategy(boundary: boundary) }
    }

    let x: Strategy
    let y: Strategy

    public init(x: Strategy, y: Strategy) {
        self.x = x
        self.y = y
    }

    /// QUIRK: an annotation above its bar is not moved by default (black-box observation on macOS 26.7.3 (tier 2),
    /// swiftui_gui_charts_marks).
    public static var automatic: AnnotationOverflowResolution { .init(x: Strategy(boundary: nil), y: Strategy(boundary: nil)) }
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

    var body: some View {
        let horizontal = annotation.overflow.x.boundary.map { _ in plot.minX...plot.maxX }
        let vertical = annotation.overflow.y.boundary.map { _ in plot.minY...plot.maxY }
        annotation.view.fixedSize()
            .alignmentGuide(.leading) { -edge(center.x, $0.width, within: horizontal) }
            .alignmentGuide(.top) { -edge(center.y, $0.height, within: vertical) }
            .frame(width: size.width, height: size.height, alignment: .topLeading)
    }
}
