// SPDX-License-Identifier: Apache-2.0
// RelevanceKit.framework's RelevantContext, written for Darling from the module interface and the .tbd of the macOS SDK
// and Apple's public documentation. The interface lists the public API. The .tbd also exports the names of members that
// the interface leaves out (priorities, groups, solar and home conditions, ambient audio, location categories, ...);
// they are declared here as SPI with the shapes their mangled names give. PROBES.md lists what only a Mac can answer.
import CoreLocation
import Foundation
import _RelevanceKitShim

@available(macOS 14.0, iOS 17.0, watchOS 10.0, tvOS 17.0, visionOS 1.0, *)
@_originallyDefinedIn(module: "AppIntents", macOS 26.0)
@_originallyDefinedIn(module: "AppIntents", iOS 26.0)
@_originallyDefinedIn(module: "AppIntents", watchOS 26.0)
@_originallyDefinedIn(module: "AppIntents", tvOS 26.0)
@_originallyDefinedIn(module: "AppIntents", visionOS 26.0)
public struct RelevantContext {
	// What the context was made from, as the kind and fields of RKRelevantContext.make(kind:fields:).
	let kind: String
	let fields: [String: Any]

	init(_ kind: String, _ fields: [String: Any]) {
		self.kind = kind
		self.fields = fields
	}

	// probe: P1, P2.
	@_spi(RelevanceKitPrivate) public var rkContext: RKRelevantContext { RKRelevantContext.make(kind: kind, fields: fields) }
	@_spi(RelevanceKitPrivate) public var lnContext: LNRelevantContext { LNRelevantContext.make(kind: kind, fields: fields) }

	static func routine(_ routine: String, _ condition: String) -> RelevantContext {
		RelevantContext("dailyRoutine", ["routine": routine, "condition": condition])
	}

	// probe: P6 (the kind that the plain date factories use).
	static func dated(_ start: Date, _ end: Date, kind: String, priority: Priority?) -> RelevantContext {
		var fields: [String: Any] = ["start": start, "end": end, "kind": kind]
		if let priority { fields["priority"] = priority.rawValue }
		return RelevantContext("date", fields)
	}

	public static func date(_ exact: Date) -> RelevantContext { dated(exact, exact, kind: "default", priority: nil) }

	@available(macOS, introduced: 14.0, deprecated: 26.0, message: "Please use date(interval:) or date(range:).")
	@available(iOS, introduced: 17.0, deprecated: 26.0, message: "Please use date(interval:) or date(range:).")
	@available(watchOS, introduced: 10.0, deprecated: 26.0, message: "Please use date(interval:) or date(range:).")
	@available(tvOS, introduced: 17.0, deprecated: 26.0, message: "Please use date(interval:) or date(range:).")
	@available(visionOS, introduced: 1.0, deprecated: 26.0, message: "Please use date(interval:) or date(range:).")
	public static func date(from: Date, to: Date) -> RelevantContext {
		// probe: P3 (a reversed pair).
		dated(min(from, to), max(from, to), kind: "default", priority: nil)
	}

