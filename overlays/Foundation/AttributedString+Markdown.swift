//===----------------------------------------------------------------------===//
//
// This source file is part of the darling-swift project.
// Licensed under Apache License v2.0 with Runtime Library Exception
//
//===----------------------------------------------------------------------===//

// AttributedString's Markdown initializers over swift-cmark, written for Darling because swift-foundation does not
// ship them (its issue #44). DARLING-CHANGES.md describes the mapping and what is left out.

internal import cmark_gfm
internal import cmark_gfm_extensions

@available(macOS 12, iOS 15, tvOS 15, watchOS 8, *)
extension AttributedString {
    public struct MarkdownParsingOptions : Sendable {
        public enum FailurePolicy : Int, Sendable {
            case throwError
            case returnPartiallyParsedIfPossible
        }

        public enum InterpretedSyntax : Int, Sendable {
            case full
            case inlineOnly
            case inlineOnlyPreservingWhitespace
        }

        public var allowsExtendedAttributes: Bool
        public var interpretedSyntax: InterpretedSyntax
        public var failurePolicy: FailurePolicy
        public var languageCode: String?
        @available(macOS 13, iOS 16, tvOS 16, watchOS 9, *)
        public var appliesSourcePositionAttributes: Bool

        public init(allowsExtendedAttributes: Bool = false, interpretedSyntax: InterpretedSyntax = .full, failurePolicy: FailurePolicy = .throwError, languageCode: String? = nil) {
            self.init(allowsExtendedAttributes: allowsExtendedAttributes, interpretedSyntax: interpretedSyntax, failurePolicy: failurePolicy, languageCode: languageCode, appliesSourcePositionAttributes: false)
        }

        @available(macOS 13, iOS 16, tvOS 16, watchOS 9, *)
        public init(allowsExtendedAttributes: Bool = false, interpretedSyntax: InterpretedSyntax = .full, failurePolicy: FailurePolicy = .throwError, languageCode: String? = nil, appliesSourcePositionAttributes: Bool = false) {
            self.allowsExtendedAttributes = allowsExtendedAttributes
            self.interpretedSyntax = interpretedSyntax
            self.failurePolicy = failurePolicy
            self.languageCode = languageCode
            self.appliesSourcePositionAttributes = appliesSourcePositionAttributes
        }
    }

    /// Where a run's text is in the Markdown source: 1-based lines, and 1-based columns counted in UTF-8 bytes.
    @available(macOS 13, iOS 16, tvOS 16, watchOS 9, *)
    public struct MarkdownSourcePosition : Hashable, Codable, Sendable {
        public let startLine: Int
        public let startColumn: Int
        public let endLine: Int
        public let endColumn: Int

        public init(startLine: Int, startColumn: Int, endLine: Int, endColumn: Int) {
            self.startLine = startLine
            self.startColumn = startColumn
            self.endLine = endLine
            self.endColumn = endColumn
        }
    }

    public init<S : AttributeScope>(markdown: String, including scope: KeyPath<AttributeScopes, S.Type>, options: MarkdownParsingOptions = .init(), baseURL: URL? = nil) throws {
        try self.init(markdown: markdown, including: S.self, options: options, baseURL: baseURL)
    }

    public init(markdown: String, options: MarkdownParsingOptions = .init(), baseURL: URL? = nil) throws {
        var translator = _MarkdownTranslator(scope: AttributeScopes.FoundationAttributes.self, options: options, baseURL: baseURL)
        self = try translator.translate(Array(markdown.utf8))
    }

    public init<S : AttributeScope>(markdown: String, including scope: S.Type, options: MarkdownParsingOptions = .init(), baseURL: URL? = nil) throws {
        var translator = _MarkdownTranslator(scope: scope, options: options._allowingExtendedAttributes, baseURL: baseURL)
        self = try translator.translate(Array(markdown.utf8))
    }

    public init<S : AttributeScope>(markdown: Data, including scope: KeyPath<AttributeScopes, S.Type>, options: MarkdownParsingOptions = .init(), baseURL: URL? = nil) throws {
        try self.init(markdown: markdown, including: S.self, options: options, baseURL: baseURL)
    }

    public init(markdown: Data, options: MarkdownParsingOptions = .init(), baseURL: URL? = nil) throws {
        var translator = _MarkdownTranslator(scope: AttributeScopes.FoundationAttributes.self, options: options, baseURL: baseURL)
        self = try translator.translate(validating: markdown)
    }

