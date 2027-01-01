// NSSymbolEffectOptions and NSSymbolEffectOptionsRepeatBehavior. Instances are immutable and only record what was
// asked for; counts, delays and speeds are kept as given.
#import <Symbols/Symbols.h>
#import "NSSymbolCoding.h"

// The classes use each other whatever version the target names.
#pragma clang diagnostic ignored "-Wunguarded-availability"

// GUESS: the documentation does not relate the older "repeating" and "non-repeating" options to a repeat behavior,
// so each is kept as its own kind rather than translated into continuous or periodic.
enum {
	RepeatUnspecified,
	RepeatContinuous,
	RepeatPeriodic,
	RepeatIndefinitely,
	RepeatNever,
};

@interface NSSymbolEffectOptionsRepeatBehavior ()
+ (instancetype)behaviorWithKind:(unsigned char)kind count:(NSNumber *)count delay:(NSNumber *)delay;
@end

@implementation NSSymbolEffectOptionsRepeatBehavior

+ (instancetype)behaviorWithKind:(unsigned char)kind count:(NSNumber *)count delay:(NSNumber *)delay
{
	NSSymbolEffectOptionsRepeatBehavior *behavior = [[self alloc] init];
	behavior->_kind = kind;
	behavior->_count = [count retain];
	behavior->_delay = [delay retain];
	return [behavior autorelease];
}

+ (instancetype)behaviorContinuous
{
	return [self behaviorWithKind:RepeatContinuous count:nil delay:nil];
}

+ (instancetype)behaviorPeriodic
{
	return [self behaviorWithKind:RepeatPeriodic count:nil delay:nil];
}

+ (instancetype)behaviorPeriodicWithCount:(NSInteger)count
{
	return [self behaviorWithKind:RepeatPeriodic count:@(count) delay:nil];
}

+ (instancetype)behaviorPeriodicWithDelay:(double)delay
{
	return [self behaviorWithKind:RepeatPeriodic count:nil delay:@(delay)];
}

+ (instancetype)behaviorPeriodicWithCount:(NSInteger)count delay:(double)delay
{
	return [self behaviorWithKind:RepeatPeriodic count:@(count) delay:@(delay)];
}

- (void)dealloc
{
	[_count release];
	[_delay release];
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

// GUESS: the coder keys are Darling's own; archives are not claimed to be readable by macOS or the other way round.
- (void)encodeWithCoder:(NSCoder *)coder
{
	[coder encodeInteger:_kind forKey:@"kind"];
	if (_count)
		[coder encodeObject:_count forKey:@"count"];
	if (_delay)
		[coder encodeObject:_delay forKey:@"delay"];
}

- (instancetype)initWithCoder:(NSCoder *)coder
{
	if (!(self = [super init]))
		return nil;
	if (![coder containsValueForKey:@"kind"])
		return SymbolsRefuse(self, coder, NSCoderValueNotFoundError);
	NSInteger kind = [coder decodeIntegerForKey:@"kind"];
	id count, delay;
	if (kind < RepeatUnspecified || kind > RepeatNever
			|| !SymbolsDecodeOptional(coder, @"count", [NSNumber class], &count)
			|| !SymbolsDecodeOptional(coder, @"delay", [NSNumber class], &delay))
		return SymbolsRefuse(self, coder, NSCoderReadCorruptError);
	_kind = kind;
	_count = [count retain];
	_delay = [delay retain];
	return self;
}

@end

@implementation NSSymbolEffectOptions

+ (instancetype)options
{
	return [[[self alloc] init] autorelease];
}

+ (instancetype)optionsWithRepeating
{
	return [[self options] optionsWithRepeating];
}

+ (instancetype)optionsWithNonRepeating
{
	return [[self options] optionsWithNonRepeating];
}

+ (instancetype)optionsWithRepeatCount:(NSInteger)count
{
	return [[self options] optionsWithRepeatCount:count];
}

+ (instancetype)optionsWithRepeatBehavior:(NSSymbolEffectOptionsRepeatBehavior *)behavior
{
	return [[self options] optionsWithRepeatBehavior:behavior];
}

+ (instancetype)optionsWithSpeed:(double)speed
{
	return [[self options] optionsWithSpeed:speed];
}

// Repeating, non-repeating, a count and a behavior all say how to repeat, so the last one asked for wins (GUESS).
- (instancetype)optionsWithRepeating
{
	return [self optionsWithRepeatBehavior:[NSSymbolEffectOptionsRepeatBehavior behaviorWithKind:RepeatIndefinitely
		count:nil delay:nil]];
}

- (instancetype)optionsWithNonRepeating
{
	return [self optionsWithRepeatBehavior:[NSSymbolEffectOptionsRepeatBehavior behaviorWithKind:RepeatNever
		count:nil delay:nil]];
}

// GUESS: a repeat count means the periodic behavior with that count.
- (instancetype)optionsWithRepeatCount:(NSInteger)count
{
	return [self optionsWithRepeatBehavior:[NSSymbolEffectOptionsRepeatBehavior behaviorPeriodicWithCount:count]];
}

- (instancetype)optionsWithRepeatBehavior:(NSSymbolEffectOptionsRepeatBehavior *)behavior
{
	NSSymbolEffectOptions *options = [[[self class] alloc] init];
	options->_repeatBehavior = [behavior retain];
	options->_speed = [_speed retain];
	return [options autorelease];
}

- (instancetype)optionsWithSpeed:(double)speed
{
	NSSymbolEffectOptions *options = [[[self class] alloc] init];
	options->_repeatBehavior = [_repeatBehavior retain];
	options->_speed = [@(speed) retain];
	return [options autorelease];
}

- (void)dealloc
{
	[_repeatBehavior release];
	[_speed release];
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

- (void)encodeWithCoder:(NSCoder *)coder
{
	if (_repeatBehavior)
		[coder encodeObject:_repeatBehavior forKey:@"repeatBehavior"];
	if (_speed)
		[coder encodeObject:_speed forKey:@"speed"];
}

- (instancetype)initWithCoder:(NSCoder *)coder
{
	if (!(self = [super init]))
		return nil;
	id behavior, speed;
	if (!SymbolsDecodeOptional(coder, @"repeatBehavior", [NSSymbolEffectOptionsRepeatBehavior class], &behavior)
			|| !SymbolsDecodeOptional(coder, @"speed", [NSNumber class], &speed))
		return SymbolsRefuse(self, coder, NSCoderReadCorruptError);
	_repeatBehavior = [behavior retain];
	_speed = [speed retain];
	return self;
}

@end
