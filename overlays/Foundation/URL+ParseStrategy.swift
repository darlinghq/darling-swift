// Written for Darling from the public Foundation interface (URL.ParseStrategy).

@_exported import Foundation // Clang module

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension URL {
    /// Parses a string into a `URL`, with a requirement for each component.
    public struct ParseStrategy : Codable, Hashable, Sendable {
        internal var scheme: ComponentParseStrategy<String>
        internal var user: ComponentParseStrategy<String>
        internal var password: ComponentParseStrategy<String>
        internal var host: ComponentParseStrategy<String>
        internal var port: ComponentParseStrategy<Int>
        internal var path: ComponentParseStrategy<String>
        internal var query: ComponentParseStrategy<String>
        internal var fragment: ComponentParseStrategy<String>

        public init(scheme: ComponentParseStrategy<String> = .required,
                    user: ComponentParseStrategy<String> = .optional,
                    password: ComponentParseStrategy<String> = .optional,
                    host: ComponentParseStrategy<String> = .required,
                    port: ComponentParseStrategy<Int> = .optional,
                    path: ComponentParseStrategy<String> = .optional,
                    query: ComponentParseStrategy<String> = .optional,
                    fragment: ComponentParseStrategy<String> = .optional) {
            self.scheme = scheme
            self.user = user
            self.password = password
            self.host = host
            self.port = port
            self.path = path
            self.query = query
            self.fragment = fragment
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension URL.ParseStrategy {
    /// What a component of the parsed string must look like.
    public enum ComponentParseStrategy<Component> : Codable, Hashable, CustomStringConvertible, Sendable
        where Component : Codable, Component : Hashable, Component : Sendable {
        /// The component must be present.
        case required
        /// The component may be absent.
        case optional
        /// The component is `Component` when the string has none.
        case defaultValue(Component)

        public var description: String {
            switch self {
            case .required: return "required"
            case .optional: return "optional"
            case .defaultValue(let value): return "defaultValue(\(value))"
            }
        }

        /// A default string is plain text; the percent-encoded URLComponents setters trap on text that is not
        /// valid percent-encoding, so encode it with the component's allowed characters first.
        fileprivate func encodingDefault(_ allowed: CharacterSet) -> ComponentParseStrategy<Component> {
            if case .defaultValue(let fallback) = self, let text = fallback as? String,
               let encoded = text.addingPercentEncoding(withAllowedCharacters: allowed) as? Component {
                return .defaultValue(encoded)
            }
            return self
        }

        /// Returns the component or throws when it is required and missing.
        fileprivate func resolve(_ value: Component?, named name: String) throws -> Component? {
            if let value { return value }
            switch self {
            case .required:
                throw CocoaError(.formatting, userInfo: [NSDebugDescriptionErrorKey: "Missing required URL component: \(name)"])
            case .optional:
                return nil
            case .defaultValue(let fallback):
                return fallback
            }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension URL.ParseStrategy {
    public func scheme(_ strategy: ComponentParseStrategy<String> = .required) -> URL.ParseStrategy {
        var new = self; new.scheme = strategy; return new
    }
    public func user(_ strategy: ComponentParseStrategy<String> = .optional) -> URL.ParseStrategy {
        var new = self; new.user = strategy; return new
    }
    public func password(_ strategy: ComponentParseStrategy<String> = .optional) -> URL.ParseStrategy {
        var new = self; new.password = strategy; return new
    }
    public func host(_ strategy: ComponentParseStrategy<String> = .required) -> URL.ParseStrategy {
        var new = self; new.host = strategy; return new
    }
    public func port(_ strategy: ComponentParseStrategy<Int> = .optional) -> URL.ParseStrategy {
        var new = self; new.port = strategy; return new
    }
    public func path(_ strategy: ComponentParseStrategy<String> = .optional) -> URL.ParseStrategy {
        var new = self; new.path = strategy; return new
    }
    public func query(_ strategy: ComponentParseStrategy<String> = .optional) -> URL.ParseStrategy {
        var new = self; new.query = strategy; return new
    }
    public func fragment(_ strategy: ComponentParseStrategy<String> = .optional) -> URL.ParseStrategy {
        var new = self; new.fragment = strategy; return new
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension URL.ParseStrategy : Foundation.ParseStrategy {
    public typealias ParseInput = String
    public typealias ParseOutput = URL

    public func parse(_ value: String) throws -> URL {
        guard var components = URLComponents(string: value) else {
            throw CocoaError(.formatting, userInfo: [NSDebugDescriptionErrorKey: "Not a valid URL string: \(value)"])
        }
        components.scheme = try scheme.resolve(components.scheme, named: "scheme")
        components.percentEncodedUser = try user.encodingDefault(.urlUserAllowed).resolve(components.percentEncodedUser, named: "user")
        components.percentEncodedPassword = try password.encodingDefault(.urlPasswordAllowed).resolve(components.percentEncodedPassword, named: "password")
        components.percentEncodedHost = try host.encodingDefault(.urlHostAllowed).resolve(components.percentEncodedHost, named: "host")
        components.port = try port.resolve(components.port, named: "port")
        let pathValue = components.percentEncodedPath.isEmpty ? nil : components.percentEncodedPath
        components.percentEncodedPath = try path.encodingDefault(.urlPathAllowed).resolve(pathValue, named: "path") ?? ""
        components.percentEncodedQuery = try query.encodingDefault(.urlQueryAllowed).resolve(components.percentEncodedQuery, named: "query")
        components.percentEncodedFragment = try fragment.encodingDefault(.urlFragmentAllowed).resolve(components.percentEncodedFragment, named: "fragment")
        guard let url = components.url else {
            throw CocoaError(.formatting, userInfo: [NSDebugDescriptionErrorKey: "Not a valid URL string: \(value)"])
        }
        return url
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Foundation.ParseStrategy where Self == URL.ParseStrategy {
    public static var url: URL.ParseStrategy { URL.ParseStrategy() }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension URL {
    public init<T: Foundation.ParseStrategy>(_ value: T.ParseInput, strategy: T) throws where T.ParseOutput == URL {
        self = try strategy.parse(value)
    }
}
