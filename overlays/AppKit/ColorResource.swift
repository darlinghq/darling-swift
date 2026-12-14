// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Lubos Dolezel

import AppKit
@_spi(Darling) import DeveloperToolsSupport

@available(macOS 14.0, *)
extension NSColor {
    public convenience init(resource: ColorResource) {
        // A missing resource traps in the nonfailable initializer on macOS 26.7.3.
        self.init(named: NSColor.Name(resource.name), bundle: resource.bundle)!
    }
}
