// SPDX-License-Identifier: Apache-2.0
// The Objective-C classes that RelevanceKit.framework exports (RKRelevantContext, LNRelevantContext and eight
// subclasses of each), written for Darling from the class names in the SDK's RelevanceKit.tbd. Their members are not in
// any public header: each class holds an immutable fields dictionary (PROBES.md, P1).
#import <Foundation/Foundation.h>
#import "RelevanceKitShim.h"

#define VISIBLE __attribute__((visibility("default")))
#define PASTE2(a, b) a##b
#define PASTE(a, b) PASTE2(a, b)
#define CLS(name) PASTE(PREFIX, name)

// The subclass of each kind, as the class-name suffix.
#define KINDS(X) \
	X(date, DateRelevantContext) \
	X(location, LocationRelevantContext) \
	X(locationCategory, LocationCategoryRelevantContext) \
	X(dailyRoutine, DailyRoutineRelevantContext) \
	X(fallback, FallbackRelevantContext) \
	X(group, MutualExclusionGroupRelevantContext) \
	X(nearbyAudioDevice, NearbyAudioDeviceRelevantContext) \
	X(regulatoryDomain, RegulatoryDomainRelevantContext)

#define PREFIX RK
#include "RelevantContextFamily.inc"
#undef PREFIX
#define PREFIX LN
#include "RelevantContextFamily.inc"
#undef PREFIX
