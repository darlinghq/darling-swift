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
}
