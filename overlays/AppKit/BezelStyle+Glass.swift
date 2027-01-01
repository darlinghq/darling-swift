@_exported import AppKit

@available(macOS 26.0, *)
extension NSButton.BezelStyle {
	// macOS's own values are not known, so both draw as the public glass style.
	public static var _glass: NSButton.BezelStyle { .glass }
	public static var _clearGlass: NSButton.BezelStyle { .glass }
}
