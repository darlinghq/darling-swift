// Copyright (C) 2026 Lubos Dolezel

import Foundation

func utf16Range(_ range: Range<String.Index>, in text: String) -> NSRange {
    let lower = range.lowerBound.utf16Offset(in: text)
    let upper = range.upperBound.utf16Offset(in: text)
    return NSRange(location: lower, length: upper - lower)
}

func stringRange(_ range: NSRange, in text: String) -> Range<String.Index>? {
    let utf16 = text.utf16
    let count = utf16.count
    guard range.location >= 0, range.location <= count,
          range.length >= 0, range.length <= count - range.location
    else { return nil }

    let lower = utf16.index(utf16.startIndex, offsetBy: range.location)
    let upper = utf16.index(lower, offsetBy: range.length)
    guard let start = String.Index(lower, within: text),
          let end = String.Index(upper, within: text)
    else { return nil }

    return start..<end
}
