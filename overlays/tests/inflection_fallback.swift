// Copyright (C) 2026 Lubos Dolezel.
import Foundation

typealias Key = AttributeScopes.FoundationAttributes.InflectionRuleAttribute

func check(_ condition: @autoclosure () -> Bool, _ message: String) {
    if !condition() {
        fatalError(message)
    }
}

func wordRange(_ text: AttributedString, length: Int) -> Range<AttributedString.Index> {
    let characters = text.characters
    let start = characters.index(characters.startIndex, offsetBy: 7)
    return start..<characters.index(start, offsetBy: length)
}

check(!InflectionRule.canInflect(language: "zxx"), "test locale must be unsupported")
check(Key.name == "NSInflect" && Key.markdownName == "inflect", "inflection key names")
check(AttributedString("Hello").inflected() == AttributedString("Hello"), "plain text is unchanged")

var source = AttributedString("before Ada after")
let word = wordRange(source, length: 3)
source[word].languageIdentifier = "zxx"
source[word].inflect = .automatic
source[word].link = URL(string: "https://source.invalid/")
var morphology = Morphology()
morphology.number = .plural
source[word].morphology = morphology

let unchanged = source.inflected()
let unchangedWord = wordRange(unchanged, length: 3)
check(String(unchanged.characters) == "before Ada after", "keep text without an alternative")
check(unchanged[unchangedWord].inflect == nil, "consume the rule")
check(unchanged[unchangedWord].link == source[word].link, "keep unrelated attributes")

var replacement = AttributedString("everyone")
replacement.link = URL(string: "https://example.invalid/")
source[word].inflectionAlternative = replacement

for removeRule in [false, true] {
    if removeRule { source[word].inflect = nil }
    let expanded = source.inflected()
    let replaced = wordRange(expanded, length: 8)
    check(String(expanded.characters) == "before everyone after", "use the replacement without a grammar service")
    check(expanded[replaced].link == replacement.link, "preserve explicit replacement attributes")
    check(expanded[replaced].languageIdentifier == "zxx" && expanded[replaced].morphology == morphology,
          "inherit source language and morphology")
    check(expanded[replaced].inflect == nil && expanded[replaced].inflectionAlternative == nil,
          "consume fallback attributes")
}
print("PASS inflection keys and attributed replacements for unsupported languages")
