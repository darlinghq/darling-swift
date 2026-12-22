// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's AppIntents.swiftinterface and Apple's public
// documentation (IntentModes, IntentAuthenticationPolicy, IntentCollectionSize). No Apple binary or private source was read.

import Foundation

/// Whether the system asks the person to authenticate before it runs an intent.
@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
public enum IntentAuthenticationPolicy: Sendable {
	case alwaysAllowed
	case requiresAuthentication
	case requiresLocalDeviceAuthentication
}

/// The size an array-valued intent parameter accepts, as a closed range or an exact count.
@available(macOS 14.0, iOS 17.0, watchOS 10.0, tvOS 17.0, *)
public struct IntentCollectionSize: ExpressibleByIntegerLiteral, Equatable {
	private let minimum: Int
	private let maximum: Int

	private init(minimum: Int, maximum: Int) {
		precondition(minimum >= 0 && minimum <= maximum, "IntentCollectionSize requires 0 <= min <= max")
		self.minimum = minimum
		self.maximum = maximum
	}

	public init(min: _const Int, max: _const Int) {
		self.init(minimum: min, maximum: max)
	}

	public init(exactly: _const Int) {
		self.init(minimum: exactly, maximum: exactly)
	}

	public init(integerLiteral value: Int) {
		self.init(minimum: value, maximum: value)
	}
}

/// How a property query combines its comparators.
@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
@frozen public enum EntityQueryComparatorMode {
	case and
	case or
}

/// The modes an intent can run in: in the background, or in the foreground with a mode for when the app comes forward.
@available(macOS 26.0, iOS 26.0, watchOS 26.0, tvOS 26.0, visionOS 26.0, *)
public struct IntentModes: OptionSet, Hashable, Equatable, Sendable {
	// probe: P1 (the raw values the system gives .background, .foreground and each ForegroundMode; the three
	// ForegroundMode bits here sit above the two mode bits and are Darling's choice)
	public let rawValue: Int

	public init(rawValue: Int) {
		self.rawValue = rawValue
	}

	private static let backgroundBit = 1 << 0
	private static let foregroundBit = 1 << 1

	/// When a foreground intent brings the app forward.
	public struct ForegroundMode: Hashable, Equatable, Sendable {
		fileprivate let bit: Int

		public static var immediate: ForegroundMode { ForegroundMode(bit: 1 << 2) }
		public static var deferred: ForegroundMode { ForegroundMode(bit: 1 << 3) }
		public static var dynamic: ForegroundMode { ForegroundMode(bit: 1 << 4) }
	}

	public static func foreground(_ foregroundMode: ForegroundMode) -> IntentModes {
		IntentModes(rawValue: foregroundBit | foregroundMode.bit)
	}

	public static var background: IntentModes { IntentModes(rawValue: backgroundBit) }

	/// Documented as equivalent to the immediate mode.
	public static var foreground: IntentModes { foreground(.immediate) }
}

@available(macOS 26.0, iOS 26.0, watchOS 26.0, tvOS 26.0, visionOS 26.0, *)
extension IntentModes {
	/// The mode an intent is running in now.
	public struct Current: Hashable, Equatable, Sendable, CustomDebugStringConvertible {
		private let isForeground: Bool

		public static var background: Current { Current(isForeground: false) }
		public static var foreground: Current { Current(isForeground: true) }

		// probe: P11 (canContinueInForeground and debugDescription for each current mode; Darling: a background intent
		// can continue in the foreground, a foreground one is already there, and the description names the mode)
		public var canContinueInForeground: Bool { !isForeground }
		public var debugDescription: String { isForeground ? "foreground" : "background" }
	}
}
