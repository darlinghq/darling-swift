// SPDX-License-Identifier: GPL-3.0-or-later

import AppKit
import SwiftUI

@MainActor
public final class TipNSPopover: NSPopover {
    public override var contentSize: NSSize {
        get { super.contentSize }
        set { super.contentSize = newValue }
    }

    @preconcurrency public required init(_ tip: some Tip, delegate: (any NSPopoverDelegate)? = nil,
                         actionHandler: @escaping @MainActor @Sendable (Tips.Action) -> Void = { _ in }) {
        super.init()
        self.delegate = delegate
        behavior = .transient
        contentViewController = NSHostingController(rootView: TipContent(tip: AnyTip(erasing: tip), action: actionHandler))
        contentSize = NSSize(width: 300, height: 160)
    }

    public required init?(coder: NSCoder) {
        super.init(coder: coder)
    }
}

private struct TipContent: View {
    let tip: AnyTip
    let action: @MainActor @Sendable (Tips.Action) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let image = tip.image { image }
            tip.title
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
