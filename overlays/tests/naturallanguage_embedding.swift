// NLEmbedding.vector(for:) -> [Double]? through the NaturalLanguage overlay, under Darling. Darling's framework has no
// embedding data, so a subclass supplies the Objective-C vector. On macOS that method has another Swift name.
import Foundation
import NaturalLanguage

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

if #available(macOS 10.15, *) {
    final class FixedEmbedding: NLEmbedding {
        override func vector(for string: String) -> [NSNumber]? {
            return string == "known" ? [1.5, -2] : nil
        }
    }
    let embedding: NLEmbedding = FixedEmbedding()
    let known: [Double]? = embedding.vector(for: "known")
    check(known == [1.5, -2], "vector values (\(String(describing: known)))")
    let unknown: [Double]? = embedding.vector(for: "unknown")
    check(unknown == nil, "no vector for an unknown string (\(String(describing: unknown)))")
}

if failures == 0 { print("PASS: naturallanguage_embedding") }
exit(failures == 0 ? 0 : 1)
