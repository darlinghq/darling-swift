// The asynchronous property loading of AVFoundation over -loadValuesAsynchronouslyForKeys:completionHandler:
// and -statusOfValueForKey:error:, written for Darling from Apple's public AVFoundation documentation.

@_exported import AVFoundation // Clang module
import CoreMedia
import Foundation

public class AVAnyAsyncProperty: CustomStringConvertible {
    public var description: String { "" }
}

public class AVPartialAsyncProperty<Root>: AVAnyAsyncProperty {
    public final var keyFromDescription: String { key }
    public final var backDeployedKey: String { key }
    public var usableFromInlineKey: String { key }
    public override var description: String { key }

    let key: String

    init(key: String) { self.key = key }
}

public class AVAsyncProperty<Root, Value>: AVPartialAsyncProperty<Root> {
    public enum Status: CustomStringConvertible {
        case notYetLoaded
        case loading
        case loaded(Value)
        case failed(NSError)

        public var description: String {
            switch self {
            case .notYetLoaded: return "not yet loaded"
            case .loading: return "loading"
            case .loaded(let value): return "loaded(\(value))"
            case .failed(let error): return "failed(\(error))"
            }
        }
    }
}

extension AVPartialAsyncProperty where Root: AVAsset {
    public static var tracks: AVAsyncProperty<Root, [AVAssetTrack]> { .init(key: "tracks") }
    public static var duration: AVAsyncProperty<Root, CMTime> { .init(key: "duration") }
    public static var metadata: AVAsyncProperty<Root, [AVMetadataItem]> { .init(key: "metadata") }
    public static var commonMetadata: AVAsyncProperty<Root, [AVMetadataItem]> { .init(key: "commonMetadata") }
    public static var availableMetadataFormats: AVAsyncProperty<Root, [AVMetadataFormat]> { .init(key: "availableMetadataFormats") }
    public static var isPlayable: AVAsyncProperty<Root, Bool> { .init(key: "playable") }
    public static var isReadable: AVAsyncProperty<Root, Bool> { .init(key: "readable") }
    public static var isComposable: AVAsyncProperty<Root, Bool> { .init(key: "composable") }
    public static var isExportable: AVAsyncProperty<Root, Bool> { .init(key: "exportable") }
}

extension AVPartialAsyncProperty where Root: AVURLAsset {
    public static var tracks: AVAsyncProperty<Root, [AVAssetTrack]> { .init(key: "tracks") }
}

extension AVPartialAsyncProperty where Root: AVComposition {
    public static var tracks: AVAsyncProperty<Root, [AVCompositionTrack]> { .init(key: "tracks") }
}

extension AVPartialAsyncProperty where Root: AVMutableComposition {
    public static var tracks: AVAsyncProperty<Root, [AVMutableCompositionTrack]> { .init(key: "tracks") }
}

extension AVPartialAsyncProperty where Root: AVAssetTrack {
    public static var naturalSize: AVAsyncProperty<Root, CGSize> { .init(key: "naturalSize") }
    public static var preferredVolume: AVAsyncProperty<Root, Float> { .init(key: "preferredVolume") }
    public static var minFrameDuration: AVAsyncProperty<Root, CMTime> { .init(key: "minFrameDuration") }
    public static var naturalTimeScale: AVAsyncProperty<Root, CMTimeScale> { .init(key: "naturalTimeScale") }
    public static var nominalFrameRate: AVAsyncProperty<Root, Float> { .init(key: "nominalFrameRate") }
    public static var estimatedDataRate: AVAsyncProperty<Root, Float> { .init(key: "estimatedDataRate") }
    public static var formatDescriptions: AVAsyncProperty<Root, [CMFormatDescription]> { .init(key: "formatDescriptions") }
    public static var preferredTransform: AVAsyncProperty<Root, CGAffineTransform> { .init(key: "preferredTransform") }
    public static var canProvideSampleCursors: AVAsyncProperty<Root, Bool> { .init(key: "canProvideSampleCursors") }
    public static var requiresFrameReordering: AVAsyncProperty<Root, Bool> { .init(key: "requiresFrameReordering") }
    public static var availableMetadataFormats: AVAsyncProperty<Root, [AVMetadataFormat]> { .init(key: "availableMetadataFormats") }
    public static var segments: AVAsyncProperty<Root, [AVAssetTrackSegment]> { .init(key: "segments") }
    public static var isEnabled: AVAsyncProperty<Root, Bool> { .init(key: "enabled") }
    public static var timeRange: AVAsyncProperty<Root, CMTimeRange> { .init(key: "timeRange") }
}

