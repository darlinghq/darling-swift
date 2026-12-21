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
    let close: @MainActor () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                if let image = tip.image { image }
                tip.title
                Spacer()
                Button {
                    tip.invalidate(reason: .tipClosed)
                    close()
                } label: {
                    Text("\u{00d7}")
                }
            }
            if let message = tip.message { message }
            ForEach(tip.actions) { item in
                Button {
                    item.handler()
                    action(item)
                } label: {
                    item.label()
                }
            }
        }
        .padding()
    }
}
