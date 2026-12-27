// SPDX-License-Identifier: Apache-2.0
// Private names of ExtensionFoundation that System Settings links. Superclasses, protocols and the domain's text are those of
// macOS 26.7.3 (class_getSuperclass, conformsToProtocol: and the constant's value). The members are not known, and Darling
// finds no extensions: a message without an implementation is logged and answered with nil, which reads as 0 or NO too.
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

#define VISIBLE __attribute__((visibility("default")))

VISIBLE NSErrorDomain const EXExtensionKitErrorDomain = @"com.apple.extensionKit.errorDomain";

// One object argument per colon and an object result: a floating-point or structure result is undefined.
static NSMethodSignature *placeholderSignature(SEL selector)
{
	NSMutableString *types = [NSMutableString stringWithString:@"@@:"];
	for (const char *c = sel_getName(selector); *c; c++)
		if (*c == ':')
			[types appendString:@"@"];
	return [NSMethodSignature signatureWithObjCTypes:[types UTF8String]];
}

static void answerNil(id receiver, NSInvocation *invocation)
{
	NSLog(@"Stub called: %@ in %@", NSStringFromSelector([invocation selector]), [receiver class]);
	void *none = NULL;
	[invocation setReturnValue:&none];
}

#define PLACEHOLDER \
	- (NSMethodSignature *)methodSignatureForSelector:(SEL)selector { return [super methodSignatureForSelector:selector] ?: placeholderSignature(selector); } \
	- (void)forwardInvocation:(NSInvocation *)invocation { answerNil(self, invocation); } \
	+ (NSMethodSignature *)methodSignatureForSelector:(SEL)selector { return [super methodSignatureForSelector:selector] ?: placeholderSignature(selector); } \
	+ (void)forwardInvocation:(NSInvocation *)invocation { answerNil(self, invocation); }

// Nothing is kept, so what an archive written elsewhere holds is lost; reading one is logged.
#define SECURE_CODING \
	+ (BOOL)supportsSecureCoding { return YES; } \
	- (instancetype)initWithCoder:(NSCoder *)coder { NSLog(@"Stub called: contents of an archived %@ are ignored", [self class]); return [self init]; } \
	- (void)encodeWithCoder:(NSCoder *)coder {}

VISIBLE @interface _EXExtensionIdentity : NSObject <NSSecureCoding>
@end
@implementation _EXExtensionIdentity
PLACEHOLDER
SECURE_CODING
@end

VISIBLE @interface _EXQuery : NSObject <NSSecureCoding>
@end
@implementation _EXQuery
PLACEHOLDER
SECURE_CODING
@end

VISIBLE @interface _EXQueryController : NSObject
@end
@implementation _EXQueryController
PLACEHOLDER
@end
