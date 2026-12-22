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
    @State private var eligibleID: String?
    // Closed by the user or invalidated, for this view only.
    @State private var dismissedID: String?
    @State private var presentation = Presentation()

    private var shownID: String? {
        guard let id = tip?.id, eligibleID == id, dismissedID != id, isPresented?.wrappedValue != false else {
            return nil
        }
        return id
    }

    private var presented: Binding<Bool> {
        Binding {
            shownID != nil
        } set: { show in
            guard !show else { return }
            if let isPresented {
                isPresented.wrappedValue = false
            } else {
                dismissedID = tip?.id
            }
        }
    }

    func body(content: Content) -> some View {
        content
            .popover(isPresented: presented, attachmentAnchor: anchor, arrowEdge: arrowEdge) {
                if let tip {
                    TipContent(tip: AnyTip(erasing: tip), action: action) { presented.wrappedValue = false }
                }
            }
            .onAppear { presentation.show(shownID) }
            .onChange(of: shownID) { presentation.show(shownID) }
            .onDisappear {
                presentation.show(nil)
                eligibleID = nil
            }
            .task(id: tip?.id) {
                guard let tip else { return }
                let id = tip.id
                for await status in tip.statusUpdates {
                    // A cancelled stream still delivers what it has buffered.
                    guard !Task.isCancelled else { return }
                    if case .invalidated = status, eligibleID == id { dismissedID = id }
                    if status == .available, eligibleID != id, dismissedID != id { isPresented?.wrappedValue = true }
                    eligibleID = status == .available ? id : nil
                }
            }
    }
}
