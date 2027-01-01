// The public Swift interface of Symbols.framework (macOS 14 and later), written from its declarations in the macOS SDK.
// swiftc emits the symbol names from them, given `-module-name Symbols` and `-enable-library-evolution`.
//
// Darling has no renderer that animates symbols, so an effect only holds what was asked for. Its settings are
// independent of each other and the last choice of a setting wins, which also decides what is equal, as on macOS.

public protocol SymbolEffect: Hashable, Sendable {
	var configuration: SymbolEffectConfiguration { get }
}

// What an effect asks for: the effect itself.
public struct SymbolEffectConfiguration: Hashable, @unchecked Sendable {
	private let effect: AnyHashable

	init(_ effect: some SymbolEffect) { self.effect = AnyHashable(effect) }
}

extension SymbolEffect {
	func setting<T>(_ property: WritableKeyPath<Self, T?>, _ value: T) -> Self {
		var copy = self
		copy[keyPath: property] = value
		return copy
	}
}

enum Layers { case byLayer, wholeSymbol, individually }
enum VerticalDirection { case up, down }
enum Rotation { case clockwise, counterClockwise }

public struct PulseSymbolEffect: SymbolEffect {
	var layers: Layers?

	@usableFromInline init() {}

	public var byLayer: PulseSymbolEffect { setting(\.layers, .byLayer) }
	public var wholeSymbol: PulseSymbolEffect { setting(\.layers, .wholeSymbol) }

	public var configuration: SymbolEffectConfiguration { SymbolEffectConfiguration(self) }
}

extension SymbolEffect where Self == PulseSymbolEffect {
	@_alwaysEmitIntoClient public static var pulse: PulseSymbolEffect { PulseSymbolEffect() }
}

public struct BounceSymbolEffect: SymbolEffect {
	var direction: VerticalDirection?
	var layers: Layers?

	@usableFromInline init() {}

	public var up: BounceSymbolEffect { setting(\.direction, .up) }
	public var down: BounceSymbolEffect { setting(\.direction, .down) }
	public var byLayer: BounceSymbolEffect { setting(\.layers, .byLayer) }
	public var wholeSymbol: BounceSymbolEffect { setting(\.layers, .wholeSymbol) }

	public var configuration: SymbolEffectConfiguration { SymbolEffectConfiguration(self) }
}

extension SymbolEffect where Self == BounceSymbolEffect {
	@_alwaysEmitIntoClient public static var bounce: BounceSymbolEffect { BounceSymbolEffect() }
}

public struct VariableColorSymbolEffect: SymbolEffect {
	enum Reversal: Hashable { case reversing, nonReversing }
	enum Fill: Hashable { case cumulative, iterative }
	enum InactiveLayers: Hashable { case hideInactiveLayers, dimInactiveLayers }
	var reversal: Reversal?
	var fill: Fill?
	var inactiveLayers: InactiveLayers?

	@usableFromInline init() {}

	public var reversing: VariableColorSymbolEffect { setting(\.reversal, .reversing) }
	public var nonReversing: VariableColorSymbolEffect { setting(\.reversal, .nonReversing) }
	public var cumulative: VariableColorSymbolEffect { setting(\.fill, .cumulative) }
	public var iterative: VariableColorSymbolEffect { setting(\.fill, .iterative) }
	public var hideInactiveLayers: VariableColorSymbolEffect { setting(\.inactiveLayers, .hideInactiveLayers) }
	public var dimInactiveLayers: VariableColorSymbolEffect { setting(\.inactiveLayers, .dimInactiveLayers) }

	public var configuration: SymbolEffectConfiguration { SymbolEffectConfiguration(self) }
}

extension SymbolEffect where Self == VariableColorSymbolEffect {
	@_alwaysEmitIntoClient public static var variableColor: VariableColorSymbolEffect { VariableColorSymbolEffect() }
}

public struct ScaleSymbolEffect: SymbolEffect {
	var direction: VerticalDirection?
	var layers: Layers?

	@usableFromInline init() {}

	public var up: ScaleSymbolEffect { setting(\.direction, .up) }
	public var down: ScaleSymbolEffect { setting(\.direction, .down) }
	public var byLayer: ScaleSymbolEffect { setting(\.layers, .byLayer) }
	public var wholeSymbol: ScaleSymbolEffect { setting(\.layers, .wholeSymbol) }

