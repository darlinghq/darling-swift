// SPDX-License-Identifier: Apache-2.0
// RelevanceKit: RelevantContext and the RKRelevantContext / LNRelevantContext classes behind it.
// Marker: SWIFTOVL-RELEVANCEKIT-5C1A
import CoreLocation
import Darwin
import Foundation
@_spi(RelevanceKitPrivate) import RelevanceKit

typealias Context = RelevantContext

let marker = "SWIFTOVL-RELEVANCEKIT-5C1A"
var failures = 0
// A crash in the guest must not lose the lines already printed: stdout is a pipe there.
setvbuf(stdout, nil, _IONBF, 0)
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

// Which RelevanceKit this process uses, for the guest verdict.
var image = Dl_info()
if let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "$s10AppIntents15RelevantContextVMa"),
    dladdr(symbol, &image) != 0 {
    print("LOADED: \(marker): \(String(cString: image.dli_fname))")
}

func className(_ object: AnyObject) -> String { NSStringFromClass(type(of: object)) }
func fieldsOf(_ context: Context) -> [String: Any] { context.rkContext.fields }

// The classes the SDK's .tbd names, with RK and LN as two parallel families.
let t0 = Date(timeIntervalSinceReferenceDate: 1000), t1 = Date(timeIntervalSinceReferenceDate: 4600)
let cases: [(String, Context, String)] = [
    ("date", Context.date(t0), "DateRelevantContext"),
    ("date(interval:kind:)", Context.date(interval: DateInterval(start: t0, end: t1), kind: .scheduled), "DateRelevantContext"),
    ("location(region)", Context.location(CLRegion()), "LocationRelevantContext"),
    ("location(category:)", Context.location(category: .cafe), "LocationCategoryRelevantContext"),
    ("location(inferred:)", Context.location(inferred: .home), "DailyRoutineRelevantContext"),
    ("sleep", Context.sleep(.bedtime), "DailyRoutineRelevantContext"),
    ("fitness", Context.fitness(.workoutActive), "DailyRoutineRelevantContext"),
    ("hardware", Context.hardware(headphones: .connected), "DailyRoutineRelevantContext"),
    ("home", Context.home(.arrived), "DailyRoutineRelevantContext"),
    ("solar", Context.solar(.sunset), "DailyRoutineRelevantContext"),
    ("ambientAudio", Context.ambientAudio(.music), "DailyRoutineRelevantContext"),
    ("fallback", Context.fallback, "FallbackRelevantContext"),
    ("group", Context.group(.named("g")), "MutualExclusionGroupRelevantContext"),
    ("regulatoryDomain", Context.regulatoryDomain(["US", "DE"]), "RegulatoryDomainRelevantContext"),
    ("nearbyAudioDevice", Context.nearbyAudioDevice(.init(deviceIdentifier: "d", isPlaying: true)),
        "NearbyAudioDeviceRelevantContext"),
]
for (label, context, suffix) in cases {
    check(className(context.rkContext) == "RK" + suffix, "\(label): rkContext is RK\(suffix)")
    check(className(context.lnContext) == "LN" + suffix, "\(label): lnContext is LN\(suffix)")
    check(context.rkContext.isEqual(context.rkContext.copy()), "\(label): a copy is equal")
    check(context.rkContext.isEqual(context.lnContext) == false, "\(label): RK and LN contexts differ")
}

// Dates
let exact = fieldsOf(Context.date(t0))
check(exact["start"] as? Date == t0 && exact["end"] as? Date == t0 && exact["kind"] as? String == "default",
      "date(_:) is a zero-length default date")
let interval = fieldsOf(Context.date(interval: DateInterval(start: t0, end: t1), kind: .informational))
check(interval["start"] as? Date == t0 && interval["end"] as? Date == t1 && interval["kind"] as? String == "informational",
      "date(interval:kind:)")
check(fieldsOf(Context.date(range: t0...t1, kind: .reminder))["kind"] as? String == "reminder", "date(range:kind:)")
check(fieldsOf(Context.date(t0, kind: .weather))["kind"] as? String == "weather", "date(_:kind:)")
check(fieldsOf(Context.date(from: t0, to: t1))["end"] as? Date == t1, "date(from:to:)")
check(fieldsOf(Context.date(from: t1, to: t0))["start"] as? Date == t0, "date(from:to:) orders a reversed pair")
check(fieldsOf(Context.date(t0, priority: .high))["priority"] as? Int == 2, "date(_:priority:)")
check(fieldsOf(Context.date(from: t0, to: t1, priority: .low))["priority"] as? Int == 0, "date(from:to:priority:)")
check(Context.date(t0).rkContext == Context.date(t0).rkContext, "equal dates give equal contexts")
check(Context.date(t0).rkContext != Context.date(t1).rkContext, "different dates give different contexts")
check(Context.date(t0).rkContext != Context.date(t0, kind: .scheduled).rkContext, "the date kind is part of the context")
check(Context.date(t0).rkContext.hash == Context.date(t0).rkContext.hash, "equal contexts hash equally")

// Conditions
check(fieldsOf(Context.location(inferred: .commute)) as NSDictionary == ["routine": "inferredLocation", "condition": "commute"] as NSDictionary,
      "location(inferred:) fields")
