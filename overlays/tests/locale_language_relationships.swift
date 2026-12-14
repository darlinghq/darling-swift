// Copyright (c) 2026 Lubos Dolezel
// SPDX-License-Identifier: Apache-2.0 WITH Swift-exception

import Foundation

typealias Language = Locale.Language

let english = Language(identifier: "en")
let american = Language(identifier: "en-US")
let british = Language(identifier: "en-GB")
let simplified = Language(identifier: "zh-Hans-CN")
let traditional = Language(identifier: "zh-Hant-TW")

let checks: [(String, Bool)] = [
    ("US English matches a language-only identifier", english.isEquivalent(to: american)),
    ("UK English has a distinct region", !english.isEquivalent(to: british)),
    ("an explicit default script and region are equivalent", english.isEquivalent(to: Language(identifier: "en-Latn-US"))),
    ("different scripts stay distinct", !simplified.isEquivalent(to: traditional)),
    ("US English minimizes to the language", american.minimalIdentifier == "en"),
    ("traditional Chinese minimizes without losing its region", traditional.minimalIdentifier == "zh-TW"),
    ("an empty language stays empty when minimized", Language(identifier: "").minimalIdentifier.isEmpty),
    ("US English falls back to English", american.parent?.minimalIdentifier == "en"),
    ("Mexican Spanish falls back to Latin American Spanish", Language(identifier: "es-MX").parent?.minimalIdentifier == "es-419"),
    ("the fallback root stays the root", Language(identifier: "root").parent?.minimalIdentifier == "root"),
]

for (description, passed) in checks {
    print(passed ? "PASS" : "FAIL", description)
}
exit(checks.allSatisfy { $0.1 } ? 0 : 1)
