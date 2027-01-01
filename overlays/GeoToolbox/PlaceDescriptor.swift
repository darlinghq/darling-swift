// SPDX-License-Identifier: Apache-2.0
//
// GeoToolbox's public API, written for Darling from the SDK's module interface and .tbd and Apple's public documentation.
// Coded format, equality and accessors are as guest probes G-XM10 to G-XM15 showed them. The texts are our own.
// README.md lists what is left out and what is still unknown.

@preconcurrency import Foundation
@preconcurrency @_exported import CoreLocation

public struct PlaceDescriptor: Sendable, Equatable, Codable {
	public enum PlaceRepresentation: Sendable, Equatable, Codable {
		case address(String)
		case coordinate(CLLocationCoordinate2D)
		case deviceLocation(CLLocation)

		public static func == (lhs: PlaceRepresentation, rhs: PlaceRepresentation) -> Bool {
			switch (lhs, rhs) {
			case (.address(let a), .address(let b)):
				return a == b
			case (.coordinate(let a), .coordinate(let b)):
				// QUIRK: coordinates are equal if each number differs by less than a millionth of a degree. Not
				// documented. Evidence: black-box observation on macOS 26.7.3 (tier 2). Test: tests/geotoolbox.swift,
				// the equality checks.
				return abs(a.latitude - b.latitude) < 1e-6 && abs(a.longitude - b.longitude) < 1e-6
			case (.deviceLocation(let a), .deviceLocation(let b)):
				// QUIRK: the left operand's isEqual: decides whether two device locations are equal. Not
				// documented. Evidence: black-box observation of Apple's library, loaded from the macOS shared
				// cache into Darling on arm64 (tier 2). Test: tests/geotoolbox.swift, the equality checks.
				return a.isEqual(b)
			default:
				return false
			}
		}

		private struct Coordinate: Codable {
			let latitude, longitude: Double
		}

		// QUIRK: a representation is coded as a single value: an address as a string, a coordinate as latitude and
		// longitude, a device location as keyed-archive data. A string is always read as an address, so a device
		// location does not come back from JSON. Not documented. Evidence: black-box observation of Apple's
		// library, loaded from the macOS shared cache into Darling on arm64 (tier 2). Test:
		// tests/geotoolbox.swift, the coded format checks.
		public init(from decoder: any Decoder) throws {
			let container = try decoder.singleValueContainer()
			// A string is always an address, so as on macOS a device location does not come back from JSON,
			// which writes Data as a string.
			if let address = try? container.decode(String.self) {
				self = .address(address)
				return
			}
			if let value = try? container.decode(Coordinate.self) {
				self = .coordinate(CLLocationCoordinate2D(latitude: value.latitude, longitude: value.longitude))
				return
			}
			// A CLLocation without NSCoding must not reach the unarchiver, which would not notice.
			if let data = try? container.decode(Data.self),
				CLLocation.instancesRespond(to: NSSelectorFromString("initWithCoder:")),
				let location = try? NSKeyedUnarchiver.unarchivedObject(ofClass: CLLocation.self, from: data) {
				self = .deviceLocation(location)
				return
			}
			throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath,
				debugDescription: "Expected an address, a coordinate or an archived location."))
		}

		public func encode(to encoder: any Encoder) throws {
			var container = encoder.singleValueContainer()
			switch self {
			case .address(let address):
				try container.encode(address)
			case .coordinate(let value):
				try container.encode(Coordinate(latitude: value.latitude, longitude: value.longitude))
			case .deviceLocation(let location):
				// Throws when CoreLocation's CLLocation does not adopt NSSecureCoding.
				try container.encode(NSKeyedArchiver.archivedData(withRootObject: location, requiringSecureCoding: true))
			}
		}
	}

	public enum SupportingPlaceRepresentation: Sendable, Equatable, Codable {
		case serviceIdentifiers([String: String])

		public static func == (lhs: SupportingPlaceRepresentation, rhs: SupportingPlaceRepresentation) -> Bool {
			switch (lhs, rhs) {
			case (.serviceIdentifiers(let a), .serviceIdentifiers(let b)):
				return a == b
			}
		}
	}

	public let commonName: String?
	public let representations: [PlaceRepresentation]
	public let supportingRepresentations: [SupportingPlaceRepresentation]
	// QUIRK: internalSupportingRepresentations is always coded and required; ==, description and
	// serviceIdentifier(for:) do not look at it. Not documented. Evidence: black-box observation of Apple's
	// library, loaded from the macOS shared cache into Darling on arm64 (tier 2). Test: tests/geotoolbox.swift,
	// the coded format and internal list checks.
	private let internalSupportingRepresentations: [SupportingPlaceRepresentation]
	// Coded only when set; == and description do not look at it (G-XM14).
	public var _placemarkData: Data?

	// Exported by name. G-XM14 saw only its runtime name and that it is a root Swift class.
	public class __ {}

	public init(representations: [PlaceRepresentation], commonName: String?,
		supportingRepresentations: [SupportingPlaceRepresentation] = []) {
		self.representations = representations
		self.commonName = commonName
		self.supportingRepresentations = supportingRepresentations
		internalSupportingRepresentations = []
	}

	public static func == (lhs: PlaceDescriptor, rhs: PlaceDescriptor) -> Bool {
		lhs.representations == rhs.representations && lhs.commonName == rhs.commonName
			&& lhs.supportingRepresentations == rhs.supportingRepresentations
	}
}

extension PlaceDescriptor {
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

// Members that GeoToolbox.tbd lists and the module interface does not (G-XM14).
extension PlaceDescriptor {
	public var wellKnownName: String? { commonName }
	public var placeRepresentations: [PlaceRepresentation] { representations }
	// Inferred from the name: G-XM14 found the export and did not call it.
	public var supportingPlaceRepresentations: [SupportingPlaceRepresentation] { supportingRepresentations }
	public func serviceIdentifierFor(serviceProvider: String) -> String? { serviceIdentifier(for: serviceProvider) }

	// Failable by its mangled name; no input of G-XM14 made it return nil.
	public init?(placeRepresentations: [PlaceRepresentation], wellKnownName: String?,
		supportingPlaceRepresentations: [SupportingPlaceRepresentation]) {
		self.init(representations: placeRepresentations, commonName: wellKnownName,
			supportingRepresentations: supportingPlaceRepresentations)
	}
}

extension PlaceDescriptor: CustomStringConvertible {
	// The wording is Darling's. As on macOS it names the place and says what is known, without the values.
	public var description: String {
		var known: [String] = []
		if address != nil { known.append("address") }
		if coordinate != nil { known.append("coordinate") }
		if serviceIdentifier(for: "com.apple.MapKit") != nil { known.append("MapKit identifier") }
		let place = commonName.map { "Place \(String(reflecting: $0))" } ?? "Unnamed place"
		return known.isEmpty ? place : "\(place) with \(known.joined(separator: ", "))"
	}
}
