// Written for Darling from the public Foundation interface (URL.FormatStyle and URL.formatted()).

@_exported import Foundation // Clang module

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension URL {
    /// Formats a `URL` as a string, with a display rule for each component.
    public struct FormatStyle : Codable, Hashable, Sendable {
        internal var scheme: ComponentDisplayOption
        internal var user: ComponentDisplayOption
        internal var password: ComponentDisplayOption
        internal var host: HostDisplayOption
        internal var port: ComponentDisplayOption
        internal var path: ComponentDisplayOption
        internal var query: ComponentDisplayOption
        internal var fragment: ComponentDisplayOption

        public init(scheme: ComponentDisplayOption = .always,
                    user: ComponentDisplayOption = .never,
                    password: ComponentDisplayOption = .never,
                    host: HostDisplayOption = .always,
                    port: ComponentDisplayOption = .omitIfHTTPFamily,
                    path: ComponentDisplayOption = .always,
                    query: ComponentDisplayOption = .never,
                    fragment: ComponentDisplayOption = .never) {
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
extension URL.FormatStyle {
    public enum Component : Int, Codable, Hashable, Sendable, CustomStringConvertible {
        case scheme, user, password, host, port, path, query, fragment

        public var description: String {
            switch self {
            case .scheme: return "scheme"
            case .user: return "user"
            case .password: return "password"
            case .host: return "host"
            case .port: return "port"
            case .path: return "path"
            case .query: return "query"
            case .fragment: return "fragment"
            }
        }
    }

    /// When a component other than the host is shown.
    public struct ComponentDisplayOption : Codable, Hashable, Sendable, CustomStringConvertible {
        internal enum Rule : Codable, Hashable, Sendable {
            case always
            case never
            case omitIfHTTPFamily
            case displayWhen(Component, Set<String>)
            case omitWhen(Component, Set<String>)
        }
        internal var rule: Rule

        public var description: String {
            switch rule {
            case .always: return "always"
            case .never: return "never"
            case .omitIfHTTPFamily: return "omitted(condition: if scheme matches [\"http\", \"https\"])"
            case .displayWhen(let c, let set): return "displayed(condition: if \(c) matches \(set.sorted()))"
            case .omitWhen(let c, let set): return "omitted(condition: if \(c) matches \(set.sorted()))"
            }
        }

        public static var always: ComponentDisplayOption { .init(rule: .always) }
        public static var never: ComponentDisplayOption { .init(rule: .never) }
        public static var omitIfHTTPFamily: ComponentDisplayOption { .init(rule: .omitIfHTTPFamily) }
        public static func displayWhen(_ component: Component, matches requirements: Set<String>) -> ComponentDisplayOption {
            .init(rule: .displayWhen(component, requirements))
        }
        public static func omitWhen(_ component: Component, matches requirements: Set<String>) -> ComponentDisplayOption {
            .init(rule: .omitWhen(component, requirements))
        }
    }

    /// When the host is shown, and which leading subdomains are dropped from it.
    public struct HostDisplayOption : Codable, Hashable, Sendable, CustomStringConvertible {
        internal var base: ComponentDisplayOption
        internal var omittedSubdomains: Set<String> = []
        internal var omitsMultiLevel = false
        internal var omissionCondition: ComponentDisplayOption?

        public var description: String {
            let condition: ComponentDisplayOption
            switch base.rule {
            case .always: condition = omissionCondition ?? base
            case .displayWhen: condition = base
            default: return base.description
            }
            var text = "always"
            if case .displayWhen(let c, let set) = condition.rule { text = "if \(c) matches \(Self.list(set))" }
            if text == "always" { text = "no condition" }
            // Foundation's description has no closing parenthesis.
            return "displayed(omitMultiLevelSubdomains: \(omitsMultiLevel), omitSpecificSubdomains: \(Self.list(omittedSubdomains)), condition: \(text)"
        }

        private static func list(_ set: Set<String>) -> String { "\(set.sorted())" }

        public static var always: HostDisplayOption { .init(base: .always) }
        public static var never: HostDisplayOption { .init(base: .never) }
        public static var omitIfHTTPFamily: HostDisplayOption { .init(base: .omitIfHTTPFamily) }
        public static func displayWhen(_ component: Component, matches requirements: Set<String>) -> HostDisplayOption {
            .init(base: .displayWhen(component, matches: requirements))
        }
        public static func omitWhen(_ component: Component, matches requirements: Set<String>) -> HostDisplayOption {
            .init(base: .omitWhen(component, matches: requirements))
        }

        /// Drops the first subdomain if it is listed. With multi-level omission only the subdomain next to
        /// the registered domain is kept, and that one is dropped too if it is listed.
        public static func omitSpecificSubdomains(_ subdomainsToOmit: Set<String> = Set(), includeMultiLevelSubdomains omitMultiLevelSubdomains: Bool = false) -> HostDisplayOption {
            .init(base: .always, omittedSubdomains: subdomainsToOmit, omitsMultiLevel: omitMultiLevelSubdomains)
        }

        public static func omitSpecificSubdomains(_ subdomainsToOmit: Set<String> = Set(), includeMultiLevelSubdomains omitMultiLevelSubdomains: Bool = false, when component: Component, matches requirements: Set<String>) -> HostDisplayOption {
            let condition = ComponentDisplayOption.displayWhen(component, matches: requirements)
            // QUIRK: with nothing to omit, the condition decides whether the host is shown at all; otherwise it
            // only gates the omission. Black-box observation, macOS 26.7.3. Test: foundation_gaps.swift.
            if subdomainsToOmit.isEmpty && !omitMultiLevelSubdomains {
                return .init(base: condition)
            }
            return .init(base: .always, omittedSubdomains: subdomainsToOmit, omitsMultiLevel: omitMultiLevelSubdomains, omissionCondition: condition)
        }

        internal func strip(_ host: String) -> String {
            var labels = host.split(separator: ".", omittingEmptySubsequences: false).map(String.init)
            // The registered domain is kept. There is no public suffix list here, so names such as
            // "example.co.uk" are recognised by their usual second-level labels.
            var domain = 2
            if labels.count > 2, labels[labels.count - 1].count == 2,
               ["ac", "co", "com", "edu", "gov", "net", "org"].contains(labels[labels.count - 2]),
               labels.count > 3 {
                domain = 3
            }
            if omitsMultiLevel && labels.count > domain + 1 {
                labels.removeFirst(labels.count - domain - 1)
            }
            if labels.count > domain && omittedSubdomains.contains(labels[0]) {
                labels.removeFirst()
            }
            return labels.joined(separator: ".")
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension URL.FormatStyle {
    public func scheme(_ strategy: ComponentDisplayOption = .always) -> URL.FormatStyle { var s = self; s.scheme = strategy; return s }
    public func user(_ strategy: ComponentDisplayOption = .never) -> URL.FormatStyle { var s = self; s.user = strategy; return s }
    public func password(_ strategy: ComponentDisplayOption = .never) -> URL.FormatStyle { var s = self; s.password = strategy; return s }
    public func host(_ strategy: HostDisplayOption = .always) -> URL.FormatStyle { var s = self; s.host = strategy; return s }
    public func port(_ strategy: ComponentDisplayOption = .omitIfHTTPFamily) -> URL.FormatStyle { var s = self; s.port = strategy; return s }
    public func path(_ strategy: ComponentDisplayOption = .always) -> URL.FormatStyle { var s = self; s.path = strategy; return s }
    public func query(_ strategy: ComponentDisplayOption = .never) -> URL.FormatStyle { var s = self; s.query = strategy; return s }
    public func fragment(_ strategy: ComponentDisplayOption = .never) -> URL.FormatStyle { var s = self; s.fragment = strategy; return s }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension URL.FormatStyle : Foundation.ParseableFormatStyle {
    public var parseStrategy: URL.ParseStrategy { URL.ParseStrategy() }
    public typealias Strategy = URL.ParseStrategy
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension URL.FormatStyle : Foundation.FormatStyle {
    public typealias FormatInput = URL
    public typealias FormatOutput = String

    public func format(_ value: URL) -> String {
        let components = URLComponents(url: value, resolvingAgainstBaseURL: true)
        let portText = components?.port.map(String.init)
        func text(_ c: Component) -> String? {
            switch c {
            case .scheme: return components?.scheme
            case .user: return components?.user
            case .password: return components?.password
            case .host: return components?.host
            case .port: return portText
            case .path: return components?.path
            case .query: return components?.query
            case .fragment: return components?.fragment
            }
        }
        func shows(_ option: ComponentDisplayOption) -> Bool {
            switch option.rule {
            case .always: return true
            case .never: return false
            case .omitIfHTTPFamily: return !["http", "https"].contains(text(.scheme)?.lowercased() ?? "")
            case .displayWhen(let c, let set): return set.contains(text(c) ?? "")
            case .omitWhen(let c, let set): return !set.contains(text(c) ?? "")
            }
        }

        var out = ""
        if shows(scheme), let s = text(.scheme) { out += s + ":" }
        let omits = host.omissionCondition.map(shows) ?? true
        let hostText = shows(host.base) ? text(.host).map { omits ? host.strip($0) : $0 } : nil
        let userText = shows(user) ? text(.user) : nil
        if hostText != nil || userText != nil {
            if shows(scheme) && text(.scheme) != nil { out += "//" }
            if let u = userText {
                out += u
                if shows(password), let p = text(.password) { out += ":" + p }
                out += "@"
            }
            if let h = hostText { out += h }
            if shows(port), let p = portText { out += ":" + p }
        }
        if shows(path), let p = text(.path) { out += p }
        if shows(query), let q = text(.query) { out += "?" + q }
        if shows(fragment), let f = text(.fragment) { out += "#" + f }
        return out
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension URL {
    public func formatted<F: Foundation.FormatStyle>(_ format: F) -> F.FormatOutput where F.FormatInput == URL {
        return format.format(self)
    }

    public func formatted() -> String {
        return FormatStyle().format(self)
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Foundation.FormatStyle where Self == URL.FormatStyle {
    public static var url: URL.FormatStyle { URL.FormatStyle() }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Foundation.ParseableFormatStyle where Self == URL.FormatStyle {
    public static var url: URL.FormatStyle { URL.FormatStyle() }
}
