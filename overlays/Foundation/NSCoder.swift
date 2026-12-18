//===----------------------------------------------------------------------===//
//
// This source file is part of the Swift.org open source project
//
// Copyright (c) 2014 - 2017 Apple Inc. and the Swift project authors
// Licensed under Apache License v2.0 with Runtime Library Exception
//
// See https://swift.org/LICENSE.txt for license information
// See https://swift.org/CONTRIBUTORS.txt for the list of Swift project authors
//
//===----------------------------------------------------------------------===//

// Based on release/5.4 stdlib/public/Darwin/Foundation/NSCoder.swift. Darling calls the Objective-C
// decoder directly because it does not use _SwiftFoundationOverlayShims.

@_exported import Foundation // Clang module

private func classSet(_ classes: [AnyClass]) -> NSSet {
  NSSet(array: classes.map { $0 as AnyObject })
}

private func matchesAnyClass(_ object: AnyObject, in classes: [AnyClass]) -> Bool {
  classes.contains { object.isKind(of: $0) }
}

private func failCorruptIfSecure(_ coder: NSCoder) {
  if coder.requiresSecureCoding && coder.responds(to: Selector(("failWithError:"))) {
    coder.failWithError(
      NSError(domain: NSCocoaErrorDomain, code: CocoaError.coderReadCorrupt.rawValue, userInfo: nil)
    )
  }
}

extension NSCoder {
  public func decodeObject<DecodedObjectType>(
    of cls: DecodedObjectType.Type, forKey key: String
  ) -> DecodedObjectType?
    where DecodedObjectType : NSCoding, DecodedObjectType : NSObject {
    let result: Any? = decodeObject(of: cls as AnyClass, forKey: key)
    return result as? DecodedObjectType
  }

  @nonobjc
  @available(macOS 11.0, iOS 14.0, *)
  public func decodeArrayOfObjects<DecodedObject>(
    ofClass cls: DecodedObject.Type, forKey key: String
  ) -> [DecodedObject]? where DecodedObject: NSObject, DecodedObject: NSSecureCoding {
    return __decodeArrayOfObjects(of: cls, forKey: key) as? [DecodedObject]
  }

  @nonobjc
  public func decodeObject(of classes: [AnyClass]?, forKey key: String) -> Any? {
    // Darling imports the NSSet parameter as Set<AnyHashable>, which can't hold class objects, so call the
    // implementation with the Objective-C types.
    typealias DecodeObjectOfClasses = @convention(c) (NSCoder, Selector, NSSet?, NSString) -> AnyObject?
    let selector = Selector(("decodeObjectOfClasses:forKey:"))
    let decode = unsafeBitCast(method(for: selector), to: DecodeObjectOfClasses.self)
    return decode(self, selector, classes.map(classSet), key as NSString)
  }

  @nonobjc
  @available(macOS 10.11, iOS 9.0, *)
  public func decodeTopLevelObject(of classes: [AnyClass]?, forKey key: String) throws -> Any? {
    // Keep class objects in an Objective-C set and preserve the original error out parameter.
    typealias DecodeTopLevelObject = @convention(c) (
      NSCoder, Selector, NSSet?, NSString, AutoreleasingUnsafeMutablePointer<NSError?>
    ) -> AnyObject?
    let selector = Selector(("decodeTopLevelObjectOfClasses:forKey:error:"))
    let decode = unsafeBitCast(method(for: selector), to: DecodeTopLevelObject.self)
    var error: NSError?
    let result = decode(self, selector, classes.map(classSet), key as NSString, &error)
    if let error, !(error._domain == NSCocoaErrorDomain && error._code == CocoaError.coderValueNotFound.rawValue) {
      throw error
    }
    return result.map { $0 as Any }
  }

  @nonobjc
  @available(macOS 10.11, iOS 9.0, *)
  public func decodeTopLevelObject<DecodedObjectType>(
    of cls: DecodedObjectType.Type, forKey key: String
  ) throws -> DecodedObjectType?
    where DecodedObjectType : NSObject, DecodedObjectType : NSCoding {
    return try decodeTopLevelObject(of: [cls as AnyClass], forKey: key) as? DecodedObjectType
  }

