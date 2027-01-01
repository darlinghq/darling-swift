// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Lubos Dolezel

// The library and preview types of the SDK's DeveloperToolsSupport.swiftinterface. Nothing in Darling shows a library or
// a preview and clients cannot read these values back, so they are empty.
import CoreGraphics

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, visionOS 1.0, *)
public struct LibraryItem {
    @available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, visionOS 1.0, *)
    public struct Category {
        public static let effect = Category()
        public static let layout = Category()
        public static let control = Category()
        public static let other = Category()
    }

    // The snippet is only there for Xcode to read from the source, so it is not evaluated.
    public init<SnippetExpressionType>(
        _ snippet: @autoclosure () -> SnippetExpressionType, visible: Bool = true, title: String? = nil,
        category: Category = .other, matchingSignature: String? = nil
    ) {}
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, visionOS 1.0, *)
@resultBuilder
public struct LibraryContentBuilder {
    public static func buildBlock(_ segments: [LibraryItem]...) -> [LibraryItem] { segments.flatMap { $0 } }
    public static func buildExpression(_ item: LibraryItem) -> [LibraryItem] { [item] }
    public static func buildExpression(_ items: [LibraryItem]) -> [LibraryItem] { items }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, visionOS 1.0, *)
public protocol LibraryContentProvider {
    associatedtype ModifierBase = Any
    @LibraryContentBuilder var views: [LibraryItem] { get }
    @LibraryContentBuilder func modifiers(base: Self.ModifierBase) -> [LibraryItem]
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, visionOS 1.0, *)
extension LibraryContentProvider {
    public var views: [LibraryItem] { [] }
    public func modifiers(base: Self.ModifierBase) -> [LibraryItem] { [] }
}

// The interface has no public initialiser.
@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
@MainActor public struct Preview {
    nonisolated init() {}
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension Preview: Sendable {}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension Preview {
    @available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
    public enum ViewTraits {}
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, visionOS 2.0, *)
@resultBuilder
public struct PreviewBodyBuilder<Content> {
    public static func buildBlock(_ content: Content) -> Content { content }

    @available(*, unavailable, message: "This builder requires exactly one content expression")
    public static func buildBlock(_: Content...) -> Content { fatalError() }

    @available(*, unavailable, message: "This builder does not support control flow statements")
    public static func buildOptional(_: Content?) -> Content { fatalError() }

    @available(*, unavailable, message: "This builder does not support control flow statements")
    public static func buildEither(first: Content) -> Content { fatalError() }

    @available(*, unavailable, message: "This builder does not support control flow statements")
    public static func buildEither(second: Content) -> Content { fatalError() }

    @available(*, unavailable, message: "This builder does not support control flow statements")
    public static func buildLimitedAvailability(_: Content) -> Content { fatalError() }
}

@available(*, unavailable)
extension PreviewBodyBuilder: Sendable {}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, visionOS 1.0, *)
@resultBuilder
public struct PreviewMacroBodyBuilder<Content> {
    public static func buildBlock(_ content: Content) -> Content { content }

    @available(*, unavailable, message: "This builder requires exactly one content expression")
    public static func buildBlock(_: Content...) -> Content { fatalError() }

    @available(*, unavailable, message: "This builder does not support control flow statements")
    public static func buildOptional(_: Content?) -> Content { fatalError() }

    @available(*, unavailable, message: "This builder does not support control flow statements")
    public static func buildEither(first: Content) -> Content { fatalError() }

    @available(*, unavailable, message: "This builder does not support control flow statements")
    public static func buildEither(second: Content) -> Content { fatalError() }

    @available(*, unavailable, message: "This builder does not support control flow statements")
    public static func buildLimitedAvailability(_: Content) -> Content { fatalError() }
}

@available(*, unavailable)
extension PreviewMacroBodyBuilder: Sendable {}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
public protocol PreviewRegistry {
    static var fileID: String { get }
    static var line: Int { get }
    static var column: Int { get }
    @MainActor static func makePreview() throws -> Preview
    @available(*, deprecated, message: "This method is not called. Please implement makePreview() instead.")
    static var preview: Preview { get }
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension PreviewRegistry {
    // A guess: the requirement is documented as never called, so an empty preview stands in for it.
    public static var preview: Preview { Preview() }
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
public struct PreviewUnavailable: Error {
    public init() {}
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
@MainActor public struct PreviewTrait<T> {
    private init(empty: Void) {}

    @available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, visionOS 2.0, *)
    @MainActor public init(_ traits: PreviewTrait<T>...) {}
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension PreviewTrait: Sendable {}

@available(visionOS 1.0, *)
@available(iOS, unavailable)
@available(macOS, unavailable)
@available(watchOS, unavailable)
@available(tvOS, unavailable)
public struct PreviewCamera: Sendable {}

@available(visionOS 1.0, *)
@available(iOS, unavailable)
@available(macOS, unavailable)
@available(watchOS, unavailable)
@available(tvOS, unavailable)
@resultBuilder
public struct PreviewCameraBuilder {
    public static func buildExpression(_ camera: PreviewCamera) -> [PreviewCamera] { [camera] }
    public static func buildExpression(_ cameras: [PreviewCamera]) -> [PreviewCamera] { cameras }
    public static func buildPartialBlock(first: [PreviewCamera]) -> [PreviewCamera] { first }
    public static func buildPartialBlock(accumulated: [PreviewCamera], next: [PreviewCamera]) -> [PreviewCamera] {
        accumulated + next
    }
    public static func buildArray(_ components: [[PreviewCamera]]) -> [PreviewCamera] { components.flatMap { $0 } }
}

extension PreviewTrait where T == Preview.ViewTraits {
    @available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
    @MainActor public static var assistiveAccess: PreviewTrait<Preview.ViewTraits> { .init(empty: ()) }
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension PreviewTrait where T == Preview.ViewTraits {
    @MainActor public static var defaultLayout: PreviewTrait<Preview.ViewTraits> { .init(empty: ()) }
    @MainActor public static var sizeThatFitsLayout: PreviewTrait<Preview.ViewTraits> { .init(empty: ()) }

    @MainActor public static func fixedLayout(width: CGFloat, height: CGFloat) -> PreviewTrait<T> {
        .init(empty: ())
    }

    @available(visionOS 1.0, *)
    @available(iOS, unavailable)
    @available(macOS, unavailable)
    @available(watchOS, unavailable)
    @available(tvOS, unavailable)
    @MainActor public static func fixedLayout(width: CGFloat, height: CGFloat, depth: CGFloat) -> PreviewTrait<T> {
        .init(empty: ())
    }

    @MainActor public static var portrait: PreviewTrait<Preview.ViewTraits> { .init(empty: ()) }
    @MainActor public static var landscapeLeft: PreviewTrait<Preview.ViewTraits> { .init(empty: ()) }
    @MainActor public static var landscapeRight: PreviewTrait<Preview.ViewTraits> { .init(empty: ()) }
    @MainActor public static var portraitUpsideDown: PreviewTrait<Preview.ViewTraits> { .init(empty: ()) }
}