	public var configuration: SymbolEffectConfiguration { SymbolEffectConfiguration(self) }
}

extension SymbolEffect where Self == ScaleSymbolEffect {
	@_alwaysEmitIntoClient public static var scale: ScaleSymbolEffect { ScaleSymbolEffect() }
}

public struct AppearSymbolEffect: SymbolEffect {
	var direction: VerticalDirection?
	var layers: Layers?

	@usableFromInline init() {}

	public var up: AppearSymbolEffect { setting(\.direction, .up) }
	public var down: AppearSymbolEffect { setting(\.direction, .down) }
	public var byLayer: AppearSymbolEffect { setting(\.layers, .byLayer) }
	public var wholeSymbol: AppearSymbolEffect { setting(\.layers, .wholeSymbol) }

	public var configuration: SymbolEffectConfiguration { SymbolEffectConfiguration(self) }
}

extension SymbolEffect where Self == AppearSymbolEffect {
	@_alwaysEmitIntoClient public static var appear: AppearSymbolEffect { AppearSymbolEffect() }
}

public struct DisappearSymbolEffect: SymbolEffect {
	var direction: VerticalDirection?
	var layers: Layers?

	@usableFromInline init() {}

	public var up: DisappearSymbolEffect { setting(\.direction, .up) }
	public var down: DisappearSymbolEffect { setting(\.direction, .down) }
	public var byLayer: DisappearSymbolEffect { setting(\.layers, .byLayer) }
	public var wholeSymbol: DisappearSymbolEffect { setting(\.layers, .wholeSymbol) }

	public var configuration: SymbolEffectConfiguration { SymbolEffectConfiguration(self) }
}

extension SymbolEffect where Self == DisappearSymbolEffect {
	@_alwaysEmitIntoClient public static var disappear: DisappearSymbolEffect { DisappearSymbolEffect() }
}

public struct ReplaceSymbolEffect: SymbolEffect {
	enum Direction: Hashable { case downUp, upUp, offUp }
	var direction: Direction?
	var layers: Layers?

	@usableFromInline init() {}

	public var downUp: ReplaceSymbolEffect { setting(\.direction, .downUp) }
	public var upUp: ReplaceSymbolEffect { setting(\.direction, .upUp) }
	public var offUp: ReplaceSymbolEffect { setting(\.direction, .offUp) }
	public var byLayer: ReplaceSymbolEffect { setting(\.layers, .byLayer) }
	public var wholeSymbol: ReplaceSymbolEffect { setting(\.layers, .wholeSymbol) }

	public var configuration: SymbolEffectConfiguration { SymbolEffectConfiguration(self) }
}

extension SymbolEffect where Self == ReplaceSymbolEffect {
	@_alwaysEmitIntoClient public static var replace: ReplaceSymbolEffect { ReplaceSymbolEffect() }
}

public struct AutomaticSymbolEffect: SymbolEffect {
	@usableFromInline init() {}

	public var configuration: SymbolEffectConfiguration { SymbolEffectConfiguration(self) }
}

extension SymbolEffect where Self == AutomaticSymbolEffect {
	@_alwaysEmitIntoClient public static var automatic: AutomaticSymbolEffect { AutomaticSymbolEffect() }
}

public struct WiggleSymbolEffect: SymbolEffect {
	enum Direction: Hashable { case clockwise, counterClockwise, left, right, up, down, forward, backward, custom(Double) }
	var direction: Direction?
	var layers: Layers?

	@usableFromInline init() {}

	public var clockwise: WiggleSymbolEffect { setting(\.direction, .clockwise) }
	public var counterClockwise: WiggleSymbolEffect { setting(\.direction, .counterClockwise) }
	public var left: WiggleSymbolEffect { setting(\.direction, .left) }
	public var right: WiggleSymbolEffect { setting(\.direction, .right) }
	public var up: WiggleSymbolEffect { setting(\.direction, .up) }
	public var down: WiggleSymbolEffect { setting(\.direction, .down) }
	public var forward: WiggleSymbolEffect { setting(\.direction, .forward) }
	public var backward: WiggleSymbolEffect { setting(\.direction, .backward) }
	public func custom(angle: Double) -> WiggleSymbolEffect { setting(\.direction, .custom(angle)) }
	public var byLayer: WiggleSymbolEffect { setting(\.layers, .byLayer) }
	public var wholeSymbol: WiggleSymbolEffect { setting(\.layers, .wholeSymbol) }

