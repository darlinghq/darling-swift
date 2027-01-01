// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Lubos Dolezel

// The library and preview types: a LibraryContentProvider, a PreviewRegistry conformance and the preview traits.
import CoreGraphics
import DeveloperToolsSupport

var evaluated = false
func snippet() -> Int {
    evaluated = true
    return 1
}

struct Views: LibraryContentProvider {
    var views: [LibraryItem] {
        LibraryItem(snippet(), title: "First", category: .control)
        [LibraryItem("second", visible: false, category: .effect), LibraryItem("third", category: .layout)]
    }

    func modifiers(base: Int) -> [LibraryItem] {
        LibraryItem(base + 1, matchingSignature: "one")
    }
}

struct NoContent: LibraryContentProvider {}

struct Registry: PreviewRegistry {
    static var fileID: String { "Tests/previews.swift" }
    static var line: Int { 1 }
    static var column: Int { 1 }
    @MainActor static func makePreview() throws -> Preview { throw PreviewUnavailable() }
}

@PreviewBodyBuilder<Int> func body() -> Int { 2 }
@PreviewMacroBodyBuilder<Int> func macroBody() -> Int { 3 }

precondition(Views().views.count == 3)
precondition(Views().modifiers(base: 1).count == 1)
precondition(NoContent().views.isEmpty && NoContent().modifiers(base: 0).isEmpty)
precondition(!evaluated)
precondition(body() == 2 && macroBody() == 3)

MainActor.assumeIsolated {
    do {
        _ = try Registry.makePreview()
        preconditionFailure("makePreview did not throw")
    } catch {
        precondition(error is PreviewUnavailable)
    }
    _ = Registry.preview

    let traits: [PreviewTrait<Preview.ViewTraits>] = [
        .defaultLayout, .sizeThatFitsLayout, .fixedLayout(width: 320, height: 480), .portrait, .landscapeLeft,
        .landscapeRight, .portraitUpsideDown, .assistiveAccess,
    ]
    _ = PreviewTrait(.portrait, .sizeThatFitsLayout)
    precondition(traits.count == 8)
}

print("PASS: DeveloperToolsSupport previews")
