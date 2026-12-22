// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's SwiftData.swiftinterface and Apple's public
// documentation. No Apple binary or private source was read.

import Foundation

/// One step of a migration plan between two versioned schemas.
@available(swift 5.9)
@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
public enum MigrationStage: Sendable {
	case lightweight(fromVersion: any VersionedSchema.Type, toVersion: any VersionedSchema.Type)
	@preconcurrency case custom(fromVersion: any VersionedSchema.Type, toVersion: any VersionedSchema.Type, willMigrate: (@Sendable (_ context: ModelContext) throws -> Void)?, didMigrate: (@Sendable (_ context: ModelContext) throws -> Void)?)
}

/// The versioned schemas of a store and the stages between them.
@available(swift 5.9)
@available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
public protocol SchemaMigrationPlan: SendableMetatype {
	static var schemas: [any VersionedSchema.Type] { get }
	static var stages: [MigrationStage] { get }
}
