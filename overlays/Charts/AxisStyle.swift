// Copyright (C) 2026 Lubos Dolezel
//
// Modifiers that style a whole axis as one view.

import Foundation
@_spi(ForSwiftChartsOnly) import SwiftUI

/// The ticks and labels of one axis, as `chartXAxisStyle` and `chartYAxisStyle` get them.
@preconcurrency @MainActor public struct ChartAxisContent: View, Sendable {
    let view: AnyView

    public var body: some View { view }
}

struct LayeredAxisContent<Content: AxisContent>: AxisContent {
    let content: Content
    let layer: (AnyView) -> AnyView

    static func _makeAxisContent(_ content: Self, _ inputs: _AxisContentInputs) -> _AxisContentOutputs {
        var specs = content.content.axisSpecs
        for i in specs.indices { specs[i].layers.append(content.layer) }
        return _AxisContentOutputs(specs)
    }
}

extension AxisContent {
    @preconcurrency @MainActor public func compositingLayer<V>(@ViewBuilder style: (PlaceholderContentView<Self>) -> V) -> some AxisContent where V: View {
        let modifier = PlaceholderContentView<Self>.withPlaceholderContent(result: style)
        return LayeredAxisContent(content: self) { AnyView($0.modifier(modifier)) }
    }
}

extension View {
    public func chartXAxisStyle<Content>(@ViewBuilder content: @escaping (ChartAxisContent) -> Content) -> some View where Content: View {
        chart { $0.x.style = { AnyView(content($0)) } }
    }

    public func chartYAxisStyle<Content>(@ViewBuilder content: @escaping (ChartAxisContent) -> Content) -> some View where Content: View {
        chart { $0.y.style = { AnyView(content($0)) } }
    }
}