	public var configuration: SymbolEffectConfiguration { SymbolEffectConfiguration(self) }
}

extension SymbolEffect where Self == WiggleSymbolEffect {
	@_alwaysEmitIntoClient public static var wiggle: WiggleSymbolEffect { WiggleSymbolEffect() }
}

public struct RotateSymbolEffect: SymbolEffect {
	var direction: Rotation?
	var layers: Layers?

	@usableFromInline init() {}

	public var clockwise: RotateSymbolEffect { setting(\.direction, .clockwise) }
	public var counterClockwise: RotateSymbolEffect { setting(\.direction, .counterClockwise) }
	public var byLayer: RotateSymbolEffect { setting(\.layers, .byLayer) }
	public var wholeSymbol: RotateSymbolEffect { setting(\.layers, .wholeSymbol) }

	public var configuration: SymbolEffectConfiguration { SymbolEffectConfiguration(self) }
}

extension SymbolEffect where Self == RotateSymbolEffect {
	@_alwaysEmitIntoClient public static var rotate: RotateSymbolEffect { RotateSymbolEffect() }
}

public struct BreatheSymbolEffect: SymbolEffect {
	enum Style: Hashable { case pulse, plain }
	var style: Style?
	var layers: Layers?

	@usableFromInline init() {}

	public var pulse: BreatheSymbolEffect { setting(\.style, .pulse) }
	public var plain: BreatheSymbolEffect { setting(\.style, .plain) }
	public var byLayer: BreatheSymbolEffect { setting(\.layers, .byLayer) }
	public var wholeSymbol: BreatheSymbolEffect { setting(\.layers, .wholeSymbol) }

	public var configuration: SymbolEffectConfiguration { SymbolEffectConfiguration(self) }
}

extension SymbolEffect where Self == BreatheSymbolEffect {
	@_alwaysEmitIntoClient public static var breathe: BreatheSymbolEffect { BreatheSymbolEffect() }
}

public struct DrawOnSymbolEffect: SymbolEffect {
	var layers: Layers?

	@usableFromInline init() {}

	public var byLayer: DrawOnSymbolEffect { setting(\.layers, .byLayer) }
	public var wholeSymbol: DrawOnSymbolEffect { setting(\.layers, .wholeSymbol) }
	public var individually: DrawOnSymbolEffect { setting(\.layers, .individually) }

	public var configuration: SymbolEffectConfiguration { SymbolEffectConfiguration(self) }
}

extension SymbolEffect where Self == DrawOnSymbolEffect {
	@_alwaysEmitIntoClient public static var drawOn: DrawOnSymbolEffect { DrawOnSymbolEffect() }
}

public struct DrawOffSymbolEffect: SymbolEffect {
	enum Reversal: Hashable { case reversed, nonReversed }
	var layers: Layers?
	var reversal: Reversal?

	@usableFromInline init() {}

	public var byLayer: DrawOffSymbolEffect { setting(\.layers, .byLayer) }
	public var wholeSymbol: DrawOffSymbolEffect { setting(\.layers, .wholeSymbol) }
	public var individually: DrawOffSymbolEffect { setting(\.layers, .individually) }
	public var reversed: DrawOffSymbolEffect { setting(\.reversal, .reversed) }
	public var nonReversed: DrawOffSymbolEffect { setting(\.reversal, .nonReversed) }

	public var configuration: SymbolEffectConfiguration { SymbolEffectConfiguration(self) }
}

extension SymbolEffect where Self == DrawOffSymbolEffect {
	@_alwaysEmitIntoClient public static var drawOff: DrawOffSymbolEffect { DrawOffSymbolEffect() }
}

extension ReplaceSymbolEffect {
	public static var downUp: ReplaceSymbolEffect { ReplaceSymbolEffect().downUp }
	public static var upUp: ReplaceSymbolEffect { ReplaceSymbolEffect().upUp }
	public static var offUp: ReplaceSymbolEffect { ReplaceSymbolEffect().offUp }

	// Only the fallback counts, not the effect that magic(fallback:) is called on.
	public struct MagicReplace: SymbolEffect {
		let fallback: ReplaceSymbolEffect

		public var configuration: SymbolEffectConfiguration { SymbolEffectConfiguration(self) }
	}

