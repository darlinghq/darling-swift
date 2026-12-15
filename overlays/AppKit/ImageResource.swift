// NSImage.init(resource:) (macOS 14), as the AppKit.swiftinterface of the macOS 26.2 SDK declares it:
// `convenience public init(resource: DeveloperToolsSupport.ImageResource)`.
//
// Provenance. The interface gives the declaration only. Observed on macOS 26.1 (probe X33): a missing image traps (SIGTRAP, empty
// stderr), also for NSApplicationIcon in a bundle without an asset catalog, so only the bundle's own resources and catalog are
// searched, with no system-image fallback. Observed (probe X34): loose image files and the asset catalog are both searched; here the
// lookup is -[NSBundle imageForResource:], a loose file and then the asset catalog. The trap message is Darling's.

@_spi(Darling) import DeveloperToolsSupport
@_exported import Foundation

@available(macOS 14.0, *)
extension NSImage {
    public convenience init(resource: ImageResource) {
        let bundle = resource._darlingBundle
        guard let image = bundle.image(forResource: resource._darlingName) else {
            fatalError("NSImage(resource:): no image resource named \(resource._darlingName) in \(bundle.bundlePath)")
        }
        // A convenience initialiser cannot return another instance and no NSImage initialiser substitutes one, so take over the found
        // image's size, representations and the properties the asset catalog sets (a "Render As: Template" image must stay template).
        self.init(size: image.size)
        _darlingAdopt(image)
    }
}

extension NSImage {
    /// Takes over everything a bundle lookup (loose file or asset catalog) can set on `image`. Not on macOS.
    @_spi(Darling) @available(macOS 14.0, *)
    public func _darlingAdopt(_ image: NSImage) {
        for representation in image.representations {
            addRepresentation(representation)
        }
        isTemplate = image.isTemplate
        alignmentRect = image.alignmentRect
        capInsets = image.capInsets
        resizingMode = image.resizingMode
        matchesOnlyOnBestFittingAxis = image.matchesOnlyOnBestFittingAxis
        accessibilityDescription = image.accessibilityDescription
        // Not carried: the catalog symbol source (_catalogSymbolSource/_symbolName) has no getter, so an image set that is a custom symbol
        // keeps its bitmap representations only. -[NSBundle imageForResource:] returns image sets, not symbols.
    }
}
