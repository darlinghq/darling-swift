// SPDX-License-Identifier: Apache-2.0
//
// GeoToolbox's public API, written for Darling from the SDK module interface and Apple's public documentation.
// README.md lists what is left out and what is not yet confirmed against macOS.

import Foundation
@preconcurrency @_exported import CoreLocation

public struct PlaceDescriptor: Sendable, Equatable {
	public enum PlaceRepresentation: Sendable, Equatable {
		case address(String)
		case coordinate(CLLocationCoordinate2D)
		case deviceLocation(CLLocation)

		// Unconfirmed (XM2-11): coordinates compare as two numbers, device locations with isEqual:.
		public static func == (lhs: PlaceRepresentation, rhs: PlaceRepresentation) -> Bool {
			switch (lhs, rhs) {
			case (.address(let a), .address(let b)):
				return a == b
			case (.coordinate(let a), .coordinate(let b)):
				return a.latitude == b.latitude && a.longitude == b.longitude
			case (.deviceLocation(let a), .deviceLocation(let b)):
				return a.isEqual(b)
			default:
				return false
			}
		}
	}

	public enum SupportingPlaceRepresentation: Sendable, Equatable {
		case serviceIdentifiers([String: String])

		public static func == (lhs: SupportingPlaceRepresentation, rhs: SupportingPlaceRepresentation) -> Bool {
			switch (lhs, rhs) {
			case (.serviceIdentifiers(let a), .serviceIdentifiers(let b)):
				return a == b
			}
		}
	}

	public let representations: [PlaceRepresentation]
	public let commonName: String?
	public let supportingRepresentations: [SupportingPlaceRepresentation]

	public init(representations: [PlaceRepresentation], commonName: String?,
		supportingRepresentations: [SupportingPlaceRepresentation] = []) {
		self.representations = representations
		self.commonName = commonName
		self.supportingRepresentations = supportingRepresentations
	}

	// Unconfirmed (XM2-11): that all three properties take part.
	public static func == (lhs: PlaceDescriptor, rhs: PlaceDescriptor) -> Bool {
		lhs.representations == rhs.representations && lhs.commonName == rhs.commonName
			&& lhs.supportingRepresentations == rhs.supportingRepresentations
	}
}

extension PlaceDescriptor {
	// Unconfirmed (XM2-12): which representation these three accessors take when several qualify, and that
	// `coordinate` reads a device location. The first that qualifies wins here.

	/// An address from the representations.
	public var address: String? {
		for case .address(let address) in representations {
			return address
		}
		return nil
	}

	/// A coordinate from the representations.
	public var coordinate: CLLocationCoordinate2D? {
		for representation in representations {
			switch representation {
			case .coordinate(let coordinate):
				return coordinate
			case .deviceLocation(let location):
				return location.coordinate
			case .address:
				continue
			}
		}
		return nil
	}

	/// The provider's identifier from the supporting representations.
	public func serviceIdentifier(for serviceProvider: String) -> String? {
		for case .serviceIdentifiers(let identifiers) in supportingRepresentations {
			if let identifier = identifiers[serviceProvider] {
				return identifier
			}
		}
		return nil
	}
}