    public init<S : AttributeScope>(markdown: Data, including scope: S.Type, options: MarkdownParsingOptions = .init(), baseURL: URL? = nil) throws {
        var translator = _MarkdownTranslator(scope: scope, options: options._allowingExtendedAttributes, baseURL: baseURL)
        self = try translator.translate(validating: markdown)
    }

    public init<S : AttributeScope>(contentsOf url: URL, including scope: KeyPath<AttributeScopes, S.Type>, options: MarkdownParsingOptions = .init(), baseURL: URL? = nil) throws {
        try self.init(contentsOf: url, including: S.self, options: options, baseURL: baseURL)
    }

    public init(contentsOf url: URL, options: MarkdownParsingOptions = .init(), baseURL: URL? = nil) throws {
        try self.init(contentsOf: url, including: AttributeScopes.FoundationAttributes.self, options: options, baseURL: baseURL)
    }

    /// Links resolve against `baseURL` only: without one they stay relative, as observed on macOS 26.7.3.
    public init<S : AttributeScope>(contentsOf url: URL, including scope: S.Type, options: MarkdownParsingOptions = .init(), baseURL: URL? = nil) throws {
        try self.init(markdown: try Data(contentsOf: url), including: scope, options: options, baseURL: baseURL)
    }
}

@available(macOS 12, iOS 15, tvOS 15, watchOS 8, *)
extension AttributedString.MarkdownParsingOptions {
    // QUIRK: The initializers that take a scope or a file decode ^[text](key: value) whatever allowsExtendedAttributes
    // is, even an explicit false. A string or data without a scope, and NSAttributedString, follow the option. Observed
    // with the public API on macOS 26.7.3 (x86_64); tests/attributed_string_markdown.swift.
    fileprivate var _allowingExtendedAttributes: Self {
        var options = self
        options.allowsExtendedAttributes = true
        return options
    }
}

@available(macOS 12, iOS 15, tvOS 15, watchOS 8, *)
extension NSAttributedString {
    public convenience init(markdown: String, options: AttributedString.MarkdownParsingOptions = .init(), baseURL: URL? = nil) throws {
        var translator = _MarkdownTranslator(scope: AttributeScopes.FoundationAttributes.self, options: options, baseURL: baseURL)
        translator.isObjectiveC = true
        self.init(try translator.translate(Array(markdown.utf8)))
    }

    public convenience init(markdown: Data, options: AttributedString.MarkdownParsingOptions = .init(), baseURL: URL? = nil) throws {
        var translator = _MarkdownTranslator(scope: AttributeScopes.FoundationAttributes.self, options: options, baseURL: baseURL)
        translator.isObjectiveC = true
        self.init(try translator.translate(validating: markdown))
    }

    public convenience init(contentsOf url: URL, options: AttributedString.MarkdownParsingOptions = .init(), baseURL: URL? = nil) throws {
        try self.init(markdown: Data(contentsOf: url), options: options, baseURL: baseURL)
    }
}

