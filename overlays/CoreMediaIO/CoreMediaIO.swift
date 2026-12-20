// SPDX-License-Identifier: Apache-2.0
// Copyright (C) 2026 Lubos Dolezel

// The CoreMediaIO Swift overlay, written for Darling from the public macOS 26 SDK (CoreMediaIO.swiftinterface,
// libswiftCoreMediaIO.tbd, the CMIOExtension headers) and Apple's public documentation. Not Apple code.
// It types the CMIOExtension properties the headers mark NS_REFINED_FOR_SWIFT: NSNumber values become Bool or Int, and
// the CMTime dictionaries (CMTimeCopyAsDictionary form, as the header documents) become CMTime.

@_exported import CoreMediaIO // Clang module: overlays/CoreMediaIO/shims
import CoreMedia
import Foundation

@inline(__always)
private func timeDictionary(_ time: CMTime) -> [AnyHashable: Any] {
    // NULL only when the dictionary cannot be allocated (CMTimeCopyAsDictionary).
    CMTimeCopyAsDictionary(time, kCFAllocatorDefault)!.takeRetainedValue() as NSDictionary as! [AnyHashable: Any]
}

@inline(__always)
private func time(_ dictionary: [AnyHashable: Any]) -> CMTime {
    CMTimeMakeFromDictionary(dictionary as NSDictionary as CFDictionary)
}

@available(macOS 12.3, *)
extension CMIOExtensionStreamFormat {
    @nonobjc public convenience init(formatDescription: CMFormatDescription, maxFrameDuration: CMTime,
                                     minFrameDuration: CMTime, validFrameDurations: [CMTime]?) {
        self.init(__formatDescription: formatDescription, maxFrameDuration: maxFrameDuration,
                  minFrameDuration: minFrameDuration,
                  validFrameDurations: validFrameDurations?.map(timeDictionary))
    }

    @nonobjc public var validFrameDurations: [CMTime]? {
        __validFrameDurations?.map(time)
    }

    // The initializing entry point (`fc`) the SDK's .tbd lists, which Swift 6.3 does not emit for a convenience
    // initializer in an extension of an Objective-C class: it consumes the allocated `self` and returns the object
    // the convenience initializer makes on CMIOExtensionStreamFormat itself, not on the dynamic class of `self` (a
    // subclass initializer delegating here gets a base-class object), and releases the allocated `self`.
    @usableFromInline
    @_silgen_name("$sSo25CMIOExtensionStreamFormatC11CoreMediaIOE17formatDescription16maxFrameDuration03minjK005validJ9DurationsABSo08CMFormatH3Refa_So6CMTimeaAKSayAKGSgtcfc")
    __consuming func _initializing(formatDescription: __owned CMFormatDescription, maxFrameDuration: CMTime,
                                   minFrameDuration: CMTime, validFrameDurations: __owned [CMTime]?)
        -> CMIOExtensionStreamFormat {
        CMIOExtensionStreamFormat(formatDescription: formatDescription, maxFrameDuration: maxFrameDuration,
                                  minFrameDuration: minFrameDuration, validFrameDurations: validFrameDurations)
    }
}

@available(macOS 12.3, *)
extension CMIOExtensionDeviceProperties {
    @nonobjc public var suspended: Bool? {
        get { __suspended?.boolValue }
        // A CFBoolean, as on macOS (Mac probe X129), not an integer NSNumber.
        set { __suspended = newValue.map { ($0 ? kCFBooleanTrue : kCFBooleanFalse) as NSNumber } }
    }

    @nonobjc public var transportType: Int? {
        get { __transportType?.integerValue }
        set { __transportType = newValue.map { NSNumber(value: $0) } }
    }
}

@available(macOS 12.3, *)
extension CMIOExtensionStreamProperties {
    @nonobjc public var activeFormatIndex: Int? {
        get { __activeFormatIndex?.integerValue }
        set { __activeFormatIndex = newValue.map { NSNumber(value: $0) } }
    }

    @nonobjc public var frameDuration: CMTime? {
        get { __frameDuration.map(time) }
        set(newFrameDuration) { __frameDuration = newFrameDuration.map(timeDictionary) }
    }

    @nonobjc public var maxFrameDuration: CMTime? {
        get { __maxFrameDuration.map(time) }
        set(newFrameDuration) { __maxFrameDuration = newFrameDuration.map(timeDictionary) }
    }

    @nonobjc public var sinkBufferQueueSize: Int? {
        get { __sinkBufferQueueSize?.integerValue }
        set { __sinkBufferQueueSize = newValue.map { NSNumber(value: $0) } }
    }

    @nonobjc public var sinkBuffersRequiredForStartup: Int? {
        get { __sinkBuffersRequiredForStartup?.integerValue }
        set { __sinkBuffersRequiredForStartup = newValue.map { NSNumber(value: $0) } }
    }

    @nonobjc public var sinkBufferUnderrunCount: Int? {
        get { __sinkBufferUnderrunCount?.integerValue }
        set { __sinkBufferUnderrunCount = newValue.map { NSNumber(value: $0) } }
    }

    @nonobjc public var sinkEndOfData: Int? {
        get { __sinkEndOfData?.integerValue }
        set { __sinkEndOfData = newValue.map { NSNumber(value: $0) } }
    }
}
