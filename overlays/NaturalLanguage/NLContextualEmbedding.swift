// Copyright (C) 2026 Lubos Dolezel

import Foundation
@_exported import NaturalLanguage

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, visionOS 1.0, *)
extension NLContextualEmbeddingResult {
    @nonobjc
    public func enumerateTokenVectors(
        in range: Range<String.Index>,
        using block: ([Double], Range<String.Index>) -> Bool
    ) {
        let text = string
        let utf16 = text.utf16
        let utf16Count = utf16.count
        let startOffset = range.lowerBound.utf16Offset(in: text)
        let endOffset = range.upperBound.utf16Offset(in: text)
        let requestedRange = NSRange(location: startOffset, length: endOffset - startOffset)
        __enumerateTokenVectors(in: requestedRange) { vector, tokenRange, stop in
            let offset = tokenRange.location
            let length = tokenRange.length
            guard offset >= 0, offset <= utf16Count, length >= 0, length <= utf16Count - offset
            else { return }

            let lower = utf16.index(utf16.startIndex, offsetBy: offset)
            let upper = utf16.index(lower, offsetBy: length)
            // Subwords can start or end inside a grapheme cluster, but may not split a surrogate pair.
            guard let start = String.Index(lower, within: text.unicodeScalars),
                  let end = String.Index(upper, within: text.unicodeScalars)
            else { return }
            if !block(vector.map(\.doubleValue), start..<end) {
                stop.pointee = true
            }
        }
    }
}
