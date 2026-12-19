// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Lubos Dolezel

// PreviewLayout.fixed(width:height:) and the PreviewLayout metadata, which frameworks built against Apple's SDK bind as
// _$s7SwiftUI13PreviewLayoutOMa and _$s7SwiftUI13PreviewLayoutO5fixedyAC12CoreGraphics7CGFloatV_AGtcACmFWC.
import CoreGraphics
import DeveloperToolsSupport

print("PREVIEWLAYOUT_B10_MARKER_c41e07")

func describe(_ layout: PreviewLayout) -> String {
    switch layout {
    case .device: return "device"
    case .sizeThatFits: return "sizeThatFits"
    case .fixed(let width, let height): return "fixed \(width)x\(height)"
    default: return "other"
    }
}

let layouts: [PreviewLayout] = [.device, .sizeThatFits, .fixed(width: 320, height: 480)]
precondition(layouts.map(describe) == ["device", "sizeThatFits", "fixed 320.0x480.0"])
let make: (CGFloat, CGFloat) -> PreviewLayout = PreviewLayout.fixed
precondition(describe(make(1.5, 2.5)) == "fixed 1.5x2.5")
precondition(String(reflecting: PreviewLayout.self).hasSuffix("PreviewLayout"))
precondition(MemoryLayout<PreviewLayout>.size >= 2 * MemoryLayout<CGFloat>.size)

print("PASS: DeveloperToolsSupport PreviewLayout")
