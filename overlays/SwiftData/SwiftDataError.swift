// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's SwiftData.swiftinterface and Apple's public
// documentation (SwiftDataError). No Apple binary or private source was read.

import Foundation

/// The errors SwiftData reports. Each is a named constant; two errors are equal when they are the same constant.
@available(swift 5.9)
@available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
public struct SwiftDataError: Error, Hashable {
	// probe: P1 (NSError domain, code and userInfo of each constant when bridged)
	private enum Kind: Int {
		case includePendingChangesWithBatchSize
		case unsupportedPredicate
		case unsupportedKeyPath
		case sortingPendingChangesWithIdentifiers
		case unsupportedSortDescriptor
		case duplicateConfiguration
		case configurationFileNameTooLong
		case configurationFileNameContainsInvalidCharacters
		case configurationSchemaNotFoundInContainerSchema
		case loadIssueModelContainer
		case modelValidationFailure
		case missingModelContext
		case backwardMigration
		case unknownSchema
		case historyTokenExpired
		case invalidTransactionFetchRequest
	}

	private let kind: Kind

	private init(_ kind: Kind) {
		self.kind = kind
	}

	public static func == (lhs: SwiftDataError, rhs: SwiftDataError) -> Bool {
		return lhs.kind == rhs.kind
	}

	public func hash(into hasher: inout Hasher) {
		hasher.combine(kind.rawValue)
	}

	public static let includePendingChangesWithBatchSize = SwiftDataError(.includePendingChangesWithBatchSize)
	public static let unsupportedPredicate = SwiftDataError(.unsupportedPredicate)
	public static let unsupportedKeyPath = SwiftDataError(.unsupportedKeyPath)
	public static let sortingPendingChangesWithIdentifiers = SwiftDataError(.sortingPendingChangesWithIdentifiers)
	public static let unsupportedSortDescriptor = SwiftDataError(.unsupportedSortDescriptor)
	public static let duplicateConfiguration = SwiftDataError(.duplicateConfiguration)
	public static let configurationFileNameTooLong = SwiftDataError(.configurationFileNameTooLong)
	public static let configurationFileNameContainsInvalidCharacters = SwiftDataError(.configurationFileNameContainsInvalidCharacters)
	public static let configurationSchemaNotFoundInContainerSchema = SwiftDataError(.configurationSchemaNotFoundInContainerSchema)
	public static let loadIssueModelContainer = SwiftDataError(.loadIssueModelContainer)
	public static let modelValidationFailure = SwiftDataError(.modelValidationFailure)
	public static let missingModelContext = SwiftDataError(.missingModelContext)
	public static let backwardMigration = SwiftDataError(.backwardMigration)
	public static let unknownSchema = SwiftDataError(.unknownSchema)
	@available(swift 5.9)
	@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
	public static let historyTokenExpired = SwiftDataError(.historyTokenExpired)
	@available(swift 5.9)
	@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
	public static let invalidTransactionFetchRequest = SwiftDataError(.invalidTransactionFetchRequest)

	public var hashValue: Int {
		var hasher = Hasher()
		hash(into: &hasher)
		return hasher.finalize()
	}
}

@available(swift 5.9)
@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
extension SwiftDataError {
	/// Lets `case .unsupportedPredicate:` match a thrown error of any type.
	@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
	public static func ~= (lhs: SwiftDataError, rhs: any Error) -> Bool {
		guard let error = rhs as? SwiftDataError else { return false }
		return error == lhs
	}
}
