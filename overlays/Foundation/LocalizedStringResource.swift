//===----------------------------------------------------------------------===//
//
// This source file is part of the darling-swift project.
// Licensed under Apache License v2.0 with Runtime Library Exception
//
//===----------------------------------------------------------------------===//

// String.LocalizationValue, LocalizedStringResource and String(localized:), written for Darling from Apple's public
// API documentation (macOS 12/13 Foundation). Only the API macOS 26 apps import is provided.
// The AttributedString forms are in AttributedString+Localized.swift.
// A localization value keeps the format key built from its literal segments and interpolations ("Hello %@") and the
// interpolated arguments. Localizing looks the key up in the bundle's strings table and formats the result with the
// arguments.

@_exported import Foundation // Clang module

/// A value that can be interpolated into a `String.LocalizationValue` as a C variadic argument. As in Apple's
/// Foundation, integers narrower than 64 bits are passed as 32-bit values and the others as 64-bit ones.
public protocol _FormatSpecifiable : Equatable, Sendable {
    associatedtype _Arg : CVarArg, Sendable
    var _arg: _Arg { get }
}

extension Int : _FormatSpecifiable {
    public var _arg: Int64 { return Int64(self) }
}

extension Int8 : _FormatSpecifiable {
    public var _arg: Int32 { return Int32(self) }
}

extension Int16 : _FormatSpecifiable {
    public var _arg: Int32 { return Int32(self) }
}

extension Int32 : _FormatSpecifiable {
    public var _arg: Int32 { return self }
}

extension Int64 : _FormatSpecifiable {
    public var _arg: Int64 { return self }
}

extension UInt : _FormatSpecifiable {
    public var _arg: UInt64 { return UInt64(self) }
}

extension UInt8 : _FormatSpecifiable {
    public var _arg: UInt32 { return UInt32(self) }
}

extension UInt16 : _FormatSpecifiable {
    public var _arg: UInt32 { return UInt32(self) }
}

extension UInt32 : _FormatSpecifiable {
    public var _arg: UInt32 { return self }
}

extension UInt64 : _FormatSpecifiable {
    public var _arg: UInt64 { return self }
}

extension Float : _FormatSpecifiable {
    public var _arg: Float { return self }
}

extension Double : _FormatSpecifiable {
    public var _arg: Double { return self }
}

extension CGFloat : _FormatSpecifiable {
    public var _arg: CGFloat { return self }
}

extension String {
    public struct LocalizationValue : Equatable, ExpressibleByStringInterpolation, @unchecked Sendable {
        internal var _key: String
        internal var _arguments: [CVarArg]
        /// The interpolated values `_arguments` was made from, compared by `==`.
        internal var _argumentValues: [_EquatableValue]
        /// Interpolated attributed strings by argument index; `_arguments` holds their plain text.
        internal var _attributedArguments: [Int : _AttributedArgument]
        /// Whether `_key` is a format string built by interpolation (with "%" escaped), rather than a plain literal.
        internal var _isFormat: Bool
        /// The specifiers in `_key` that get their argument from `String.LocalizationOptions.replacements`.
        internal var _placeholders: [_PlaceholderSlot]
        internal var _hasPlaceholder: Bool { return !_placeholders.isEmpty }

        public init(_ value: String) {
            _key = value
            _arguments = []
            _argumentValues = []
            _attributedArguments = [:]
            _isFormat = false
            _placeholders = []
        }

        public init(stringLiteral value: String) {
            self.init(value)
        }

        public init(stringInterpolation: StringInterpolation) {
            _key = stringInterpolation._key
            _arguments = stringInterpolation._arguments
            _argumentValues = stringInterpolation._argumentValues
            _attributedArguments = stringInterpolation._attributedArguments
            _isFormat = true
            _placeholders = stringInterpolation._placeholders
        }

