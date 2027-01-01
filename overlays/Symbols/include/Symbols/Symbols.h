// The Objective-C classes of Symbols.framework: values that say which symbol effect or content transition is
// wanted. Darling has no symbol renderer, so nothing animates.
// GUESS: parameters and results are non-null; the pages give no nullability.
// GUESS: equality is identity. The pages do not mention it, so -isEqual: and -hash are NSObject's.
#import <Foundation/Foundation.h>

#define SYMBOLS_AVAILABLE_14 \
	API_AVAILABLE(macos(14.0), ios(17.0), tvos(17.0), watchos(10.0), visionos(1.0))
#define SYMBOLS_DEPRECATED \
	API_DEPRECATED("", macos(14.0, 27.3), ios(17.0, 27.3), tvos(17.0, 27.3), watchos(10.0, 27.3), \
		visionos(1.0, 27.3))
#define SYMBOLS_AVAILABLE_26 \
	API_AVAILABLE(macos(26.0), ios(26.0), tvos(26.0), watchos(26.0), visionos(26.0))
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

SYMBOLS_AVAILABLE_14
@interface NSSymbolEffectOptions : NSObject <NSCopying, NSSecureCoding> {
	id _repeatBehavior; // a NSSymbolEffectOptionsRepeatBehavior (macOS 15), nil: not asked for
	NSNumber *_speed; // nil: not asked for
}

+ (instancetype)options;

+ (instancetype)optionsWithRepeating SYMBOLS_DEPRECATED;
- (instancetype)optionsWithRepeating SYMBOLS_DEPRECATED;
+ (instancetype)optionsWithRepeatCount:(NSInteger)count SYMBOLS_DEPRECATED;
- (instancetype)optionsWithRepeatCount:(NSInteger)count SYMBOLS_DEPRECATED;

+ (instancetype)optionsWithNonRepeating;
- (instancetype)optionsWithNonRepeating;
+ (instancetype)optionsWithRepeatBehavior:(NSSymbolEffectOptionsRepeatBehavior *)behavior SYMBOLS_AVAILABLE_15;
- (instancetype)optionsWithRepeatBehavior:(NSSymbolEffectOptionsRepeatBehavior *)behavior SYMBOLS_AVAILABLE_15;
+ (instancetype)optionsWithSpeed:(double)speed;
- (instancetype)optionsWithSpeed:(double)speed;

@end

// The effects share the state of this abstract base class.
SYMBOLS_AVAILABLE_14
@interface NSSymbolEffect : NSObject <NSCopying, NSSecureCoding> {
	unsigned char _settings[5]; // 0: not asked for
	NSNumber *_angle; // nil except for a custom wiggle angle
}
@end

SYMBOLS_AVAILABLE_14
@interface NSSymbolAppearEffect : NSSymbolEffect
+ (instancetype)effect;
+ (instancetype)appearUpEffect;
+ (instancetype)appearDownEffect;
- (instancetype)effectWithByLayer;
- (instancetype)effectWithWholeSymbol;
@end

SYMBOLS_AVAILABLE_14
@interface NSSymbolBounceEffect : NSSymbolEffect
+ (instancetype)effect;
+ (instancetype)bounceUpEffect;
+ (instancetype)bounceDownEffect;
- (instancetype)effectWithByLayer;
- (instancetype)effectWithWholeSymbol;
@end

SYMBOLS_AVAILABLE_14
@interface NSSymbolDisappearEffect : NSSymbolEffect
+ (instancetype)effect;
+ (instancetype)disappearUpEffect;
+ (instancetype)disappearDownEffect;
- (instancetype)effectWithByLayer;
- (instancetype)effectWithWholeSymbol;
@end

SYMBOLS_AVAILABLE_14
@interface NSSymbolPulseEffect : NSSymbolEffect
+ (instancetype)effect;
- (instancetype)effectWithByLayer;
- (instancetype)effectWithWholeSymbol;
@end

SYMBOLS_AVAILABLE_14
@interface NSSymbolScaleEffect : NSSymbolEffect
+ (instancetype)effect;
+ (instancetype)scaleUpEffect;
+ (instancetype)scaleDownEffect;
- (instancetype)effectWithByLayer;
- (instancetype)effectWithWholeSymbol;
@end

