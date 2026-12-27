// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI

/// Whether a view that presents a tip shows it.
struct TipTracking {
    var eligibleID: String?
    // Closed by the user or invalidated, for this view only, until the tip is pending again.
    var dismissedID: String?
    let presentation = Presentation()

    @MainActor func shownID(_ tip: (any Tip)?, _ isPresented: Binding<Bool>?) -> String? {
        guard let id = tip?.id, eligibleID == id, dismissedID != id, isPresented?.wrappedValue != false else {
            return nil
        }
        return id
    }
}

/// Follows the status of the tip and counts its displays.
struct TrackTip: ViewModifier {
    let tip: (any Tip)?
    let isPresented: Binding<Bool>?
    @Binding var tracking: TipTracking

    func body(content: Content) -> some View {
        let shownID = tracking.shownID(tip, isPresented)
        content
            .onAppear { tracking.presentation.show(shownID) }
            .onChange(of: shownID) { tracking.presentation.show(shownID) }
            .onDisappear {
                tracking.presentation.show(nil)
                tracking.eligibleID = nil
            }
            .task(id: tip?.id) {
                guard let tip else { return }
                let id = tip.id
                for await status in tip.statusUpdates {
                    // A cancelled stream still delivers what it has buffered.
                    guard !Task.isCancelled else { return }
                    if case .invalidated = status, tracking.eligibleID == id { tracking.dismissedID = id }
                    if status == .pending, tracking.dismissedID == id { tracking.dismissedID = nil }
                    if status == .available, tracking.eligibleID != id, tracking.dismissedID != id {
                        isPresented?.wrappedValue = true
                    }
                    tracking.eligibleID = status == .available ? id : nil
                }
            }
    }
}
