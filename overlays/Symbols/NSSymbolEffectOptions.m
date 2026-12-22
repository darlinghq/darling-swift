// NSSymbolEffectOptionsRepeatBehavior. Instances are immutable and only record what was asked for; counts and
// delays are kept as given.
#import <Symbols/Symbols.h>
#import "NSSymbolCoding.h"

// The classes use each other whatever version the target names.
#pragma clang diagnostic ignored "-Wunguarded-availability"

enum {
	RepeatUnspecified,
	RepeatContinuous,
	RepeatPeriodic,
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
	if (kind < RepeatUnspecified || kind > RepeatPeriodic
			|| !SymbolsDecodeOptional(coder, @"count", [NSNumber class], &count)
			|| !SymbolsDecodeOptional(coder, @"delay", [NSNumber class], &delay))
		return SymbolsRefuse(self, coder, NSCoderReadCorruptError);
	_kind = kind;
	_count = [count retain];
	_delay = [delay retain];
	return self;
}

@end
