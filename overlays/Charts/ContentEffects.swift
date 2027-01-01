// Copyright (C) 2026 Lubos Dolezel
//
// Modifiers of chart content that change how a mark is drawn after it is placed.

import Foundation
@_spi(ForSwiftChartsOnly) import SwiftUI

/// The marks of one `compositingLayer` call, which are drawn together and styled as one view.
final class MarkGroup {
    let apply: (AnyView) -> AnyView

    init(_ apply: @escaping (AnyView) -> AnyView) { self.apply = apply }
}

struct MarkShadow {
    var color: Color
    var radius: CGFloat
    var x: CGFloat
    var y: CGFloat
}

extension ChartContent {
    nonisolated public func offset(x: CGFloat = 0, yStart: CGFloat = 0, yEnd: CGFloat = 0) -> some ChartContent {
        changing { $0.offset.width += x; $0.startOffset += yStart; $0.endOffset += yEnd }
    }

    nonisolated public func shadow(color: Color = Color(.sRGBLinear, white: 0, opacity: 0.33), radius: CGFloat, x: CGFloat = 0, y: CGFloat = 0) -> some ChartContent {
        changing { $0.shadow = MarkShadow(color: color, radius: radius, x: x, y: y) }
    }

    nonisolated public func blendMode(_ blendMode: BlendMode) -> some ChartContent {
        changing { $0.blendMode = blendMode }
    }

    nonisolated public func mask<C>(@ChartContentBuilder content: () -> C) -> some ChartContent where C: ChartContent {
        let mask = content()
        return changing { mark in mark.mask = MainActor.assumeIsolated { mask.collectedMarks } }
    }

    nonisolated public func clipShape(_ shape: some Shape, style: FillStyle = FillStyle()) -> some ChartContent {
        changing { $0.clip = (path: { shape.path(in: $0) }, style: style) }
    }

    @preconcurrency @MainActor public func compositingLayer<V>(@ViewBuilder style: (PlaceholderContentView<Self>) -> V) -> some ChartContent where V: View {
        let modifier = PlaceholderContentView<Self>.withPlaceholderContent(result: style)
        let group = MarkGroup { AnyView($0.modifier(modifier)) }
        return changing { $0.groups.append(group) }
    }

    nonisolated public func alignsMarkStylesWithPlotArea(_ aligns: Bool = true) -> some ChartContent {
        changing { $0.alignsStyleWithPlot = aligns }
    }
}
