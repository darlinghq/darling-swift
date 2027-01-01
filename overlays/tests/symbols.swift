import Darwin
import Symbols

var pass = 0
var fail = 0
func check(_ name: String, _ ok: Bool) {
	if ok { pass += 1; print("ok   \(name)") } else { fail += 1; print("FAIL \(name)") }
}

// Metadata accessors (Ma) must produce complete metadata for each type.
check("Ma BounceSymbolEffect", String(describing: BounceSymbolEffect.self) == "BounceSymbolEffect")
check("Ma ReplaceSymbolEffect", String(describing: ReplaceSymbolEffect.self) == "ReplaceSymbolEffect")
check("Ma AutomaticSymbolEffect", String(describing: AutomaticSymbolEffect.self) == "AutomaticSymbolEffect")
check("Ma VariableColorSymbolEffect", String(describing: VariableColorSymbolEffect.self) == "VariableColorSymbolEffect")
check("Ma SymbolEffectOptions", String(describing: SymbolEffectOptions.self) == "SymbolEffectOptions")

// Allocating inits (ACycfC), which the static properties call from the client, and the Self-returning variant getters (vg).
let bounce = BounceSymbolEffect.bounce
let replace = ReplaceSymbolEffect.replace
let automatic = AutomaticSymbolEffect.automatic
let variable = VariableColorSymbolEffect.variableColor
check("init + .down", String(describing: bounce.down) != "")
check("init + .wholeSymbol", String(describing: bounce.wholeSymbol) != "")
check("init + .downUp", String(describing: replace.downUp) != "")
check("init + .cumulative", String(describing: variable.cumulative) != "")
check("init + .dimInactiveLayers", String(describing: variable.dimInactiveLayers) != "")
check("init + .iterative", String(describing: variable.iterative) != "")

// The variants are distinct values, not one inert placeholder reused.
check("down != wholeSymbol", String(reflecting: bounce.down) != String(reflecting: bounce.wholeSymbol))
check("cumulative != iterative", String(reflecting: variable.cumulative) != String(reflecting: variable.iterative))

// Static getters (vgZ).
check("SymbolEffectOptions.default", String(describing: SymbolEffectOptions.default) != "")
check("SymbolEffectOptions.nonRepeating", String(describing: SymbolEffectOptions.nonRepeating) != "")
check("default != nonRepeating",
	String(reflecting: SymbolEffectOptions.default) != String(reflecting: SymbolEffectOptions.nonRepeating))

// Conformance descriptors (Mc): this is the runtime walking __swift5_proto, with no
// metadata-accessor reachability argument in front of it.
check("Mc Bounce conforms", (bounce as Any) is any SymbolEffect)
check("Mc Replace conforms", (replace as Any) is any SymbolEffect)
check("Mc Automatic conforms", (automatic as Any) is any SymbolEffect)
check("Mc VariableColor conforms", (variable as Any) is any SymbolEffect)
check("SymbolEffectOptions is not a SymbolEffect", !((SymbolEffectOptions.default as Any) is any SymbolEffect))

// ContentTransitionSymbolEffect is what SwiftUI's ContentTransition.symbolEffect asks of its argument. It is a marker
// protocol (as in the Symbols module interface of the macOS SDK), which has no runtime conformance records and cannot
// be used in a dynamic cast, so the conformances of the automatic and replace effects are checked by the compiler through
// a generic constraint. Bounce and variable color do not conform: passing one is a compile error.
func drivesContentTransition<T: ContentTransitionSymbolEffect>(_ effect: T) -> Bool { true }
check("Automatic is a content transition effect", drivesContentTransition(automatic))
check("Replace is a content transition effect", drivesContentTransition(replace))

// Existential boxing through the conformance and dispatch thunk calls for SymbolEffect.configuration.
let asProtocol: [any SymbolEffect] = [bounce, replace, automatic, variable]
check("existential array", asProtocol.count == 4)
@inline(never)
func receiveConfig(_ cfg: SymbolEffectConfiguration) -> Bool { true }
for (index, effect) in asProtocol.enumerated() {
	check("configuration[\(index)]", receiveConfig(effect.configuration))
}

// Field descriptors / reflection metadata (__swift5_fieldmd): Mirror must see the stored property.
check("Mirror sees stored fields", Mirror(reflecting: bounce).children.count == 2)
check("Mirror sees empty struct", Mirror(reflecting: automatic).children.count == 0)

print("RESULT pass=\(pass) fail=\(fail)")
exit(fail == 0 ? 0 : 1)
