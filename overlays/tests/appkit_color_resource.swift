// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Lubos Dolezel

import AppKit
import DeveloperToolsSupport
import Foundation

// Each fixture bundle contains a color named "Shared" with its own sRGB components.
precondition(CommandLine.arguments.count == 3)
let light = Bundle(path: CommandLine.arguments[1])!
let dark = Bundle(path: CommandLine.arguments[2])!

for (bundle, expectedRed) in [(light, 0.25), (dark, 0.75)] {
    let resource = ColorResource(name: "Shared", bundle: bundle)
    let fromResource = NSColor(resource: resource).usingColorSpace(.sRGB)!
    let fromName = NSColor(named: "Shared", bundle: bundle)!.usingColorSpace(.sRGB)!
    precondition(abs(fromResource.redComponent - expectedRed) < 0.005)
    precondition(abs(fromResource.redComponent - fromName.redComponent) < 0.001)
    precondition(abs(fromResource.greenComponent - fromName.greenComponent) < 0.001)
    precondition(abs(fromResource.blueComponent - fromName.blueComponent) < 0.001)
    precondition(abs(fromResource.alphaComponent - fromName.alphaComponent) < 0.001)
}

print("PASS: NSColor(resource:) resolves the named color in its own bundle")
