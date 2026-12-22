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
        /// Whether the key holds placeholder specifiers that have no arguments, so it can't be formatted.
        internal var _hasPlaceholder: Bool

        public init(_ value: String) {
            _key = value
            _arguments = []
            _argumentValues = []
            _attributedArguments = [:]
            _isFormat = false
            _hasPlaceholder = false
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
            _hasPlaceholder = stringInterpolation._hasPlaceholder
        }

        /// The localized format with the arguments substituted.
        internal func _formatted(_ format: String, locale: Locale?) -> String {
            guard _isFormat else { return format }
            guard !_hasPlaceholder else { return format.replacingOccurrences(of: "%%", with: "%") }
            return withVaList(_arguments) {
                NSString(format: format, locale: locale.map { $0 as NSLocale }, arguments: $0) as String
            }
        }

        public static func == (a: LocalizationValue, b: LocalizationValue) -> Bool {
            a._key == b._key && a._isFormat == b._isFormat && a._hasPlaceholder == b._hasPlaceholder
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
            internal var _hasPlaceholder = false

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
                _hasPlaceholder = true
            }
        }
    }

    public init(localized keyAndValue: LocalizationValue, table: String? = nil, bundle: Bundle? = nil, locale: Locale = .current, comment: StaticString? = nil) {
        let bundle = bundle ?? Bundle.main
        let format = bundle.localizedString(forKey: keyAndValue._key, value: keyAndValue._key, table: table) ?? keyAndValue._key
        self = keyAndValue._formatted(format, locale: locale)
    }

    public init(localized key: StaticString, defaultValue: LocalizationValue, table: String? = nil, bundle: Bundle? = nil, locale: Locale = .current, comment: StaticString? = nil) {
        let bundle = bundle ?? Bundle.main
        let format = bundle.localizedString(forKey: key.description, value: defaultValue._key, table: table) ?? defaultValue._key
        self = defaultValue._formatted(format, locale: locale)
    }

    public init(localized resource: LocalizedStringResource) {
        let format = resource._bundle?.localizedString(forKey: resource.key, value: resource._defaultValue._key, table: resource.table) ?? resource._defaultValue._key
        self = resource._defaultValue._formatted(format, locale: resource.locale)
    }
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
        let sameBundle: Bool
        switch (lhs.bundle, rhs.bundle) {
        case (.main, .main): sameBundle = true
        case (.forClass(let a), .forClass(let b)): sameBundle = a == b
        case (.atURL(let a), .atURL(let b)): sameBundle = a == b
        default: sameBundle = false
        }
        return sameBundle && lhs.key == rhs.key && lhs.table == rhs.table && lhs.locale == rhs.locale
            && lhs._defaultValue == rhs._defaultValue
    }

    internal var _bundle: Bundle? {
        switch bundle {
        case .main: return Bundle.main
        case .forClass(let cls): return Bundle(for: cls)
        case .atURL(let url): return Bundle(url: url)
        }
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