// Foundation discovers this class through its existing overlay reexport,
// without a link-time dependency on Swift from the Objective-C implementation.
@available(macOS 12, iOS 15, tvOS 15, watchOS 8, *)
@objc(_DarlingFoundationMarkdownParser)
private final class _DarlingFoundationMarkdownParser: NSObject {
    @objc(parseData:syntax:failurePolicy:languageCode:allowsExtendedAttributes:appliesSourcePositionAttributes:baseURL:error:)
    static func parse(
        data: NSData,
        syntax: Int,
        failurePolicy: Int,
        languageCode: NSString?,
        allowsExtendedAttributes: Int,
        appliesSourcePositionAttributes: Int,
        baseURL: NSURL?
    ) throws -> NSAttributedString {
        var settings = AttributedString.MarkdownParsingOptions(
            allowsExtendedAttributes: allowsExtendedAttributes != 0,
            interpretedSyntax: .init(rawValue: syntax) ?? .full,
            failurePolicy: .init(rawValue: failurePolicy) ?? .throwError,
            languageCode: languageCode.map { String._unconditionallyBridgeFromObjectiveC($0) })
        if #available(macOS 13, iOS 16, tvOS 16, watchOS 9, *) {
            settings.appliesSourcePositionAttributes = appliesSourcePositionAttributes != 0
        }
        // QUIRK: With malformed UTF-8, the Objective-C data initializer
        // returns an empty attributed string under the partial policy, or
        // NSFileReadCorruptFileError under the throw policy. Verified by an
        // owned leading/interior/trailing byte control on macOS 26.7.3.
        guard let markdown = String(data: Data(referencing: data), encoding: .utf8) else {
            if settings.failurePolicy == .returnPartiallyParsedIfPossible {
                return NSAttributedString(string: "")
            }
            throw CocoaError(.fileReadCorruptFile)
        }
        let base = baseURL.map { URL._unconditionallyBridgeFromObjectiveC($0) }
        return try NSAttributedString(markdown: markdown, options: settings, baseURL: base)
    }

    @available(macOS 13, iOS 16, tvOS 16, watchOS 9, *)
    @objc(sourceRangeStartingAtLine:column:endingAtLine:column:inString:)
    static func sourceRange(startLine: Int, startColumn: Int, endLine: Int, endColumn: Int, in string: NSString) -> NSRange {
        let position = AttributedString.MarkdownSourcePosition(
            startLine: startLine, startColumn: startColumn, endLine: endLine, endColumn: endColumn)
        let source = String._unconditionallyBridgeFromObjectiveC(string)
        return position._objectiveCRange(in: source)
    }
}

/// Builds an AttributedString from cmark's tree, walked with cmark's iterator and an explicit stack so that deeply
/// nested input can't overflow the call stack.
private struct _MarkdownTranslator {
    typealias Node = UnsafeMutablePointer<cmark_node>

    /// An open container node: the attributes its content inherits and the block it opened, if any.
    struct Frame {
        var attributes: AttributeContainer
        var intent: PresentationIntent.IntentType?
        /// A list's next item ordinal, a table's body row count, or a row's cell count.
        var counter = 0
    }

    let options: AttributedString.MarkdownParsingOptions
    let baseURL: URL?
    let markdownKeys: [String : any MarkdownDecodableAttributedStringKey.Type]
    // QUIRK: For NSAttributedString a list of extended attributes that can't be parsed is an NSFileReadCorruptFileError,
    // and a value that its key can't decode is dropped without an error. Observed with the public API on macOS 26.7.3
    // (x86_64); tests/attributed_string_markdown.swift. macOS also keeps the keys that no scope has, with their JSON
    // values; this overlay drops them.
    var isObjectiveC = false
    var result = AttributedString()
    var stack: [Frame] = []
    var nextIdentity = 1

    static let urlCharacters = CharacterSet(charactersIn: "!#$%&'()*+,-./0123456789:;=?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[]_abcdefghijklmnopqrstuvwxyz~")

    init<S : AttributeScope>(scope: S.Type, options: AttributedString.MarkdownParsingOptions, baseURL: URL?) {
        self.options = options
        self.baseURL = baseURL
        markdownKeys = options.allowsExtendedAttributes ? S.markdownKeyTypes() : [:]
    }

    static func error(_ description: String) -> CocoaError {
        CocoaError(CocoaError.Code(rawValue: NSFormattingError), userInfo: [NSDebugDescriptionErrorKey: description])
    }

    /// Invalid UTF-8 is an error, unless the failure policy allows a partial result, in which case cmark replaces
    /// each invalid sequence with U+FFFD.
    mutating func translate(validating markdown: Data) throws -> AttributedString {
        if options.failurePolicy == .throwError && String(data: markdown, encoding: .utf8) == nil {
            throw Self.error("The Markdown data is not valid UTF-8")
        }
        return try translate([UInt8](markdown))
    }