        /// The localized format with the arguments substituted.
        internal func _formatted(_ format: String, locale: Locale?, replacements: [any CVarArg]? = nil) -> String {
            guard _isFormat else { return format }
            var arguments = _arguments
            if !_placeholders.isEmpty {
                // GUESS: with no replacements array the specifiers stay in the string.
                guard let replacements else { return format.replacingOccurrences(of: "%%", with: "%") }
                // Replacements follow the order of the placeholders in the key; surplus ones are ignored.
                for (index, slot) in _placeholders.enumerated() {
                    arguments.insert(slot.kind.argument(index < replacements.count ? replacements[index] : nil), at: slot.position)
                }
            }
            return withVaList(arguments) {
                NSString(format: format, locale: locale.map { $0 as NSLocale }, arguments: $0) as String
            }
        }

        public static func == (a: LocalizationValue, b: LocalizationValue) -> Bool {
            a._key == b._key && a._isFormat == b._isFormat && a._placeholders == b._placeholders
                && a._argumentValues.count == b._argumentValues.count
                && zip(a._argumentValues, b._argumentValues).allSatisfy { $0.isEqual($1.value) }
        }

        @available(macOS 13, iOS 16, tvOS 16, watchOS 9, *)
        public enum Placeholder : Codable, Hashable, Sendable {
            case int
            case uint
            case float
            case double
            case object
        }

        public struct StringInterpolation : StringInterpolationProtocol, @unchecked Sendable {
            internal var _key = ""
            internal var _arguments: [CVarArg] = []
            internal var _argumentValues: [_EquatableValue] = []
            internal var _attributedArguments: [Int : _AttributedArgument] = [:]
            internal var _placeholders: [_PlaceholderSlot] = []

            @_semantics("localization.interpolation_init")
            public init(literalCapacity: Int, interpolationCount: Int) {
                _key.reserveCapacity(literalCapacity + 2 * interpolationCount)
                _arguments.reserveCapacity(interpolationCount)
            }

            @_semantics("localization.interpolation.appendLiteral")
            public mutating func appendLiteral(_ literal: String) {
                // A literal "%" must survive formatting.
                _key += literal.replacingOccurrences(of: "%", with: "%%")
            }

            @_semantics("localization.interpolation.appendInterpolation_@_specifier")
            public mutating func appendInterpolation(_ string: String) {
                _key += "%@"
                _arguments.append(string)
                _argumentValues.append(_EquatableValue(string))
            }

            @_alwaysEmitIntoClient @_semantics("localization.interpolation.appendInterpolation_@_specifier")
            public mutating func appendInterpolation(_ substring: Substring) {
                self.appendInterpolation(String(substring))
            }

            @available(*, deprecated, message: "Localized string interpolation produces an unlocalized, debug description for this type of value. Use String(describing:) to make this explicit and silence this warning or provide a different value that has built-in support or conforms to CustomLocalizedStringResourceConvertible.")
            @_alwaysEmitIntoClient @_semantics("localization.interpolation.appendInterpolation_@_specifier")
            public mutating func appendInterpolation<T>(_ object: T) {
                self.appendInterpolation(String(describing: object))
            }

            @_semantics("localization.interpolation.appendInterpolation_@_specifier")
            public mutating func appendInterpolation<Subject : NSObject>(_ subject: Subject) {
                _key += "%@"
                _arguments.append(subject)
                _argumentValues.append(_EquatableValue(subject))
            }

            @_transparent
            public mutating func appendInterpolation<T : _FormatSpecifiable>(_ value: T) {
                appendInterpolation(value, specifier: formatSpecifier(T.self))
            }

            @_semantics("localization.interpolation.appendInterpolation_param_specifier")
            public mutating func appendInterpolation<T : _FormatSpecifiable>(_ value: T, specifier: String) {
                _key += specifier
                _arguments.append(value._arg)
                _argumentValues.append(_EquatableValue(value))
            }

