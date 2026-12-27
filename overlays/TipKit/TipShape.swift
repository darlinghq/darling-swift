// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI

/// The outline of a tip: a rounded rectangle, with an arrow in the middle of one edge if there is an arrow edge.
struct TipShape: Shape {
    // QUIRK: an arrow adds 13 points to a tip's height. Tier 2 (black-box), macOS 26.7.3 (TipUIView.intrinsicContentSize).
    static let arrowLength: CGFloat = 13
    // GUESS: the width of the arrow's base.
    private static let arrowWidth: CGFloat = 26

    var cornerRadius: CGFloat
    var arrowEdge: Edge?

    /// The space that the arrow takes on each side.
    static func insets(_ edge: Edge?) -> EdgeInsets {
        EdgeInsets(top: edge == .top ? arrowLength : 0, leading: edge == .leading ? arrowLength : 0,
                   bottom: edge == .bottom ? arrowLength : 0, trailing: edge == .trailing ? arrowLength : 0)
    }

    func path(in rect: CGRect) -> Path {
        let insets = Self.insets(arrowEdge)
        let card = CGRect(x: rect.minX + insets.leading, y: rect.minY + insets.top,
                          width: max(0, rect.width - insets.leading - insets.trailing),
                          height: max(0, rect.height - insets.top - insets.bottom))
        let radius = max(0, min(cornerRadius, card.width / 2, card.height / 2))
        var path = Path(roundedRect: card, cornerRadius: radius)
        guard let arrowEdge else { return path }
        let half = Self.arrowWidth / 2
        switch arrowEdge {
        case .top: path.addLines([CGPoint(x: card.midX - half, y: card.minY), CGPoint(x: card.midX, y: rect.minY),
                                  CGPoint(x: card.midX + half, y: card.minY)])
        case .bottom: path.addLines([CGPoint(x: card.midX + half, y: card.maxY), CGPoint(x: card.midX, y: rect.maxY),
                                     CGPoint(x: card.midX - half, y: card.maxY)])
        case .leading: path.addLines([CGPoint(x: card.minX, y: card.midY + half), CGPoint(x: rect.minX, y: card.midY),
                                      CGPoint(x: card.minX, y: card.midY - half)])
        case .trailing: path.addLines([CGPoint(x: card.maxX, y: card.midY - half), CGPoint(x: rect.maxX, y: card.midY),
                                       CGPoint(x: card.maxX, y: card.midY + half)])
        }
        path.closeSubpath()
        return path
    }
}
