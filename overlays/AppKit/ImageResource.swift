// NSImage.init(resource:) (macOS 14), as the AppKit.swiftinterface of the macOS 26.2 SDK declares it:
// `convenience public init(resource: DeveloperToolsSupport.ImageResource)`.
//
// Provenance. The interface gives the declaration only. ImageResource (the DeveloperToolsSupport overlay) exposes no members, so the
// name and bundle are read by reflection. INFERRED, not observed: the image is the bundle's image resource of that name, loaded from
// the file the bundle finds; a missing image traps (the initialiser is not failable in the interface; what macOS does is unobserved).

import DeveloperToolsSupport
@_exported import Foundation

@available(macOS 14.0, *)
extension NSImage {
    public convenience init(resource: ImageResource) {
        let fields = Dictionary(uniqueKeysWithValues: Mirror(reflecting: resource).children.compactMap { child in
            child.label.map { ($0, child.value) }
        })
        guard let name = fields["name"] as? String, let bundle = fields["bundle"] as? Bundle else {
            fatalError("NSImage(resource:): ImageResource has no name and bundle")
        }
        guard let path = bundle.pathForImageResource(name) else {
            fatalError("NSImage(resource:): no image resource named \(name) in \(bundle.bundlePath)")
        }
        self.init(contentsOfFile: path)!
    }
}
