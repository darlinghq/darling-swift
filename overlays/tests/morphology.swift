import Foundation

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

func throwsCocoa(_ code: CocoaError.Code, _ body: () throws -> Void) -> Bool {
    do {
        try body()
        return false
    } catch let error as CocoaError {
        return error.code == code
    } catch {
        return false
    }
}

var morphology = Morphology()
check(morphology.grammaticalGender == nil && morphology.partOfSpeech == nil && morphology.number == nil, "empty Morphology")
morphology.grammaticalGender = .feminine
morphology.partOfSpeech = .noun
morphology.number = .pluralFew
check(Morphology.GrammaticalGender.feminine.rawValue == 1 && Morphology.PartOfSpeech.abbreviation.rawValue == 14
      && Morphology.GrammaticalNumber.pluralMany.rawValue == 6, "enum raw values start at 1")

let json = String(decoding: try JSONEncoder().encode(morphology), as: UTF8.self)
check(json.contains("\"grammaticalGender\":\"feminine\"") && json.contains("\"number\":\"few\"") && json.contains("\"partOfSpeech\":\"noun\""),
      "Codable uses string forms (\(json))")
check(try JSONDecoder().decode(Morphology.self, from: Data(json.utf8)) == morphology, "Codable round trip")
check(throwsCocoa(.coderInvalidValue) {
    _ = try JSONDecoder().decode(Morphology.self, from: Data(#"{"grammaticalGender":"other"}"#.utf8))
}, "unknown GrammaticalGender throws coderInvalidValue")
check(throwsCocoa(.coderInvalidValue) {
    _ = try JSONDecoder().decode(Morphology.self, from: Data(#"{"number":"dozen"}"#.utf8))
}, "unknown GrammaticalNumber throws coderInvalidValue")
check(throwsCocoa(.coderInvalidValue) {
    _ = try JSONDecoder().decode(Morphology.self, from: Data(#"{"partOfSpeech":"clause"}"#.utf8))
}, "unknown PartOfSpeech throws coderInvalidValue")

// As on macOS 26.7.3: the primary subtag, up to the first "-" or "_", decides; the rest of the tag is not looked at.
let acceptedTags = ["en", "EN", "en-US", "EN_us", "en-Latn-US", "en-", "en_", "en--US", "en-\u{0301}", "en-a\u{0301}"]
let rejectedTags = ["", "e", "-en", "en\u{0301}", "eng", "fr"]
check(acceptedTags.allSatisfy { Morphology.CustomPronoun.isSupported(forLanguage: $0) && Morphology.CustomPronoun.requiredKeys(forLanguage: $0).count == 5 },
      "English BCP 47 tags are supported")
check(rejectedTags.allSatisfy { !Morphology.CustomPronoun.isSupported(forLanguage: $0) && Morphology.CustomPronoun.requiredKeys(forLanguage: $0).isEmpty },
      "empty, short, other-language and combining-mark primary subtags are rejected")

var pronoun = Morphology.CustomPronoun()
pronoun.subjectForm = "they"
check(throwsCocoa(.keyValueValidation) {
    try morphology.setCustomPronoun(pronoun, forLanguage: "en")
}, "incomplete custom pronoun throws keyValueValidation")
pronoun.objectForm = "them"; pronoun.possessiveForm = "theirs"; pronoun.possessiveAdjectiveForm = "their"; pronoun.reflexiveForm = "themselves"
check(throwsCocoa(.keyValueValidation) {
    try morphology.setCustomPronoun(pronoun, forLanguage: "fr")
}, "unsupported language throws keyValueValidation")
try morphology.setCustomPronoun(pronoun, forLanguage: "en-US")
check(morphology.customPronoun(forLanguage: "EN-us") == pronoun && morphology.customPronoun(forLanguage: "en-US") == pronoun,
      "complete English custom pronoun is stored case-insensitively")

// Decoding keeps the dictionary as written, without validation or lowercasing, as macOS 26.7.3 does:
// customPronoun(forLanguage:) looks up the lowercased language.
let completeJSON = #"{"subjectForm":"they","objectForm":"them","possessiveForm":"theirs","possessiveAdjectiveForm":"their","reflexiveForm":"themselves"}"#
let decodedLower = try JSONDecoder().decode(Morphology.self, from: Data(#"{"customPronouns":{"en":\#(completeJSON)}}"#.utf8))
check(decodedLower.customPronoun(forLanguage: "EN") == pronoun, "decoded customPronouns are found by language")
let decodedMixed = try JSONDecoder().decode(Morphology.self, from: Data(#"{"customPronouns":{"en-US":\#(completeJSON)}}"#.utf8))
check(decodedMixed.customPronoun(forLanguage: "en-US") == nil, "decoded customPronouns keep their keys as written")
let decodedLoose = try? JSONDecoder().decode(Morphology.self, from: Data(#"{"customPronouns":{"fr":\#(completeJSON),"en":{"subjectForm":"they"}}}"#.utf8))
check(decodedLoose != nil, "decoding does not validate customPronouns")

var cleared = morphology
try cleared.setCustomPronoun(nil, forLanguage: "EN-US")
check(cleared.customPronoun(forLanguage: "en-us") == nil, "setCustomPronoun(nil, forLanguage:) clears stored pronoun")

check(InflectionRule(morphology: morphology) == .explicit(morphology), "InflectionRule(morphology:)")
check(String(decoding: try JSONEncoder().encode(InflectionRule.automatic), as: UTF8.self) == "true", "InflectionRule.automatic encodes as true")
check(try JSONDecoder().decode(InflectionRule.self, from: Data("true".utf8)) == .automatic, "InflectionRule.automatic decodes from true")
check(try JSONDecoder().decode(InflectionRule.self, from: try JSONEncoder().encode(InflectionRule.explicit(morphology))) == .explicit(morphology),
      "InflectionRule.explicit round trip")
check((try? JSONDecoder().decode(InflectionRule.self, from: Data("false".utf8))) == nil, "InflectionRule rejects false")

var container = AttributeContainer()
container.morphology = morphology
check(container.morphology == morphology, "AttributeContainer.morphology")
var text = AttributedString("Ada")
text.morphology = morphology
check(text.morphology == morphology && text.runs[\.morphology].count == 1, "AttributedString.morphology")
check(AttributeScopes.FoundationAttributes.MorphologyAttribute.name == "NSMorphology"
      && AttributeScopes.FoundationAttributes.MorphologyAttribute.markdownName == "morphology", "MorphologyAttribute names")

// (A morphology without custom pronouns: macOS 26.7.3 does not carry those through the Objective-C bridge.)
var plain = Morphology()
plain.grammaticalGender = .feminine
plain.partOfSpeech = .noun
plain.number = .pluralFew
var plainText = AttributedString("Ada")
plainText.morphology = plain
let nsText = NSAttributedString(plainText)
check(AttributedString(nsText) == plainText && (try? AttributedString(nsText, including: \.foundation)) == plainText,
      "NSAttributedString round-trips boxed Morphology")
let morphologyKey = NSAttributedString.Key("NSMorphology")
check(AttributeContainer([morphologyKey: "bad" as NSString]).morphology == nil, "unscoped AttributeContainer drops invalid NSMorphology value")
check(throwsCocoa(.coderInvalidValue) {
    _ = try AttributeContainer([morphologyKey: "bad" as NSString], including: \.foundation)
}, "scoped AttributeContainer throws coderInvalidValue on invalid NSMorphology value")

let markdown = try AttributedString(
    markdown: "^[Ada](morphology: {grammaticalGender: 'feminine', partOfSpeech: 'noun', number: 'few'}) wrote",
    options: .init(allowsExtendedAttributes: true)
)
let parsed = markdown.runs[\.morphology].first { String(markdown[$0.1].characters) == "Ada" }?.0
check(parsed == plain, "morphology as a Markdown extended attribute")

let badMarkdown = "^[Ada](morphology: {grammaticalGender: 'invalid'})"
do {
    _ = try AttributedString(markdown: badMarkdown, options: .init(allowsExtendedAttributes: true))
    check(false, "invalid morphology Markdown throws")
} catch let error as CocoaError {
    // (The code differs: macOS 26.7.3 throws coderInvalidValue, this overlay NSFormattingError from the generic Markdown parser.)
    check(error.code == .coderInvalidValue || error.code.rawValue == NSFormattingError, "invalid morphology Markdown throws a CocoaError")
}
let partialMarkdown = try AttributedString(
    markdown: badMarkdown,
    options: .init(allowsExtendedAttributes: true, failurePolicy: .returnPartiallyParsedIfPossible)
)
check(String(partialMarkdown.characters) == "Ada" && partialMarkdown.morphology == nil,
      "returnPartiallyParsedIfPossible preserves plain text on invalid morphology")

print(failures == 0 ? "PASS: morphology" : "\(failures) FAILED")
exit(failures == 0 ? 0 : 1)
