import Foundation

@inline(never)
func transform<Text: StringProtocol>(_ text: Text, _ transform: StringTransform, reverse: Bool) -> String? {
    return text.applyingTransform(transform, reverse: reverse)
}

func verify(_ input: String, _ operation: StringTransform, reverse: Bool, expected: String?) {
    let source = "‼️" + input + "🌟"
    let substring = source.dropFirst().dropLast()
    precondition(substring.startIndex != source.startIndex)
    let ns = input as NSString
    precondition(ns.applyingTransform(operation, reverse: reverse) == expected)
    precondition(transform(input, operation, reverse: reverse) == expected)
    precondition(transform(substring, operation, reverse: reverse) == expected)
}

verify("café", .stripDiacritics, reverse: false, expected: "cafe")
verify("カタカナ", .hiraganaToKatakana, reverse: true, expected: "かたかな")
verify("かたかな", .hiraganaToKatakana, reverse: false, expected: "カタカナ")
verify("", .hiraganaToKatakana, reverse: false, expected: "")
verify("test", StringTransform(rawValue: "Darling-No-Such-Transform"), reverse: false, expected: nil)
verify("test", StringTransform(rawValue: "Darling-No-Such-Transform"), reverse: true, expected: nil)
print("PASS NSString, String and Substring transforms")
