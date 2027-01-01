// SPDX-License-Identifier: Apache-2.0
// Minimal Clang side of the XCTest overlay for Darling, written from public
// XCTest documentation. Darling does not ship XCTest.framework (it comes with
// Xcode), so external classes and functions are weak_import and resolved only
// when an XCTest.framework is loaded at run time.

#ifndef DARLING_XCTEST_OVERLAY_H
#define DARLING_XCTEST_OVERLAY_H

#import <Foundation/Foundation.h>

#define XCT_OVERLAY_WEAK __attribute__((weak_import))

NS_ASSUME_NONNULL_BEGIN

@protocol XCTActivity <NSObject>
@property (readonly, copy) NSString *name;
@end

XCT_OVERLAY_WEAK
@interface XCTContext : NSObject
@end

XCT_OVERLAY_WEAK
@interface XCTest : NSObject
@property (readonly, copy) NSString *className;
@end

XCT_OVERLAY_WEAK
@interface XCTestCase : XCTest
@end

@class XCUIElement;

typedef NSString *XCUIKeyboardKey NS_TYPED_EXTENSIBLE_ENUM;

// Opaque bitmask; no modifier flag values are defined here.
typedef NS_OPTIONS(NSUInteger, XCUIKeyModifierFlags) {
    XCUIKeyModifierNone = 0,
} NS_SWIFT_NAME(XCUIElement.KeyModifierFlags);

XCT_OVERLAY_WEAK
@interface XCUIElement : NSObject
- (void)typeKey:(NSString *)key modifierFlags:(XCUIKeyModifierFlags)flags;
@end

XCT_OVERLAY_WEAK
void _XCTPreformattedFailureHandler(XCTestCase * _Nullable test,
                                    BOOL expected,
                                    NSString *filePath,
                                    NSInteger lineNumber,
                                    NSString *condition,
                                    NSString * _Nullable message);

NS_ASSUME_NONNULL_END

#endif // DARLING_XCTEST_OVERLAY_H
