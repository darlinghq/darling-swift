// Symbols.framework (macOS 14+) is closed source and Swift-native. Apps bind 22 mangled symbols
// from it; every one is a consequence of the declarations below plus `-module-name Symbols` and
// `-enable-library-evolution`, so swiftc emits the manglings rather than anyone transcribing them.
// See overlays/README.md for where the symbol set comes from.
//
// The effect types are opaque value descriptors: their behaviour lives in the renderer, which
// Darling does not have. Each one carries a variant tag so the values a caller gets back are
// distinct rather than one inert placeholder reused, and none of them fabricates data a caller
// could read back and act on. `SymbolEffect.configuration` also returns an inert opaque
// descriptor instead of trapping, because SwiftUI evaluates `.symbolEffect(...)` on standard
// controls (such as macOS Settings sidebar rows) and trapping aborts any app rendering them.

public struct SymbolEffectConfiguration {
	var storage: UInt64
}

public protocol SymbolEffect {
	var configuration: SymbolEffectConfiguration { get }
}

extension SymbolEffect {
	public var configuration: SymbolEffectConfiguration {
		SymbolEffectConfiguration(storage: 0)
	}
}

// The effects that can drive a content transition between two symbols (SwiftUI's ContentTransition.symbolEffect).
@_marker public protocol ContentTransitionSymbolEffect {}

public struct AutomaticSymbolEffect: SymbolEffect, ContentTransitionSymbolEffect {
	public init() {}
}

public struct BounceSymbolEffect: SymbolEffect {
	var variant: UInt8
	init(variant: UInt8) { self.variant = variant }
	public init() { variant = 0 }
	public var down: BounceSymbolEffect { BounceSymbolEffect(variant: 1) }
	public var wholeSymbol: BounceSymbolEffect { BounceSymbolEffect(variant: 2) }
}

public struct ReplaceSymbolEffect: SymbolEffect, ContentTransitionSymbolEffect {
	var variant: UInt8
	init(variant: UInt8) { self.variant = variant }
	public init() { variant = 0 }
	public var downUp: ReplaceSymbolEffect { ReplaceSymbolEffect(variant: 1) }
	public static var downUp: ReplaceSymbolEffect { ReplaceSymbolEffect(variant: 1) }
	public var byLayer: ReplaceSymbolEffect { ReplaceSymbolEffect(variant: variant | 0x10) }

	public struct MagicReplace: SymbolEffect, ContentTransitionSymbolEffect {
		let fallback: ReplaceSymbolEffect
	}

	public func magic(fallback: ReplaceSymbolEffect) -> MagicReplace {
		MagicReplace(fallback: fallback)
	}
}

public struct VariableColorSymbolEffect: SymbolEffect {
	var variant: UInt8
	init(variant: UInt8) { self.variant = variant }
	public init() { variant = 0 }
	public var cumulative: VariableColorSymbolEffect { VariableColorSymbolEffect(variant: 1) }
	public var dimInactiveLayers: VariableColorSymbolEffect { VariableColorSymbolEffect(variant: 2) }
	public var iterative: VariableColorSymbolEffect { VariableColorSymbolEffect(variant: 3) }
}

public struct SymbolEffectOptions {
	var variant: UInt8
	init(variant: UInt8) { self.variant = variant }
	public static var `default`: SymbolEffectOptions { SymbolEffectOptions(variant: 0) }
	public static var nonRepeating: SymbolEffectOptions { SymbolEffectOptions(variant: 1) }
	var speed: Double = 1
	public static func speed(_ speed: Double) -> SymbolEffectOptions {
		var options = SymbolEffectOptions(variant: 0)
		options.speed = speed
		return options
	}
}
