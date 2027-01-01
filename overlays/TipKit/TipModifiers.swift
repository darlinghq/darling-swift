// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI

/// What the view modifiers below set. Nil is the default of the view that shows the tip.
struct TipAppearance {
    var background: AnyShapeStyle?
    var cornerRadius: CGFloat?
    var antialiased = true
    var imageSize: CGSize?
    var imageStyle: AnyShapeStyle?
    var viewStyle: (any TipViewStyle)?
}

private struct TipAppearanceKey: EnvironmentKey {
    static var defaultValue: TipAppearance { TipAppearance() }
}

extension EnvironmentValues {
    var tipAppearance: TipAppearance {
        get { self[TipAppearanceKey.self] }
        set { self[TipAppearanceKey.self] = newValue }
    }
}

extension View {
    nonisolated public func tipBackground<S>(_ style: S) -> some View where S: ShapeStyle {
        transformEnvironment(\.tipAppearance) { $0.background = AnyShapeStyle(style) }
    }

    nonisolated public func tipCornerRadius(_ cornerRadius: CGFloat, antialiased: Bool = true) -> some View {
        transformEnvironment(\.tipAppearance) {
            $0.cornerRadius = cornerRadius
            $0.antialiased = antialiased
        }
    }

    nonisolated public func tipImageSize(_ size: CGSize) -> some View {
        transformEnvironment(\.tipAppearance) { $0.imageSize = size }
    }

    nonisolated public func tipImageStyle<S>(_ style: S) -> some View where S: ShapeStyle {
        transformEnvironment(\.tipAppearance) { $0.imageStyle = AnyShapeStyle(style) }
    }

    nonisolated public func tipViewStyle(_ style: some TipViewStyle) -> some View {
        transformEnvironment(\.tipAppearance) { $0.viewStyle = style }
    }
}
