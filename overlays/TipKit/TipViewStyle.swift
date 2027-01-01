// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Lubos Dolezel

import Foundation
import SwiftUI

@MainActor @preconcurrency
public protocol TipViewStyle {
    associatedtype Body: View
    typealias Configuration = TipViewStyleConfiguration
    @ViewBuilder @MainActor @preconcurrency func makeBody(configuration: Configuration) -> Body
}

public struct TipViewStyleConfiguration {
    public let tip: any Tip
    let imageSize: CGSize
    let imageStyle: AnyShapeStyle?
    let action: @MainActor @Sendable (Tips.Action) -> Void
    let close: @MainActor @Sendable () -> Void

    init(tip: any Tip, imageSize: CGSize, imageStyle: AnyShapeStyle? = nil,
         action: @escaping @MainActor @Sendable (Tips.Action) -> Void,
         close: @escaping @MainActor @Sendable () -> Void) {
        self.tip = tip
        self.imageSize = imageSize
        self.imageStyle = imageStyle
        self.action = action
        self.close = close
    }

    @MainActor @preconcurrency public var title: Text? { tip.title }
    @MainActor @preconcurrency public var message: Text? { tip.message }
    @MainActor @preconcurrency public var image: Image? { tip.image }

    /// Running an action's handler also reports the action to the tip view's action handler.
    @MainActor @preconcurrency public var actions: [Tips.Action] {
        tip.actions.enumerated().map { index, item in
            let indexed = item.with(index: index)
            let report = action
            return Tips.Action(id: indexed.id, index: indexed.index, label: indexed.label) {
                indexed.handler()
                report(indexed)
            }
        }
    }
}

@MainActor @preconcurrency
public struct MiniTipViewStyle: TipViewStyle {
    nonisolated init() {}

    @preconcurrency public func makeBody(configuration: Configuration) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                if let imageStyle = configuration.imageStyle {
                    TipImage(configuration: configuration).foregroundStyle(imageStyle)
                } else {
                    TipImage(configuration: configuration)
                }
                if let title = configuration.title { title }
                Spacer()
                Button {
                    configuration.tip.invalidate(reason: .tipClosed)
                    configuration.close()
                } label: {
                    Text("\u{00d7}")
                }
            }
            if let message = configuration.message { message }
            ForEach(configuration.actions) { item in
                Button {
                    item.handler()
                } label: {
                    item.label()
                }
            }
        }
        .padding()
    }
}

struct TipImage: View {
    let configuration: TipViewStyleConfiguration

    var body: some View {
        if let image = configuration.image {
            if configuration.imageSize == .zero {
                image
            } else {
                // The image keeps its shape. Tier 2 (black-box), macOS 26.7.3, overlays/tests/tipkit_display.swift.
                // GUESS: how large it is then.
                image.resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: configuration.imageSize.width, height: configuration.imageSize.height)
            }
        }
    }
}

extension TipViewStyle where Self == MiniTipViewStyle {
    public nonisolated static var miniTip: MiniTipViewStyle { MiniTipViewStyle() }
}
