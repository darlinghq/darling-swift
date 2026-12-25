// The Objective-C descriptions of symbol effects, written for Darling from the public Symbols interface. Darling
// does not animate symbols, so they only hold what a program asked for.

#import <Foundation/Foundation.h>

@interface NSSymbolEffectOptions : NSObject <NSCopying> {
	double _speed;
	NSInteger _repeatCount;
	BOOL _repeats;
}
@end

@implementation NSSymbolEffectOptions

static NSSymbolEffectOptions *options(Class cls, double speed, NSInteger repeatCount, BOOL repeats)
{
	NSSymbolEffectOptions *result = [[[cls alloc] init] autorelease];
	result->_speed = speed;
	result->_repeatCount = repeatCount;
	result->_repeats = repeats;
	return result;
}

+ (instancetype)options { return options(self, 1.0, 0, NO); }
+ (instancetype)optionsWithRepeating { return options(self, 1.0, 0, YES); }
+ (instancetype)optionsWithNonRepeating { return options(self, 1.0, 1, NO); }
+ (instancetype)optionsWithRepeatCount:(NSInteger)count { return options(self, 1.0, count, NO); }
+ (instancetype)optionsWithSpeed:(double)speed { return options(self, speed, 0, NO); }

- (instancetype)optionsWithRepeating { return options([self class], _speed, _repeatCount, YES); }
- (instancetype)optionsWithNonRepeating { return options([self class], _speed, 1, NO); }
- (instancetype)optionsWithRepeatCount:(NSInteger)count { return options([self class], _speed, count, NO); }
- (instancetype)optionsWithSpeed:(double)speed { return options([self class], speed, _repeatCount, _repeats); }

- (id)copyWithZone:(NSZone *)zone { return [self retain]; }

@end

@interface NSSymbolEffect : NSObject <NSCopying>
@end

@implementation NSSymbolEffect
- (id)copyWithZone:(NSZone *)zone { return [self retain]; }
@end

@interface NSSymbolPulseEffect : NSSymbolEffect
@end

@implementation NSSymbolPulseEffect
+ (instancetype)effect { return [[[self alloc] init] autorelease]; }
- (instancetype)effectWithByLayer { return self; }
- (instancetype)effectWithWholeSymbol { return self; }
@end
