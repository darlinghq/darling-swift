// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI

extension View {
    @preconcurrency nonisolated public func popoverTip(
        _ tip: (any Tip)?, isPresented: Binding<Bool>? = nil,
        attachmentAnchor: PopoverAttachmentAnchor = .rect(.bounds), arrowEdge: Edge? = nil,
        action: @escaping @MainActor @Sendable (Tips.Action) -> Void = { _ in }
    ) -> some View {
        modifier(PopoverTip(tip: tip, isPresented: isPresented, anchor: attachmentAnchor,
                            arrowEdge: arrowEdge, action: action))
    }
}

private struct PopoverTip: ViewModifier {
    let tip: (any Tip)?
    let isPresented: Binding<Bool>?
    let anchor: PopoverAttachmentAnchor
    let arrowEdge: Edge?
    let action: @MainActor @Sendable (Tips.Action) -> Void
    @State private var tracking = TipTracking()

    private var presented: Binding<Bool> {
        Binding {
            tracking.shownID(tip, isPresented) != nil
        } set: { show in
            // Closing it because of the status is not closing it by hand.
            guard !show, tracking.shownID(tip, isPresented) != nil else { return }
            if let isPresented {
                isPresented.wrappedValue = false
            } else {
                tracking.dismissedID = tip?.id
            }
        }
    }

    func body(content: Content) -> some View {
        content
            .popover(isPresented: presented, attachmentAnchor: anchor, arrowEdge: arrowEdge) {
                if let tip {
                    TipContent(tip: AnyTip(erasing: tip), action: action, close: { presented.wrappedValue = false })
                }
            }
            .modifier(TrackTip(tip: tip, isPresented: isPresented, tracking: $tracking))
    }
}
