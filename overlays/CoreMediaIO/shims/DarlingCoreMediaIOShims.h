// SPDX-License-Identifier: Apache-2.0
// Copyright (C) 2026 Lubos Dolezel

// Clang side of the CoreMediaIO overlay, written for Darling from the public macOS 26 SDK headers
// (CMIOExtensionProperties.h, CMIOExtensionDevice.h, CMIOExtensionStream.h). Not Apple code. Darling's CoreMediaIO
// framework has the CMIOHardware C API only, so this declares just what CoreMediaIO.swiftinterface refers to: the three
// CMIOExtension classes with the NS_REFINED_FOR_SWIFT members the overlay wraps. The classes are weak_import: the
// overlay loads without them, and binds to them when a process has a CoreMediaIO that defines them.
#ifndef DARLING_COREMEDIAIO_SHIMS_H
#define DARLING_COREMEDIAIO_SHIMS_H

#import <Foundation/Foundation.h>
#import <CoreMedia/CoreMedia.h>
#import <CoreMediaIO/CoreMediaIO.h>

#define CMIO_OVERLAY_WEAK __attribute__((weak_import))

NS_ASSUME_NONNULL_BEGIN

API_AVAILABLE(macos(12.3)) CMIO_OVERLAY_WEAK
@interface CMIOExtensionStreamFormat : NSObject
- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;
- (instancetype)initWithFormatDescription:(CMFormatDescriptionRef)formatDescription
                         maxFrameDuration:(CMTime)maxFrameDuration
                         minFrameDuration:(CMTime)minFrameDuration
                      validFrameDurations:(nullable NSArray<NSDictionary *> *)validFrameDurations
    NS_REFINED_FOR_SWIFT NS_DESIGNATED_INITIALIZER;
@property(atomic, readonly, strong, nullable) NSArray<NSDictionary *> *validFrameDurations NS_REFINED_FOR_SWIFT;
@end

API_AVAILABLE(macos(12.3)) CMIO_OVERLAY_WEAK
@interface CMIOExtensionDeviceProperties : NSObject
- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;
@property(atomic, strong, nullable) NSNumber *suspended NS_REFINED_FOR_SWIFT;
@property(atomic, strong, nullable) NSNumber *transportType NS_REFINED_FOR_SWIFT;
@end

API_AVAILABLE(macos(12.3)) CMIO_OVERLAY_WEAK
@interface CMIOExtensionStreamProperties : NSObject
- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;
@property(atomic, strong, nullable) NSNumber *activeFormatIndex NS_REFINED_FOR_SWIFT;
@property(atomic, strong, nullable) NSDictionary *frameDuration NS_REFINED_FOR_SWIFT;
@property(atomic, strong, nullable) NSDictionary *maxFrameDuration NS_REFINED_FOR_SWIFT;
@property(atomic, strong, nullable) NSNumber *sinkBufferQueueSize NS_REFINED_FOR_SWIFT;
@property(atomic, strong, nullable) NSNumber *sinkBuffersRequiredForStartup NS_REFINED_FOR_SWIFT;
@property(atomic, strong, nullable) NSNumber *sinkBufferUnderrunCount NS_REFINED_FOR_SWIFT;
@property(atomic, strong, nullable) NSNumber *sinkEndOfData NS_REFINED_FOR_SWIFT;
@end

NS_ASSUME_NONNULL_END

#endif
