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

/// The body of a tip popover.
struct TipContent: View {
    let tip: AnyTip
    let action: @MainActor @Sendable (Tips.Action) -> Void
    let close: @MainActor @Sendable () -> Void
    var imageSize: CGSize = .zero

    var body: some View {
        let action = action
        let close = close
        return MiniTipViewStyle().makeBody(configuration: TipViewStyleConfiguration(
            tip: tip, imageSize: imageSize, action: { action($0) }, close: { close() }))
    }
}
