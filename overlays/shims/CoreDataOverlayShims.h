#ifndef DARLING_COREDATA_OVERLAY_SHIMS_H
#define DARLING_COREDATA_OVERLAY_SHIMS_H

#import <Foundation/Foundation.h>
#import <CoreData/CoreData.h>

NS_ASSUME_NONNULL_BEGIN

// Calls -executeFetchRequest:error: on the context: the overlay's generic fetch(_:) cannot name the Objective-C
// method, which Swift imports with the same name and an equivalent signature.
static inline NSArray *_Nullable DarlingCoreDataExecuteFetch(NSManagedObjectContext *context, id request,
	NSError *_Nullable *_Nullable error) {
	return [context executeFetchRequest:(NSFetchRequest *)request error:error];
}

// Calls -countForFetchRequest:error: on the context; the count is NSNotFound with *error set when it fails.
static inline NSUInteger DarlingCoreDataCount(NSManagedObjectContext *context, id request,
	NSError *_Nullable *_Nullable error) {
	return [context countForFetchRequest:(NSFetchRequest *)request error:error];
}

// -performBlockAndWait: and -performBlock: of the context, under names the overlay's generic performAndWait and perform
// do not share (Swift imports them as performAndWait(_:) and perform(_:), which the generic methods overload).
static inline void DarlingCoreDataPerformAndWait(NSManagedObjectContext *context, void (^block)(void)) {
	[context performBlockAndWait:block];
}

static inline void DarlingCoreDataPerform(NSManagedObjectContext *context, void (^block)(void)) {
	[context performBlock:block];
}

// The coordinator methods under names Swift cannot clash with the overlay's: -metadataForPersistentStoreOfType:URL:error:,
// -destroyPersistentStoreAtURL:withType:options:error: and -replacePersistentStoreAtURL:...:error:.
static inline NSDictionary *_Nullable DarlingCoreDataStoreMetadata(NSString *type, NSURL *url, NSError *_Nullable *_Nullable error) {
	return [NSPersistentStoreCoordinator metadataForPersistentStoreOfType:type URL:url error:error];
}

static inline BOOL DarlingCoreDataDestroyStore(NSPersistentStoreCoordinator *coordinator, NSURL *url, NSString *type,
	NSDictionary *_Nullable options, NSError *_Nullable *_Nullable error) {
	return [coordinator destroyPersistentStoreAtURL:url withType:type options:options error:error];
}

static inline BOOL DarlingCoreDataReplaceStore(NSPersistentStoreCoordinator *coordinator, NSURL *destination,
	NSDictionary *_Nullable destinationOptions, NSURL *source, NSDictionary *_Nullable sourceOptions, NSString *type,
	NSError *_Nullable *_Nullable error) {
	return [coordinator replacePersistentStoreAtURL:destination destinationOptions:destinationOptions
		withPersistentStoreFromURL:source sourceOptions:sourceOptions storeType:type error:error];
}

// Registers an NSValueTransformer under the name that turns a value into an object with encode and back with decode
// (nil for a value they cannot convert); implemented in CoreData/CoreData.mm.
#ifdef __cplusplus
extern "C"
#endif
void DarlingCoreDataRegisterTransformer(NSString *name, id _Nullable (^encode)(id), id _Nullable (^decode)(id));

NS_ASSUME_NONNULL_END

#endif
