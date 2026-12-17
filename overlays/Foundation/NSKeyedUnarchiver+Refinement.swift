// Swift-only generic overlay for the NS_REFINED_FOR_SWIFT entry points declared in
// darling-foundation's NSKeyedArchiver.h, matching the public API shape of
// swift-corelibs-foundation's NSKeyedUnarchiver.swift (Apache License 2.0).

extension NSKeyedUnarchiver {
    @nonobjc
    @available(macOS, introduced: 10.11, deprecated: 10.14, message: "Use unarchivedObject(ofClass:from:) instead.")
    @available(iOS, introduced: 9.0, deprecated: 12.0, message: "Use unarchivedObject(ofClass:from:) instead.")
    public class func unarchiveTopLevelObjectWithData(_ data: Data) throws -> Any? {
        // The legacy convenience method returns nil when the keyed archive cannot be opened.
        // Decoding an opened archive can still report an error.
        guard let unarchiver = try? NSKeyedUnarchiver(forReadingFrom: data) else {
            return nil
        }
        unarchiver.requiresSecureCoding = false
        let object = try unarchiver.decodeTopLevelObject(of: nil, forKey: NSKeyedArchiveRootObjectKey)
        unarchiver.finishDecoding()
        if let error = unarchiver.error {
            throw error
        }
        return object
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
}