    mutating func translate(_ source: [UInt8]) throws -> AttributedString {
        cmark_gfm_core_extensions_ensure_registered()
        var cmarkOptions = CMARK_OPT_VALIDATE_UTF8
        switch options.interpretedSyntax {
        case .full: break
        case .inlineOnly: cmarkOptions |= CMARK_OPT_INLINE_ONLY
        case .inlineOnlyPreservingWhitespace:
            // cmark-gfm.h's CMARK_OPT_PRESERVE_WHITESPACE, ((1 << 19) | CMARK_OPT_INLINE_ONLY), which Swift can't import.
            cmarkOptions |= (1 << 19) | CMARK_OPT_INLINE_ONLY
        }
        guard let parser = cmark_parser_new(cmarkOptions) else { throw Self.error("cmark could not create a parser") }
        defer { cmark_parser_free(parser) }
        for name in ["table", "strikethrough", "autolink"] {
            guard let ext = cmark_find_syntax_extension(name) else { throw Self.error("cmark has no \(name) extension") }
            cmark_parser_attach_syntax_extension(parser, ext)
        }
        if !source.isEmpty {
            source.withUnsafeBufferPointer { bytes in
                bytes.withMemoryRebound(to: CChar.self) { cmark_parser_feed(parser, $0.baseAddress, $0.count) }
            }
        }
        guard let document = cmark_parser_finish(parser) else { throw Self.error("cmark could not parse the document") }
        defer { cmark_node_free(document) }
        guard let iterator = cmark_iter_new(document) else { throw Self.error("cmark could not walk the document") }
        defer { cmark_iter_free(iterator) }

        var root = AttributeContainer()
        root.languageIdentifier = options.languageCode
        stack = [Frame(attributes: root)]
        while true {
            let event = cmark_iter_next(iterator)
            if event == CMARK_EVENT_DONE { break }
            let node = cmark_iter_get_node(iterator)!
            if event == CMARK_EVENT_EXIT {
                stack.removeLast()
            } else {
                try enter(node)
            }
        }
        return result
    }

    /// Handles a leaf, or pushes the frame for a container; cmark reports every container's exit.
    mutating func enter(_ node: Node) throws {
        var attributes = stack[stack.count - 1].attributes
        func add(_ intent: InlinePresentationIntent) {
            attributes.inlinePresentationIntent = (attributes.inlinePresentationIntent ?? []).union(intent)
        }
        switch Self.type(of: node) {
        // Leaves
        case "text":
            append(Self.string(cmark_node_get_literal(node)), attributes: attributes, node: node)
        case "softbreak":
            add(.softBreak)
            append(" ", attributes: attributes, node: node)
        case "linebreak":
            add(.lineBreak)
            append("\n", attributes: attributes, node: node)
        case "code":
            add(.code)
            append(Self.string(cmark_node_get_literal(node)), attributes: attributes, node: node)
        case "html_inline":
            add(.inlineHTML)
            append(Self.string(cmark_node_get_literal(node)), attributes: attributes, node: node)
        case "code_block":
            let info = Self.string(cmark_node_get_fence_info(node)).split(whereSeparator: \.isWhitespace).first.map(String.init)
            attributes.presentationIntent = presentationIntent(adding: makeIntent(.codeBlock(languageHint: info)))
            append(Self.string(cmark_node_get_literal(node)), attributes: attributes, node: node)
        case "html_block":
            attributes.presentationIntent = presentationIntent(adding: nil)
            add(.blockHTML)
            append(Self.string(cmark_node_get_literal(node)), attributes: attributes, node: node)
        case "thematic_break":
            // A thematic break has no text for an attribute to cover.
            break

        // Blocks
        case "paragraph":
            pushBlock(.paragraph, attributes: attributes, textBlock: true)
        case "heading":
            pushBlock(.header(level: Int(cmark_node_get_heading_level(node))), attributes: attributes, textBlock: true)
        case "block_quote":
            pushBlock(.blockQuote, attributes: attributes, textBlock: false)
        case "list":
            let ordered = cmark_node_get_list_type(node) == CMARK_ORDERED_LIST
            if ordered {
                attributes.listItemDelimiter = cmark_node_get_list_delim(node) == CMARK_PAREN_DELIM ? ")" : "."
            } else {
                switch cmark_node_get_list_marker(node) {
                case CMARK_PLUS_LIST_MARKER: attributes.listItemDelimiter = "+"
                case CMARK_ASTERISK_LIST_MARKER: attributes.listItemDelimiter = "*"
                default: attributes.listItemDelimiter = "-"
                }
            }
            pushBlock(ordered ? .orderedList : .unorderedList, attributes: attributes, textBlock: false)
            stack[stack.count - 1].counter = ordered ? Int(cmark_node_get_list_start(node)) : 1
        case "item":
            let ordinal = stack[stack.count - 1].counter
            stack[stack.count - 1].counter += 1
            pushBlock(.listItem(ordinal: ordinal), attributes: attributes, textBlock: false)
        case "table":
            let alignments = cmark_gfm_extensions_get_table_alignments(node)
            let columns = (0..<Int(cmark_gfm_extensions_get_table_columns(node))).map { index -> PresentationIntent.TableColumn in
                switch alignments?[index] {
                case UInt8(ascii: "c"): return .init(alignment: .center)
                case UInt8(ascii: "r"): return .init(alignment: .right)
                default: return .init(alignment: .left)
                }
            }
            pushBlock(.table(columns: columns), attributes: attributes, textBlock: false)
        case "table_header":
            pushBlock(.tableHeaderRow, attributes: attributes, textBlock: false)
        case "table_row":
            stack[stack.count - 1].counter += 1
            pushBlock(.tableRow(rowIndex: stack[stack.count - 1].counter), attributes: attributes, textBlock: false)
        case "table_cell":
            let column = stack[stack.count - 1].counter
            stack[stack.count - 1].counter += 1
            pushBlock(.tableCell(columnIndex: column), attributes: attributes, textBlock: true)

        // Inline containers
        case "emph":
            add(.emphasized)
            stack.append(Frame(attributes: attributes))
        case "strong":
            add(.stronglyEmphasized)
            stack.append(Frame(attributes: attributes))
        case "strikethrough":
            add(.strikethrough)
            stack.append(Frame(attributes: attributes))
        case "link":
            attributes.link = try url(of: node)
            stack.append(Frame(attributes: attributes))
        case "image":
            attributes.imageURL = try url(of: node)
            stack.append(Frame(attributes: attributes))
        case "attribute":
            if options.allowsExtendedAttributes {
                attributes.merge(try extendedAttributes(Self.string(cmark_node_get_attributes(node))))
            }
            stack.append(Frame(attributes: attributes))
        default:
            stack.append(Frame(attributes: attributes))
        }
    }

