// Swift refinement of NLEmbedding, written for Darling from Apple's public documentation.

import Foundation
@_exported import NaturalLanguage

@available(macOS 10.15, iOS 13.0, *)
extension NLEmbedding {
    /// The vector of `string`, or nil when the embedding has none.
    @nonobjc
    public func vector(for string: String) -> [Double]? {
        // The result type selects the Objective-C method, which has the same Swift name.
        let numbers: [NSNumber]? = self.vector(for: string)
        return numbers?.map { $0.doubleValue }
    }

    @nonobjc
    public func distance(between firstString: String, and secondString: String,
                         distanceType: NLDistanceType = .cosine) -> NLDistance {
        return __distanceBetweenString(firstString, andString: secondString, distanceType: distanceType)
    }

    /// Calls `block` for each neighbor of `string` until it returns false.
    @nonobjc
    public func enumerateNeighbors(for string: String, maximumCount maxCount: Int, distanceType: NLDistanceType = .cosine,
                                   using block: (String, NLDistance) -> Bool) {
        __enumerateNeighbors(for: string, maximumCount: maxCount, distanceType: distanceType) { neighbor, distance, stop in
            if !block(neighbor, distance) { stop.pointee = true }
        }
    }

    @nonobjc
    public func neighbors(for string: String, maximumCount maxCount: Int,
                          distanceType: NLDistanceType = .cosine) -> [(String, NLDistance)] {
        var result: [(String, NLDistance)] = []
        enumerateNeighbors(for: string, maximumCount: maxCount, distanceType: distanceType) {
            result.append(($0, $1))
            return true
        }
        return result
    }

    /// Calls `block` for each neighbor of `vector` until it returns false.
    @nonobjc
    public func enumerateNeighbors(for vector: [Double], maximumCount maxCount: Int, distanceType: NLDistanceType = .cosine,
                                   using block: (String, NLDistance) -> Bool) {
        __enumerateNeighbors(forVector: vector.map { NSNumber(value: $0) }, maximumCount: maxCount, distanceType: distanceType) { neighbor, distance, stop in
            if !block(neighbor, distance) { stop.pointee = true }
        }
    }

    @nonobjc
    public func neighbors(for vector: [Double], maximumCount maxCount: Int,
                          distanceType: NLDistanceType = .cosine) -> [(String, NLDistance)] {
        var result: [(String, NLDistance)] = []
        enumerateNeighbors(for: vector, maximumCount: maxCount, distanceType: distanceType) {
            result.append(($0, $1))
            return true
        }
        return result
    }

    @nonobjc
    public class func write(_ dictionary: [String: [Double]], language: NLLanguage?, revision: Int, to url: URL) throws {
        try __write(for: dictionary.mapValues { $0.map { NSNumber(value: $0) } }, language: language, revision: revision, to: url)
    }
}