            @available(macOS 13, iOS 16, tvOS 16, watchOS 9, *)
            @_semantics("localization.interpolation.appendInterpolation_@_specifier")
            public mutating func appendInterpolation<T : CustomLocalizedStringResourceConvertible>(_ value: T) {
                _key += "%@"
                _arguments.append(String(localized: value.localizedStringResource))
                _argumentValues.append(_EquatableValue(value.localizedStringResource))
            }

            /// The formatted text is made when the value is interpolated, with the style's own locale, so `==` compares
            /// the text formatted that way, not the value and style. Whether Apple formats later with the resource's
            /// locale is an open Mac probe.
            @preconcurrency @_semantics("localization.interpolation.appendInterpolation_@_specifier")
            public mutating func appendInterpolation<T, F : FormatStyle & Sendable>(_ value: T, format: F)
                where T : Sendable, T == F.FormatInput, F.FormatOutput : StringProtocol {
                appendInterpolation(String(format.format(value)))
            }

            @preconcurrency @_semantics("localization.interpolation.appendInterpolation_@_specifier")
            public mutating func appendInterpolation<T, F : FormatStyle & Sendable>(_ value: T, format: F)
                where T : Sendable, T == F.FormatInput, F.FormatOutput : AttributedStringProtocol {
                appendInterpolation(AttributedString(format.format(value)))
            }

            @available(macOS 13, iOS 16, tvOS 16, watchOS 9, *)
            @_semantics("localization.interpolation.appendInterpolation_@_specifier")
            public mutating func appendInterpolation<C : Collection>(_ value: C, format: ListFormatStyle<StringStyle, [String]>)
                where C.Element : CustomLocalizedStringResourceConvertible {
                appendInterpolation(format.format(value.map { String(localized: $0.localizedStringResource) }))
            }

            /// Localizing into an `AttributedString` inserts `attrStr` with its attributes; into a `String`, its text.
            @_semantics("localization.interpolation.appendInterpolation_@_specifier")
            public mutating func appendInterpolation(_ attrStr: AttributedString, options: AttributedString.InterpolationOptions = []) {
                let argument = _AttributedArgument(string: attrStr, options: options)
                _key += "%@"
                _attributedArguments[_arguments.count] = argument
                _arguments.append(String(attrStr.characters))
                _argumentValues.append(_EquatableValue(argument))
            }

            @_alwaysEmitIntoClient @_semantics("localization.interpolation.appendInterpolation_@_specifier")
            public mutating func appendInterpolation(_ attributedSubstring: AttributedSubstring, options: AttributedString.InterpolationOptions = []) {
                self.appendInterpolation(AttributedString(attributedSubstring), options: options)
            }

            @available(macOS 13, iOS 16, tvOS 16, watchOS 9, *)
            @_transparent
            public mutating func appendInterpolation(placeholder: Placeholder) {
                appendInterpolation(placeholder: placeholder, specifier: placeholderFormatSpecifier(placeholder))
            }

            /// Adds a specifier to the key without an argument, for keys shared with other localized strings.
            @available(macOS 13, iOS 16, tvOS 16, watchOS 9, *)
            @_semantics("localization.interpolation.appendInterpolation_param_specifier")
            public mutating func appendInterpolation(placeholder: Placeholder, specifier: String) {
                _key += specifier
                let kind: _PlaceholderKind
                switch placeholder {
                case .int: kind = .signed
                case .uint: kind = .unsigned
                case .float, .double: kind = .floating
                case .object: kind = .object
                }
                _placeholders.append(_PlaceholderSlot(position: _arguments.count + _placeholders.count, kind: kind))
            }
        }
    }

    /// Values for the `\(placeholder:)` interpolations of a localization value.
    @available(macOS 13, iOS 16, tvOS 16, watchOS 9, *)
    public struct LocalizationOptions : @unchecked Sendable {
        public var replacements: [any CVarArg]?
        // Kept but not applied: the lookup still uses the bundle's preferred localization.
        public var _localization: String?

        public init() {}
    }

