// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI

/// Counts a display each time a tip's popover comes on screen, and remembers which tip it counted.
/// The content's appearance does not say that: it is re-added on every reposition and kept after close.
final class Presentation {
    private var countedID: String?

    func show(_ id: String?) {
        guard id != countedID else { return }
        if let countedID { Store.shared.disappeared(countedID) }
        countedID = id
        if let id { Store.shared.appeared(id) }
    }

    deinit { show(nil) }
}

/// A tip in the view style, image size and image style that the view modifiers set.
struct TipContent: View {
    let tip: AnyTip
    let action: @MainActor @Sendable (Tips.Action) -> Void
    let close: @MainActor @Sendable () -> Void
    var imageSize: CGSize = .zero
    var imageStyle: AnyShapeStyle?
    @Environment(\.tipAppearance) private var appearance

    init(tip: AnyTip, action: @escaping @MainActor @Sendable (Tips.Action) -> Void,
         close: @escaping @MainActor @Sendable () -> Void, imageSize: CGSize = .zero) {
        self.tip = tip
        self.action = action
        self.close = close
        self.imageSize = imageSize
    }

    var body: some View {
        (appearance.viewStyle ?? MiniTipViewStyle()).erasedBody(TipViewStyleConfiguration(
            tip: tip, imageSize: appearance.imageSize ?? imageSize, imageStyle: appearance.imageStyle ?? imageStyle,
            action: action, close: close))
    }
}

extension TipViewStyle {
    func erasedBody(_ configuration: TipViewStyleConfiguration) -> AnyView {
        AnyView(makeBody(configuration: configuration))
    }
}
