// SPDX-License-Identifier: GPL-3.0-or-later

public protocol TipOption: Sendable {}

extension Tips {
    public struct MaxDisplayCount: TipOption {
        let limit: Int
        public init(_ maxDisplayCount: Int) { limit = maxDisplayCount }
    }

    public struct IgnoresDisplayFrequency: TipOption {
        let ignores: Bool
        public init(_ ignoresDisplayFrequency: Bool) { ignores = ignoresDisplayFrequency }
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
