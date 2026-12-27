// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI

/// Shows a tip inside a view hierarchy. It is empty while the tip is not available.
@MainActor @preconcurrency
public struct TipView<Content: Tip>: View {
    private let tip: AnyTip?
    private let isPresented: Binding<Bool>?
    private let arrowEdge: Edge?
    private let action: @MainActor @Sendable (Tips.Action) -> Void
    @State private var tracking = TipTracking()
    @Environment(\.tipAppearance) private var appearance

    @preconcurrency public init(_ tip: (any Tip)?, arrowEdge: Edge? = nil,
                                action: @escaping @MainActor @Sendable (Tips.Action) -> Void = { _ in })
    where Content == AnyTip {
        self.init(tip, isPresented: nil, arrowEdge: arrowEdge, action: action)
    }

    @preconcurrency public init(_ tip: (any Tip)?, isPresented: Binding<Bool>? = nil, arrowEdge: Edge? = nil,
                                action: @escaping @MainActor @Sendable (Tips.Action) -> Void = { _ in })
    where Content == AnyTip {
        self.tip = tip.map { AnyTip(erasing: $0) }
        self.isPresented = isPresented
        self.arrowEdge = arrowEdge
        self.action = action
    }

    public var body: some View {
        let shown = tracking.shownID(tip, isPresented)
        return ZStack {
            if let tip, shown != nil {
                TipContent(tip: tip, action: action, close: { isPresented?.wrappedValue = false },
                           imageSize: TipCard.imageSize)
                    .padding(TipShape.insets(arrowEdge))
                    .background(appearance.background ?? AnyShapeStyle(TipCard.background),
                                in: TipShape(cornerRadius: appearance.cornerRadius ?? TipCard.cornerRadius,
                                             arrowEdge: arrowEdge),
                                fillStyle: FillStyle(antialiased: appearance.antialiased))
            }
        }
        .modifier(TrackTip(tip: tip, isPresented: isPresented, tracking: $tracking))
    }
}

/// The defaults of a tip that is shown as a card.
enum TipCard {
    // QUIRK: the defaults of TipUIView. Tier 2 (black-box), macOS 26.7.3, overlays/tests/tipkit_uikit.swift.
    static let imageSize = CGSize(width: 49, height: 49)
    static let cornerRadius: CGFloat = 16
    static var background: HierarchicalShapeStyle { .quinary }
}
