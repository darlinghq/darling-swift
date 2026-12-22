// SPDX-License-Identifier: Apache-2.0
//
// The two Objective-C classes the module exports for attributed strings. Only their names are known (from the export
// table), so only the classes exist: members and their relation to `AttributedString` are probe data. Written for
// Darling; no Apple binary or private header was read.

#if canImport(ObjectiveC)
import Foundation

@available(iOS 16.1, macOS 13.0, tvOS 16.1, watchOS 9.1, *)
@objc(CTAttributedStringWrapper) public final class CTAttributedStringWrapper: NSObject {}

@available(iOS 16.1, macOS 13.0, tvOS 16.1, watchOS 9.1, *)
@objc(CTAttributedStringConstant) public final class CTAttributedStringConstant: NSObject {}
#endif