  @nonobjc
  @available(macOS 11.0, iOS 14.0, *)
  public func decodeArrayOfObjects<DecodedObjectType>(
    ofClass cls: DecodedObjectType.Type, forKey key: String
  ) -> [DecodedObjectType]?
    where DecodedObjectType : NSObject, DecodedObjectType : NSSecureCoding {
    typealias DecodeArrayOfClass = @convention(c) (NSCoder, Selector, AnyClass, NSString) -> AnyObject?
    let selector = Selector(("decodeArrayOfObjectsOfClass:forKey:"))
    let decode = unsafeBitCast(method(for: selector), to: DecodeArrayOfClass.self)
    guard let raw = decode(self, selector, cls, key as NSString) else { return nil }
    if let array = raw as? [DecodedObjectType] {
      return array
    }
    failCorruptIfSecure(self)
    return nil
  }

  @nonobjc
  @available(macOS 11.0, iOS 14.0, *)
  public func decodeArrayOfObjects(ofClasses classes: [AnyClass], forKey key: String) -> [Any]? {
    typealias DecodeArrayOfClasses = @convention(c) (NSCoder, Selector, NSSet, NSString) -> AnyObject?
    let selector = Selector(("decodeArrayOfObjectsOfClasses:forKey:"))
    let decode = unsafeBitCast(method(for: selector), to: DecodeArrayOfClasses.self)
    guard let raw = decode(self, selector, classSet(classes), key as NSString) else { return nil }
    if let nsArray = raw as? NSArray,
       nsArray.allSatisfy({ matchesAnyClass($0 as AnyObject, in: classes) }),
       let array = nsArray as? [Any] {
      return array
    }
    failCorruptIfSecure(self)
    return nil
  }

  @nonobjc
  @available(macOS 11.0, iOS 14.0, *)
  public func decodeDictionary<KeyType, ObjectType>(
    withKeyClass keyCls: KeyType.Type,
    objectClass objectCls: ObjectType.Type,
    forKey key: String
  ) -> [KeyType : ObjectType]?
    where KeyType : NSObject, KeyType : NSCopying, KeyType : NSSecureCoding,
          ObjectType : NSObject, ObjectType : NSSecureCoding {
    typealias DecodeDictOfClasses = @convention(c) (NSCoder, Selector, AnyClass, AnyClass, NSString) -> AnyObject?
    let selector = Selector(("decodeDictionaryWithKeysOfClass:objectsOfClass:forKey:"))
    let decode = unsafeBitCast(method(for: selector), to: DecodeDictOfClasses.self)
    guard let raw = decode(self, selector, keyCls, objectCls, key as NSString) else { return nil }
    if let dict = raw as? [KeyType : ObjectType] {
      return dict
    }
    failCorruptIfSecure(self)
    return nil
  }

  @nonobjc
  @available(macOS 11.0, iOS 14.0, *)
  public func decodeDictionary(
    withKeysOfClasses keyClasses: [AnyClass],
    objectsOfClasses objectClasses: [AnyClass],
    forKey key: String
  ) -> [AnyHashable : Any]? {
    typealias DecodeDictOfClassSets = @convention(c) (NSCoder, Selector, NSSet, NSSet, NSString) -> AnyObject?
    let selector = Selector(("decodeDictionaryWithKeysOfClasses:objectsOfClasses:forKey:"))
    let decode = unsafeBitCast(method(for: selector), to: DecodeDictOfClassSets.self)
    guard let raw = decode(self, selector, classSet(keyClasses), classSet(objectClasses), key as NSString) else {
      return nil
    }
    // The Objective-C method checks every key and value against the union of the two class sets, as on macOS
    // (a value whose class is allowed only for keys is accepted there too), so the result is not narrowed here.
    if let dict = raw as? NSDictionary as? [AnyHashable : Any] {
      return dict
    }
    failCorruptIfSecure(self)
    return nil
  }
}