check(fieldsOf(Context.sleep(.wakeup))["condition"] as? String == "wakeup", "sleep(.wakeup)")
check(fieldsOf(Context.fitness(.activityRingsIncomplete))["condition"] as? String == "activityRingsIncomplete", "fitness")
check(fieldsOf(Context.solar(.sunrise))["routine"] as? String == "solar", "solar(.sunrise)")
check(Context.sleep(.wakeup).rkContext != Context.sleep(.bedtime).rkContext, "sleep conditions differ")
check(Context.home(.departed).rkContext != Context.home(.arrived).rkContext, "home conditions differ")

// Location categories
check(Context.LocationCategory.cafe == .cafe && Context.LocationCategory.cafe != .beach, "LocationCategory is Equatable")
check(fieldsOf(Context.location(category: .foodMarket))["category"] as? String == "MKPOICategoryFoodMarket",
      "location(category:) carries MapKit's category string")
check(Context.location(category: .beach).rkContext == Context.location(rawCategory: "MKPOICategoryBeach").rkContext,
      "location(rawCategory:) equals the category it names")

// Every static: the field value it carries, and that no two of a type share one (a copy-paste slip fails here).
func condition(_ context: Context) -> String { fieldsOf(context)["routine"] as! String + "." + (fieldsOf(context)["condition"] as! String) }
let routines: [(String, Context)] = [
    ("inferredLocation.home", .location(inferred: .home)), ("inferredLocation.work", .location(inferred: .work)),
    ("inferredLocation.school", .location(inferred: .school)), ("inferredLocation.commute", .location(inferred: .commute)),
    ("sleep.wakeup", .sleep(.wakeup)), ("sleep.bedtime", .sleep(.bedtime)),
    ("fitness.workoutActive", .fitness(.workoutActive)), ("fitness.activityRingsIncomplete", .fitness(.activityRingsIncomplete)),
    ("headphones.connected", .hardware(headphones: .connected)),
    ("home.unlockedLock", .home(.unlockedLock)), ("home.arrived", .home(.arrived)), ("home.departed", .home(.departed)),
    ("solar.sunrise", .solar(.sunrise)), ("solar.sunset", .solar(.sunset)), ("ambientAudio.music", .ambientAudio(.music)),
]
for (expected, context) in routines { check(condition(context) == expected, "routine \(expected)") }
check(Set(routines.map { condition($0.1) }).count == routines.count, "every routine condition is distinct")

let kinds: [(String, Context.DateKind)] = [("informational", .informational), ("default", .default), ("scheduled", .scheduled),
    ("weather", .weather), ("reminder", .reminder)]
for (expected, kind) in kinds {
    check(fieldsOf(Context.date(t0, kind: kind))["kind"] as? String == expected, "DateKind \(expected)")
}
let categories: [(String, Context.LocationCategory)] = [("MKPOICategoryCafe", .cafe), ("MKPOICategoryBeach", .beach),
    ("MKPOICategoryFoodMarket", .foodMarket)]
for (expected, category) in categories {
    check(fieldsOf(Context.location(category: category))["category"] as? String == expected, "LocationCategory \(expected)")
}
check(Set(categories.map { fieldsOf(Context.location(category: $0.1))["category"] as! String }).count == 3, "categories are distinct")

// Start and end of every date factory, and the region of location(_:).
let dateFactories: [(String, Context, Date, Date)] = [
    ("date(_:)", .date(t0), t0, t0), ("date(from:to:)", .date(from: t0, to: t1), t0, t1),
    ("date(_:priority:)", .date(t1, priority: .low), t1, t1), ("date(from:to:priority:)", .date(from: t0, to: t1, priority: .high), t0, t1),
    ("date(_:kind:)", .date(t1, kind: .default), t1, t1), ("date(interval:kind:)", .date(interval: DateInterval(start: t0, end: t1), kind: .default), t0, t1),
    ("date(range:kind:)", .date(range: t0...t1, kind: .default), t0, t1),
]
for (label, context, start, end) in dateFactories {
    check(fieldsOf(context)["start"] as? Date == start && fieldsOf(context)["end"] as? Date == end, "\(label) start and end")
}
let region = CLRegion()
check(fieldsOf(Context.location(region))["region"] as? CLRegion === region, "location(_:) keeps the region")
check([Context.Priority.low, .medium, .high].map(\.rawValue) == [0, 1, 2], "Priority raw values are 0, 1, 2")

// Groups, domains, nearby audio devices, priorities
check(fieldsOf(Context.group(.none)).isEmpty, "Group.none has no name")
check(fieldsOf(Context.group(.named("g")))["name"] as? String == "g", "Group.named")
check(fieldsOf(Context.regulatoryDomain(Set(["US"])))["domains"] as? [String] == ["US"], "regulatoryDomain takes any sequence")
let device = Context.NearbyAudioDeviceCondition(deviceIdentifier: nil, isPlaying: nil)
check(device.deviceIdentifier == nil && device.isPlaying == nil, "NearbyAudioDeviceCondition keeps nil")
check(fieldsOf(Context.nearbyAudioDevice(device)).isEmpty, "nil identifier and isPlaying leave the fields out")
check(fieldsOf(Context.nearbyAudioDevice(.init(deviceIdentifier: "d", isPlaying: false)))["isPlaying"] as? Bool == false,
      "isPlaying false is kept")
check(Context.Priority(rawValue: 1) == .medium && Context.Priority(rawValue: 3) == nil, "Priority(rawValue:)")
check(Set([Context.Priority.low, .low, .high]).count == 2, "Priority is Hashable")

print(failures == 0 ? "\(marker) PASS" : "\(marker) FAIL (\(failures))")
exit(failures == 0 ? 0 : 1)
