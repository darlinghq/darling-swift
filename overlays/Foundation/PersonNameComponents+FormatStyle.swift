// Copyright (C) 2026 Lubos Dolezel

@_exported import Foundation // Clang module

@available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
extension PersonNameComponents {
    public struct FormatStyle: Foundation.ParseableFormatStyle, Sendable {
        public enum Style: Int, Codable, Sendable {
            case short = 1
            case medium
            case long
            case abbreviated

            fileprivate var formatterStyle: NSPersonNameComponentsFormatterStyle {
                switch self {
                case .short: return .short
                case .medium: return .medium
                case .long: return .long
                case .abbreviated: return .abbreviated
                }
            }
        }

        public var style: Style
        public var locale: Locale

        public init(style: Style = .medium, locale: Locale = .autoupdatingCurrent) {
            self.style = style
            self.locale = locale
        }

        public func locale(_ locale: Locale) -> Self {
            var copy = self
            copy.locale = locale
            return copy
        }

        public func format(_ value: PersonNameComponents) -> String {
            let formatter = personNameFormatter(locale: locale)
            formatter.style = style.formatterStyle
            return formatter.string(from: value._bridgeToObjectiveC())
        }

        public var parseStrategy: ParseStrategy {
            ParseStrategy(locale: locale)
        }
    }

    public struct ParseStrategy: Foundation.ParseStrategy, Sendable {
        private let locale: Locale

        fileprivate init(locale: Locale) {
            self.locale = locale
        }

        public func parse(_ value: String) throws -> PersonNameComponents {
            let formatter = personNameFormatter(locale: locale)
            guard let components = formatter.personNameComponents(from: value) else {
                throw CocoaError(.formatting)
            }
            return PersonNameComponents._unconditionallyBridgeFromObjectiveC(components)
        }
    }

    public func formatted() -> String {
        FormatStyle().format(self)
    }

    public func formatted<S: Foundation.FormatStyle>(_ style: S) -> S.FormatOutput where S.FormatInput == Self {
        style.format(self)
    }

    public init(_ value: String) throws {
        self = try FormatStyle().parseStrategy.parse(value)
    }

    public init<S: Foundation.ParseStrategy>(_ value: S.ParseInput, strategy: S) throws where S.ParseOutput == Self {
        self = try strategy.parse(value)
    }
}

@available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
extension FormatStyle where Self == PersonNameComponents.FormatStyle {
    public static func name(style: PersonNameComponents.FormatStyle.Style = .medium) -> Self {
        Self(style: style)
    }
}

@available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
extension ParseStrategy where Self == PersonNameComponents.ParseStrategy {
    public static var name: Self { Self(locale: .autoupdatingCurrent) }
}

@available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
private func personNameFormatter(locale: Locale) -> NSPersonNameComponentsFormatter {
    let instance: NSPersonNameComponentsFormatter? = NSPersonNameComponentsFormatter()
    guard let formatter = instance else {
        preconditionFailure("Unable to initialize NSPersonNameComponentsFormatter")
    }
    formatter.locale = locale
    return formatter
}
