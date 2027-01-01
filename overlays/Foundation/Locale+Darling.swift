//===----------------------------------------------------------------------===//
//
// This source file is part of the Swift.org open source project
//
// Copyright (c) 2021 Apple Inc. and the Swift project authors
// Licensed under Apache License v2.0 with Runtime Library Exception
//
// See https://swift.org/LICENSE.txt for license information
// See https://swift.org/CONTRIBUTORS.txt for the list of Swift project authors
//
//===----------------------------------------------------------------------===//

// Darling reimplementation of the accessors that reach the Locale.Language, Locale.Region, Locale.Variant and
// Locale.Currency types vendored from swift-foundation's Locale+Components.swift and Locale+Language.swift.
//
// Upstream implements them in FoundationInternationalization (Locale+Components_ICU.swift and the _Locale
// protocol), reading the components straight out of ICU. This overlay's Locale is the Swift 5.4 SDK
// overlay's wrapper around NSLocale, so the components come from NSLocale instead: Darling's CoreFoundation
// backs the NSLocale* keys with its own ICU-backed CFLocale, which is the same data upstream reads.
//
// Nothing here invents a value. Each accessor returns nil exactly where NSLocale has no component to give.

@_exported import Foundation // Clang module
internal import _FoundationICU

@available(macOS 13, iOS 16, tvOS 16, watchOS 9, *)
extension Locale {
    /// Returns the language of the locale.
    public var language: Language {
        return Language(
            languageCode: languageCode.map { Locale.LanguageCode($0) },
            script: scriptCode.map { Locale.Script($0) },
            region: regionCode.map { Locale.Region($0) })
    }

    /// Returns the region of the locale, or nil if it has none.
    ///
    /// Reads NSLocaleCountryCode, so an `rg` override in the identifier is honoured only as far as Darling's
    /// CFLocale honours it. Upstream distinguishes `Locale.region` from `Locale.language.region` on that key.
    public var region: Region? {
        return regionCode.map { Region($0) }
    }

    /// Returns the variant of the locale, or nil if it has none.
    public var variant: Variant? {
        return variantCode.map { Variant($0) }
    }

    /// Returns the currency of the locale, or nil if it has none.
    public var currency: Currency? {
        return currencyCode.map { Currency($0) }
    }
}

// Locale.Language.languageCode, Locale.Language.script and Locale.LanguageCode.isoLanguageCodes come from
// swift-foundation's Locale+Components_ICU.swift, which this overlay compiles.

// The accessors below are ported from swift-foundation's
// FoundationInternationalization/Locale/Locale+Components_ICU.swift and Locale_ICU.swift, and call
// Darling's ICU 66 (libicucore) through `_FoundationICU` exactly as upstream does.

/// Runs an ICU "fill a char buffer" call, returning nil on failure or an empty result.
private func _icuString(_ body: (UnsafeMutablePointer<CChar>, Int32, inout UErrorCode) -> Int32) -> String? {
    let capacity = Int(ULOC_FULLNAME_CAPACITY) + 1
    return withUnsafeTemporaryAllocation(of: CChar.self, capacity: capacity) { buffer -> String? in
        var status = U_ZERO_ERROR
        let length = body(buffer.baseAddress!, Int32(capacity - 1), &status)
        guard status.rawValue <= U_ZERO_ERROR.rawValue, length > 0 else { return nil }
        buffer[Int(length)] = 0
        return String(cString: buffer.baseAddress!)
    }
}

private func _languageDirection(_ layoutType: ULayoutType) -> Locale.LanguageDirection {
    switch layoutType {
    case ULOC_LAYOUT_LTR: return .leftToRight
    case ULOC_LAYOUT_RTL: return .rightToLeft
    case ULOC_LAYOUT_TTB: return .topToBottom
    case ULOC_LAYOUT_BTT: return .bottomToTop
    default: return .unknown
    }
}

@available(macOS 13, iOS 16, tvOS 16, watchOS 9, *)
extension Locale {
    /// The syntaxes of a locale identifier that `identifier(_:)` converts to.
    public enum IdentifierType : Sendable {
        /// ICU syntax, canonicalized: `en_US@calendar=buddhist`.
        case icu
        /// BCP 47 language tag: `en-US-u-ca-buddhist`.
        case bcp47
        /// CLDR syntax, the language tag with underscores: `en_US_u_ca_buddhist`.
        case cldr
    }

