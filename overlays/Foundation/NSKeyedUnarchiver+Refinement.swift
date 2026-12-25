// Swift-only generic overlay for the NS_REFINED_FOR_SWIFT entry points declared in
// darling-foundation's NSKeyedArchiver.h, matching the public API shape of
// swift-corelibs-foundation's NSKeyedUnarchiver.swift (Apache License 2.0).

import ObjectiveC

extension NSKeyedUnarchiver {
    @nonobjc
    @available(macOS, introduced: 10.11, deprecated: 10.14, message: "Use unarchivedObject(ofClass:from:) instead.")
    @available(iOS, introduced: 9.0, deprecated: 12.0, message: "Use unarchivedObject(ofClass:from:) instead.")
    public class func unarchiveTopLevelObjectWithData(_ data: Data) throws -> Any? {
        // The legacy Objective-C method can return nil with a clear error out parameter.
        // Its imported throwing declaration uses a nonoptional result, so invoke the typed selector.
        typealias DecodeArchive = @convention(c) (
            AnyClass, Selector, NSData, AutoreleasingUnsafeMutablePointer<NSError?>
        ) -> AnyObject?
        let selector = Selector(("unarchiveTopLevelObjectWithData:error:"))
        guard let method = class_getClassMethod(self, selector) else {
            return nil
        }
        let decode = unsafeBitCast(method_getImplementation(method), to: DecodeArchive.self)
        var error: NSError?
        let object = decode(self, selector, data as NSData, &error)
        if let error {
            throw error
        }
        return object.map { $0 as Any }
    }

    @nonobjc
    public class func unarchivedObject<DecodedObjectType>(
        ofClass cls: DecodedObjectType.Type,
        from data: Data
    ) throws -> DecodedObjectType? where DecodedObjectType: NSObject, DecodedObjectType: NSCoding {
        let object = try __unarchivedObject(ofClass: cls, fromData: data)
        return object as? DecodedObjectType
    }

    @nonobjc
    public class func unarchivedObject(
        ofClasses classes: [AnyClass],
        from data: Data
    ) throws -> Any? {
        // The refined ObjC entry point takes NSSet<Class> *, which the importer bridges to
        // Set<AnyHashable>; go through NSSet directly since AnyClass isn't Hashable in Swift.
        try __unarchivedObject(ofClasses: NSSet(array: classes) as! Set<AnyHashable>, fromData: data)
    }

    // Decodes a Codable value stored by encodeEncodable(_:forKey:), reporting failures as errors instead of
    // through decodingFailurePolicy.
    @nonobjc
    public func decodeTopLevelDecodable<T: Decodable>(_ type: T.Type, forKey key: String) throws -> T? {
        let previous = decodingFailurePolicy
        decodingFailurePolicy = .setErrorAndReturn
        defer { decodingFailurePolicy = previous }
        let value = decodeDecodable(type, forKey: key)
        if let error = error {
            throw error
        }
        return value
    }
}
