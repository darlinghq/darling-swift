// NSSymbolContentTransition and its subclasses: immutable records of the transition asked for.
#import <Symbols/Symbols.h>
#import "NSSymbolCoding.h"

// The classes use each other whatever version the target names.
#pragma clang diagnostic ignored "-Wunguarded-availability"

enum { ScopeByLayer = 1, ScopeWholeSymbol };

@interface NSSymbolContentTransition ()
+ (instancetype)transitionWithVariant:(unsigned char)variant;
- (instancetype)transitionWithScope:(unsigned char)scope;
// The largest variant and layer mode the class accepts, one digit each, to check a decoded transition against.
+ (const char *)settingLimits;
@end

@interface NSSymbolMagicReplaceContentTransition ()
+ (instancetype)transitionWithFallback:(NSSymbolReplaceContentTransition *)fallback;
@end

@implementation NSSymbolContentTransition

+ (const char *)settingLimits
{
	return "00";
}

+ (instancetype)transitionWithVariant:(unsigned char)variant
{
	NSSymbolContentTransition *transition = [[self alloc] init];
	transition->_variant = variant;
	return [transition autorelease];
}

- (instancetype)transitionWithScope:(unsigned char)scope
{
	NSSymbolContentTransition *transition = [[self class] transitionWithVariant:_variant];
	transition->_scope = scope;
	return transition;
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
	[coder encodeInteger:_variant forKey:@"variant"];
	[coder encodeInteger:_scope forKey:@"scope"];
}

- (instancetype)initWithCoder:(NSCoder *)coder
{
	if (!(self = [super init]))
		return nil;
	if (![coder containsValueForKey:@"variant"] || ![coder containsValueForKey:@"scope"])
		return SymbolsRefuse(self, coder, NSCoderValueNotFoundError);
	NSInteger variant = [coder decodeIntegerForKey:@"variant"];
	NSInteger scope = [coder decodeIntegerForKey:@"scope"];
	const char *limits = [[self class] settingLimits];
	if (variant < 0 || variant > limits[0] - '0' || scope < 0 || scope > limits[1] - '0')
		return SymbolsRefuse(self, coder, NSCoderReadCorruptError);
	_variant = variant;
	_scope = scope;
	return self;
}

@end

@implementation NSSymbolAutomaticContentTransition

+ (instancetype)transition
{
	return [self transitionWithVariant:0];
}

@end

@implementation NSSymbolReplaceContentTransition

+ (const char *)settingLimits
{
	return "32";
}

+ (instancetype)transition
{
	return [self transitionWithVariant:0];
}

+ (instancetype)replaceDownUpTransition
{
	return [self transitionWithVariant:1];
}

+ (instancetype)replaceOffUpTransition
{
	return [self transitionWithVariant:2];
}

+ (instancetype)replaceUpUpTransition
{
	return [self transitionWithVariant:3];
}

+ (NSSymbolMagicReplaceContentTransition *)magicTransitionWithFallback:(NSSymbolReplaceContentTransition *)fallback
{
	return [NSSymbolMagicReplaceContentTransition transitionWithFallback:fallback];
}

- (instancetype)transitionWithByLayer
{
	return [self transitionWithScope:ScopeByLayer];
}

- (instancetype)transitionWithWholeSymbol
{
	return [self transitionWithScope:ScopeWholeSymbol];
}

@end

@implementation NSSymbolMagicReplaceContentTransition

// NSSecureCoding asks a subclass that overrides -initWithCoder: to say so itself.
+ (BOOL)supportsSecureCoding
{
	return YES;
}

+ (instancetype)transitionWithFallback:(NSSymbolReplaceContentTransition *)fallback
{
	NSSymbolMagicReplaceContentTransition *transition = [self transitionWithVariant:0];
	transition->_fallback = [fallback retain];
	return transition;
}

- (void)dealloc
{
	[_fallback release];
	[super dealloc];
}

- (void)encodeWithCoder:(NSCoder *)coder
{
	[super encodeWithCoder:coder];
	if (_fallback)
		[coder encodeObject:_fallback forKey:@"fallback"];
}

- (instancetype)initWithCoder:(NSCoder *)coder
{
	if (!(self = [super initWithCoder:coder]))
		return nil;
	id fallback;
	if (!SymbolsDecodeOptional(coder, @"fallback", [NSSymbolReplaceContentTransition class], &fallback))
		return SymbolsRefuse(self, coder, NSCoderReadCorruptError);
	if (!fallback)
		return SymbolsRefuse(self, coder, NSCoderValueNotFoundError);
	_fallback = [fallback retain];
	return self;
}

@end