    /// The identifier of the locale in the syntax of `type`.
    ///
    /// As in swift-foundation: `.icu` is ICU's canonical form of the identifier (so `en-US` gives `en_US`), `.bcp47` is
    /// `uloc_toLanguageTag` (non-strict), `.cldr` is that tag with `-` replaced by `_` and a lone `und` replaced by `root`
    /// (the Unicode BCP 47 to CLDR identifier conversion). An identifier ICU cannot convert is returned as it is. The
    /// results were compared with macOS 26 for plain, script, keyword, POSIX and empty identifiers.
    public func identifier(_ type: IdentifierType) -> String {
        func languageTag() -> String? {
            _icuString { uloc_toLanguageTag(identifier, $0, $1, 0, &$2) }
        }
        switch type {
        case .icu:
            return _icuString { ualoc_canonicalForm(identifier, $0, $1, &$2) } ?? identifier
        case .bcp47:
            return languageTag() ?? identifier
        case .cldr:
            guard let tag = languageTag() else { return identifier }
            return tag == "und" ? "root" : tag.replacingOccurrences(of: "-", with: "_")
        }
    }

    /// The identifier `string` has in the syntax of `type`; the same as `Locale(identifier: string).identifier(type)`.
    public static func identifier(_ type: IdentifierType, from string: String) -> String {
        Locale(identifier: string).identifier(type)
    }
}

@available(macOS 13, iOS 16, tvOS 16, watchOS 9, *)
extension Locale {
    /// The numbering system of the locale: the `numbers` keyword if the identifier has one,
    /// otherwise the locale's default, `latn` if ICU cannot tell.
    public var numberingSystem: Locale.NumberingSystem {
        var status = U_ZERO_ERROR
        guard let system = unumsys_open(identifier, &status) else { return .latn }
        defer { unumsys_close(system) }
        guard status.rawValue <= U_ZERO_ERROR.rawValue, let name = unumsys_getName(system) else { return .latn }
        return Locale.NumberingSystem(String(cString: name))
    }
}


// What swift-foundation's Locale+Components_ICU.swift reads from Locale.
extension Locale {
    /// The measurement system the user chose in preferences, if it differs from the locale's own. Darling has no such
    /// preference, so it is always nil.
    package var forceMeasurementSystem: Locale.MeasurementSystem? { nil }

    package var _calendarIdentifier: Calendar.Identifier { calendar.identifier }

    /// The hour cycle the user chose in preferences, if it differs from the locale's own. Darling has no such
    /// preference, so it is always nil.
    package var forceHourCycle: Locale.HourCycle? { nil }
}

// Ported from swift-foundation's FoundationInternationalization/Locale/Locale_ICU.swift (helpers around ICU keywords).
extension Locale {
    internal static func legacyKey(forKey key: String) -> ICULegacyKey? {
        let legacyKey: String
        switch key {
        case "calendar", "colalternate", "colbackwards", "colcasefirst", "colcaselevel", "colhiraganaquaternary", "collation", "colnormalization", "colnumeric", "colreorder", "colstrength", "currency", "hours", "measure", "numbers", "timezone", "variabletop", "cf", "d0", "dx", "em", "fw", "h0", "i0", "k0", "kv", "lb", "lw", "m0", "rg", "s0", "sd", "ss", "t0", "va", "x0":
            legacyKey = key
        case "ca": legacyKey = "calendar"
        case "ka": legacyKey = "colalternate"
        case "kb": legacyKey = "colbackwards"
        case "kf": legacyKey = "colcasefirst"
        case "kc": legacyKey = "colcaselevel"
        case "kh": legacyKey = "colhiraganaquaternary"
        case "co": legacyKey = "collation"
        case "kk": legacyKey = "colnormalization"
        case "kn": legacyKey = "colnumeric"
        case "kr": legacyKey = "colreorder"
        case "ks": legacyKey = "colstrength"
        case "cu": legacyKey = "currency"
        case "hc": legacyKey = "hours"
        case "ms": legacyKey = "measure"
        case "nu": legacyKey = "numbers"
        case "tz": legacyKey = "timezone"
        case "vt": legacyKey = "variabletop"
        default:
            guard let ulocLegacyKey = _withStringAsCString(key, { uloc_toLegacyKey($0) }) else { return nil }
            legacyKey = ulocLegacyKey
        }
        return ICULegacyKey(legacyKey)
    }

