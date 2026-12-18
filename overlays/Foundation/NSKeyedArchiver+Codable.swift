// Written for Darling from the public Foundation interface (NSKeyedArchiver.encodeEncodable and
// NSKeyedUnarchiver.decodeDecodable).
//
// Apple's archive layout for a Codable value is not public, so none is reproduced. The value is
// encoded with PropertyListEncoder into property list objects, which the archiver stores natively
// under the key; decoding reads those objects back and runs PropertyListDecoder over them. Archives
// written here round-trip through this pair and are plain keyed archives to every other reader.

@_exported import Foundation // Clang module

private let propertyListClasses: [AnyClass] = [NSDictionary.self, NSArray.self, NSString.self, NSNumber.self, NSDate.self, NSData.self]

@available(macOS 10.11, iOS 9.0, watchOS 2.0, tvOS 9.0, *)
extension NSKeyedArchiver {
    @nonobjc
    public func encodeEncodable<T>(_ value: T, forKey key: String) throws where T : Encodable {
        // A one-element array carries values that are not a dictionary or array themselves.
        let data = try PropertyListEncoder().encode([value])
        let wrapped = try PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [Any]
        guard let object = wrapped?.first else {
            throw EncodingError.invalidValue(value, EncodingError.Context(codingPath: [], debugDescription: "\(T.self) encoded no property list value"))
        }
        encode(object, forKey: key)
    }
}

@available(macOS 10.11, iOS 9.0, watchOS 2.0, tvOS 9.0, *)
extension NSKeyedUnarchiver {
    /// Returns nil when there is no value under `key` or it does not decode as `T`.
    @nonobjc
    public func decodeDecodable<T>(_ type: T.Type, forKey key: String) -> T? where T : Decodable {
        guard let object = decodeObject(of: propertyListClasses, forKey: key),
              let data = try? PropertyListSerialization.data(fromPropertyList: [object], format: .binary, options: 0)
        else { return nil }
        return (try? PropertyListDecoder().decode([T].self, from: data))?.first
    }
}
