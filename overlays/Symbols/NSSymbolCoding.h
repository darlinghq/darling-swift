// Decoding helpers shared by the classes: a damaged archive is refused with a Cocoa coder error.
#import <Foundation/Foundation.h>

static inline id SymbolsRefuse(id object, NSCoder *coder, NSInteger code)
{
	[object release];
	[coder failWithError:[NSError errorWithDomain:NSCocoaErrorDomain code:code userInfo:nil]];
	return nil;
}

// A value that may be left out. Returns NO when the key is there but does not hold an object of the class.
static inline BOOL SymbolsDecodeOptional(NSCoder *coder, NSString *key, Class cls, id *value)
{
	*value = nil;
	if (![coder containsValueForKey:key])
		return YES;
	*value = [coder decodeObjectOfClass:cls forKey:key];
	return [*value isKindOfClass:cls];
}
