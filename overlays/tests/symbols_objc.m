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

static id decodeForged(Class cls, NSDictionary *values, NSError **error)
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
	return [NSKeyedUnarchiver unarchivedObjectOfClass:cls fromData:data error:error];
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

int main(void)
{
	NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
	testRepeatBehavior();
	testOptions();
	[pool drain];
	printf("%d failure(s)\n", failures);
	return failures != 0;
}
