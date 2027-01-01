// The Objective-C classes of Symbols.framework: what each factory records, that asking for a change leaves the
// receiver alone, copying, secure coding and damaged archives. Nothing animates, so only the recorded values are
// checked (read through categories, the classes have no public getters). Exits non-zero on failure.
//
// Build with clang for the target (manual reference counting), linking Foundation and Symbols.framework, with
// -I overlays/Symbols/include.
#import <Symbols/Symbols.h>

#pragma clang diagnostic ignored "-Wunguarded-availability"

static int failures = 0;

static void expect(BOOL ok, NSString *what)
{
	printf("%s: %s\n", ok ? "PASS" : "FAIL", [what UTF8String]);
	if (!ok)
		failures++;
}

@interface NSSymbolEffectOptionsRepeatBehavior (Testing)
- (NSString *)recorded;
@end

@implementation NSSymbolEffectOptionsRepeatBehavior (Testing)
- (NSString *)recorded
{
	return [NSString stringWithFormat:@"%d %@ %@", _kind, _count, _delay];
}
@end

@interface NSSymbolEffectOptions (Testing)
- (NSString *)recorded;
@end

@implementation NSSymbolEffectOptions (Testing)
- (NSString *)recorded
{
	return [NSString stringWithFormat:@"[%@] %@", [_repeatBehavior recorded], _speed];
}
@end

@interface TestOptions : NSSymbolEffectOptions
@end
@implementation TestOptions
@end

@interface NSSymbolEffect (Testing)
- (NSString *)recorded;
@end

@implementation NSSymbolEffect (Testing)
// variant, scope, style, reversal, inactive layers
- (NSString *)recorded
{
	NSString *settings = [NSString stringWithFormat:@"%d%d%d%d%d", _settings[0], _settings[1], _settings[2],
		_settings[3], _settings[4]];
	return _angle ? [settings stringByAppendingFormat:@" %@", _angle] : settings;
}
@end

@interface TestBounce : NSSymbolBounceEffect
@end
@implementation TestBounce
@end

@interface NSSymbolContentTransition (Testing)
- (NSString *)recorded;
@end

@implementation NSSymbolContentTransition (Testing)
- (NSString *)recorded
{
	return [NSString stringWithFormat:@"%d%d", _variant, _scope];
}
@end

@interface NSSymbolMagicReplaceContentTransition (Testing)
- (NSString *)recorded;
@end

@implementation NSSymbolMagicReplaceContentTransition (Testing)
- (NSString *)recorded
{
	return [NSString stringWithFormat:@"magic %@ [%@]", [super recorded], [_fallback recorded]];
}
@end

static id roundTrip(id object)
{
	NSError *error = nil;
	NSData *data = [NSKeyedArchiver archivedDataWithRootObject:object requiringSecureCoding:YES error:&error];
	return data ? [NSKeyedUnarchiver unarchivedObjectOfClass:[object class] fromData:data error:&error] : nil;
}

// Archives whatever keys a test gives it under another class's name, to stand for a damaged archive.
// A key that starts with "int." is written as an integer and a data value as bytes.
@interface Forger : NSObject <NSSecureCoding> {
@public
	NSDictionary *_values;
}
@end

@implementation Forger
+ (BOOL)supportsSecureCoding
{
	return YES;
}

- (void)encodeWithCoder:(NSCoder *)coder
{
	for (NSString *key in _values) {
		id value = [_values objectForKey:key];
		if ([key hasPrefix:@"int."])
			[coder encodeInteger:[value integerValue] forKey:[key substringFromIndex:4]];
		else if ([value isKindOfClass:[NSData class]])
			[coder encodeBytes:[value bytes] length:[value length] forKey:key];
		else
			[coder encodeObject:value forKey:key];
	}
}

- (instancetype)initWithCoder:(NSCoder *)coder
{
	[self release];
	return nil;
}
@end

static NSData *forgedData(Class cls, NSDictionary *values)
{
	NSMutableData *data = [NSMutableData data];
	NSKeyedArchiver *archiver = [[NSKeyedArchiver alloc] initForWritingWithMutableData:data];
	[archiver setClassName:NSStringFromClass(cls) forClass:[Forger class]];
	Forger *forger = [[Forger alloc] init];
	forger->_values = values;
	[archiver encodeObject:forger forKey:NSKeyedArchiveRootObjectKey];
	[archiver finishEncoding];
	[archiver release];
	[forger release];
	return data;
}

static id decodeForged(Class cls, NSDictionary *values, NSError **error)
{
	return [NSKeyedUnarchiver unarchivedObjectOfClass:cls fromData:forgedData(cls, values) error:error];
}

