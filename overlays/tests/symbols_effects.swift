// The settings of symbol effects and their options: which are equal, and which effects can be used for what.
// The expectations hold on macOS 26.7.3.

import Darwin
import Symbols

var fail = 0
func check(_ name: String, _ ok: Bool) {
	if !ok { fail += 1; print("FAIL \(name)") }
}

// Each group lists the choices of one setting. The last choice wins, and the order of settings does not count.
func settings<T: SymbolEffect>(_ base: T, _ groups: [(T) -> T]...) {
	let name = String(describing: T.self)
	check("\(name) equals itself", base == base && base.configuration == base.configuration)
	var distinct: Set<T> = [base]
	var configurations: Set<SymbolEffectConfiguration> = [base.configuration]
	var expected = 1
	for (index, group) in groups.enumerated() {
		for choice in group {
			distinct.insert(choice(base))
			configurations.insert(choice(base).configuration)
			for earlier in group { check("\(name): the last choice wins", choice(earlier(base)) == choice(base)) }
		}
		expected += group.count
		for other in groups[(index + 1)...] {
			for a in group {
				for b in other {
					check("\(name): the order does not count", b(a(base)) == a(b(base)))
					distinct.insert(a(b(base)))
					configurations.insert(a(b(base)).configuration)
				}
			}
			expected += group.count * other.count
		}
	}
	check("\(name): \(distinct.count) values, expected \(expected)", distinct.count == expected)
	check("\(name): \(configurations.count) configurations", configurations.count == expected)
}

settings(.pulse as PulseSymbolEffect, [\.byLayer, \.wholeSymbol])
settings(.bounce as BounceSymbolEffect, [\.up, \.down], [\.byLayer, \.wholeSymbol])
settings(.variableColor as VariableColorSymbolEffect, [\.reversing, \.nonReversing], [\.cumulative, \.iterative],
	[\.hideInactiveLayers, \.dimInactiveLayers])
settings(.scale as ScaleSymbolEffect, [\.up, \.down], [\.byLayer, \.wholeSymbol])
settings(.appear as AppearSymbolEffect, [\.up, \.down], [\.byLayer, \.wholeSymbol])
settings(.disappear as DisappearSymbolEffect, [\.up, \.down], [\.byLayer, \.wholeSymbol])
settings(.replace as ReplaceSymbolEffect, [\.downUp, \.upUp, \.offUp], [\.byLayer, \.wholeSymbol])
settings(.automatic as AutomaticSymbolEffect)
settings(.wiggle as WiggleSymbolEffect, [\.clockwise, \.counterClockwise, \.left, \.right, \.up, \.down, \.forward, \.backward,
	{ $0.custom(angle: 30) }, { $0.custom(angle: 60) }], [\.byLayer, \.wholeSymbol])
settings(.rotate as RotateSymbolEffect, [\.clockwise, \.counterClockwise], [\.byLayer, \.wholeSymbol])
settings(.breathe as BreatheSymbolEffect, [\.pulse, \.plain], [\.byLayer, \.wholeSymbol])
settings(.drawOn as DrawOnSymbolEffect, [\.byLayer, \.wholeSymbol, \.individually])
settings(.drawOff as DrawOffSymbolEffect, [\.byLayer, \.wholeSymbol, \.individually], [\.reversed, \.nonReversed])

let replace = ReplaceSymbolEffect.replace
check("static variants", ReplaceSymbolEffect.downUp == replace.downUp && ReplaceSymbolEffect.upUp == replace.upUp
	&& ReplaceSymbolEffect.offUp == replace.offUp)
check("magic: the receiver does not count", replace.downUp.magic(fallback: replace) == replace.magic(fallback: replace))
check("magic: the fallback counts", replace.magic(fallback: replace.downUp) != replace.magic(fallback: replace))
check("magic: the fallback counts in the configuration",
	replace.magic(fallback: replace.downUp).configuration != replace.magic(fallback: replace).configuration)
check("magic: not the configuration of the fallback", replace.magic(fallback: replace).configuration != replace.configuration)
check("different effects differ", PulseSymbolEffect.pulse.configuration != BounceSymbolEffect.bounce.configuration)

// Values in one line are equal, values in different lines are not.
let options: [[SymbolEffectOptions]] = [
	[.default, .speed(1), .speed(2).speed(1), .repeat(nil), .repeating.repeat(nil)],
	[.speed(2), .speed(2).repeat(nil)],
	[.repeat(0)],
	[.repeat(1), .nonRepeating, .repeating.nonRepeating],
	[.repeat(2), .repeat(.periodic(2))],
	[.repeating, .nonRepeating.repeating, .repeat(.periodic), .repeat(.periodic())],
	[.repeat(.periodic(delay: 1))],
	[.repeat(.periodic(2, delay: 1))],
	[.repeat(.continuous)],
	[.speed(2).repeating, .repeating.speed(2)],
	[.speed(2).repeat(2), .repeat(2).speed(2)],
	[.speed(2).nonRepeating, .nonRepeating.speed(2)],
]
for line in options { check("equal options", Set(line).count == 1) }
check("different options", Set(options.joined()).count == options.count)

// Checked by the compiler.
func discrete(_: some SymbolEffect & DiscreteSymbolEffect) {}
func indefinite(_: some SymbolEffect & IndefiniteSymbolEffect) {}
func transition(_: some SymbolEffect & TransitionSymbolEffect) {}
func contentTransition(_: some SymbolEffect & ContentTransitionSymbolEffect) {}
discrete(.bounce); discrete(.pulse); discrete(.variableColor); discrete(.wiggle); discrete(.rotate); discrete(.breathe)
indefinite(.bounce); indefinite(.pulse); indefinite(.variableColor); indefinite(.scale); indefinite(.appear)
indefinite(.disappear); indefinite(.wiggle); indefinite(.rotate); indefinite(.breathe); indefinite(.drawOn); indefinite(.drawOff)
transition(.appear); transition(.disappear); transition(.automatic); transition(.drawOn); transition(.drawOff)
contentTransition(.replace); contentTransition(.automatic); contentTransition(.replace.magic(fallback: .replace))

print(fail == 0 ? "PASS" : "\(fail) checks failed")
exit(fail == 0 ? 0 : 1)
