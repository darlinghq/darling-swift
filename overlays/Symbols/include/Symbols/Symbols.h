// The Objective-C classes of Symbols.framework: values that say which symbol effect or content transition is
// wanted. Darling has no symbol renderer, so nothing animates.
// GUESS: parameters and results are non-null; the pages give no nullability.
// GUESS: equality is identity. The pages do not mention it, so -isEqual: and -hash are NSObject's.
#import <Foundation/Foundation.h>

#define SYMBOLS_AVAILABLE_15 \
	API_AVAILABLE(macos(15.0), ios(18.0), tvos(18.0), watchos(11.0), visionos(2.0))

NS_ASSUME_NONNULL_BEGIN

SYMBOLS_AVAILABLE_15
@interface NSSymbolEffectOptionsRepeatBehavior : NSObject <NSCopying, NSSecureCoding> {
	unsigned char _kind;
	NSNumber *_count; // nil: not asked for
	NSNumber *_delay; // nil: not asked for
}

+ (instancetype)behaviorContinuous;
+ (instancetype)behaviorPeriodic;
+ (instancetype)behaviorPeriodicWithCount:(NSInteger)count;
+ (instancetype)behaviorPeriodicWithDelay:(double)delay;
+ (instancetype)behaviorPeriodicWithCount:(NSInteger)count delay:(double)delay;

@end

NS_ASSUME_NONNULL_END
