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
    var classesAsNSObjects: NSSet?
    if let theClasses = classes {
      classesAsNSObjects = NSSet(array: theClasses.map { $0 as AnyObject })
    }
    // Darling imports the NSSet parameter as Set<AnyHashable>, which can't hold class objects, so call the
    // implementation with the Objective-C types.
    typealias DecodeObjectOfClasses = @convention(c) (NSCoder, Selector, NSSet?, NSString) -> AnyObject?
    let selector = Selector(("decodeObjectOfClasses:forKey:"))
    let decode = unsafeBitCast(method(for: selector), to: DecodeObjectOfClasses.self)
    return decode(self, selector, classesAsNSObjects, key as NSString)
  }

  @nonobjc
  @available(macOS 10.11, iOS 9.0, *)
  public func decodeTopLevelObject(of classes: [AnyClass]?, forKey key: String) throws -> Any? {
    let allowedClasses: NSSet? = classes.flatMap { NSSet(array: $0.map { $0 as AnyObject }) }
    // Keep class objects in an Objective-C set and preserve the original error out parameter.
    typealias DecodeTopLevelObject = @convention(c) (
      NSCoder, Selector, NSSet?, NSString, AutoreleasingUnsafeMutablePointer<NSError?>
    ) -> AnyObject?
    let selector = Selector(("decodeTopLevelObjectOfClasses:forKey:error:"))
    let decode = unsafeBitCast(method(for: selector), to: DecodeTopLevelObject.self)
    var error: NSError?
    let result = decode(self, selector, allowedClasses, key as NSString, &error)
    if let error, error._code != CocoaError.coderValueNotFound.rawValue {
      throw error
    }
    return result.map { $0 as Any }
  }
}
