// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's SwiftData.swiftinterface and Apple's public
// documentation. No Apple binary or private source was read.

import Foundation

/// A scratchpad of models over a container's stores. The other members arrive with the tasks that implement them.
@available(swift 5.9)
@available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
public class ModelContext: Equatable, SendableMetatype {
	private unowned let owner: ModelContainer
	/// nil for a container's main context, which the container holds.
	private var retained: ModelContainer?

	public init(_ container: ModelContainer) {
		owner = container
		retained = container
	}

	/// guess: a main context used after its container is gone traps.
	public var container: ModelContainer {
		return owner
	}

	// On for every context, as on macOS (P28). Nothing saves by itself until S19.
	public var autosaveEnabled = true

	func releaseContainer() {
		retained = nil
	}

	// probe: P65 (what makes two contexts equal; Darling compares identity)
	public static func == (lhs: ModelContext, rhs: ModelContext) -> Bool {
		return lhs === rhs
	}
}

@available(*, unavailable, message: "contexts cannot be shared across concurrency contexts")
extension ModelContext: @unchecked Sendable {}
