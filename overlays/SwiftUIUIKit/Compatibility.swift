// The parts of SwiftUI's interface for iOS that Darling's SwiftUI, built from OpenSwiftUI for AppKit, lacks,
// written for Darling from Apple's public SwiftUI documentation. Containers show their content and the
// modifiers that only style or decorate it leave it unchanged.

import SwiftUI
import UIKit

public protocol NavigationViewStyle {}

public struct StackNavigationViewStyle: NavigationViewStyle {
	public init() {}
}

public struct NavigationView<Content: View>: View {
	private let content: Content

	public init(@ViewBuilder content: () -> Content) {
		self.content = content()
	}

	public var body: some View { content }
}

public struct NavigationBarItem: Sendable {
	public enum TitleDisplayMode: Sendable {
		case automatic
		case inline
		case large
	}
}

public struct InsetGroupedListStyle: ListStyle {
	public init() {}
}

public struct SearchFieldPlacement: Sendable {
	public static var automatic: SearchFieldPlacement { SearchFieldPlacement() }
}

public struct ListRowInsetsTraitKey {}

public struct ListRowBackgroundTraitKey {}

extension ToolbarItemPlacement {
	public static var cancellationAction: ToolbarItemPlacement { .navigation }
	public static var principal: ToolbarItemPlacement { .automatic }
}

extension View {
	public func navigationViewStyle<S: NavigationViewStyle>(_ style: S) -> some View { self }
	public func navigationBarTitleDisplayMode(_ displayMode: NavigationBarItem.TitleDisplayMode) -> some View { self }
	public func navigationBarItems<L: View>(leading: L) -> some View { self }
	public func keyboardType(_ type: UIKeyboardType) -> some View { self }
	public func listRowInsets(_ insets: EdgeInsets?) -> some View { self }
	public func listRowBackground<V: View>(_ view: V?) -> some View { self }

	public func searchable<S: StringProtocol>(text: Binding<String>, placement: SearchFieldPlacement = .automatic,
	                                          prompt: S) -> some View {
		self
	}

	public func searchFocused(_ binding: FocusState<Bool>.Binding) -> some View { self }
}

extension Color {
	public init(_ color: UIColor) {
		var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
		color.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
		self.init(.sRGB, red: Double(red), green: Double(green), blue: Double(blue), opacity: Double(alpha))
	}

	public init(uiColor: UIColor) {
		self.init(uiColor)
	}
}

extension Image {
	public init(uiImage: UIImage) {
		if let image = uiImage.cgImage {
			self.init(decorative: image, scale: uiImage.scale)
		} else {
			self.init(decorative: "")
		}
	}
}

extension Stepper where Label == Text {
	public init<V: Strideable>(_ titleKey: LocalizedStringKey, value: Binding<V>, in bounds: ClosedRange<V>,
	                           step: V.Stride = 1, onEditingChanged: @escaping (Bool) -> Void = { _ in }) {
		self.init(titleKey,
		          onIncrement: { value.wrappedValue = min(value.wrappedValue.advanced(by: step), bounds.upperBound) },
		          onDecrement: { value.wrappedValue = max(value.wrappedValue.advanced(by: -step), bounds.lowerBound) },
		          onEditingChanged: onEditingChanged)
	}
}