    /// Opens a block. A text block (paragraph, header, table cell) also gives its content the presentation intent.
    mutating func pushBlock(_ kind: PresentationIntent.Kind, attributes: AttributeContainer, textBlock: Bool) {
        var attributes = attributes
        let intent = makeIntent(kind)
        if textBlock {
            attributes.presentationIntent = presentationIntent(adding: intent)
        }
        stack.append(Frame(attributes: attributes, intent: intent))
    }

    mutating func makeIntent(_ kind: PresentationIntent.Kind) -> PresentationIntent.IntentType? {
        guard options.interpretedSyntax == .full else { return nil }
        defer { nextIdentity += 1 }
        return PresentationIntent.IntentType(kind: kind, identity: nextIdentity)
    }

    /// `innermost` inside every open block, innermost first; nil when there is none.
    func presentationIntent(adding innermost: PresentationIntent.IntentType?) -> PresentationIntent? {
        let types = (innermost.map { [$0] } ?? []) + stack.reversed().compactMap(\.intent)
        return types.isEmpty ? nil : PresentationIntent(types: types)
    }

    mutating func append(_ text: String, attributes: AttributeContainer, node: Node) {
        var attributes = attributes
        // cmark gives soft and hard breaks no position (line 0), so they get no source position attribute.
        if options.appliesSourcePositionAttributes && cmark_node_get_start_line(node) != 0 {
            attributes.markdownSourcePosition = AttributedString.MarkdownSourcePosition(
                startLine: Int(cmark_node_get_start_line(node)), startColumn: Int(cmark_node_get_start_column(node)),
                endLine: Int(cmark_node_get_end_line(node)), endColumn: Int(cmark_node_get_end_column(node)))
        }
        result.append(AttributedString(text, attributes: attributes))
    }

    /// The link or image destination, percent-encoded where cmark left it raw, resolved against the base URL.
    /// An empty destination has no URL.
    func url(of node: Node) throws -> URL? {
        let destination = Self.string(cmark_node_get_url(node))
        if destination.isEmpty { return nil }
        let encoded = destination.addingPercentEncoding(withAllowedCharacters: Self.urlCharacters) ?? destination
        if let url = URL(string: encoded, relativeTo: baseURL) { return url }
        return try recover(Self.error("Invalid link destination '\(destination)'"))
    }

