// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's SwiftData.swiftinterface and Apple's public
// documentation. No Apple binary or private source was read.

import Foundation

/// What to fetch: a predicate, sort descriptors, a window and the fetch options.
@available(swift 5.9)
@available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
public struct FetchDescriptor<T> where T: PersistentModel {
	public var predicate: Predicate<T>?
	public var sortBy: [SortDescriptor<T>]
	public var fetchLimit: Int?
	public var fetchOffset: Int?
	// Apple's documentation: true by default.
	public var includePendingChanges: Bool
	public var propertiesToFetch: [PartialKeyPath<T>]
	public var relationshipKeyPathsForPrefetching: [PartialKeyPath<T>]
	// probe: P27 (what returnModelsAsFutures changes; Darling only stores it)
	@_spi(SwiftDataPrivate)
	public var returnModelsAsFutures: Bool
	// probe: P56 (what triggerObservationChanges changes; Darling only stores it)
	@_spi(SwiftDataPrivate)
	public var triggerObservationChanges: Bool

	public init(predicate: Predicate<T>? = nil, sortBy: [SortDescriptor<T>] = []) {
		self.predicate = predicate
		self.sortBy = sortBy
		self.fetchLimit = nil
		self.fetchOffset = nil
		self.includePendingChanges = true
		self.propertiesToFetch = []
		self.relationshipKeyPathsForPrefetching = []
		self.returnModelsAsFutures = false
		self.triggerObservationChanges = true
	}
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension FetchDescriptor: Equatable {
	// probe: P27 (how macOS compares predicates; Darling compares their descriptions)
	@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
	public static func == (lhs: FetchDescriptor<T>, rhs: FetchDescriptor<T>) -> Bool {
		return String(describing: lhs.predicate) == String(describing: rhs.predicate)
			&& lhs.sortBy == rhs.sortBy && lhs.fetchLimit == rhs.fetchLimit && lhs.fetchOffset == rhs.fetchOffset
			&& lhs.includePendingChanges == rhs.includePendingChanges && lhs.propertiesToFetch == rhs.propertiesToFetch
			&& lhs.relationshipKeyPathsForPrefetching == rhs.relationshipKeyPathsForPrefetching
			&& lhs.returnModelsAsFutures == rhs.returnModelsAsFutures
			&& lhs.triggerObservationChanges == rhs.triggerObservationChanges
	}
}

@available(swift 5.9)
@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
extension FetchDescriptor: @unchecked Sendable {}
