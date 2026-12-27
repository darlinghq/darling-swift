// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

public protocol TipOption: Sendable {}

extension Tips {
    public struct MaxDisplayCount: TipOption {
        let limit: Int
        public init(_ maxDisplayCount: Int) { limit = maxDisplayCount }
    }

    /// The longest time that a tip is displayed, in all its displays together. A display lasts at least 60 seconds
    /// before it counts as too long.
    public struct MaxDisplayDuration: TipOption {
        static let shortestDisplay: TimeInterval = 60
        let limit: TimeInterval
        public init(_ maxDisplayDuration: TimeInterval) { limit = maxDisplayDuration }
    }

    public struct IgnoresDisplayFrequency: TipOption {
        let ignores: Bool
        public init(_ ignoresDisplayFrequency: Bool) { ignores = ignoresDisplayFrequency }
    }

    /// Not a public name of macOS.
    // GUESS: what the option does is not known. It is only remembered.
    @_spi(TipKitPrivate) public struct UsesConstellation: TipOption {
        let uses: Bool
        public init(_ usesConstellation: Bool) { uses = usesConstellation }
    }

    private struct OptionList: TipOption {
        let options: [any TipOption]
    }

    @resultBuilder public struct OptionsBuilder {
        public static func buildExpression(_ child: some TipOption) -> some TipOption { child }

        public static func buildExpression(_ child: [some TipOption]) -> some TipOption {
            OptionList(options: child)
        }

        @_disfavoredOverload
        public static func buildExpression(_ child: [(any TipOption)?]) -> some TipOption {
            OptionList(options: child.compactMap { $0 })
        }

        public static func buildBlock() -> some TipOption { OptionList(options: []) }

        public static func buildPartialBlock(first: some TipOption) -> some TipOption { first }

        public static func buildPartialBlock(accumulated: some TipOption, next: some TipOption) -> some TipOption {
            OptionList(options: [accumulated, next])
        }

        public static func buildFinalResult(_ component: some TipOption) -> [any TipOption] {
            flatten(component)
        }

        private static func flatten(_ option: any TipOption) -> [any TipOption] {
            (option as? OptionList)?.options.flatMap { flatten($0) } ?? [option]
        }
    }
}