static void expectRefused(Class cls, NSDictionary *values, NSString *what)
{
	NSError *error = nil;
	id object = decodeForged(cls, values, &error);
	expect(!object && [[error domain] isEqualToString:NSCocoaErrorDomain]
		&& ([error code] == NSCoderReadCorruptError || [error code] == NSCoderValueNotFoundError), what);
}

static void expectRecorded(id object, NSString *wanted, NSString *what)
{
	expect([[object recorded] isEqualToString:wanted], what);
}

static void expectCopyAndCoding(id object, NSString *what)
{
	id copy = [object copy];
	expect([[copy recorded] isEqualToString:[object recorded]], [what stringByAppendingString:@": copy"]);
	[copy release];
	id decoded = roundTrip(object);
	expect(decoded != object && [decoded class] == [object class]
		&& [[decoded recorded] isEqualToString:[object recorded]], [what stringByAppendingString:@": coding"]);
}

static void testRepeatBehavior(void)
{
	Class repeat = [NSSymbolEffectOptionsRepeatBehavior class];
	expectRecorded([repeat behaviorContinuous], @"1 (null) (null)", @"continuous");
	expectRecorded([repeat behaviorPeriodic], @"2 (null) (null)", @"periodic");
	expectRecorded([repeat behaviorPeriodicWithCount:3], @"2 3 (null)", @"periodic with count");
	expectRecorded([repeat behaviorPeriodicWithDelay:0.5], @"2 (null) 0.5", @"periodic with delay");
	expectRecorded([repeat behaviorPeriodicWithCount:-2 delay:1.5], @"2 -2 1.5", @"periodic with count and delay");
	expectCopyAndCoding([repeat behaviorPeriodicWithCount:4 delay:2.5], @"repeat behavior");

	NSError *error = nil;
	expect(decodeForged(repeat, @{@"int.kind": @2}, &error) != nil, @"repeat behavior: forged archive decodes");
	expectRefused(repeat, @{}, @"repeat behavior: no kind");
	expectRefused(repeat, @{@"int.kind": @258}, @"repeat behavior: unknown kind");
	expectRefused(repeat, @{@"int.kind": @2, @"count": @"3"}, @"repeat behavior: count of a wrong class");
}

static void testOptions(void)
{
	Class repeat = [NSSymbolEffectOptionsRepeatBehavior class];
	NSSymbolEffectOptions *base = [NSSymbolEffectOptions options];
	expect([base class] == [NSSymbolEffectOptions class], @"options class");
	expectRecorded(base, @"[(null)] (null)", @"options ask for nothing");

	NSSymbolEffectOptions *fast = [base optionsWithSpeed:2];
	NSSymbolEffectOptions *both = [fast optionsWithRepeatBehavior:[repeat behaviorPeriodicWithCount:3]];
	expectRecorded(both, @"[2 3 (null)] 2", @"behavior keeps speed");
	expectRecorded([both optionsWithSpeed:0.5], @"[2 3 (null)] 0.5", @"speed keeps behavior");
	expectRecorded(base, @"[(null)] (null)", @"receiver unchanged");
	expectRecorded(fast, @"[(null)] 2", @"intermediate unchanged");

	expectRecorded([fast optionsWithRepeatCount:5], @"[2 5 (null)] 2", @"repeat count");
	expectRecorded([fast optionsWithRepeating], @"[3 (null) (null)] 2", @"repeating");
	expectRecorded([both optionsWithNonRepeating], @"[4 (null) (null)] 2", @"non repeating, last one wins");

	expectRecorded([NSSymbolEffectOptions optionsWithSpeed:3], @"[(null)] 3", @"class speed");
	expectRecorded([NSSymbolEffectOptions optionsWithRepeatCount:2], @"[2 2 (null)] (null)", @"class repeat count");
	expectRecorded([NSSymbolEffectOptions optionsWithRepeating], @"[3 (null) (null)] (null)", @"class repeating");
	expectRecorded([NSSymbolEffectOptions optionsWithNonRepeating], @"[4 (null) (null)] (null)",
		@"class non repeating");
	expectRecorded([NSSymbolEffectOptions optionsWithRepeatBehavior:[repeat behaviorContinuous]],
		@"[1 (null) (null)] (null)", @"class repeat behavior");
	NSSymbolEffectOptionsRepeatBehavior *none = nil;
	expectRecorded([both optionsWithRepeatBehavior:none], @"[(null)] 2", @"nil behavior asks for none");
	expect([[[TestOptions options] optionsWithSpeed:2] class] == [TestOptions class], @"subclass is kept");

	expectCopyAndCoding(base, @"default options");
	expectCopyAndCoding(both, @"options");

	NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
	NSSymbolEffectOptions *kept = [[fast optionsWithRepeatBehavior:[repeat behaviorPeriodicWithDelay:1.5]] retain];
	[pool drain];
	expectRecorded(kept, @"[2 (null) 1.5] 2", @"retained options outlive the pool");
	[kept release];

	NSError *error = nil;
	expect(decodeForged([NSSymbolEffectOptions class], @{}, &error) != nil, @"options: forged archive decodes");
	expectRefused([NSSymbolEffectOptions class], @{@"speed": @"fast"}, @"options: speed of a wrong class");
	expectRefused([NSSymbolEffectOptions class], @{@"repeatBehavior": @1}, @"options: behavior of a wrong class");
}