extension AVPartialAsyncProperty where Root: AVMetadataItem {
    public static var stringValue: AVAsyncProperty<Root, String?> { .init(key: "stringValue") }
    public static var dateValue: AVAsyncProperty<Root, Date?> { .init(key: "dateValue") }
}

// Key-value coding boxes C structures in NSValue.
private func unboxed<T>(_ value: Any?, as type: T.Type) -> T {
    if let value = value as? NSValue, !(value is NSNumber) {
        if type == CMTime.self { return value.timeValue as! T }
        if type == CMTimeRange.self { return value.timeRangeValue as! T }
        if type == CGSize.self || type == CGAffineTransform.self {
            let pointer = UnsafeMutablePointer<T>.allocate(capacity: 1)
            defer { pointer.deallocate() }
            value.getValue(UnsafeMutableRawPointer(pointer), size: MemoryLayout<T>.size)
            return pointer.move()
        }
    }
    return value as! T
}

extension AVAsynchronousKeyValueLoading {
    public func status<T>(of property: AVAsyncProperty<Self, T>) -> AVAsyncProperty<Self, T>.Status {
        var error: NSError?
        switch statusOfValue(forKey: property.key, error: &error) {
        case .loading:
            return .loading
        case .loaded:
            return .loaded(unboxed((self as AnyObject as! NSObject).value(forKey: property.key), as: T.self))
        case .failed:
            return .failed(error ?? NSError(domain: AVFoundationErrorDomain, code: -11800))
        default:
            return .notYetLoaded
        }
    }

    public func value<T>(of property: AVAsyncProperty<Self, T>) throws -> T {
        var error: NSError?
        if statusOfValue(forKey: property.key, error: &error) == .failed {
            throw error ?? NSError(domain: AVFoundationErrorDomain, code: -11800)
        }
        return unboxed((self as AnyObject as! NSObject).value(forKey: property.key), as: T.self)
    }

    private func loadKeys(_ keys: [String]) async {
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            loadValuesAsynchronously(forKeys: keys) { continuation.resume() }
        }
    }

    public func load<T>(_ property: AVAsyncProperty<Self, T>,
                        isolation: isolated (any Actor)? = #isolation) async throws -> T {
        await loadKeys([property.key])
        return try value(of: property)
    }

    public func load<A, B, each C>(_ first: AVAsyncProperty<Self, A>, _ second: AVAsyncProperty<Self, B>,
                                   _ rest: repeat AVAsyncProperty<Self, each C>,
                                   isolation: isolated (any Actor)? = #isolation) async throws -> (A, B, repeat each C) {
        var keys = [first.key, second.key]
        for property in repeat each rest {
            keys.append(property.key)
        }
        await loadKeys(keys)
        return (try value(of: first), try value(of: second), repeat try value(of: each rest))
    }
}

extension AVMutableComposition {
    public func insertTimeRange(_ timeRange: CMTimeRange, of asset: AVAsset, at startTime: CMTime,
                                isolation: isolated (any Actor)? = #isolation) async throws {
        try insertNow(timeRange, of: asset, at: startTime)
    }

    // -insertTimeRange:ofAsset:atTime:error:, whose Swift name the asynchronous method takes.
    private func insertNow(_ timeRange: CMTimeRange, of asset: AVAsset, at startTime: CMTime) throws {
        typealias Insert = @convention(c) (
            AnyObject, Selector, CMTimeRange, AnyObject, CMTime, AutoreleasingUnsafeMutablePointer<NSError?>
        ) -> ObjCBool
        let selector = Selector(("insertTimeRange:ofAsset:atTime:error:"))
        let insert = unsafeBitCast(method(for: selector), to: Insert.self)
        var error: NSError?
        if !insert(self, selector, timeRange, asset, startTime, &error).boolValue {
            throw error ?? NSError(domain: AVFoundationErrorDomain, code: -11800)
        }
    }
}

extension AVAssetImageGenerator {
    public func image(at time: CMTime) async throws -> (image: CGImage, actualTime: CMTime) {
        var actualTime = CMTime.zero
        let image = try copyCGImage(at: time, actualTime: &actualTime)
        return (image: image, actualTime: actualTime)
    }
}
