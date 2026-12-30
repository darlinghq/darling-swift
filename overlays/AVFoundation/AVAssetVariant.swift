// AVAssetVariant Swift refinements and AVURLAsset.variants async property,
// written for Darling from Apple's public AVFoundation documentation.

@_exported import AVFoundation // Clang module
import Foundation

@available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
extension AVAssetVariant {
    public var peakBitRate: Double? {
        let rate = __peakBitRate
        return rate >= 0 ? rate : nil
    }

    public var averageBitRate: Double? {
        let rate = __averageBitRate
        return rate >= 0 ? rate : nil
    }
}

@available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
extension AVPartialAsyncProperty where Root: AVURLAsset {
    public static var variants: AVAsyncProperty<Root, [AVAssetVariant]> { .init(key: "variants") }
}
