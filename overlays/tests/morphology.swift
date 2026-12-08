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

let acceptedTags = ["en", "EN", "en-US", "EN_us", "en-Latn-US"]
let rejectedTags = ["", "e", "-en", "en-", "en_", "en--US", "en\u{0301}", "en-\u{0301}", "en-a\u{0301}", "eng", "fr"]
check(acceptedTags.allSatisfy { Morphology.CustomPronoun.isSupported(forLanguage: $0) && Morphology.CustomPronoun.requiredKeys(forLanguage: $0).count == 5 },
      "English BCP 47 tags are supported")
check(rejectedTags.allSatisfy { !Morphology.CustomPronoun.isSupported(forLanguage: $0) && Morphology.CustomPronoun.requiredKeys(forLanguage: $0).isEmpty },
      "empty, short, malformed, combining-mark and non-English tags are rejected")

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

let mixedCaseJSON = #"{"grammaticalGender":"feminine","partOfSpeech":"noun","number":"few","customPronouns":{"en-US":{"subjectForm":"they","objectForm":"them","possessiveForm":"theirs","possessiveAdjectiveForm":"their","reflexiveForm":"themselves"}}}"#
let decodedMixed = try JSONDecoder().decode(Morphology.self, from: Data(mixedCaseJSON.utf8))
check(decodedMixed == morphology && decodedMixed.customPronoun(forLanguage: "en-US") == pronoun,
      "Morphology.init(from:) normalizes mixed-case customPronouns keys")
let duplicateCaseJSON = #"{"customPronouns":{"en-US":{"subjectForm":"they","objectForm":"them","possessiveForm":"theirs","possessiveAdjectiveForm":"their","reflexiveForm":"themselves"},"en-us":{"subjectForm":"ze","objectForm":"hir","possessiveForm":"hirs","possessiveAdjectiveForm":"hir","reflexiveForm":"hirself"}}}"#
check(throwsCocoa(.coderInvalidValue) {
    _ = try JSONDecoder().decode(Morphology.self, from: Data(duplicateCaseJSON.utf8))
}, "duplicate case-folded customPronouns keys throw coderInvalidValue")
check(throwsCocoa(.coderInvalidValue) {
    _ = try JSONDecoder().decode(Morphology.self, from: Data(#"{"customPronouns":{"fr":{"subjectForm":"iel","objectForm":"iel","possessiveForm":"iels","possessiveAdjectiveForm":"son","reflexiveForm":"soi"}}}"#.utf8))
}, "unsupported language in decoded customPronouns throws coderInvalidValue")
check(throwsCocoa(.coderInvalidValue) {
    _ = try JSONDecoder().decode(Morphology.self, from: Data(#"{"customPronouns":{"en":{"subjectForm":"they"}}}"#.utf8))
}, "incomplete pronoun in decoded customPronouns throws coderInvalidValue")

var cleared = morphology
try cleared.setCustomPronoun(nil, forLanguage: "EN-US")
check(cleared.customPronoun(forLanguage: "en-us") == nil, "setCustomPronoun(nil, forLanguage:) clears stored pronoun")

check(InflectionRule(morphology: morphology) == .explicit(morphology), "InflectionRule(morphology:)")
check(String(decoding: try JSONEncoder().encode(InflectionRule.automatic), as: UTF8.self) == "true", "InflectionRule.automatic encodes as true")
check(try JSONDecoder().decode(InflectionRule.self, from: Data("true".utf8)) == .automatic, "InflectionRule.automatic decodes from true")
check(try JSONDecoder().decode(InflectionRule.self, from: try JSONEncoder().encode(InflectionRule.explicit(morphology))) == .explicit(morphology),
      "InflectionRule.explicit round trip")
check((try? JSONDecoder().decode(InflectionRule.self, from: Data("false".utf8))) == nil, "InflectionRule rejects false")
check(!InflectionRule.canInflect(language: "en") && !InflectionRule.canInflectPreferredLocalization, "no inflection engine")

var container = AttributeContainer()
container.morphology = morphology
check(container.morphology == morphology, "AttributeContainer.morphology")
var text = AttributedString("Ada")
text.morphology = morphology
check(text.morphology == morphology && text.runs[\.morphology].count == 1, "AttributedString.morphology")
check(AttributeScopes.FoundationAttributes.MorphologyAttribute.name == "NSMorphology"
      && AttributeScopes.FoundationAttributes.MorphologyAttribute.markdownName == "morphology", "MorphologyAttribute names")

let nsText = NSAttributedString(text)
check(AttributedString(nsText) == text && (try? AttributedString(nsText, including: \.foundation)) == text,
      "NSAttributedString round-trips boxed Morphology")
let morphologyKey = NSAttributedString.Key("NSMorphology")
check(AttributeContainer([morphologyKey: "bad" as NSString]).morphology == nil, "unscoped AttributeContainer drops invalid NSMorphology value")
check(throwsCocoa(.coderInvalidValue) {
    _ = try AttributeContainer([morphologyKey: "bad" as NSString], including: \.foundation)
}, "scoped AttributeContainer throws coderInvalidValue on invalid NSMorphology value")

let markdown = try AttributedString(
    markdown: "^[Ada](morphology: {grammaticalGender: 'feminine', partOfSpeech: 'noun', number: 'few', customPronouns: {'en-US': {subjectForm: 'they', objectForm: 'them', possessiveForm: 'theirs', possessiveAdjectiveForm: 'their', reflexiveForm: 'themselves'}}}) wrote",
    options: .init(allowsExtendedAttributes: true)
)
let parsed = markdown.runs[\.morphology].first { String(markdown[$0.1].characters) == "Ada" }?.0
check(parsed == morphology && parsed?.customPronoun(forLanguage: "en-US") == pronoun, "morphology as a Markdown extended attribute")

let badMarkdown = "^[Ada](morphology: {grammaticalGender: 'invalid'})"
do {
    _ = try AttributedString(markdown: badMarkdown, options: .init(allowsExtendedAttributes: true))
    check(false, "invalid morphology Markdown throws")
} catch let error as CocoaError {
    check(error.code.rawValue == NSFormattingError, "invalid morphology Markdown throws NSFormattingError")
}
let partialMarkdown = try AttributedString(
    markdown: badMarkdown,
    options: .init(allowsExtendedAttributes: true, failurePolicy: .returnPartiallyParsedIfPossible)
)
check(String(partialMarkdown.characters) == "Ada" && partialMarkdown.morphology == nil,
      "returnPartiallyParsedIfPossible preserves plain text on invalid morphology")

print(failures == 0 ? "PASS: morphology" : "\(failures) FAILED")
exit(failures == 0 ? 0 : 1)