SYMBOLS_AVAILABLE_14
@interface NSSymbolVariableColorEffect : NSSymbolEffect
+ (instancetype)effect;
- (instancetype)effectWithCumulative;
- (instancetype)effectWithIterative;
- (instancetype)effectWithReversing;
- (instancetype)effectWithNonReversing;
- (instancetype)effectWithDimInactiveLayers;
- (instancetype)effectWithHideInactiveLayers;
@end

SYMBOLS_AVAILABLE_15
@interface NSSymbolBreatheEffect : NSSymbolEffect
+ (instancetype)effect;
+ (instancetype)breathePlainEffect;
+ (instancetype)breathePulseEffect;
- (instancetype)effectWithByLayer;
- (instancetype)effectWithWholeSymbol;
@end

SYMBOLS_AVAILABLE_15
@interface NSSymbolRotateEffect : NSSymbolEffect
+ (instancetype)effect;
+ (instancetype)rotateClockwiseEffect;
+ (instancetype)rotateCounterClockwiseEffect;
- (instancetype)effectWithByLayer;
- (instancetype)effectWithWholeSymbol;
@end

SYMBOLS_AVAILABLE_15
@interface NSSymbolWiggleEffect : NSSymbolEffect
+ (instancetype)effect;
+ (instancetype)wiggleClockwiseEffect;
+ (instancetype)wiggleCounterClockwiseEffect;
+ (instancetype)wiggleLeftEffect;
+ (instancetype)wiggleRightEffect;
+ (instancetype)wiggleUpEffect;
+ (instancetype)wiggleDownEffect;
+ (instancetype)wiggleForwardEffect;
+ (instancetype)wiggleBackwardEffect;
// Degrees, clockwise from the positive x axis.
+ (instancetype)wiggleCustomAngleEffect:(double)angle;
- (instancetype)effectWithByLayer;
- (instancetype)effectWithWholeSymbol;
@end

SYMBOLS_AVAILABLE_26
@interface NSSymbolDrawOnEffect : NSSymbolEffect
+ (instancetype)effect;
- (instancetype)effectWithByLayer;
- (instancetype)effectWithWholeSymbol;
- (instancetype)effectWithIndividually;
@end

SYMBOLS_AVAILABLE_26
@interface NSSymbolDrawOffEffect : NSSymbolEffect
+ (instancetype)effect;
- (instancetype)effectWithByLayer;
- (instancetype)effectWithWholeSymbol;
- (instancetype)effectWithIndividually;
- (instancetype)effectWithReversed;
- (instancetype)effectWithNonReversed;
@end

// The content transitions share the state of this abstract base class.
SYMBOLS_AVAILABLE_14
@interface NSSymbolContentTransition : NSObject <NSCopying, NSSecureCoding> {
	unsigned char _variant;
	unsigned char _scope; // 0: not asked for
}
@end

SYMBOLS_AVAILABLE_14
@interface NSSymbolAutomaticContentTransition : NSSymbolContentTransition
+ (instancetype)transition;
@end

@class NSSymbolMagicReplaceContentTransition;

SYMBOLS_AVAILABLE_14
@interface NSSymbolReplaceContentTransition : NSSymbolContentTransition
+ (instancetype)transition;
+ (instancetype)replaceDownUpTransition;
+ (instancetype)replaceOffUpTransition;
+ (instancetype)replaceUpUpTransition;
+ (NSSymbolMagicReplaceContentTransition *)magicTransitionWithFallback:(NSSymbolReplaceContentTransition *)fallback SYMBOLS_AVAILABLE_15;
- (instancetype)transitionWithByLayer;
- (instancetype)transitionWithWholeSymbol;
@end

SYMBOLS_AVAILABLE_15
@interface NSSymbolMagicReplaceContentTransition : NSSymbolContentTransition {
	NSSymbolReplaceContentTransition *_fallback; // nil only after -init
}
@end

NS_ASSUME_NONNULL_END