    public init(localized keyAndValue: LocalizationValue, table: String? = nil, bundle: Bundle? = nil, locale: Locale = .current, comment: StaticString? = nil) {
        self = String._localized(keyAndValue, key: keyAndValue._key, table: table, bundle: bundle ?? Bundle.main, locale: locale)
    }

    @available(macOS 13, iOS 16, tvOS 16, watchOS 9, *)
    public init(localized keyAndValue: LocalizationValue, options: LocalizationOptions, table: String? = nil, bundle: Bundle? = nil, locale: Locale = .current, comment: StaticString? = nil) {
        self = String._localized(keyAndValue, key: keyAndValue._key, table: table, bundle: bundle ?? Bundle.main, locale: locale, replacements: options.replacements)
    }

    public init(localized key: StaticString, defaultValue: LocalizationValue, table: String? = nil, bundle: Bundle? = nil, locale: Locale = .current, comment: StaticString? = nil) {
        self = String._localized(defaultValue, key: key.description, table: table, bundle: bundle ?? Bundle.main, locale: locale)
    }

    @available(macOS 13, iOS 16, tvOS 16, watchOS 9, *)
    public init(localized key: StaticString, defaultValue: LocalizationValue, options: LocalizationOptions, table: String? = nil, bundle: Bundle? = nil, locale: Locale = .current, comment: StaticString? = nil) {
        self = String._localized(defaultValue, key: key.description, table: table, bundle: bundle ?? Bundle.main, locale: locale, replacements: options.replacements)
    }

    public init(localized resource: LocalizedStringResource) {
        self = resource._defaultValue._formatted(resource._localizedFormat, locale: resource.locale)
    }

    // Disfavored so that a literal argument picks the `LocalizationValue` form.
    @available(macOS 13, iOS 16, tvOS 16, watchOS 9, *)
    @_disfavoredOverload
    public init(localized resource: LocalizedStringResource, options: LocalizationOptions) {
        self = resource._defaultValue._formatted(resource._localizedFormat, locale: resource.locale, replacements: options.replacements)
    }

    private static func _localized(_ value: LocalizationValue, key: String, table: String?, bundle: Bundle?, locale: Locale, replacements: [any CVarArg]? = nil) -> String {
        let format = bundle?.localizedString(forKey: key, value: value._key, table: table) ?? value._key
        return value._formatted(format, locale: locale, replacements: replacements)
    }
}

internal enum _PlaceholderKind : Equatable, Sendable {
    case signed, unsigned, floating, object

    /// `replacement` as the vararg for this kind of placeholder. A missing or mistyped one becomes 0 or "(null)".
    /// GUESS: any integer type that holds the value matches an integer placeholder, and only floating-point
    /// values match a floating-point one.
    func argument(_ replacement: (any CVarArg)?) -> any CVarArg {
        let value: Any? = replacement
        switch self {
        case .signed: return (value as? any BinaryInteger).flatMap { Int64(exactly: $0) } ?? Int64(0)
        case .unsigned: return (value as? any BinaryInteger).flatMap { UInt64(exactly: $0) } ?? UInt64(0)
        case .floating: return (value as? any BinaryFloatingPoint).map { Double($0) } ?? Double(0)
        case .object:
            // Anything that is not an object or bridged to one would be read as a pointer by "%@".
            guard let replacement, type(of: replacement) is AnyClass || value is String || value is [Any]
                || value is [AnyHashable : Any] || value is Set<AnyHashable>
            else { return "(null)" }
            return replacement
        }
    }
}

internal struct _PlaceholderSlot : Equatable, Sendable {
    /// Index in the argument list once every placeholder has its argument.
    var position: Int
    var kind: _PlaceholderKind
}

@_semantics("constant_evaluable") @_alwaysEmitIntoClient
internal func formatSpecifier<T>(_ type: T.Type) -> String {
    switch type {
    case is Int.Type, is Int64.Type: return "%lld"
    case is Int8.Type, is Int16.Type, is Int32.Type: return "%d"
    case is UInt.Type, is UInt64.Type: return "%llu"
    case is UInt8.Type, is UInt16.Type, is UInt32.Type: return "%u"
    case is Float.Type: return "%f"
    case is CGFloat.Type, is Double.Type: return "%lf"
    default: return "%@"
    }
}

