// SPDX-License-Identifier: Apache-2.0
// The two base classes that RelevanceKit.framework exports for RelevantContext.rkContext and .lnContext. The
// implementation is RelevantContextClasses.m. Written for Darling from the export names in the SDK's RelevanceKit.tbd;
// the members are Darling's own (PROBES.md), not a copy of any Apple header.
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

#define RELEVANCEKIT_CONTEXT_INTERFACE(Base) \
	@interface Base : NSObject <NSCopying> \
	/* What the context was made from: string keys, plist-like values (NSDate, NSString, NSNumber, NSArray, CLRegion). */ \
	@property (nonatomic, readonly, copy) NSDictionary<NSString *, id> *fields; \
	/* The subclass for the kind ("date", "location", "locationCategory", "dailyRoutine", "fallback", "group", \
	   "nearbyAudioDevice", "regulatoryDomain"); raises NSInvalidArgumentException for any other kind. */ \
	+ (Base *)makeWithKind:(NSString *)kind fields:(NSDictionary<NSString *, id> *)fields NS_SWIFT_NAME(make(kind:fields:)); \
	@end

RELEVANCEKIT_CONTEXT_INTERFACE(RKRelevantContext)
RELEVANCEKIT_CONTEXT_INTERFACE(LNRelevantContext)

NS_ASSUME_NONNULL_END
