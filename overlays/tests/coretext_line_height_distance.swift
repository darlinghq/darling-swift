// Copyright (C) 2026 Darling contributors
//
// AttributedString.LineHeight.baselineDistance(pointSize:), which Darling's SwiftUI lays out lines of text with. macOS doesn't have it.
// The multiples of the named line heights are pinned in coretext_attributes.swift.

@_spi(Darling) import CoreText
import Foundation

var failures = 0
func expect(_ lineHeight: AttributedString.LineHeight, _ distance: CGFloat?, _ label: String) {
	let result = lineHeight.baselineDistance(pointSize: 20)
	print("\(result == distance ? "PASS" : "FAIL"): \(label) (\(String(describing: result)))")
	if result != distance { failures += 1 }
}

expect(.variable, nil, "variable leaves it to the metrics of the font")
expect(.normal, 24, "normal")
expect(.tight, 20, "tight")
expect(.loose, 30, "loose")
expect(.multiple(factor: 2), 40, "a multiple of the point size")
expect(.leading(increase: 10), 30, "an increase of the point size")
expect(.exact(points: 7), 7, "an exact distance")

exit(failures == 0 ? 0 : 1)