@available(macOS 13, iOS 16, tvOS 16, watchOS 9, *)
@_alwaysEmitIntoClient @_semantics("constant_evaluable")
internal func placeholderFormatSpecifier(_ placeholder: String.LocalizationValue.Placeholder) -> String {
    switch placeholder {
    case .int: return "%lld"
    case .uint: return "%llu"
    case .float: return "%f"
    case .double: return "%lf"
    case .object: return "%@"
    default: return "%@"
    }
}

/// A type that describes itself with a localized string resource.
public protocol CustomLocalizedStringResourceConvertible {
    var localizedStringResource: LocalizedStringResource { get }
}

/// A reference to a localizable string: its key, default value, table, locale and bundle, resolved when localized.
public struct LocalizedStringResource : Equatable, ExpressibleByStringInterpolation, CustomLocalizedStringResourceConvertible, @unchecked Sendable {
    public typealias StringInterpolation = String.LocalizationValue.StringInterpolation

    public enum BundleDescription : @unchecked Sendable {
        case main
        case forClass(AnyClass)
        case atURL(URL)
    }

    public var key: String
    public var table: String?
    public var locale: Locale
    public var bundle: BundleDescription
    internal var _defaultValue: String.LocalizationValue

    public init(_ keyAndValue: String.LocalizationValue, table: String? = nil, locale: Locale = .current, bundle: BundleDescription = .main, comment: StaticString? = nil) {
        key = keyAndValue._key
        self.table = table
        self.locale = locale
        self.bundle = bundle
        _defaultValue = keyAndValue
    }

    public init(_ key: StaticString, defaultValue: String.LocalizationValue, table: String? = nil, locale: Locale = .current, bundle: BundleDescription = .main, comment: StaticString? = nil) {
        self.key = key.description
        self.table = table
        self.locale = locale
        self.bundle = bundle
        _defaultValue = defaultValue
    }

    public init(stringLiteral value: String) {
        self.init(String.LocalizationValue(value))
    }

    public init(stringInterpolation: StringInterpolation) {
        self.init(String.LocalizationValue(stringInterpolation: stringInterpolation))
    }

    public var localizedStringResource: LocalizedStringResource {
        return self
    }

    public static func == (lhs: LocalizedStringResource, rhs: LocalizedStringResource) -> Bool {
        // Bundles are the same when they are in the same place: macOS 26.7.3 finds a decoded resource equal to the
        // .main or .forClass one it was encoded from, although its bundle is .atURL.
        return lhs._bundlePath == rhs._bundlePath && lhs.key == rhs.key && lhs.table == rhs.table && lhs.locale == rhs.locale
            && lhs._defaultValue == rhs._defaultValue
    }

    private var _bundlePath: String {
        switch bundle {
        case .main: return Bundle.main.bundleURL.standardizedFileURL.path
        case .forClass(let cls): return Bundle(for: cls).bundleURL.standardizedFileURL.path
        case .atURL(let url): return url.standardizedFileURL.path
        }
    }

    internal var _bundle: Bundle? {
        switch bundle {
        case .main: return Bundle.main
        case .forClass(let cls): return Bundle(for: cls)
        case .atURL(let url): return Bundle(url: url)
        }
    }

    /// The translation of `key` before its arguments are substituted. Unlike `String(localized:locale:)`, a resource is
    /// looked up in its locale: with the current locale, which is the default, in the user's preferred languages, whatever
    /// the main bundle is localized in, and with any other one in the localization that suits its identifier
    /// (observed on macOS 26).
    internal var _localizedFormat: String {
        guard let bundle = _bundle else { return _defaultValue._key }
        // By identifier: coding a locale keeps nothing else, and in Darling a locale made from the current one's identifier
        // is not equal to it, so a decoded resource would lose the preferred languages.
        let isCurrent = locale == .autoupdatingCurrent || locale.identifier == Locale.current.identifier
        let languages = isCurrent ? Locale.preferredLanguages : [locale.identifier]
        return bundle.__localizedString(forKey: key, value: _defaultValue._key, table: table, localizations: languages)
    }
}

