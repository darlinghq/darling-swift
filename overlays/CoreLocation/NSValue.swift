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

// Generated from swift-5.2.2-RELEASE (apple/swift d66af1642915) stdlib/public/Darwin/CoreLocation/NSValue.swift.gyb by
// utils/gyb.py --line-directive '' (with utils/gyb_foundation_support.py of the same commit). Darling: the MapKit
// factory is looked up with responds(to:), see below.

@_exported import CoreLocation
import Foundation


// Get the ObjC type used by -[NSValue valueWithMKCoordinate:]
// to instantiate the resulting NSValue objects, in case these get changed
// in the future. This is extra tricky because MapKit *might not be loaded*,
// in which case we need to fall back to the static @encode string.
private let CLLocationCoordinate2DInNSValueObjCType: UnsafePointer<CChar> = {
  let factorySel = Selector(("valueWithMKCoordinate:"))
  // Darling: the 5.2.2 source tests method(for:) for nil, but it returns the forwarding IMP for a missing method.
  guard NSValue.responds(to: factorySel) else {
    return _getObjCTypeEncoding(CLLocationCoordinate2D.self)
  }
  typealias FactoryMethodType =
      @convention(c) (AnyClass, Selector, CLLocationCoordinate2D) -> NSValue
  let factoryMethod =
      unsafeBitCast(NSValue.method(for: factorySel), to: FactoryMethodType.self)
  return factoryMethod(NSValue.self, factorySel, .init()).objCType
}()


extension CLLocationCoordinate2D: _ObjectiveCBridgeable {
  public func _bridgeToObjectiveC() -> NSValue {
    return {
    var addressableValue = $0
    return NSValue(bytes: &addressableValue,
                   objCType: CLLocationCoordinate2DInNSValueObjCType)
  }(self)
  }

  public static func _forceBridgeFromObjectiveC(_ source: NSValue,
                                                result: inout CLLocationCoordinate2D?) {
    precondition(strcmp(source.objCType,
                        { _ in CLLocationCoordinate2DInNSValueObjCType }(CLLocationCoordinate2D.self)) == 0,
                 "NSValue does not contain the right type to bridge to CLLocationCoordinate2D")
    result = {
    var result = CLLocationCoordinate2D()
    $0.getValue(&result)
    return result
  }(source)
  }

  public static func _conditionallyBridgeFromObjectiveC(_ source: NSValue,
                                                        result: inout CLLocationCoordinate2D?)
      -> Bool {
    if strcmp(source.objCType, { _ in CLLocationCoordinate2DInNSValueObjCType }(CLLocationCoordinate2D.self)) != 0 {
      result = nil
      return false
    }
    result = {
    var result = CLLocationCoordinate2D()
    $0.getValue(&result)
    return result
  }(source)
    return true
  }

  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSValue?)
      -> CLLocationCoordinate2D {
    let unwrappedSource = source!
    precondition(strcmp(unwrappedSource.objCType,
                        { _ in CLLocationCoordinate2DInNSValueObjCType }(CLLocationCoordinate2D.self)) == 0,
                 "NSValue does not contain the right type to bridge to CLLocationCoordinate2D")
    return {
    var result = CLLocationCoordinate2D()
    $0.getValue(&result)
    return result
  }(unwrappedSource)
  }
}

