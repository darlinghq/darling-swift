// Symbols.framework (macOS 14+) is closed source and Swift-native. Apps bind 22 mangled symbols
// from it; every one is a consequence of the declarations below plus `-module-name Symbols` and
// `-enable-library-evolution`, so swiftc emits the manglings rather than anyone transcribing them.
// See overlays/README.md for where the symbol set comes from.
//
// The effect types are opaque value descriptors: their behaviour lives in the renderer, which
// Darling does not have. Each one carries a variant tag so the values a caller gets back are
// distinct rather than one inert placeholder reused, and none of them fabricates data a caller
// could read back and act on. `SymbolEffect.configuration` is the exception: its result is a real
// information-bearing value whose Apple layout is not known here, so it traps instead.

public struct SymbolEffectConfiguration {
	var storage: UInt64
}

public protocol SymbolEffect {
	var configuration: SymbolEffectConfiguration { get }
}

extension SymbolEffect {
	public var configuration: SymbolEffectConfiguration {
		fatalError("Symbols.framework on Darling is an ABI shim: SymbolEffect.configuration has no implementation")
	}
}

// The effects that can drive a content transition between two symbols (SwiftUI's ContentTransition.symbolEffect).
// It refines SymbolEffect, as the public documentation of the protocol lists it (not read from a binary), so that
// code that takes a SymbolEffect accepts one.
public protocol ContentTransitionSymbolEffect: SymbolEffect {}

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
}