extension LocalizedStringResource : Codable {
    // The keys are the ones macOS 26.7.3 writes (observed by encoding resources with JSONEncoder): key, table,
    // locale, bundleURL (also for the main bundle) and defaultValue, a container of key and arguments. macOS also
    // writes a sandbox token, which Darling has no use for. How the arguments of an interpolation are written was
    // only seen for one integer, so they are not implemented. isFormat is Darling's own key.
    private enum CodingKeys : String, CodingKey {
        case key
        case table
        case locale
        case bundleURL
        case defaultValue
        case isFormat
    }

    private enum DefaultValueKeys : String, CodingKey {
        case key
        case arguments
    }

    public func encode(to encoder: Encoder) throws {
        if !_defaultValue._arguments.isEmpty || !_defaultValue._placeholders.isEmpty || !_defaultValue._attributedArguments.isEmpty {
            throw EncodingError.invalidValue(
                self,
                EncodingError.Context(
                    codingPath: encoder.codingPath,
                    debugDescription: "Encoding LocalizedStringResource with interpolated arguments or placeholders is not implemented"
                )
            )
        }
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(key, forKey: .key)
        try container.encodeIfPresent(table, forKey: .table)
        try container.encode(locale, forKey: .locale)
        switch bundle {
        case .main:
            try container.encode(Bundle.main.bundleURL, forKey: .bundleURL)
        case .forClass(let cls):
            try container.encode(Bundle(for: cls).bundleURL, forKey: .bundleURL)
        case .atURL(let url):
            try container.encode(url, forKey: .bundleURL)
        }
        var value = container.nestedContainer(keyedBy: DefaultValueKeys.self, forKey: .defaultValue)
        try value.encode(_defaultValue._key, forKey: .key)
        _ = value.nestedUnkeyedContainer(forKey: .arguments)
        if _defaultValue._isFormat {
            try container.encode(true, forKey: .isFormat)
        }
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedKey = try container.decode(String.self, forKey: .key)
        let decodedTable = try container.decodeIfPresent(String.self, forKey: .table)
        let decodedLocale = try container.decodeIfPresent(Locale.self, forKey: .locale) ?? .current
        let bundleURL = try container.decodeIfPresent(URL.self, forKey: .bundleURL)
        // As on macOS, also the main bundle is decoded as .atURL.
        let decodedBundle: BundleDescription = bundleURL.map { .atURL($0) } ?? .main
        let value = try container.nestedContainer(keyedBy: DefaultValueKeys.self, forKey: .defaultValue)
        let defaultValueKey = try value.decode(String.self, forKey: .key)
        if try !value.nestedUnkeyedContainer(forKey: .arguments).isAtEnd {
            throw DecodingError.dataCorruptedError(forKey: .defaultValue, in: container,
                debugDescription: "Decoding the arguments of an interpolation is not implemented")
        }
        let isFormat = try container.decodeIfPresent(Bool.self, forKey: .isFormat) ?? false
        var decodedDefaultValue = String.LocalizationValue(defaultValueKey)
        decodedDefaultValue._isFormat = isFormat
        self.key = decodedKey
        self.table = decodedTable
        self.locale = decodedLocale
        self.bundle = decodedBundle
        self._defaultValue = decodedDefaultValue
    }
}

/// An interpolated value kept for `String.LocalizationValue`'s `==`.
internal struct _EquatableValue {
    let value: Any
    let isEqual: (Any) -> Bool

    init<T : Equatable>(_ value: T) {
        self.value = value
        isEqual = { ($0 as? T) == value }
    }
}

internal struct _AttributedArgument : Equatable {
    var string: AttributedString
    var options: AttributedString.InterpolationOptions
}