    internal static func keywordValue(identifier: String, key: String) -> String? {
        // ULOC_KEYWORD_AND_VALUES_CAPACITY does not include null-termination.
        return _withFixedCharBuffer(size: ULOC_KEYWORD_AND_VALUES_CAPACITY + 1) { buffer, size, status in
            return uloc_getKeywordValue(identifier, key, buffer, size, &status)
        }
    }

    internal static func keywordValue(identifier: String, key: ICULegacyKey) -> String? {
        return keywordValue(identifier: identifier, key: key.key)
    }
}

extension Calendar.Identifier {
    // Accepts the CLDR identifier (and Apple's coding string), as upstream's init(identifierString:) does.
    package init?(identifierString id: String) {
        for candidate in Calendar._allIdentifiers where candidate.cldrIdentifier == id || Calendar._names(candidate).apple == id {
            self = candidate
            return
        }
        return nil
    }
}

// Locale members of swift-foundation's Locale.swift that this overlay's NSLocale-backed Locale lacks. They read the
// identifier's keywords as upstream does, or the calendar of the locale.
extension Locale {
    /// Creates a `Locale` with the specified locale components.
    @available(macOS 13, iOS 16, tvOS 16, watchOS 9, *)
    public init(components: Locale.Components) {
        self.init(identifier: components.icuIdentifier)
    }

    /// Creates a `Locale` with the specified language components.
    @available(macOS 13, iOS 16, tvOS 16, watchOS 9, *)
    public init(languageComponents: Locale.Language.Components) {
        self.init(identifier: languageComponents.identifier)
    }

    @available(macOS 13, iOS 16, tvOS 16, watchOS 9, *)
    public init(languageCode: LanguageCode? = nil, script: Script? = nil, languageRegion: Region? = nil) {
        self.init(components: Components(languageCode: languageCode, script: script, languageRegion: languageRegion))
    }

    /// The first day of the week of the locale's calendar.
    @available(macOS 13, iOS 16, tvOS 16, watchOS 9, *)
    public var firstDayOfWeek: Weekday {
        if let value = Locale.keywordValue(identifier: identifier, key: Locale.Weekday.legacyKeywordKey),
           let weekday = Weekday(rawValue: value) {
            return weekday
        }
        return Weekday.weekdays[(calendar.firstWeekday - 1) % 7]
    }

    /// The time zone specified in the identifier, if any.
    @available(macOS 13, iOS 16, tvOS 16, watchOS 9, *)
    public var timeZone: TimeZone? {
        Locale.keywordValue(identifier: identifier, key: TimeZone.legacyKeywordKey).flatMap { TimeZone(identifier: $0) }
    }

    /// The subdivision specified in the identifier, if any.
    @available(macOS 13, iOS 16, tvOS 16, watchOS 9, *)
    public var subdivision: Subdivision? {
        Locale.keywordValue(identifier: identifier, key: Locale.Subdivision.legacyKeywordKey).map { Subdivision($0) }
    }

    /// The measurement system used by the locale.
    @available(macOS 13, iOS 16, tvOS 16, watchOS 9, *)
    public var measurementSystem: MeasurementSystem {
        let icuID = identifier(.icu)
        if let value = Locale.keywordValue(identifier: icuID, key: MeasurementSystem.legacyKeywordKey) {
            if value.lowercased() == "imperial" {
                return .uk
            }
            return MeasurementSystem(value)
        }
        var status = U_ZERO_ERROR
        let output = ulocdata_getMeasurementSystem(icuID, &status)
        if status.isSuccess {
            switch output {
            case UMS_US: return .us
            case UMS_UK: return .uk
            default: return .metric
            }
        }
        return .metric
    }

    /// The locales for the user's preferred languages, in preference order.
    @available(macOS 13, iOS 16, tvOS 16, watchOS 9, *)
    public static var preferredLocales: [Locale] {
        Locale.preferredLanguages.map { Locale(identifier: $0) }
    }
}
