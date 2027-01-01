// The members of NLEmbedding from the NaturalLanguage overlay, under Darling. Darling's framework has no
// embedding data, so a subclass supplies the Objective-C results. On macOS the vector method has another Swift name.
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
        override func __distanceBetweenString(_ firstString: String, andString secondString: String,
                                              distanceType: NLDistanceType) -> NLDistance {
            return firstString == "a" && secondString == "b" && distanceType == .cosine ? 0.25 : -1
        }
        private func visit(_ maxCount: Int, _ type: NLDistanceType, _ first: String,
                           _ block: (String, NLDistance, UnsafeMutablePointer<ObjCBool>) -> Void) {
            var stop = ObjCBool(false)
            for (index, name) in [first, "two", "three", "four"].prefix(type == .cosine ? maxCount : 0).enumerated() where !stop.boolValue {
                block(name, Double(index) / 2, &stop)
            }
        }
        override func __enumerateNeighbors(for string: String, maximumCount maxCount: Int, distanceType: NLDistanceType,
                                           using block: (String, NLDistance, UnsafeMutablePointer<ObjCBool>) -> Void) {
            visit(maxCount, distanceType, string, block)
        }
        override func __enumerateNeighbors(forVector vector: [NSNumber], maximumCount maxCount: Int, distanceType: NLDistanceType,
                                           using block: (String, NLDistance, UnsafeMutablePointer<ObjCBool>) -> Void) {
            visit(maxCount, distanceType, "\(vector.map { $0.doubleValue })", block)
        }
    }
    let embedding: NLEmbedding = FixedEmbedding()
    let known: [Double]? = embedding.vector(for: "known")
    check(known == [1.5, -2], "vector values (\(String(describing: known)))")
    let unknown: [Double]? = embedding.vector(for: "unknown")
    check(unknown == nil, "no vector for an unknown string (\(String(describing: unknown)))")
    check(embedding.distance(between: "a", and: "b") == 0.25, "distance")

    let ofString = embedding.neighbors(for: "one", maximumCount: 3)
    check(ofString.map { $0.0 } == ["one", "two", "three"] && ofString.map { $0.1 } == [0, 0.5, 1], "neighbors of a string (\(ofString))")
    let ofVector = embedding.neighbors(for: [1.5, -2], maximumCount: 2)
    check(ofVector.map { $0.0 } == ["[1.5, -2.0]", "two"] && ofVector.map { $0.1 } == [0, 0.5], "neighbors of a vector (\(ofVector))")
    var seen: [String] = []
    embedding.enumerateNeighbors(for: "one", maximumCount: 4) { name, _ in seen.append(name); return seen.count < 2 }
    check(seen == ["one", "two"], "false stops the enumeration for a string (\(seen))")
    seen = []
    embedding.enumerateNeighbors(for: [1], maximumCount: 4) { name, _ in seen.append(name); return false }
    check(seen == ["[1.0]"], "false stops the enumeration for a vector (\(seen))")

    let file = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("embedding-\(UUID().uuidString)")
    do {
        try NLEmbedding.write(["a": [1, 0]], language: nil, revision: 1, to: file)
        check(false, "Darling cannot write an embedding")
    } catch {
        check(!FileManager.default.fileExists(atPath: file.path), "writing fails with an error and leaves no file (\(error))")
    }
}

if failures == 0 { print("PASS: naturallanguage_embedding") }
exit(failures == 0 ? 0 : 1)