	@available(macOS 15.0, iOS 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
	@_spi(RelevanceKitPrivate) public static func date(_ exact: Date, priority: Priority) -> RelevantContext {
		dated(exact, exact, kind: "default", priority: priority)
	}

	@available(macOS 15.0, iOS 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
	@_spi(RelevanceKitPrivate) public static func date(from: Date, to: Date, priority: Priority) -> RelevantContext {
		dated(min(from, to), max(from, to), kind: "default", priority: priority)
	}

	@available(macOS 14.0, iOS 17.0, watchOS 10.0, tvOS 17.0, *)
	@available(visionOS, unavailable)
	public static func location(_ exact: CLRegion) -> RelevantContext { RelevantContext("location", ["region": exact]) }

	public static func location(inferred: InferredLocation) -> RelevantContext { routine("inferredLocation", inferred.name) }

	public static func sleep(_ condition: SleepCondition) -> RelevantContext { routine("sleep", condition.name) }
	public static func fitness(_ condition: FitnessCondition) -> RelevantContext { routine("fitness", condition.name) }
	public static func hardware(headphones: HeadphonesCondition) -> RelevantContext { routine("headphones", headphones.name) }

	@available(macOS 15.0, iOS 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
	@_spi(RelevanceKitPrivate) public static func home(_ condition: HomeCondition) -> RelevantContext { routine("home", condition.name) }
	@available(macOS 15.0, iOS 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
	@_spi(RelevanceKitPrivate) public static func solar(_ condition: SolarCondition) -> RelevantContext { routine("solar", condition.name) }
	@available(macOS 15.0, iOS 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
	@_spi(RelevanceKitPrivate) public static func ambientAudio(_ detection: AmbientAudioDetection) -> RelevantContext {
		routine("ambientAudio", detection.name)
	}

	@available(macOS 15.0, iOS 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
	@_spi(RelevanceKitPrivate) public static var fallback: RelevantContext { RelevantContext("fallback", [:]) }

	@available(macOS 15.0, iOS 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
	@_spi(RelevanceKitPrivate) public static func group(_ group: Group) -> RelevantContext {
		RelevantContext("group", group.name.map { ["name": $0] } ?? [:])
	}

	@available(macOS 15.0, iOS 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
	@_spi(RelevanceKitPrivate) public static func regulatoryDomain(_ domains: any Sequence<String>) -> RelevantContext {
		// probe: P8.
		RelevantContext("regulatoryDomain", ["domains": Array(domains)])
	}

	@available(macOS 15.0, iOS 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
	@_spi(RelevanceKitPrivate) public static func nearbyAudioDevice(_ condition: NearbyAudioDeviceCondition) -> RelevantContext {
		// probe: P7.
		var fields: [String: Any] = [:]
		if let identifier = condition.deviceIdentifier { fields["deviceIdentifier"] = identifier }
		if let isPlaying = condition.isPlaying { fields["isPlaying"] = isPlaying }
		return RelevantContext("nearbyAudioDevice", fields)
	}

	public struct InferredLocation {
		let name: String
		public static var home: InferredLocation { get { InferredLocation(name: "home") } }
		public static var work: InferredLocation { get { InferredLocation(name: "work") } }
		public static var school: InferredLocation { get { InferredLocation(name: "school") } }
		public static var commute: InferredLocation { get { InferredLocation(name: "commute") } }
	}

	public struct SleepCondition {
		let name: String
		public static var wakeup: SleepCondition { get { SleepCondition(name: "wakeup") } }
		public static var bedtime: SleepCondition { get { SleepCondition(name: "bedtime") } }
	}

	public struct FitnessCondition {
		let name: String
		public static var workoutActive: FitnessCondition { get { FitnessCondition(name: "workoutActive") } }
		public static var activityRingsIncomplete: FitnessCondition { get { FitnessCondition(name: "activityRingsIncomplete") } }
	}

	public struct HeadphonesCondition {
		let name: String
		public static var connected: HeadphonesCondition { get { HeadphonesCondition(name: "connected") } }
	}

	@available(macOS 15.0, iOS 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
	@_spi(RelevanceKitPrivate) public struct HomeCondition {
		let name: String
		public static var unlockedLock: HomeCondition { get { HomeCondition(name: "unlockedLock") } }
		public static var arrived: HomeCondition { get { HomeCondition(name: "arrived") } }
		public static var departed: HomeCondition { get { HomeCondition(name: "departed") } }
	}

	@available(macOS 15.0, iOS 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
	@_spi(RelevanceKitPrivate) public struct SolarCondition {
		let name: String
		public static var sunrise: SolarCondition { get { SolarCondition(name: "sunrise") } }
		public static var sunset: SolarCondition { get { SolarCondition(name: "sunset") } }
	}

	@available(macOS 15.0, iOS 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
	@_spi(RelevanceKitPrivate) public struct AmbientAudioDetection {
		let name: String
		public static var music: AmbientAudioDetection { get { AmbientAudioDetection(name: "music") } }
	}

	@available(macOS 15.0, iOS 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
	@_spi(RelevanceKitPrivate) public struct NearbyAudioDeviceCondition {
		public let deviceIdentifier: String?
		public let isPlaying: Bool?
		public init(deviceIdentifier: String?, isPlaying: Bool?) {
			self.deviceIdentifier = deviceIdentifier
			self.isPlaying = isPlaying
		}
	}

	@available(macOS 15.0, iOS 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
	@_spi(RelevanceKitPrivate) public struct Group {
		let name: String?
		public static var none: Group { get { Group(name: nil) } }
		public static func named(_ name: String) -> Group { Group(name: name) }
	}

	// probe: P4 (the cases and their raw values). Frozen because the SDK's .tbd lists no case entry points for it.
	@available(macOS 15.0, iOS 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
	@frozen @_spi(RelevanceKitPrivate) public enum Priority: Int, Hashable {
		case low = 0
		case medium = 1
		case high = 2
	}
}

@available(macOS 26.0, iOS 26.0, watchOS 26.0, tvOS 26.0, visionOS 26.0, *)
extension RelevantContext {
	public static func date(_ exact: Date, kind: DateKind) -> RelevantContext { dated(exact, exact, kind: kind.name, priority: nil) }

	public static func date(interval: DateInterval, kind: DateKind) -> RelevantContext {
		dated(interval.start, interval.end, kind: kind.name, priority: nil)
	}

	public static func date(range: ClosedRange<Date>, kind: DateKind) -> RelevantContext {
		dated(range.lowerBound, range.upperBound, kind: kind.name, priority: nil)
	}

	public struct DateKind {
		let name: String
		public static var informational: DateKind { get { DateKind(name: "informational") } }
		public static var `default`: DateKind { get { DateKind(name: "default") } }
		public static var scheduled: DateKind { get { DateKind(name: "scheduled") } }
		@_spi(RelevanceKitPrivate) public static var weather: DateKind { get { DateKind(name: "weather") } }
		@_spi(RelevanceKitPrivate) public static var reminder: DateKind { get { DateKind(name: "reminder") } }
	}

	@_spi(RelevanceKitPrivate) public static func location(category: LocationCategory) -> RelevantContext {
		RelevantContext("locationCategory", ["category": category.rawValue])
	}

	// probe: P5 (what rawCategory accepts).
	@_spi(RelevanceKitPrivate) public static func location(rawCategory: String) -> RelevantContext {
		RelevantContext("locationCategory", ["category": rawCategory])
	}

	// The values are MapKit's point-of-interest category strings (probe: P5).
	@_spi(RelevanceKitPrivate) public struct LocationCategory: Equatable {
		let rawValue: String
		public static var cafe: LocationCategory { get { LocationCategory(rawValue: "MKPOICategoryCafe") } }
		public static var beach: LocationCategory { get { LocationCategory(rawValue: "MKPOICategoryBeach") } }
		public static var foodMarket: LocationCategory { get { LocationCategory(rawValue: "MKPOICategoryFoodMarket") } }
	}
}
