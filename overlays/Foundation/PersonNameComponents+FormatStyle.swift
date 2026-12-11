// Written for Darling from the public documentation of PersonNameComponents.FormatStyle and of
// NSPersonNameComponentsFormatter (the four styles and their examples). Darling's Foundation has no
// NSPersonNameComponentsFormatter, so the formatting is done here; no Apple code or binary was consulted.
// Approximations: the name order and separator of a locale are chosen by its language only (family name first with
// no separator for Chinese, Japanese and Korean, given name first with a space otherwise), and the phonetic
// representation is ignored.

@available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
extension PersonNameComponents {
    public struct FormatStyle: Codable, Hashable, Sendable {
        public enum Style: Int, Codable, Sendable {
            case short
            case medium
            case long
            case abbreviated
        }

        public var style: Style
        public var locale: Locale

        public init(style: Style = .medium, locale: Locale = .autoupdatingCurrent) {
            self.style = style
            self.locale = locale
        }

        public func locale(_ locale: Locale) -> Self {
            var new = self
            new.locale = locale
            return new
        }
    }

    public func formatted() -> String {
        FormatStyle().format(self)
    }

    public func formatted<S: Foundation.FormatStyle>(_ style: S) -> S.FormatOutput where S.FormatInput == PersonNameComponents {
        style.format(self)
    }

    /// Splits a full name on white space: leading words ending in a period are the prefix, trailing ones that are a
    /// known generational or academic suffix are the suffix, the first remaining word is the given name, the last
    /// the family name and those between them the middle name. Throws `CocoaError.formatting` for an empty string.
    public init(_ string: String) throws {
        var words = string.split(whereSeparator: { $0.isWhitespace }).map(String.init)
        guard !words.isEmpty else {
            throw CocoaError(.formatting)
        }
        self.init()
        var prefix: [String] = []
        while words.count > 1, words[0].hasSuffix(".") {
            prefix.append(words.removeFirst())
        }
        var suffix: [String] = []
        while words.count > 1, PersonNameComponents._isSuffix(words[words.count - 1]) {
            suffix.insert(words.removeLast(), at: 0)
        }
        namePrefix = prefix.isEmpty ? nil : prefix.joined(separator: " ")
        nameSuffix = suffix.isEmpty ? nil : suffix.joined(separator: " ")
        givenName = words[0]
        if words.count > 1 {
            familyName = words[words.count - 1]
        }
        if words.count > 2 {
            middleName = words[1..<(words.count - 1)].joined(separator: " ")
        }
    }

    private static func _isSuffix(_ word: String) -> Bool {
        let known: Set<String> = ["jr", "sr", "ii", "iii", "iv", "esq", "phd", "md", "dds", "cpa"]
        return known.contains(word.lowercased().filter { $0 != "." && $0 != "," })
    }
}

@available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
extension PersonNameComponents.FormatStyle: Foundation.FormatStyle {
    public func format(_ value: PersonNameComponents) -> String {
        func present(_ part: String?) -> String? {
            guard let part, !part.isEmpty else { return nil }
            return part
        }
        let given = present(value.givenName)
        let middle = present(value.middleName)
        let family = present(value.familyName)
        let familyFirst = ["zh", "ja", "ko"].contains(locale.language.languageCode?.identifier ?? "")
        let separator = familyFirst ? "" : " "

        func ordered(_ given: [String?], _ family: String?) -> [String] {
            (familyFirst ? [family] + given : given + [family]).compactMap { $0 }
        }

        switch style {
        case .short:
            return present(value.nickname) ?? given ?? family ?? ""
        case .medium:
            return ordered([present(value.nickname) ?? given], family).joined(separator: separator)
        case .long:
            let words = ordered([given, middle], family)
            return ([present(value.namePrefix)].compactMap { $0 } + words + [present(value.nameSuffix)].compactMap { $0 })
                .joined(separator: separator)
        case .abbreviated:
            let initials = ordered([given], family).compactMap { $0.first.map { String($0).uppercased() } }
            return initials.joined()
        }
    }
}

@available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
extension Foundation.FormatStyle where Self == PersonNameComponents.FormatStyle {
    public static func name(style: PersonNameComponents.FormatStyle.Style) -> PersonNameComponents.FormatStyle {
        PersonNameComponents.FormatStyle(style: style)
    }
}
