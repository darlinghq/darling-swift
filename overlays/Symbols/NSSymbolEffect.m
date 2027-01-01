// NSSymbolEffect and its subclasses. An effect is an immutable record of the factory that made it and of the
// settings asked for since. Each setting has one slot, so of two exclusive settings the last one wins: the pages
// say so for cumulative and iterative and for draw off's reversed and non-reversed, and it is a GUESS for the rest.
#import <Symbols/Symbols.h>
#import "NSSymbolCoding.h"

// The classes use each other whatever version the target names.
#pragma clang diagnostic ignored "-Wunguarded-availability"

enum { SlotVariant, SlotScope, SlotStyle, SlotReversal, SlotInactive };
// SlotScope. 0 is "not asked for": the documentation names no default layer mode.
enum { ScopeByLayer = 1, ScopeWholeSymbol, ScopeIndividually };
// SlotStyle, SlotReversal and SlotInactive, for the classes that have them.
enum { StyleCumulative = 1, StyleIterative };
enum { Reversing = 1, NonReversing };
enum { InactiveDimmed = 1, InactiveHidden };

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
	effect->_angle = [_angle retain];
	effect->_settings[slot] = value;
	return [effect autorelease];
}

- (void)dealloc
{
	[_angle release];
	[super dealloc];
}

- (id)copyWithZone:(NSZone *)zone
{
	return [self retain];
}

+ (BOOL)supportsSecureCoding
{
	return YES;
}

// GUESS: the coder keys are Darling's own.
- (void)encodeWithCoder:(NSCoder *)coder
{
	[coder encodeBytes:_settings length:sizeof(_settings) forKey:@"settings"];
	if (_angle)
		[coder encodeObject:_angle forKey:@"angle"];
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
	id angle;
	if (!SymbolsDecodeOptional(coder, @"angle", [NSNumber class], &angle))
		return SymbolsRefuse(self, coder, NSCoderReadCorruptError);
	// The custom wiggle is the one effect with an angle, and it cannot do without.
	BOOL custom = [self isKindOfClass:[NSSymbolWiggleEffect class]] && _settings[SlotVariant] == 9;
	if (custom != (angle != nil))
		return SymbolsRefuse(self, coder, custom ? NSCoderValueNotFoundError : NSCoderReadCorruptError);
	_angle = [angle retain];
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

@implementation NSSymbolVariableColorEffect

+ (const char *)settingLimits
{
	return "00222";
}

+ (instancetype)effect
{
	return [self effectWithVariant:0];
}

- (instancetype)effectWithCumulative
{
	return [self effectBySetting:SlotStyle to:StyleCumulative];
}

- (instancetype)effectWithIterative
{
	return [self effectBySetting:SlotStyle to:StyleIterative];
}

- (instancetype)effectWithReversing
{
	return [self effectBySetting:SlotReversal to:Reversing];
}

- (instancetype)effectWithNonReversing
{
	return [self effectBySetting:SlotReversal to:NonReversing];
}

- (instancetype)effectWithDimInactiveLayers
{
	return [self effectBySetting:SlotInactive to:InactiveDimmed];
}

- (instancetype)effectWithHideInactiveLayers
{
	return [self effectBySetting:SlotInactive to:InactiveHidden];
}

@end

@implementation NSSymbolBreatheEffect

+ (const char *)settingLimits
{
	return "22000";
}

+ (instancetype)effect
{
	return [self effectWithVariant:0];
}

+ (instancetype)breathePlainEffect
{
	return [self effectWithVariant:1];
}

+ (instancetype)breathePulseEffect
{
	return [self effectWithVariant:2];
}

SCOPE_METHODS

@end

@implementation NSSymbolRotateEffect

+ (const char *)settingLimits
{
	return "22000";
}

+ (instancetype)effect
{
	return [self effectWithVariant:0];
}

+ (instancetype)rotateClockwiseEffect
{
	return [self effectWithVariant:1];
}

+ (instancetype)rotateCounterClockwiseEffect
{
	return [self effectWithVariant:2];
}

SCOPE_METHODS

@end

@implementation NSSymbolWiggleEffect

+ (const char *)settingLimits
{
	return "92000";
}

+ (instancetype)effect
{
	return [self effectWithVariant:0];
}

+ (instancetype)wiggleClockwiseEffect
{
	return [self effectWithVariant:1];
}

+ (instancetype)wiggleCounterClockwiseEffect
{
	return [self effectWithVariant:2];
}

+ (instancetype)wiggleLeftEffect
{
	return [self effectWithVariant:3];
}

+ (instancetype)wiggleRightEffect
{
	return [self effectWithVariant:4];
}

+ (instancetype)wiggleUpEffect
{
	return [self effectWithVariant:5];
}

+ (instancetype)wiggleDownEffect
{
	return [self effectWithVariant:6];
}

+ (instancetype)wiggleForwardEffect
{
	return [self effectWithVariant:7];
}

+ (instancetype)wiggleBackwardEffect
{
	return [self effectWithVariant:8];
}

+ (instancetype)wiggleCustomAngleEffect:(double)angle
{
	NSSymbolWiggleEffect *effect = [self effectWithVariant:9];
	effect->_angle = [@(angle) retain];
	return effect;
}

SCOPE_METHODS

@end

@implementation NSSymbolDrawOnEffect

+ (const char *)settingLimits
{
	return "03000";
}

+ (instancetype)effect
{
	return [self effectWithVariant:0];
}

SCOPE_METHODS

- (instancetype)effectWithIndividually
{
	return [self effectBySetting:SlotScope to:ScopeIndividually];
}

@end

@implementation NSSymbolDrawOffEffect

+ (const char *)settingLimits
{
	return "03020";
}

+ (instancetype)effect
{
	return [self effectWithVariant:0];
}

SCOPE_METHODS

- (instancetype)effectWithIndividually
{
	return [self effectBySetting:SlotScope to:ScopeIndividually];
}

- (instancetype)effectWithReversed
{
	return [self effectBySetting:SlotReversal to:Reversing];
}

- (instancetype)effectWithNonReversed
{
	return [self effectBySetting:SlotReversal to:NonReversing];
}

@end
