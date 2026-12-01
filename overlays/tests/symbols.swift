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

// Allocating inits (ACycfC) and the Self-returning variant getters (vg).
let bounce = BounceSymbolEffect()
let replace = ReplaceSymbolEffect()
let automatic = AutomaticSymbolEffect()
let variable = VariableColorSymbolEffect()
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
check("Mc Bounce conforms", (bounce as Any) is SymbolEffect)
check("Mc Replace conforms", (replace as Any) is SymbolEffect)
check("Mc Automatic conforms", (automatic as Any) is SymbolEffect)
check("Mc VariableColor conforms", (variable as Any) is SymbolEffect)
check("SymbolEffectOptions is not a SymbolEffect", !((SymbolEffectOptions.default as Any) is SymbolEffect))

// ContentTransitionSymbolEffect is what SwiftUI's ContentTransition.symbolEffect asks of its argument: automatic and replace
// can drive a content transition, bounce and variable color cannot.
check("Mc Automatic is a content transition effect", (automatic as Any) is ContentTransitionSymbolEffect)
check("Mc Replace is a content transition effect", (replace as Any) is ContentTransitionSymbolEffect)
check("Bounce is not a content transition effect", !((bounce as Any) is ContentTransitionSymbolEffect))
check("VariableColor is not a content transition effect", !((variable as Any) is ContentTransitionSymbolEffect))
// The protocol refines SymbolEffect: a value known only as a content transition effect is a symbol effect.
let asTransition: ContentTransitionSymbolEffect = replace
check("a content transition effect is a SymbolEffect", (asTransition as Any) is SymbolEffect)
func takesSymbolEffect<E: SymbolEffect>(_ effect: E) -> Bool { true }
func takesTransition<E: ContentTransitionSymbolEffect>(_ effect: E) -> Bool { takesSymbolEffect(effect) }
check("a content transition effect is accepted where a SymbolEffect is", takesTransition(automatic))

// Existential boxing through the conformance, which is what a Tj call needs.
let asProtocol: [SymbolEffect] = [bounce, replace, automatic, variable]
check("existential array", asProtocol.count == 4)

// Field descriptors / reflection metadata (__swift5_fieldmd): Mirror must see the stored property.
check("Mirror sees stored field", Mirror(reflecting: bounce).children.count == 1)
check("Mirror sees empty struct", Mirror(reflecting: automatic).children.count == 0)

print("RESULT pass=\(pass) fail=\(fail)")
if CommandLine.arguments.count > 1 && CommandLine.arguments[1] == "--trap" {
	print("calling SymbolEffect.configuration through the dispatch thunk; expecting a trap")
	_ = asProtocol[0].configuration
	print("FAIL configuration returned instead of trapping")
}
