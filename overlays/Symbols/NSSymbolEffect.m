// NSSymbolEffect and its subclasses. An effect is an immutable record of the factory that made it and of the
// settings asked for since; each setting has one slot, so of two exclusive settings the last one wins (GUESS).
#import <Symbols/Symbols.h>
#import "NSSymbolCoding.h"

// The classes use each other whatever version the target names.
#pragma clang diagnostic ignored "-Wunguarded-availability"

enum { SlotVariant, SlotScope, SlotStyle, SlotReversal, SlotInactive };
// SlotScope. 0 is "not asked for": the documentation names no default layer mode.
enum { ScopeByLayer = 1, ScopeWholeSymbol };

@interface NSSymbolEffect ()
+ (instancetype)effectWithVariant:(unsigned char)variant;
- (instancetype)effectBySetting:(int)slot to:(unsigned char)value;
// The largest value the class accepts in each slot, one digit a slot. A decoded effect is checked against it.
+ (const char *)settingLimits;
@end

#define SCOPE_METHODS \
	- (instancetype)effectWithByLayer { return [self effectBySetting:SlotScope to:ScopeByLayer]; } \
	- (instancetype)effectWithWholeSymbol { return [self effectBySetting:SlotScope to:ScopeWholeSymbol]; }

@implementation NSSymbolEffect

+ (const char *)settingLimits
{
	return "00000";
}

+ (instancetype)effectWithVariant:(unsigned char)variant
{
	NSSymbolEffect *effect = [[self alloc] init];
	effect->_settings[SlotVariant] = variant;
	return [effect autorelease];
}

- (instancetype)effectBySetting:(int)slot to:(unsigned char)value
{
	NSSymbolEffect *effect = [[[self class] alloc] init];
	memcpy(effect->_settings, _settings, sizeof(_settings));
	effect->_settings[slot] = value;
	return [effect autorelease];
}

- (id)copyWithZone:(NSZone *)zone
{
	return [self retain];
}

+ (BOOL)supportsSecureCoding
{
	return YES;
}

// GUESS: the coder key is Darling's own.
- (void)encodeWithCoder:(NSCoder *)coder
{
	[coder encodeBytes:_settings length:sizeof(_settings) forKey:@"settings"];
}

- (instancetype)initWithCoder:(NSCoder *)coder
{
	if (!(self = [super init]))
		return nil;
	if (![coder containsValueForKey:@"settings"])
		return SymbolsRefuse(self, coder, NSCoderValueNotFoundError);
	NSUInteger length = 0;
	const uint8_t *bytes = [coder decodeBytesForKey:@"settings" returnedLength:&length];
	if (length != sizeof(_settings))
		return SymbolsRefuse(self, coder, NSCoderReadCorruptError);
	const char *limits = [[self class] settingLimits];
	for (NSUInteger slot = 0; slot < sizeof(_settings); slot++) {
		if (bytes[slot] > limits[slot] - '0')
			return SymbolsRefuse(self, coder, NSCoderReadCorruptError);
	}
	memcpy(_settings, bytes, sizeof(_settings));
	return self;
}

@end

@implementation NSSymbolAppearEffect

+ (const char *)settingLimits
{
	return "22000";
}

+ (instancetype)effect
{
	return [self effectWithVariant:0];
}

+ (instancetype)appearUpEffect
{
	return [self effectWithVariant:1];
}

+ (instancetype)appearDownEffect
{
	return [self effectWithVariant:2];
}

SCOPE_METHODS

@end

@implementation NSSymbolBounceEffect

+ (const char *)settingLimits
{
	return "22000";
}

+ (instancetype)effect
{
	return [self effectWithVariant:0];
}

+ (instancetype)bounceUpEffect
{
	return [self effectWithVariant:1];
}

+ (instancetype)bounceDownEffect
{
	return [self effectWithVariant:2];
}

SCOPE_METHODS

@end

@implementation NSSymbolDisappearEffect

+ (const char *)settingLimits
{
	return "22000";
}

+ (instancetype)effect
{
	return [self effectWithVariant:0];
}

+ (instancetype)disappearUpEffect
{
	return [self effectWithVariant:1];
}

+ (instancetype)disappearDownEffect
{
	return [self effectWithVariant:2];
}

SCOPE_METHODS

@end

@implementation NSSymbolPulseEffect

+ (const char *)settingLimits
{
	return "02000";
}

+ (instancetype)effect
{
	return [self effectWithVariant:0];
}

SCOPE_METHODS

@end

@implementation NSSymbolScaleEffect

+ (const char *)settingLimits
{
	return "22000";
}

+ (instancetype)effect
{
	return [self effectWithVariant:0];
}

+ (instancetype)scaleUpEffect
{
	return [self effectWithVariant:1];
}

+ (instancetype)scaleDownEffect
{
	return [self effectWithVariant:2];
}

SCOPE_METHODS

@end
