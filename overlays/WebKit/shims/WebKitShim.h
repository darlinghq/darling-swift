#ifndef DARLING_WEBKIT_SHIM_H
#define DARLING_WEBKIT_SHIM_H

// The parts of WebKit's public interface that the Swift methods in WebKit.swift use, declared here because
// Darling's WebKit headers are not importable as a Clang module by every build configuration.

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface WKFrameInfo : NSObject
@end

@interface WKContentWorld : NSObject
@end

@interface WKWebView : NSObject
- (void)evaluateJavaScript:(NSString *)javaScriptString
         completionHandler:(void (^ _Nullable)(id _Nullable result, NSError * _Nullable error))completionHandler;
@end

NS_ASSUME_NONNULL_END

#endif
