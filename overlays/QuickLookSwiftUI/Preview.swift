// SPDX-License-Identifier: GPL-3.0-or-later

import AppKit
import Foundation
import QuickLookUI
import SwiftUI

extension View {
    @available(macOS 12.0, *)
    public nonisolated func quickLookPreview<Items: RandomAccessCollection>(
        _ selection: Binding<Items.Element?>, in items: Items
    ) -> some View where Items.Element == URL {
        background(PreviewPresentation(selection: selection, items: Array(items)))
    }
}

private struct PreviewPresentation: NSViewRepresentable {
    nonisolated let selection: Binding<URL?>
    nonisolated let items: [URL]

    nonisolated init(selection: Binding<URL?>, items: [URL]) {
        self.selection = selection
        self.items = items
    }

    func makeNSView(context: Context) -> NSView { NSView() }

    func makeCoordinator() -> PreviewCoordinator { PreviewCoordinator() }

    func updateNSView(_ view: NSView, context: Context) {
        context.coordinator.update(selection: selection, items: items)
    }

    static func dismantleNSView(_ view: NSView, coordinator: PreviewCoordinator) {
        coordinator.dismiss()
    }
}

@MainActor
private final class PreviewCoordinator: NSObject, @preconcurrency QLPreviewPanelDataSource {
    private var panel: PreviewPanel?
    private var selection: Binding<URL?>?
    private var items: [URL] = []

    func update(selection: Binding<URL?>, items: [URL]) {
        self.selection = selection
        guard let url = selection.wrappedValue, let index = items.firstIndex(of: url) else {
            dismiss()
            return
        }

        let preview = panel ?? makePanel()
        if self.items != items {
            self.items = items
            preview.reloadData()
        }
        preview.currentPreviewItemIndex = index
        preview.title = url.lastPathComponent
        if !preview.isVisible {
            preview.center()
            preview.makeKeyAndOrderFront(nil)
        }
    }

    func dismiss() {
        panel?.orderOut(nil)
        (panel?.contentView as? QLPreviewView)?.close()
        panel = nil
        items = []
    }

    func numberOfPreviewItems(in panel: QLPreviewPanel!) -> Int {
        items.count
    }

    func previewPanel(_ panel: QLPreviewPanel!, previewItemAt index: Int) -> (any QLPreviewItem)! {
        items[index] as NSURL
    }

    private func makePanel() -> PreviewPanel {
        let preview = PreviewPanel(
            contentRect: NSRect(x: 0, y: 0, width: 640, height: 480),
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered,
            defer: true
        )
        preview.isReleasedWhenClosed = false
        preview.contentView = QLPreviewView(frame: preview.contentView?.bounds ?? .zero)
        preview.dataSource = self
        preview.navigate = { [weak self] offset in
            guard let self, let panel = self.panel else { return }
            let index = panel.currentPreviewItemIndex + offset
            if self.items.indices.contains(index) {
                self.selection?.wrappedValue = self.items[index]
            }
        }
        preview.didClose = { [weak self] in
            self?.selection?.wrappedValue = nil
            self?.dismiss()
        }
        panel = preview
        return preview
    }
}

private final class PreviewPanel: QLPreviewPanel {
    var navigate: ((Int) -> Void)?
    var didClose: (() -> Void)?

    override func keyDown(with event: NSEvent) {
        switch event.charactersIgnoringModifiers?.utf16.first {
        case UInt16(NSLeftArrowFunctionKey): navigate?(-1)
        case UInt16(NSRightArrowFunctionKey): navigate?(1)
        case 0x1b: close()
        default: super.keyDown(with: event)
        }
    }

    override func close() {
        super.close()
        didClose?()
    }
}
