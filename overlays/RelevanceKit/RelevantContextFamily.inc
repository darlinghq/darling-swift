// SPDX-License-Identifier: Apache-2.0
// One family of context classes, for the PREFIX that RelevantContextClasses.m defines. Included twice.
#define SUBCLASS_INTERFACE(k, suffix) VISIBLE @interface CLS(suffix) : CLS(RelevantContext) @end
KINDS(SUBCLASS_INTERFACE)
#undef SUBCLASS_INTERFACE

VISIBLE @interface CLS(RelevantContext) ()
- (instancetype)initWithFields:(NSDictionary<NSString *, id> *)fields;
+ (NSString *)kind;
@end

@implementation CLS(RelevantContext) {
	@private
	NSDictionary<NSString *, id> *_fields;
}

+ (NSString *)kind { return nil; }

- (instancetype)initWithFields:(NSDictionary<NSString *, id> *)fields {
	if ((self = [super init])) _fields = [fields copy];
	return self;
}

+ (CLS(RelevantContext) *)makeWithKind:(NSString *)kind fields:(NSDictionary<NSString *, id> *)fields {
#define MATCH(k, suffix) if ([kind isEqualToString:@#k]) return [[CLS(suffix) alloc] initWithFields:fields];
	KINDS(MATCH)
#undef MATCH
	[NSException raise:NSInvalidArgumentException format:@"unknown relevant context kind %@", kind];
	return nil;
}

- (NSDictionary<NSString *, id> *)fields { return _fields; }
- (id)copyWithZone:(NSZone *)zone { return self; }
- (NSUInteger)hash { return [_fields hash] ^ [NSStringFromClass([self class]) hash]; }

- (BOOL)isEqual:(id)other {
	if (other == self) return YES;
	return [other isKindOfClass:[CLS(RelevantContext) class]] && [other class] == [self class]
		&& [_fields isEqualToDictionary:[other fields]];
}

- (NSString *)description {
	NSMutableArray<NSString *> *parts = [NSMutableArray array];
	for (NSString *key in [[_fields allKeys] sortedArrayUsingSelector:@selector(compare:)])
		[parts addObject:[NSString stringWithFormat:@"%@ = %@", key, _fields[key]]];
	return [NSString stringWithFormat:@"<%@: {%@}>", NSStringFromClass([self class]), [parts componentsJoinedByString:@"; "]];
}
@end

#define SUBCLASS(k, suffix) \
	@implementation CLS(suffix) \
	+ (NSString *)kind { return @#k; } \
	@end
KINDS(SUBCLASS)
#undef SUBCLASS
