// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's AppIntents.swiftinterface and Apple's public
// documentation (ConfirmationActionName, ConfirmationConditions, InputConnectionBehavior). No Apple binary or private
// source was read.

import Foundation

/// The labels of the buttons a confirmation prompt shows.
@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
public struct ConfirmationActionName: Sendable {
	// probe: P16 (the accept and deny labels and their alternatives of each named action; the named ones use Darling's
	// wording: the verb as the accept label and "Cancel" as the deny label)
	let acceptLabel: LocalizedStringResource
	let acceptAlternatives: [LocalizedStringResource]
	let denyLabel: LocalizedStringResource
	let denyAlternatives: [LocalizedStringResource]
	// probe: P16 (whether any named action is destructive; Darling: none, pending the probe)
	let destructive: Bool

	private init(verb: String) {
		self.init(acceptLabel: LocalizedStringResource(stringLiteral: verb), acceptAlternatives: [], denyLabel: "Cancel",
		          denyAlternatives: [], destructive: false)
	}

	private init(acceptLabel: LocalizedStringResource, acceptAlternatives: [LocalizedStringResource], denyLabel: LocalizedStringResource,
	             denyAlternatives: [LocalizedStringResource], destructive: Bool) {
		self.acceptLabel = acceptLabel
		self.acceptAlternatives = acceptAlternatives
		self.denyLabel = denyLabel
		self.denyAlternatives = denyAlternatives
		self.destructive = destructive
	}

	public static var add: ConfirmationActionName { ConfirmationActionName(verb: "Add") }
	public static var addData: ConfirmationActionName { ConfirmationActionName(verb: "Add Data") }
	public static var book: ConfirmationActionName { ConfirmationActionName(verb: "Book") }
	public static var buy: ConfirmationActionName { ConfirmationActionName(verb: "Buy") }
	public static var call: ConfirmationActionName { ConfirmationActionName(verb: "Call") }
	public static var checkIn: ConfirmationActionName { ConfirmationActionName(verb: "Check In") }
	public static var `continue`: ConfirmationActionName { ConfirmationActionName(verb: "Continue") }
	public static var create: ConfirmationActionName { ConfirmationActionName(verb: "Create") }
	public static var `do`: ConfirmationActionName { ConfirmationActionName(verb: "Do") }
	public static var download: ConfirmationActionName { ConfirmationActionName(verb: "Download") }
	public static var filter: ConfirmationActionName { ConfirmationActionName(verb: "Filter") }
	public static var find: ConfirmationActionName { ConfirmationActionName(verb: "Find") }
	public static var get: ConfirmationActionName { ConfirmationActionName(verb: "Get") }
	public static var go: ConfirmationActionName { ConfirmationActionName(verb: "Go") }
	public static var log: ConfirmationActionName { ConfirmationActionName(verb: "Log") }
	public static var open: ConfirmationActionName { ConfirmationActionName(verb: "Open") }
	public static var order: ConfirmationActionName { ConfirmationActionName(verb: "Order") }
	public static var pay: ConfirmationActionName { ConfirmationActionName(verb: "Pay") }
	public static var play: ConfirmationActionName { ConfirmationActionName(verb: "Play") }
	public static var playSound: ConfirmationActionName { ConfirmationActionName(verb: "Play Sound") }
	public static var post: ConfirmationActionName { ConfirmationActionName(verb: "Post") }
	public static var request: ConfirmationActionName { ConfirmationActionName(verb: "Request") }
	public static var run: ConfirmationActionName { ConfirmationActionName(verb: "Run") }
	public static var search: ConfirmationActionName { ConfirmationActionName(verb: "Search") }
	public static var send: ConfirmationActionName { ConfirmationActionName(verb: "Send") }
	public static var set: ConfirmationActionName { ConfirmationActionName(verb: "Set") }
	public static var share: ConfirmationActionName { ConfirmationActionName(verb: "Share") }
	public static var start: ConfirmationActionName { ConfirmationActionName(verb: "Start") }
	public static var startNavigation: ConfirmationActionName { ConfirmationActionName(verb: "Start Navigation") }
	public static var toggle: ConfirmationActionName { ConfirmationActionName(verb: "Toggle") }
	public static var turnOff: ConfirmationActionName { ConfirmationActionName(verb: "Turn Off") }
	public static var turnOn: ConfirmationActionName { ConfirmationActionName(verb: "Turn On") }
	public static var view: ConfirmationActionName { ConfirmationActionName(verb: "View") }

	public static func custom(acceptLabel: LocalizedStringResource, acceptAlternatives: [LocalizedStringResource],
	                          denyLabel: LocalizedStringResource, denyAlternatives: [LocalizedStringResource],
	                          destructive: Bool = false) -> ConfirmationActionName {
		ConfirmationActionName(acceptLabel: acceptLabel, acceptAlternatives: acceptAlternatives, denyLabel: denyLabel,
		                       denyAlternatives: denyAlternatives, destructive: destructive)
	}
}

/// Conditions that make a confirmation required.
@available(macOS 15.0, iOS 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
public struct ConfirmationConditions: OptionSet, Sendable {
	public let rawValue: Int

	public init(rawValue: Int) {
		self.rawValue = rawValue
	}

	// probe: P17 (the raw value of lowConfidenceSource; Darling: 1, pending the probe; the .tbd also exports notRecentlyConfirmed, which the
	// public interface does not declare, so the bit may be wrong)
	public static let lowConfidenceSource = ConfirmationConditions(rawValue: 1 << 0)
}

/// How a parameter takes its value from the previous action's result in a shortcut.
@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
public enum InputConnectionBehavior {
	case `default`
	case never
	case connectToPreviousIntentResult
}
