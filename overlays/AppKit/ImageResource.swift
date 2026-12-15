// NSImage.init(resource:) (macOS 14), as the AppKit.swiftinterface of the macOS 26.2 SDK declares it:
// `convenience public init(resource: DeveloperToolsSupport.ImageResource)`.
//
// Provenance. The interface gives the declaration only. Observed on macOS 26.1 (probe X33): a missing image traps (SIGTRAP, empty
// stderr), also for NSApplicationIcon in a bundle without an asset catalog, so only the bundle's own resources and catalog are
// searched, with no system-image fallback. INFERRED, not observed: that loose image files are searched at all (probe X34 asks);
// here the lookup is -[NSBundle imageForResource:], a loose file and then the asset catalog. The trap message is Darling's.

@_spi(Darling) import DeveloperToolsSupport
@_exported import Foundation

@available(macOS 14.0, *)
extension NSImage {
    public convenience init(resource: ImageResource) {
        let bundle = resource._darlingBundle
        guard let image = bundle.image(forResource: resource._darlingName) else {
            fatalError("NSImage(resource:): no image resource named \(resource._darlingName) in \(bundle.bundlePath)")
        }
        // A convenience initialiser delegates to a designated one: take over the found image's size and representations.
        self.init(size: image.size)
        for representation in image.representations {
            addRepresentation(representation)
        }
    }
}
