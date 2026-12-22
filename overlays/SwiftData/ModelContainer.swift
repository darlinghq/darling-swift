// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's SwiftData.swiftinterface and Apple's public
// documentation. No Apple binary or private source was read.

import Foundation

/// The stores a schema is kept in. The members arrive with the tasks that implement them.
@available(swift 5.9)
@available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
public class ModelContainer: Equatable, @unchecked Sendable {
	init() {}

	// probe: P65 (what makes two containers equal; Darling compares identity)
	public static func == (lhs: ModelContainer, rhs: ModelContainer) -> Bool {
		return lhs === rhs
	}
}
