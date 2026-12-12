// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Lubos Dolezel

import DeveloperToolsSupport
import Foundation

let main = Bundle.main
let other = Bundle(path: "/System/Library/Frameworks/Foundation.framework")!

let image = ImageResource(name: "Artwork", bundle: main)
precondition(image == ImageResource(name: "Artwork", bundle: main))
precondition(image != ImageResource(name: "OtherArtwork", bundle: main))
precondition(image != ImageResource(name: "Artwork", bundle: other))
precondition(Set([image, ImageResource(name: "Artwork", bundle: main)]).count == 1)

let color = ColorResource(name: "Accent", bundle: main)
precondition(color == ColorResource(name: "Accent", bundle: main))
precondition(color != ColorResource(name: "Foreground", bundle: main))
precondition(color != ColorResource(name: "Accent", bundle: other))
precondition(Set([color, ColorResource(name: "Accent", bundle: main)]).count == 1)

print("PASS: DeveloperToolsSupport resource identities")