	public func magic(fallback: ReplaceSymbolEffect) -> MagicReplace { MagicReplace(fallback: fallback) }
}

public struct SymbolEffectOptions: Hashable, Sendable {
	var speed = 1.0
	var repetition: Repetition?

	enum Repetition: Hashable {
		case periodic(count: Int?, delay: Double?)
		case continuous
	}

	public struct RepeatBehavior {
		let repetition: Repetition

		public static var periodic: RepeatBehavior { periodic() }
		public static func periodic(_ count: Int? = nil, delay: Double? = nil) -> RepeatBehavior {
			RepeatBehavior(repetition: .periodic(count: count, delay: delay))
		}
		public static var continuous: RepeatBehavior { RepeatBehavior(repetition: .continuous) }
	}

	public static var `default`: SymbolEffectOptions { SymbolEffectOptions() }

	public static func speed(_ speed: Double) -> SymbolEffectOptions { SymbolEffectOptions().speed(speed) }
	public func speed(_ speed: Double) -> SymbolEffectOptions { SymbolEffectOptions(speed: speed, repetition: repetition) }

	// No count means the default here, not repeating forever.
	public static func `repeat`(_ count: Int?) -> SymbolEffectOptions { SymbolEffectOptions().repeat(count) }
	public func `repeat`(_ count: Int?) -> SymbolEffectOptions {
		SymbolEffectOptions(speed: speed, repetition: count.map { .periodic(count: $0, delay: nil) })
	}

	public static func `repeat`(_ behavior: RepeatBehavior) -> SymbolEffectOptions {
		SymbolEffectOptions().repeat(behavior)
	}
	public func `repeat`(_ behavior: RepeatBehavior) -> SymbolEffectOptions {
		SymbolEffectOptions(speed: speed, repetition: behavior.repetition)
	}

	public static var repeating: SymbolEffectOptions { SymbolEffectOptions().repeating }
	public var repeating: SymbolEffectOptions { `repeat`(.periodic) }
	public static var nonRepeating: SymbolEffectOptions { SymbolEffectOptions().nonRepeating }
	public var nonRepeating: SymbolEffectOptions { `repeat`(1) }
}

// What an effect can be used for. These are marker protocols: they exist only for the compiler.

@_marker public protocol TransitionSymbolEffect {}
extension AppearSymbolEffect: TransitionSymbolEffect {}
extension DisappearSymbolEffect: TransitionSymbolEffect {}
extension AutomaticSymbolEffect: TransitionSymbolEffect {}
extension DrawOnSymbolEffect: TransitionSymbolEffect {}
extension DrawOffSymbolEffect: TransitionSymbolEffect {}

@_marker public protocol ContentTransitionSymbolEffect {}
extension ReplaceSymbolEffect: ContentTransitionSymbolEffect {}
extension AutomaticSymbolEffect: ContentTransitionSymbolEffect {}
extension ReplaceSymbolEffect.MagicReplace: ContentTransitionSymbolEffect {}

@_marker public protocol IndefiniteSymbolEffect {}
extension PulseSymbolEffect: IndefiniteSymbolEffect {}
extension VariableColorSymbolEffect: IndefiniteSymbolEffect {}
extension ScaleSymbolEffect: IndefiniteSymbolEffect {}
extension AppearSymbolEffect: IndefiniteSymbolEffect {}
extension DisappearSymbolEffect: IndefiniteSymbolEffect {}
extension WiggleSymbolEffect: IndefiniteSymbolEffect {}
extension RotateSymbolEffect: IndefiniteSymbolEffect {}
extension BreatheSymbolEffect: IndefiniteSymbolEffect {}
extension BounceSymbolEffect: IndefiniteSymbolEffect {}
extension DrawOnSymbolEffect: IndefiniteSymbolEffect {}
extension DrawOffSymbolEffect: IndefiniteSymbolEffect {}

@_marker public protocol DiscreteSymbolEffect {}
extension BounceSymbolEffect: DiscreteSymbolEffect {}
extension PulseSymbolEffect: DiscreteSymbolEffect {}
extension VariableColorSymbolEffect: DiscreteSymbolEffect {}
extension WiggleSymbolEffect: DiscreteSymbolEffect {}
extension RotateSymbolEffect: DiscreteSymbolEffect {}
extension BreatheSymbolEffect: DiscreteSymbolEffect {}
