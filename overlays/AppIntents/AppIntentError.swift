// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's AppIntents.swiftinterface and Apple's public
// documentation (AppIntentError). No Apple binary or private source was read.

import Foundation

/// An error an intent throws from `perform()` so the system reacts: restart it, ask the person for something, or
/// report a failure.
///
/// On Darling nothing consumes these errors: no intents service runs, so a thrown value reaches the caller of `perform()`
/// unchanged (probe P9 asks what the system's callers see).
@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
public struct AppIntentError: Error {
	fileprivate enum Kind: Equatable {
		case restartPerform
		case signin, accountSetup, confirmation
		case siri, localNetwork, bluetooth, photos, contacts
		case location(precise: Bool)
		case networkFailure, partialFailure, notAllowed, unknown, unsupportedOnDevice, featureCurrentlyRestricted, entityNotFound

		var name: String {
			switch self {
			// probe: P15 (whether location(precise: true) equals location(precise: false); Darling: they differ, pending the probe)
			case .location(let precise): return precise ? "locationPrecise" : "location"
			default: return String(describing: self)
			}
		}
	}

	fileprivate let kind: Kind

	fileprivate init(_ kind: Kind) {
		self.kind = kind
	}

	public static var restartPerform: AppIntentError { AppIntentError(.restartPerform) }
}

@available(macOS 14.0, iOS 17.0, watchOS 10.0, tvOS 17.0, *)
extension AppIntentError: CustomStringConvertible {
	// probe: P15 (description and localizedStringResource text of each error; Darling: "AppIntentError.<name>")
	public var description: String { "AppIntentError.\(kind.name)" }
}

@available(macOS 15.0, iOS 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
extension AppIntentError: CustomLocalizedStringResourceConvertible {
	public var localizedStringResource: LocalizedStringResource { LocalizedStringResource(stringLiteral: description) }
}

@available(macOS 15.0, iOS 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
extension AppIntentError {
	/// Errors that ask the person to act before the intent can run.
	public enum UserActionRequired {
		public static let signin = AppIntentError(.signin)
		public static let accountSetup = AppIntentError(.accountSetup)
		public static let confirmation = AppIntentError(.confirmation)
	}
}

@available(macOS 15.0, iOS 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
extension AppIntentError {
	/// Errors that ask the person to grant a permission.
	public enum PermissionRequired {
		public static let siri = AppIntentError(.siri)
		public static let localNetwork = AppIntentError(.localNetwork)
		public static let bluetooth = AppIntentError(.bluetooth)
		public static let photos = AppIntentError(.photos)
		public static let contacts = AppIntentError(.contacts)
		public static func location(precise: Bool = false) -> AppIntentError { AppIntentError(.location(precise: precise)) }
	}
}

@available(macOS 15.0, iOS 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
extension AppIntentError {
	/// Errors that end the intent.
	public enum Unrecoverable {
		public static let networkFailure = AppIntentError(.networkFailure)
		public static let partialFailure = AppIntentError(.partialFailure)
		public static let notAllowed = AppIntentError(.notAllowed)
		public static let unknown = AppIntentError(.unknown)
		public static let unsupportedOnDevice = AppIntentError(.unsupportedOnDevice)
		public static let featureCurrentlyRestricted = AppIntentError(.featureCurrentlyRestricted)
		public static let entityNotFound = AppIntentError(.entityNotFound)
	}
}

@available(macOS 15.0, iOS 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
extension AppIntentError: Equatable {
	public static func == (lhs: AppIntentError, rhs: AppIntentError) -> Bool { lhs.kind == rhs.kind }
}
