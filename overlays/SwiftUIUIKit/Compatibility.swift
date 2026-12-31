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

// Declared here only when the OpenSwiftUI that is built lacks it (openswiftui.cmake).
#if !OPENSWIFTUI_HAS_SEARCH_FIELD_PLACEMENT
public struct SearchFieldPlacement: Sendable {
	public static var automatic: SearchFieldPlacement { SearchFieldPlacement() }
}
#endif

#if !OPENSWIFTUI_HAS_LIST_ROW_MODIFIERS
public struct ListRowInsetsTraitKey {}

public struct ListRowBackgroundTraitKey {}

extension View {
	public func listRowInsets(_ insets: EdgeInsets?) -> some View { self }
	public func listRowBackground<V: View>(_ view: V?) -> some View { self }
}
#endif

extension View {
	public func navigationViewStyle<S: NavigationViewStyle>(_ style: S) -> some View { self }
	public func navigationBarTitleDisplayMode(_ displayMode: NavigationBarItem.TitleDisplayMode) -> some View { self }
	public func keyboardType(_ type: UIKeyboardType) -> some View { self }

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

extension UIColor {
	public convenience init(_ color: Color) {
		var lightEnv = EnvironmentValues()
		lightEnv.colorScheme = .light
		let lightResolved = color.resolve(in: lightEnv)
		var darkEnv = EnvironmentValues()
		darkEnv.colorScheme = .dark
		let darkResolved = color.resolve(in: darkEnv)
		if lightResolved == darkResolved {
			self.init(cgColor: lightResolved.cgColor)
		} else {
			self.init(dynamicProvider: { traits in
				var env = EnvironmentValues()
				env.colorScheme = (traits.userInterfaceStyle == .dark) ? .dark : .light
				return UIColor(cgColor: color.resolve(in: env).cgColor)
			})
		}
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

extension ImageRenderer {
	public var uiImage: UIImage? {
		guard let image = cgImage else { return nil }
		return UIImage(cgImage: image, scale: scale, orientation: .up)
	}

	public var _uiImage: UIImage? { uiImage }

	public convenience init(_content: Content) {
		self.init(content: _content)
	}

	public var _colorMode: ColorRenderingMode {
		get { colorMode }
		set { colorMode = newValue }
	}

	public var _proposedSize: ProposedViewSize {
		get { proposedSize }
		set { proposedSize = newValue }
	}

	public var _scale: CGFloat {
		get { scale }
		set { scale = newValue }
	}

	public var _isOpaque: Bool {
		get { isOpaque }
		set { isOpaque = newValue }
	}
}

extension DynamicTypeSize {
	public init?(_ uiSizeCategory: UIContentSizeCategory) {
		switch uiSizeCategory {
		case .extraSmall: self = .xSmall
		case .small: self = .small
		case .medium: self = .medium
		case .large: self = .large
		case .extraLarge: self = .xLarge
		case .extraExtraLarge: self = .xxLarge
		case .extraExtraExtraLarge: self = .xxxLarge
		case .accessibilityMedium: self = .accessibility1
		case .accessibilityLarge: self = .accessibility2
		case .accessibilityExtraLarge: self = .accessibility3
		case .accessibilityExtraExtraLarge: self = .accessibility4
		case .accessibilityExtraExtraExtraLarge: self = .accessibility5
		default: return nil
		}
	}
}

extension UIContentSizeCategory {
	public init(_ dynamicTypeSize: DynamicTypeSize?) {
		guard let dynamicTypeSize else {
			self = .unspecified
			return
		}
		switch dynamicTypeSize {
		case .xSmall: self = .extraSmall
		case .small: self = .small
		case .medium: self = .medium
		case .large: self = .large
		case .xLarge: self = .extraLarge
		case .xxLarge: self = .extraExtraLarge
		case .xxxLarge: self = .extraExtraExtraLarge
		case .accessibility1: self = .accessibilityMedium
		case .accessibility2: self = .accessibilityLarge
		case .accessibility3: self = .accessibilityExtraLarge
		case .accessibility4: self = .accessibilityExtraExtraLarge
		case .accessibility5: self = .accessibilityExtraExtraExtraLarge
		@unknown default: self = .unspecified
		}
	}
}

extension LayoutDirection {
	public init?(_ layoutDirection: UITraitEnvironmentLayoutDirection) {
		switch layoutDirection {
		case .leftToRight: self = .leftToRight
		case .rightToLeft: self = .rightToLeft
		default: return nil
		}
	}
}

extension UserInterfaceSizeClass {
	public init?(_ uiSizeClass: UIUserInterfaceSizeClass) {
		switch uiSizeClass {
		case .compact: self = .compact
		case .regular: self = .regular
		default: return nil
		}
	}
}

// Applications bind these initializers by the names SwiftUI's own module gives them. An extension here is in
// another module for the compiler, which puts that into the name, so each is also exported under SwiftUI's name.
// An initializer of a struct takes its argument owned and returns the value, as these functions do.

@_silgen_name("$s7SwiftUI5ColorV02uiC0ACSo7UIColorC_tcfC")
public func darlingColor(uiColor: __owned UIColor) -> Color {
	Color(uiColor: uiColor)
}

@_silgen_name("$s7SwiftUI5ColorVyACSo7UIColorCcfC")
public func darlingColor(_ color: __owned UIColor) -> Color {
	Color(color)
}

@_silgen_name("$s7SwiftUI5ImageV02uiC0ACSo7UIImageC_tcfC")
public func darlingImage(uiImage: __owned UIImage) -> Image {
	Image(uiImage: uiImage)
}