static void expectEffect(id effect, Class cls, NSString *wanted, NSString *what)
{
	expect([effect class] == cls && [[effect recorded] isEqualToString:wanted], what);
}

// The factories every one of these classes has: +effect, the two layer modes, copying and coding.
#define EXPECT_SCOPES(Effect) do { \
		Effect *plain = [Effect effect]; \
		expectEffect(plain, [Effect class], @"00000", @#Effect " effect"); \
		expectEffect([plain effectWithByLayer], [Effect class], @"01000", @#Effect " by layer"); \
		expectEffect([plain effectWithWholeSymbol], [Effect class], @"02000", @#Effect " whole symbol"); \
		expectEffect([[plain effectWithByLayer] effectWithWholeSymbol], [Effect class], @"02000", \
			@#Effect " last layer mode wins"); \
		expectEffect(plain, [Effect class], @"00000", @#Effect " receiver unchanged"); \
		expectCopyAndCoding([plain effectWithByLayer], @#Effect); \
	} while (0)

#define EXPECT_DIRECTIONS(Effect, up, down) do { \
		expectEffect([Effect up], [Effect class], @"10000", @#Effect " " #up); \
		expectEffect([Effect down], [Effect class], @"20000", @#Effect " " #down); \
		expectEffect([[Effect down] effectWithByLayer], [Effect class], @"21000", @#Effect " keeps " #down); \
		expectCopyAndCoding([[Effect up] effectWithWholeSymbol], @#Effect " " #up " and whole symbol"); \
	} while (0)

static void testEffects(void)
{
	EXPECT_SCOPES(NSSymbolAppearEffect);
	EXPECT_SCOPES(NSSymbolBounceEffect);
	EXPECT_SCOPES(NSSymbolDisappearEffect);
	EXPECT_SCOPES(NSSymbolPulseEffect);
	EXPECT_SCOPES(NSSymbolScaleEffect);
	EXPECT_DIRECTIONS(NSSymbolAppearEffect, appearUpEffect, appearDownEffect);
	EXPECT_DIRECTIONS(NSSymbolBounceEffect, bounceUpEffect, bounceDownEffect);
	EXPECT_DIRECTIONS(NSSymbolDisappearEffect, disappearUpEffect, disappearDownEffect);
	EXPECT_DIRECTIONS(NSSymbolScaleEffect, scaleUpEffect, scaleDownEffect);

	expect([[TestBounce effect] class] == [TestBounce class]
		&& [[[TestBounce bounceUpEffect] effectWithByLayer] class] == [TestBounce class], @"subclass is kept");

	NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
	id kept = [[[NSSymbolBounceEffect bounceDownEffect] effectWithByLayer] retain];
	[pool drain];
	expectRecorded(kept, @"21000", @"retained effect outlives the pool");
	[kept release];

	Class bounce = [NSSymbolBounceEffect class];
	NSError *error = nil;
	NSData *good = [NSData dataWithBytes:"\2\2\0\0\0" length:5];
	expect(decodeForged(bounce, @{@"settings": good}, &error) != nil, @"effect: forged archive decodes");
	expectRefused(bounce, @{}, @"effect: no settings");
	expectRefused(bounce, @{@"settings": [NSData dataWithBytes:"\0\0\0\0" length:4]}, @"effect: short settings");
	expectRefused(bounce, @{@"settings": [NSData dataWithBytes:"\3\0\0\0\0" length:5]}, @"effect: unknown variant");
	expectRefused(bounce, @{@"settings": [NSData dataWithBytes:"\0\3\0\0\0" length:5]}, @"effect: unknown layer mode");
}

static void testVariableColor(void)
{
	Class cls = [NSSymbolVariableColorEffect class];
	NSSymbolVariableColorEffect *plain = [NSSymbolVariableColorEffect effect];
	expectEffect(plain, cls, @"00000", @"variable color effect");
	expectEffect([plain effectWithCumulative], cls, @"00100", @"cumulative");
	expectEffect([plain effectWithIterative], cls, @"00200", @"iterative");
	expectEffect([plain effectWithReversing], cls, @"00010", @"reversing");
	expectEffect([plain effectWithNonReversing], cls, @"00020", @"non reversing");
	expectEffect([plain effectWithDimInactiveLayers], cls, @"00001", @"dim inactive layers");
	expectEffect([plain effectWithHideInactiveLayers], cls, @"00002", @"hide inactive layers");
	NSSymbolVariableColorEffect *all = [[[plain effectWithIterative] effectWithReversing] effectWithHideInactiveLayers];
	expectEffect(all, cls, @"00212", @"settings accumulate");
	expectEffect([[[all effectWithCumulative] effectWithNonReversing] effectWithDimInactiveLayers], cls, @"00121",
		@"last of each exclusive pair wins");
	expectEffect(all, cls, @"00212", @"intermediate unchanged");
	expectEffect(plain, cls, @"00000", @"variable color receiver unchanged");
	expectCopyAndCoding(all, @"variable color");
}

static void testNewerEffects(void)
{
	EXPECT_SCOPES(NSSymbolBreatheEffect);
	EXPECT_SCOPES(NSSymbolRotateEffect);
	EXPECT_SCOPES(NSSymbolWiggleEffect);
	EXPECT_SCOPES(NSSymbolDrawOnEffect);
	EXPECT_SCOPES(NSSymbolDrawOffEffect);
	EXPECT_DIRECTIONS(NSSymbolBreatheEffect, breathePlainEffect, breathePulseEffect);
	EXPECT_DIRECTIONS(NSSymbolRotateEffect, rotateClockwiseEffect, rotateCounterClockwiseEffect);
	EXPECT_DIRECTIONS(NSSymbolWiggleEffect, wiggleClockwiseEffect, wiggleCounterClockwiseEffect);

	Class wiggle = [NSSymbolWiggleEffect class];
	expectEffect([NSSymbolWiggleEffect wiggleLeftEffect], wiggle, @"30000", @"wiggle left");
	expectEffect([NSSymbolWiggleEffect wiggleRightEffect], wiggle, @"40000", @"wiggle right");
	expectEffect([NSSymbolWiggleEffect wiggleUpEffect], wiggle, @"50000", @"wiggle up");
	expectEffect([NSSymbolWiggleEffect wiggleDownEffect], wiggle, @"60000", @"wiggle down");
	expectEffect([NSSymbolWiggleEffect wiggleForwardEffect], wiggle, @"70000", @"wiggle forward");
	expectEffect([NSSymbolWiggleEffect wiggleBackwardEffect], wiggle, @"80000", @"wiggle backward");
	NSSymbolWiggleEffect *angled = [NSSymbolWiggleEffect wiggleCustomAngleEffect:-30];
	expectEffect([angled effectWithByLayer], wiggle, @"91000 -30", @"custom angle kept");
	expectCopyAndCoding(angled, @"custom angle");

	NSSymbolDrawOnEffect *on = [NSSymbolDrawOnEffect effect];
	expectEffect([[on effectWithByLayer] effectWithIndividually], [on class], @"03000", @"draw on individually");
	NSSymbolDrawOffEffect *off = [[NSSymbolDrawOffEffect effect] effectWithIndividually];
	expectEffect(off, [NSSymbolDrawOffEffect class], @"03000", @"draw off individually");
	expectEffect([off effectWithReversed], [off class], @"03010", @"draw off reversed");
	expectEffect([[off effectWithReversed] effectWithNonReversed], [off class], @"03020", @"draw off non reversed");
	expectCopyAndCoding([off effectWithReversed], @"draw off");

	NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
	id kept = [[[NSSymbolWiggleEffect wiggleCustomAngleEffect:12.5] effectWithWholeSymbol] retain];
	[pool drain];
	expectRecorded(kept, @"92000 12.5", @"retained angle outlives the pool");
	[kept release];

	NSData *custom = [NSData dataWithBytes:"\x09\0\0\0\0" length:5];
	NSData *left = [NSData dataWithBytes:"\x03\0\0\0\0" length:5];
	expectRefused(wiggle, @{@"settings": custom}, @"wiggle: custom angle missing");
	expectRefused(wiggle, @{@"settings": custom, @"angle": @"up"}, @"wiggle: angle of a wrong class");
	expectRefused(wiggle, @{@"settings": left, @"angle": @3}, @"wiggle: angle without a custom wiggle");
}

static void testTransitions(void)
{
	Class replace = [NSSymbolReplaceContentTransition class];
	Class automatic = [NSSymbolAutomaticContentTransition class];
	expectEffect([NSSymbolAutomaticContentTransition transition], automatic, @"00", @"automatic transition");
	expectCopyAndCoding([NSSymbolAutomaticContentTransition transition], @"automatic");

	NSSymbolReplaceContentTransition *plain = [NSSymbolReplaceContentTransition transition];
	expectEffect(plain, replace, @"00", @"replace");
	expectEffect([NSSymbolReplaceContentTransition replaceDownUpTransition], replace, @"10", @"down up");
	expectEffect([NSSymbolReplaceContentTransition replaceOffUpTransition], replace, @"20", @"off up");
	expectEffect([NSSymbolReplaceContentTransition replaceUpUpTransition], replace, @"30", @"up up");
	NSSymbolReplaceContentTransition *offUp =
		[[NSSymbolReplaceContentTransition replaceOffUpTransition] transitionWithByLayer];
	expectEffect(offUp, replace, @"21", @"by layer keeps direction");
	expectEffect([offUp transitionWithWholeSymbol], replace, @"22", @"last layer mode wins");
	expectEffect(offUp, replace, @"21", @"intermediate unchanged");
	expectEffect([plain transitionWithWholeSymbol], replace, @"02", @"whole symbol");
	expectEffect(plain, replace, @"00", @"replace receiver unchanged");
	expectCopyAndCoding(offUp, @"replace");

	NSSymbolMagicReplaceContentTransition *magic =
		[NSSymbolReplaceContentTransition magicTransitionWithFallback:offUp];
	expectEffect(magic, [NSSymbolMagicReplaceContentTransition class], @"magic 00 [21]", @"magic keeps fallback");
	expectCopyAndCoding(magic, @"magic");

	NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
	id kept = [[NSSymbolReplaceContentTransition
		magicTransitionWithFallback:[NSSymbolReplaceContentTransition replaceUpUpTransition]] retain];
	[pool drain];
	expectRecorded(kept, @"magic 00 [30]", @"retained fallback outlives the pool");
	[kept release];

	// GUESS in the header: the fallback is non-null. Without one the object records none and will not decode.
	NSSymbolReplaceContentTransition *none = nil;
	NSSymbolMagicReplaceContentTransition *bare = [NSSymbolReplaceContentTransition magicTransitionWithFallback:none];
	expectRecorded(bare, @"magic 00 [(null)]", @"nil fallback");
	expect(roundTrip(bare) == nil, @"nil fallback is refused when decoded");

	NSError *error = nil;
	Class base = [NSSymbolContentTransition class];
	expect(decodeForged(replace, @{@"int.variant": @3, @"int.scope": @2}, &error) != nil,
		@"transition: forged archive decodes");
	expectRefused(base, @{}, @"transition: nothing recorded");
	expectRefused(replace, @{@"int.variant": @4, @"int.scope": @0}, @"transition: unknown variant");
	expectRefused(replace, @{@"int.variant": @0, @"int.scope": @258}, @"transition: unknown layer mode");
	Class magicClass = [NSSymbolMagicReplaceContentTransition class];
	expectRefused(magicClass, @{@"int.variant": @0, @"int.scope": @0}, @"magic: no fallback");
	expectRefused(magicClass, @{@"int.variant": @0, @"int.scope": @0, @"fallback": @1}, @"magic: wrong fallback class");

	// With this unarchiver failWithError: records the error and returns, so the initializer goes on to return nil.
	NSData *bad = forgedData(magicClass, @{@"int.variant": @0, @"int.scope": @0, @"fallback": @1});
	NSKeyedUnarchiver *unarchiver = [[NSKeyedUnarchiver alloc] initForReadingFromData:bad error:&error];
	expect(unarchiver && ![unarchiver decodeObjectOfClass:magicClass forKey:NSKeyedArchiveRootObjectKey]
		&& [[unarchiver error] code] == NSCoderReadCorruptError, @"magic: wrong fallback class, error recorded");
	[unarchiver release];
}

int main(void)
{
	NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
	testRepeatBehavior();
	testOptions();
	testEffects();
	testVariableColor();
	testNewerEffects();
	testTransitions();
	[pool drain];
	printf("%d failure(s)\n", failures);
	return failures != 0;
}
