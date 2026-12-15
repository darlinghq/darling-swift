// NSMenuItem.sectionHeader(title:) and its deprecated spelling sectionHeader(withTitle:) (macOS 14): a non-interactive item that
// titles the items after it.
//
// Provenance. Declarations: the AppKit.swiftinterface of the macOS 26.2 SDK declares both, the second as
// `@available(*, deprecated, renamed: "sectionHeader(title:)", message: "Use sectionHeader(title:) instead.")`; behaviour: Apple's
// public documentation (https://developer.apple.com/documentation/appkit/nsmenuitem/sectionheader(title:), "items created using
// this method are non-interactive and don't perform actions"). Apple's SDK imports the Objective-C `+sectionHeaderWithTitle:` as
// sectionHeader(title:); Darling's header carries no Swift name, so Swift imports it as sectionHeader(withTitle:), and both
// overlay functions here forward to that selector, which is Darling AppKit's own. The withTitle function is declared here as well
// so that the Swift symbol macOS binaries bind exists in this module.

@_exported import Foundation

@available(macOS 14.0, *)
extension NSMenuItem {
    /// A non-interactive item that gives context to the group of items after it.
    public static func sectionHeader(title: String) -> NSMenuItem {
        // Sent by selector: a direct call would resolve to this module's own withTitle declaration below.
        let result = (NSMenuItem.self as AnyObject).perform(NSSelectorFromString("sectionHeaderWithTitle:"), with: title)
        return result!.takeUnretainedValue() as! NSMenuItem
    }

    @available(*, deprecated, renamed: "sectionHeader(title:)", message: "Use sectionHeader(title:) instead.")
    public static func sectionHeader(withTitle title: String) -> NSMenuItem {
        return sectionHeader(title: title)
    }
}
