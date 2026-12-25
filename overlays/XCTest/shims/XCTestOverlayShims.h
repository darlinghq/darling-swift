//===--- XCTestOverlayShims.h -----------------------------------*- C++ -*-===//
//
// This source file is part of the Swift.org open source project
//
// Copyright (c) 2014 - 2017 Apple Inc. and the Swift project authors
// Licensed under Apache License v2.0 with Runtime Library Exception
//
// See https://swift.org/LICENSE.txt for license information
// See https://swift.org/CONTRIBUTORS.txt for the list of Swift project authors
//
//===----------------------------------------------------------------------===//

#ifndef SWIFT_STDLIB_SHIMS_XCTEST_OVERLAY_H
#define SWIFT_STDLIB_SHIMS_XCTEST_OVERLAY_H

#import <Foundation/Foundation.h>

@class XCTestCase;
@protocol XCTActivity;
@class XCTContext;

#ifdef __cplusplus
extern "C" {
#endif

NS_ASSUME_NONNULL_BEGIN

XCTestCase * _Nullable _XCTCurrentTestCase(void) __attribute__((weak_import));

NSDictionary<NSString *, NSString *> * _Nullable
_XCTRunThrowableBlockBridge(NS_NOESCAPE void (^ _Nonnull block)(void));

extern NSString * const XCTActivityTypeUserCreated __attribute__((weak_import));
XCTContext *_XCTContextCurrent(void) __attribute__((weak_import));
BOOL _XCTContextShouldStartActivity(XCTContext *context, NSString *activityType) __attribute__((weak_import));
id<XCTActivity> _XCTContextWillStartActivity(XCTContext *context, NSString *name, NSString *activityType) __attribute__((weak_import));
void _XCTContextDidFinishActivity(XCTContext *context, id<XCTActivity> activity) __attribute__((weak_import));

NS_ASSUME_NONNULL_END

#ifdef __cplusplus
}
#endif

#endif // SWIFT_STDLIB_SHIMS_XCTEST_OVERLAY_H
