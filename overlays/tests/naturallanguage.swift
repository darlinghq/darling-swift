// Copyright (C) 2026 Lubos Dolezel
//
// The Swift API of NaturalLanguage (public SDK declarations): String.Index based tokenization, token ranges of an
// NLTagger and the language hints of NLLanguageRecognizer. The expectations hold on macOS as well.
import Foundation
import NaturalLanguage

var failures = 0
func check(_ condition: Bool, _ message: String) {
    if !condition { print("FAIL: \(message)"); failures += 1 }
}

let text = "Hello, big world. Bye!"

// NLTokenizer
let tokenizer = NLTokenizer(unit: .word)
tokenizer.string = text
let words = tokenizer.tokens(for: text.startIndex..<text.endIndex).map { String(text[$0]) }
check(words == ["Hello", "big", "world", "Bye"], "word tokens: \(words)")
let bigIndex = text.index(text.startIndex, offsetBy: 8)
check(String(text[tokenizer.tokenRange(at: bigIndex)]) == "big", "token range at an index")
var visited = 0
tokenizer.enumerateTokens(in: text.startIndex..<text.endIndex) { _, _ in visited += 1; return visited < 2 }
check(visited == 2, "enumeration stops when the block returns false (\(visited))")
let sentences = NLTokenizer(unit: .sentence)
sentences.string = text
let sentenceTokens = sentences.tokens(for: text.startIndex..<text.endIndex).map { String(text[$0]) }
check(sentenceTokens == ["Hello, big world. ", "Bye!"], "sentence tokens: \(sentenceTokens)")

// A range that starts after a character outside the BMP is converted with UTF-16 offsets.
let emoji = "\u{1F600} one two"
let emojiTokenizer = NLTokenizer(unit: .word)
emojiTokenizer.string = emoji
let emojiWords = emojiTokenizer.tokens(for: emoji.startIndex..<emoji.endIndex).map { String(emoji[$0]) }
check(emojiWords.suffix(2) == ["one", "two"], "word tokens after a surrogate pair: \(emojiWords)")

// NLTagger: token ranges (tag enumeration and language detection are not part of this test: Darling's framework does not implement them yet)
let tagger = NLTagger(tagSchemes: [.lexicalClass])
tagger.string = text
check(String(text[tagger.tokenRange(at: bigIndex, unit: .word)]) == "big", "tagger token range")
tagger.setLanguage(.english, range: text.startIndex..<text.endIndex)

// NLLanguageRecognizer
let recognizer = NLLanguageRecognizer()
recognizer.languageHints = [.english: 0.8]
check(recognizer.languageHints[.english] == 0.8, "language hints round trip")
if failures == 0 { print("PASS: naturallanguage") }
exit(failures == 0 ? 0 : 1)