    /// Under `.throwError` the error of the decoder or of the attribute's key is thrown as it is, like on macOS 26.7.3.
    func extendedAttributes(_ list: String) throws -> AttributeContainer {
        do {
            let decoder = JSONDecoder()
            decoder.userInfo[_markdownKeysUserInfoKey] = markdownKeys
            if isObjectiveC { decoder.userInfo[_dropsInvalidValuesUserInfoKey] = true }
            // JSON5's Infinity and NaN, which _jsonObject writes as strings
            decoder.nonConformingFloatDecodingStrategy = .convertFromString(positiveInfinity: "Infinity", negativeInfinity: "-Infinity", nan: "NaN")
            let json = try _jsonObject(fromExtendedAttributes: list)
            return try decoder.decode(_ExtendedAttributes.self, from: Data(json.utf8)).container
        } catch {
            return try recover(isObjectiveC ? CocoaError(.fileReadCorruptFile, userInfo: [NSUnderlyingErrorKey: error]) : error) ?? AttributeContainer()
        }
    }

    /// Throws under `.throwError`; otherwise drops what failed and parsing goes on.
    func recover<T>(_ error: any Error) throws -> T? {
        if options.failurePolicy == .throwError { throw error }
        return nil
    }

    static func type(of node: Node) -> String {
        string(cmark_node_get_type_string(node))
    }

    static func string(_ pointer: UnsafePointer<CChar>?) -> String {
        pointer.map { String(cString: $0) } ?? ""
    }
}

// MARK: Extended attributes

private let _markdownKeysUserInfoKey = CodingUserInfoKey(rawValue: "Foundation.MarkdownDecodableAttributedStringKeys")!

private let _dropsInvalidValuesUserInfoKey = CodingUserInfoKey(rawValue: "Foundation.MarkdownDropsInvalidAttributeValues")!

private struct _ExtendedAttributes : Decodable {
    struct Key : CodingKey {
        var stringValue: String
        var intValue: Int? { nil }
        init(stringValue: String) { self.stringValue = stringValue }
        init?(intValue: Int) { nil }
    }

    var container = AttributeContainer()

    init(from decoder: any Decoder) throws {
        let keys = decoder.userInfo[_markdownKeysUserInfoKey] as! [String : any MarkdownDecodableAttributedStringKey.Type]
        let values = try decoder.container(keyedBy: Key.self)
        for key in values.allKeys {
            guard let type = keys[key.stringValue] else { continue }
            do {
                try Self.decode(type, from: values.superDecoder(forKey: key), into: &container)
            } catch where decoder.userInfo[_dropsInvalidValuesUserInfoKey] != nil {
                // see _MarkdownTranslator.isObjectiveC
            }
        }
    }

    private static func decode<K : MarkdownDecodableAttributedStringKey>(_ key: K.Type, from decoder: any Decoder, into container: inout AttributeContainer) throws {
        container[K.self] = try K.decodeMarkdown(from: decoder)
    }
}

/// Rewrites an extended-attribute list (`key: 'value', other: 2`, JSON5 that may leave out the braces) as strict JSON, because the
/// overlay's JSONDecoder does not take JSON5. Infinity and NaN become strings, see `extendedAttributes(_:)`.
private func _jsonObject(fromExtendedAttributes list: String) throws -> String {
    let scalars = Array(list.unicodeScalars)
    var json = ""
    /// The last thing written, white space aside: a comma may only be dropped after a value.
    var last: Unicode.Scalar = "{"
    var i = 0
    func corrupted(_ what: String) -> DecodingError {
        DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "\(what) in extended attributes '\(list)'"))
    }
    func isIdentifierPart(_ c: Unicode.Scalar) -> Bool {
        c == "_" || c == "$" || c.properties.isAlphabetic || c.properties.numericType != nil
    }
    func hexadecimal(_ range: Range<Int>) -> UInt32? {
        guard range.upperBound <= scalars.count, scalars[range].allSatisfy(\.properties.isASCIIHexDigit) else { return nil }
        return UInt32(String(String.UnicodeScalarView(scalars[range])), radix: 16)
    }
    /// The index after white space and comments.
    func skipSpace(from start: Int) throws -> Int {
        var i = start
        while i < scalars.count {
            if scalars[i].properties.isWhitespace {
                i += 1
            } else if scalars[i] == "/", i + 1 < scalars.count, scalars[i + 1] == "/" {
                while i < scalars.count && scalars[i] != "\n" && scalars[i] != "\r" { i += 1 }
            } else if scalars[i] == "/", i + 1 < scalars.count, scalars[i + 1] == "*" {
                i += 2
                while i + 1 < scalars.count && !(scalars[i] == "*" && scalars[i + 1] == "/") { i += 1 }
                guard i + 1 < scalars.count else { throw corrupted("Unterminated comment") }
                i += 2
            } else {
                break
            }
        }
        return i
    }
    func string() throws -> String {
        let quote = scalars[i]
        var result = "\""
        i += 1
        while i < scalars.count && scalars[i] != quote {
            if scalars[i] == "\\" && i + 1 < scalars.count {
                let escaped = scalars[i + 1]
                i += 2
                switch escaped {
                case "\"", "\\", "/", "b", "f", "n", "r", "t": result += "\\\(escaped)"
                case "u":
                    guard hexadecimal(i..<(i + 4)) != nil else { throw corrupted("Invalid escape") }
                    result += "\\u"
                case "'": result += "'"
                case "\n": result += "\\n"
                case "x":
                    guard let value = hexadecimal(i..<(i + 2)) else { throw corrupted("Invalid escape") }
                    result += value < 16 ? "\\u000\(String(value, radix: 16))" : "\\u00\(String(value, radix: 16))"
                    i += 2
                default: throw corrupted("Invalid escape") // the escapes that macOS 26.7.3 rejects too, such as \0 and \v
                }
                continue
            }
            if scalars[i] == "\"" { result += "\\" }
            result.unicodeScalars.append(scalars[i])
            i += 1
        }
        guard i < scalars.count else { throw corrupted("Unterminated string") }
        i += 1
        return result + "\""
    }
    func number() throws -> String {
        var sign = ""
        if scalars[i] == "+" || scalars[i] == "-" {
            if scalars[i] == "-" { sign = "-" }
            i += 1
        }
        let start = i
        while i < scalars.count, isIdentifierPart(scalars[i]) || scalars[i] == "."
                || ((scalars[i] == "+" || scalars[i] == "-") && i > start && (scalars[i - 1] == "e" || scalars[i - 1] == "E")) {
            i += 1
        }
        var text = String(String.UnicodeScalarView(scalars[start..<i]))
        if text == "Infinity" { return "\"\(sign)Infinity\"" }
        if text == "NaN" { return "\"NaN\"" }
        if text.hasPrefix("0x") || text.hasPrefix("0X") {
            guard let value = UInt64(text.dropFirst(2), radix: 16) else { throw corrupted("Invalid number") }
            return sign + String(value)
        }
        guard text.unicodeScalars.contains(where: { ("0"..."9").contains($0) }) else { throw corrupted("Invalid number") }
        if text.hasPrefix(".") { text = "0" + text }
        if let point = text.firstIndex(of: ".") {
            let next = text.index(after: point)
            if next == text.endIndex || !("0"..."9").contains(text[next]) { text.insert("0", at: next) }
        }
        return sign + text
    }
    i = try skipSpace(from: i)
    let hasBraces = i < scalars.count && scalars[i] == "{"
    while true {
        i = try skipSpace(from: i)
        guard i < scalars.count else { break }
        let c = scalars[i]
        if c == "\"" || c == "'" {
            json += try string()
        } else if c == "+" || c == "-" || c == "." || ("0"..."9").contains(c) {
            json += try number()
        } else if isIdentifierPart(c) {
            let start = i
            while i < scalars.count && isIdentifierPart(scalars[i]) { i += 1 }
            let word = String(String.UnicodeScalarView(scalars[start..<i]))
            let next = try skipSpace(from: i)
            let isKey = next < scalars.count && scalars[next] == ":"
            json += isKey || word == "Infinity" || word == "NaN" ? "\"\(word)\"" : word
        } else {
            i += 1
            if c == "," && last != "{" && last != "[" && last != "," {
                let next = try skipSpace(from: i)
                if next < scalars.count && scalars[next] != "}" && scalars[next] != "]" { json += "," }
            } else {
                json.unicodeScalars.append(c)
            }
        }
        json += " "
        last = c
    }
    return hasBraces ? json : "{\(json)}"
}
